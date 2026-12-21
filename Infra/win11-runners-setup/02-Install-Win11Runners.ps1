#Requires -Version 5.1
<#
.SYNOPSIS
    Регистрация трёх repository-level GitHub Actions runner'ов как Windows-служб.

.DESCRIPTION
    Повторный запуск не трогает каталоги, где уже есть .runner. ACL каталогов не меняются:
    рекурсивный /inheritance:r в v1.0–v1.2 оставлял файлы без ACL, и config.cmd получал
    «Отказано в доступе»; свежие каталоги и так наследуют права C:\.
    Пароль Windows и регистрационные токены вводятся скрытно и нигде не сохраняются.
    По SSH запускать с выделенным терминалом (ssh -t), иначе скрытый ввод не работает.

.EXAMPLE
    & 'C:\Setup\win11-runners-setup\02-Install-Win11Runners.ps1' `
        -Project all -ExpectedComputerName $env:COMPUTERNAME -Replace
#>
[CmdletBinding()]
param(
    [ValidateSet('all', 'tikzarium', 'flowbridge', 'whereisit')]
    [string]$Project = 'all',
    [Parameter(Mandatory)][string]$ExpectedComputerName,
    # --replace: регистрация с тем же именем на GitHub переходит на этот хост
    # (старый VM-326272 после этого теряет сессию — его службы надо остановить).
    [switch]$Replace
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_common.ps1')
Assert-Elevated
Assert-ComputerName $ExpectedComputerName
Assert-ClockSkew

function ConvertTo-Plain([Security.SecureString]$s) { [Net.NetworkCredential]::new('', $s).Password }

# 1. Официальный архив runner'а из манифеста: SHA-256 проверяется до распаковки.
$pin = Get-ManifestComponent 'runner'
$RunnerVersion = $pin.version
New-Item -ItemType Directory -Force -Path $CacheDir | Out-Null
$zip = Join-Path $CacheDir $pin.file
if (-not (Test-Path -LiteralPath $zip)) { Save-Url $pin.url $zip }
$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
if ($hash -ne $pin.sha256) {
    Remove-Item -LiteralPath $zip -Force
    throw "RUNNER_SHA_MISMATCH: $hash (ожидался $($pin.sha256)); архив удалён"
}
"Runner archive OK: $($pin.file) $hash ($($pin.sha_source))"

# 2. Учётная запись служб — текущий администратор; пароль проверяется до токенов,
# чтобы ошибка ввода не оставила службу, которая не стартует.
$account = "$env:COMPUTERNAME\$env:USERNAME"
$sec = Read-Host "Пароль Windows для $account (не PIN)" -AsSecureString
Add-Type -AssemblyName System.DirectoryServices.AccountManagement
$ctx = [DirectoryServices.AccountManagement.PrincipalContext]::new('Machine')
if (-not $ctx.ValidateCredentials($env:USERNAME, (ConvertTo-Plain $sec))) { throw 'BAD_PASSWORD' }

$result = foreach ($key in (Select-Projects $Project)) {
    $p = $Projects[$key]
    $dir = Join-Path $RunnersRoot $p.Runner
    if (Test-Path -LiteralPath (Join-Path $dir '.runner')) {
        [pscustomobject]@{ Runner = $p.Runner; Action = 'SKIP_ALREADY_CONFIGURED' }
        continue
    }
    if ((Test-Path -LiteralPath $dir) -and (Get-ChildItem -LiteralPath $dir -Force | Select-Object -First 1)) {
        throw "DIRTY_DIR: $dir не пуст, но .runner нет. Разобрать вручную, не перезаписывать."
    }
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Expand-Archive -LiteralPath $zip -DestinationPath $dir

    # Запуск EXE до запроса токена: на VM-326272 «Отказано в доступе» было у самого
    # Runner.Listener.exe, а не у config.cmd — токен в такой ситуации сгорал зря.
    $ver = (& (Join-Path $dir 'bin\Runner.Listener.exe') --version 2>&1 | Out-String).Trim()
    if ($ver -ne $RunnerVersion) { throw "LISTENER_EXEC_FAIL in ${dir}: '$ver'" }

    Write-Host "`n$($p.Repo): токен с https://github.com/$($p.Repo)/settings/actions/runners/new"
    $tok = Read-Host "Registration token для $($p.Runner)" -AsSecureString

    $cfgArgs = @(
        '--unattended',
        '--url', "https://github.com/$($p.Repo)",
        '--token', (ConvertTo-Plain $tok),
        '--name', $p.Runner,
        '--labels', $p.Runner,
        '--work', '_work',
        '--runasservice',
        '--windowslogonaccount', $account,
        '--windowslogonpassword', (ConvertTo-Plain $sec)
    )
    if ($Replace) { $cfgArgs += '--replace' }
    Push-Location $dir
    try { & .\config.cmd @cfgArgs | Out-Host; $rc = $LASTEXITCODE } finally { Pop-Location; $cfgArgs = $null; $tok = $null }
    if ($rc -ne 0) { throw "CONFIG_FAIL ($rc): $($p.Runner)" }

    $svc = (Get-Content -LiteralPath (Join-Path $dir '.service') -Raw).Trim()
    [pscustomobject]@{ Runner = $p.Runner; Action = 'CONFIGURED'; Service = $svc }
}
$sec = $null
$result | Format-Table -AutoSize | Out-Host

"Дальше: 03-Test-Win11Runners.ps1 сейчас и через 20–30 с, затем Online/Idle в GitHub UI."
