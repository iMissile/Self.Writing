#Requires -Version 5.1
<#
.SYNOPSIS
    Bootstrap SSH-доступа по ключу на чистой Windows 11. Выполняется ОДИН раз через RDP
    в повышенном Windows PowerShell 5.1; дальше вся работа идёт по SSH.

.DESCRIPTION
    На свежей Windows 11 OpenSSH Server не установлен: 21.12.2026 у 178.171.122.151 напрямую
    отвечал только RDP 3389, порты 22 и 5985 — нет.
    Ключ учётной записи из группы Administrators sshd читает НЕ из ~\.ssh\authorized_keys,
    а из C:\ProgramData\ssh\administrators_authorized_keys (блок Match Group administrators
    штатного sshd_config); при лишних правах на этом файле sshd молча отвергает ключ.

.EXAMPLE
    Set-ExecutionPolicy -Scope Process Bypass -Force
    & 'C:\Setup\win11-runners-setup\00-Enable-OpenSSH.ps1'

.EXAMPLE
    # Только после успешного входа по ключу: запретить вход по паролю.
    & 'C:\Setup\win11-runners-setup\00-Enable-OpenSSH.ps1' -DisablePasswordAuth
#>
[CmdletBinding()]
param(
    [string]$PublicKeyFile,
    # IP/подсети, с которых разрешён вход на 22/tcp; 'Any' — без ограничения.
    [string[]]$AllowFrom = @('Any'),
    [switch]$DisablePasswordAuth
)
$ErrorActionPreference = 'Stop'
# В PS 5.1 $PSScriptRoot пуст в значениях параметров по умолчанию — только в теле.
if (-not $PublicKeyFile) { $PublicKeyFile = Join-Path $PSScriptRoot 'win11-runners-ed25519.pub' }

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$id).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'NOT_ELEVATED: запустите Windows PowerShell от администратора'
}

if (-not (Test-Path -LiteralPath $PublicKeyFile -PathType Leaf)) { throw "Missing $PublicKeyFile" }
$pub = (Get-Content -LiteralPath $PublicKeyFile -Raw).Trim()
if ($pub -notmatch '^ssh-ed25519 [A-Za-z0-9+/=]+( .*)?$') { throw "Not an ed25519 public key: $PublicKeyFile" }

# 1. OpenSSH Server как Windows capability (Feature on Demand).
$cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
if ($cap.State -ne 'Installed') {
    Write-Host "Installing $($cap.Name) ..."
    Add-WindowsCapability -Online -Name $cap.Name | Out-Null
}
Set-Service -Name sshd -StartupType Automatic
Start-Service -Name sshd

# 2. Правило брандмауэра (capability создаёт OpenSSH-Server-In-TCP, но не на всех сборках).
$rule = Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue
if (-not $rule) {
    New-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -DisplayName 'OpenSSH Server (sshd)' `
        -Enabled True -Direction Inbound -Protocol TCP -LocalPort 22 -Action Allow | Out-Null
}
Set-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -Enabled True -Profile Any -RemoteAddress $AllowFrom

# 3. Оболочка по умолчанию — Windows PowerShell 5.1: команды комплекта рассчитаны на неё.
New-Item -Path 'HKLM:\SOFTWARE\OpenSSH' -Force | Out-Null
New-ItemProperty -Path 'HKLM:\SOFTWARE\OpenSSH' -Name DefaultShell -PropertyType String -Force `
    -Value "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" | Out-Null

# 4. Публичный ключ.
$isAdmin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.SecurityIdentifier]'S-1-5-32-544')
$keys = if ($isAdmin) { "$env:ProgramData\ssh\administrators_authorized_keys" }
        else { Join-Path $env:USERPROFILE '.ssh\authorized_keys' }
New-Item -ItemType Directory -Force -Path (Split-Path $keys) | Out-Null
$existing = if (Test-Path -LiteralPath $keys) { @(Get-Content -LiteralPath $keys) } else { @() }
if ($existing -notcontains $pub) {
    # sshd читает ключи как ASCII/UTF-8 без BOM; Out-File в PS 5.1 записал бы UTF-16.
    [IO.File]::AppendAllText($keys, "$pub`r`n", [Text.UTF8Encoding]::new($false))
}
if ($isAdmin) {
    # Только Administrators и SYSTEM: иначе sshd отвергает ключ без внятной ошибки у клиента.
    icacls.exe $keys /inheritance:r /grant '*S-1-5-32-544:F' /grant '*S-1-5-18:F' | Out-Null
}

# 5. Вход по паролю — выключать только после подтверждённого входа по ключу.
if ($DisablePasswordAuth) {
    $cfg = "$env:ProgramData\ssh\sshd_config"
    $text = Get-Content -LiteralPath $cfg -Raw
    $text = $text -replace '(?m)^#?\s*PasswordAuthentication\s+\S+', 'PasswordAuthentication no'
    if ($text -notmatch '(?m)^PasswordAuthentication no') { $text = "PasswordAuthentication no`r`n" + $text }
    [IO.File]::WriteAllText($cfg, $text, [Text.UTF8Encoding]::new($false))
}

Restart-Service sshd
$fp = & "$env:SystemRoot\System32\OpenSSH\ssh-keygen.exe" -lf "$env:ProgramData\ssh\ssh_host_ed25519_key.pub"
[pscustomobject]@{
    Host            = $env:COMPUTERNAME
    User            = $id.Name
    Sshd            = (Get-Service sshd).Status
    StartType       = (Get-Service sshd).StartType
    KeysFile        = $keys
    AllowFrom       = $AllowFrom -join ','
    PasswordAuth    = if ($DisablePasswordAuth) { 'disabled' } else { 'unchanged' }
    HostKeyEd25519  = $fp
} | Format-List | Out-Host
'SSH_BOOTSTRAP_PASS'
