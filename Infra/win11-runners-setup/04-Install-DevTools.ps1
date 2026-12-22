#Requires -Version 5.1
<#
.SYNOPSIS
    Инструменты разработки для трёх runner'ов по devtools.manifest.json (замена v1.5).

.DESCRIPTION
    Ставится ровно то, что записано в манифесте: SHA-256 сверяется до запуска установщика;
    для sha_source=computed (Microsoft «latest», MiKTeX, NuGet) дополнительно обязательна
    действительная подпись Authenticode.
    Режимы:
      Audit   — только сверка установленного с манифестом, ничего не меняет;
      Install — системная фаза, повышенный Admin (по SSH — допустимо);
      TeXUser — MiKTeX-пакеты и TeX→PDF smoke под ОБЫЧНЫМ токеном (RDP, не повышенный PS):
                MiKTeX предупреждает о риске при компиляции с административным токеном.
    Работающий Runner.Worker.exe останавливает Install/TeXUser: менять среду под идущей job нельзя.

.EXAMPLE
    & 'C:\Setup\win11-runners-setup\04-Install-DevTools.ps1' -Mode Audit
    & 'C:\Setup\win11-runners-setup\04-Install-DevTools.ps1' -Mode Install -ExpectedComputerName $env:COMPUTERNAME
    & 'C:\Setup\win11-runners-setup\04-Install-DevTools.ps1' -Mode TeXUser -SkipOptionalTeXPackages
#>
[CmdletBinding()]
param(
    [ValidateSet('Audit', 'Install', 'TeXUser')][string]$Mode = 'Audit',
    [string]$ExpectedComputerName,
    [switch]$SkipOptionalTeXPackages,
    # Пустой RemoteRepository = MiKTeX сам выбирает зеркало; 21.12.2026 он выбрал
    # ctan.mirror.twds.com.tw с истёкшим сертификатом (curl 35, SEC_E_CERT_EXPIRED).
    [string]$TeXRepository = 'https://ftp.fau.de/ctan/systems/win32/miktex/tm/packages/'
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
. (Join-Path $PSScriptRoot '_common.ps1')

$DT      = 'C:\DevTools'
$CLI     = "$DT\PortableCLI"
$Payload = "$CacheDir\devtools"
$MiKTeX  = @{ Install = "$DT\MiKTeX\install"; Config = "$DT\MiKTeX\config"; Data = "$DT\MiKTeX\data" }
$MiKTeXBin = "$($MiKTeX.Install)\miktex\bin\x64"
$CargoHome = "$DT\Rust\cargo"; $RustupHome = "$DT\Rust\rustup"
$PF86 = ${env:ProgramFiles(x86)}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$LogDir = if ($Mode -eq 'TeXUser') { "$env:LOCALAPPDATA\ThreeRunnersDevTools" } else { "$env:ProgramData\ThreeRunnersDevTools" }
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
Start-Transcript -Path "$LogDir\transcript-$Mode-$stamp.txt" | Out-Null
$Report = [Collections.Generic.List[object]]::new()
function Add-Result([string]$Step, [string]$Status, [string]$Detail = '') {
    $Report.Add([pscustomobject]@{ Step = $Step; Status = $Status; Detail = $Detail })
    Write-Host ("[{0}] {1} {2}" -f $Status, $Step, $Detail)
}

# ---------------------------------------------------------------- helpers
function Update-ProcessPath {
    $env:Path = ([Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                 [Environment]::GetEnvironmentVariable('Path', 'User')).Trim(';')
}
function Add-MachinePath([string]$Dir) {
    $cur = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $parts = @($cur -split ';' | Where-Object { $_ })
    if ($parts | Where-Object { $_.TrimEnd('\') -ieq $Dir.TrimEnd('\') }) { return }
    [Environment]::SetEnvironmentVariable('Path', (($parts + $Dir) -join ';'), 'Machine')
    Update-ProcessPath
}
# ssh -V и pdftotext -v пишут версию в stderr; в PS 5.1 при ErrorActionPreference=Stop
# такая строка становится исключением, и установленный инструмент выглядел бы MISSING.
function Get-ExeOutput([string]$Path, [string[]]$ExeArgs) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    $ErrorActionPreference = 'Continue'
    try { (& $Path @ExeArgs 2>&1 | ForEach-Object { "$_" } | Out-String).Trim() } catch { $null }
}
function Get-FileProductVersion([string]$Path) {
    if (Test-Path -LiteralPath $Path) { (Get-Item -LiteralPath $Path).VersionInfo.ProductVersion } else { $null }
}
function Invoke-Exe([string]$Path, [string]$ArgLine, [int[]]$Ok = @(0)) {
    $p = Start-Process -FilePath $Path -ArgumentList $ArgLine -Wait -PassThru -NoNewWindow
    if ($Ok -notcontains $p.ExitCode) { throw "EXIT $($p.ExitCode): $Path $ArgLine" }
    $p.ExitCode
}
function Install-Msi([string]$File, [string]$Extra = '') {
    Invoke-Exe "$env:SystemRoot\System32\msiexec.exe" "/i `"$File`" /qn /norestart $Extra" @(0, 3010)
}
function Expand-ToTemp([string]$File) {
    $d = Join-Path $env:TEMP ('dt-' + [guid]::NewGuid().ToString('N'))
    Expand-Archive -LiteralPath $File -DestinationPath $d
    $d
}
# Ровно один файл с таким именем в архиве; два кандидата — отказ.
function Find-One([string]$Root, [string]$Name) {
    $f = @(Get-ChildItem -LiteralPath $Root -Recurse -File -Filter $Name)
    if ($f.Count -ne 1) { throw "$Name найден $($f.Count) раз в $Root" }
    $f[0].FullName
}
function Copy-CliExe([string]$File, [string[]]$Names) {
    New-Item -ItemType Directory -Force -Path $CLI | Out-Null
    if ($File -like '*.zip') {
        $tmp = Expand-ToTemp $File
        try { foreach ($n in $Names) { Copy-Item -LiteralPath (Find-One $tmp $n) -Destination $CLI -Force } }
        finally { Remove-Item -LiteralPath $tmp -Recurse -Force }
    } else { Copy-Item -LiteralPath $File -Destination (Join-Path $CLI $Names[0]) -Force }
    Add-MachinePath $CLI
}

# ---------------------------------------------------------------- manifest + payload
if (-not (Test-Path -LiteralPath $ManifestFile)) { throw "Missing $ManifestFile" }
$Manifest = Get-Content -LiteralPath $ManifestFile -Raw -Encoding UTF8 | ConvertFrom-Json
$Components = @{}
foreach ($c in $Manifest.components) {
    if ($Components.ContainsKey($c.id)) { throw "Manifest: id '$($c.id)' дважды" }
    $Components[$c.id] = $c
}

function Get-Payload($c) {
    New-Item -ItemType Directory -Force -Path $Payload | Out-Null
    $path = Join-Path $Payload $c.file
    if (-not (Test-Path -LiteralPath $path) -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $c.sha256) {
        Save-Url $c.url $path
    }
    $h = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    if ($h -ne $c.sha256) {
        Remove-Item -LiteralPath $path -Force
        throw "SHA_MISMATCH $($c.id): $h != $($c.sha256) (файл удалён)"
    }
    if ($path -match '\.(exe|msi)$') {
        $sig = Get-AuthenticodeSignature -LiteralPath $path
        if ($c.sha_source -eq 'computed' -and $sig.Status -ne 'Valid') {
            # Явное исключение из манифеста: поставщик не подписывает и сумму не публикует,
            # байты закрепляет только закреплённый SHA-256 (см. signature в манифесте).
            if ($c.signature -eq 'none-pinned-sha256') {
                Write-Host "  $($c.file): Authenticode $($sig.Status) — принято по закреплённому SHA-256 (signature=none-pinned-sha256)"
            } else {
                throw "AUTHENTICODE $($c.id): $($sig.Status) — у компонента нет суммы от поставщика, подпись обязательна"
            }
        }
        Write-Host "  $($c.file): SHA OK ($($c.sha_source)); Authenticode $($sig.Status) $($sig.SignerCertificate.Subject)"
    }
    $path
}

# ---------------------------------------------------------------- recipes
# Detect — фактически установленная версия (строка) или $null. Match по умолчанию:
# в выводе Detect есть версия из манифеста; для 'stable' — любой установленный.
$sqliteVer = {
    param($v) $n = [int]$v; '{0}.{1}.{2}' -f [math]::Floor($n / 1000000), ([math]::Floor($n / 10000) % 100), ([math]::Floor($n / 100) % 100)
}
$Recipes = [ordered]@{
    git = @{
        Detect  = { Get-ExeOutput "$env:ProgramFiles\Git\cmd\git.exe" @('--version') }
        Install = { param($f) Invoke-Exe $f '/VERYSILENT /NORESTART /NOCANCEL /SP- /SUPPRESSMSGBOXES /CLOSEAPPLICATIONS /o:PathOption=Cmd' }
    }
    vsbuildtools = @{
        Detect  = { Get-ExeOutput "$PF86\Microsoft Visual Studio\Installer\vswhere.exe" @('-products', '*', '-requires', 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64', '-property', 'catalog_productDisplayVersion') }
        Install = { param($f) Invoke-Exe $f '--quiet --wait --norestart --nocache --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended' @(0, 3010) }
    }
    rustup = @{
        Detect  = { Get-ExeOutput "$CargoHome\bin\rustc.exe" @('--version') }
        # Один Rust: CARGO_HOME/RUSTUP_HOME машинные и выставлены ДО rustup — иначе на VM-326272
        # появлялась вторая установка в C:\Users\Admin\.cargo.
        Install = {
            param($f)
            [Environment]::SetEnvironmentVariable('CARGO_HOME', $CargoHome, 'Machine')
            [Environment]::SetEnvironmentVariable('RUSTUP_HOME', $RustupHome, 'Machine')
            $env:CARGO_HOME = $CargoHome; $env:RUSTUP_HOME = $RustupHome
            if (Test-Path "$CargoHome\bin\rustup.exe") { Invoke-Exe "$CargoHome\bin\rustup.exe" 'update stable --no-self-update' | Out-Null }
            else { Invoke-Exe $f '-y --no-modify-path --default-toolchain stable --profile minimal -c rustfmt -c clippy' | Out-Null }
            Add-MachinePath "$CargoHome\bin"
        }
        Always  = $true
    }
    python = @{
        Detect  = { Get-ExeOutput "$DT\Python313\python.exe" @('--version') }
        Install = { param($f) Invoke-Exe $f "/quiet InstallAllUsers=1 TargetDir=$DT\Python313 PrependPath=1 Include_launcher=1 Include_test=0 Shortcuts=0" }
    }
    node = @{
        Detect  = { Get-ExeOutput "$env:ProgramFiles\nodejs\node.exe" @('--version') }
        Install = { param($f) Install-Msi $f }
    }
    cmake = @{
        Detect  = { Get-ExeOutput "$env:ProgramFiles\CMake\bin\cmake.exe" @('--version') }
        Install = { param($f) Install-Msi $f 'ADD_CMAKE_TO_PATH=System' }
    }
    gh = @{
        Detect  = { Get-ExeOutput "$env:ProgramFiles\GitHub CLI\gh.exe" @('--version') }
        Install = { param($f) Install-Msi $f }
    }
    sevenzip = @{
        Detect  = { Get-FileProductVersion "$env:ProgramFiles\7-Zip\7z.exe" }
        Install = { param($f) Install-Msi $f; Add-MachinePath "$env:ProgramFiles\7-Zip" }
    }
    perl = @{
        Detect  = { Get-ExeOutput 'C:\Strawberry\perl\bin\perl.exe' @('-e', 'print $^V') }
        Install = { param($f) Install-Msi $f }
        # Сборка Strawberry 5.42.3.2 — это perl v5.42.3.
        Match   = { param($got, $c) $got -like ('*v' + (($c.version -split '\.')[0..2] -join '.') + '*') }
    }
    innosetup = @{
        # У ISCC.exe ProductVersion в ресурсах 0.0.0.0; заголовок 'Inno Setup 6 Command-Line Compiler' и
        # справка идут в разные потоки, и при 2>&1 первой иногда приходит 'Usage:' — ищется сама строка.
        Detect  = { $o = Get-ExeOutput "$PF86\Inno Setup 6\ISCC.exe" @('/?'); if ($o) { ($o -split "`r?`n" | Where-Object { $_ -like 'Inno Setup*' } | Select-Object -First 1) } }
        Match   = { param($got, $c) $got -like 'Inno Setup 6*' }
        Install = { param($f) Invoke-Exe $f '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP- /ALLUSERS'; Add-MachinePath "$PF86\Inno Setup 6" }
    }
    pwsh = @{
        Detect  = { Get-ExeOutput "$env:ProgramFiles\PowerShell\7\pwsh.exe" @('-NoProfile', '-Command', '$PSVersionTable.PSVersion.ToString()') }
        # С 7.7 MSI не выпускается; ставится ZIP рядом с Windows PowerShell 5.1, который остаётся основным для .ps1.
        Install = {
            param($f)
            $dst = "$env:ProgramFiles\PowerShell\7"
            if (Get-Process pwsh -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$dst\*" }) { throw 'pwsh из этого каталога запущен — закрыть' }
            if (Test-Path $dst) { Remove-Item -LiteralPath $dst -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $dst | Out-Null
            Expand-Archive -LiteralPath $f -DestinationPath $dst
            Add-MachinePath $dst
        }
    }
    poppler = @{
        Detect  = { Get-ExeOutput "$DT\Poppler\current\Library\bin\pdftotext.exe" @('-v') }
        Match   = { param($got, $c) $got -like ('*' + ($c.version -split '-')[0] + '*') }
        # Не в PATH: независимый от MiKTeX pdftotext вызывается по POPPLER_BIN — у MiKTeX свой.
        Install = {
            param($f)
            $tmp = Expand-ToTemp $f
            try {
                $bin = Split-Path (Find-One $tmp 'pdftotext.exe')
                $root = Split-Path (Split-Path $bin)
                if (Test-Path "$DT\Poppler\current") { Remove-Item "$DT\Poppler\current" -Recurse -Force }
                New-Item -ItemType Directory -Force -Path "$DT\Poppler" | Out-Null
                Copy-Item -LiteralPath $root -Destination "$DT\Poppler\current" -Recurse
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force }
            [Environment]::SetEnvironmentVariable('POPPLER_BIN', "$DT\Poppler\current\Library\bin", 'Machine')
        }
    }
    nsis = @{
        Detect  = { Get-ExeOutput "$DT\NSIS\current\makensis.exe" @('/VERSION') }
        # В ZIP два makensis.exe (корень и Bin) — штатная структура; канонический — в корне.
        Install = {
            param($f)
            $tmp = Expand-ToTemp $f
            try {
                $all = @(Get-ChildItem -LiteralPath $tmp -Recurse -File -Filter makensis.exe)
                $top = ($all | ForEach-Object { $_.FullName.Split('\').Count } | Measure-Object -Minimum).Minimum
                $hit = @($all | Where-Object { $_.FullName.Split('\').Count -eq $top })
                if ($hit.Count -ne 1) { throw "makensis.exe на верхнем уровне найден $($hit.Count) раз" }
                $root = $hit[0].Directory.FullName
                if (Test-Path "$DT\NSIS\current") { Remove-Item "$DT\NSIS\current" -Recurse -Force }
                New-Item -ItemType Directory -Force -Path "$DT\NSIS" | Out-Null
                Copy-Item -LiteralPath $root -Destination "$DT\NSIS\current" -Recurse
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force }
            Add-MachinePath "$DT\NSIS\current"
        }
    }
    uv      = @{ Detect = { Get-ExeOutput "$CLI\uv.exe" @('--version') };      Install = { param($f) Copy-CliExe $f @('uv.exe', 'uvx.exe') } }
    ripgrep = @{ Detect = { Get-ExeOutput "$CLI\rg.exe" @('--version') };      Install = { param($f) Copy-CliExe $f @('rg.exe') } }
    fd      = @{ Detect = { Get-ExeOutput "$CLI\fd.exe" @('--version') };      Install = { param($f) Copy-CliExe $f @('fd.exe') } }
    fzf     = @{ Detect = { Get-ExeOutput "$CLI\fzf.exe" @('--version') };     Install = { param($f) Copy-CliExe $f @('fzf.exe') } }
    zoxide  = @{ Detect = { Get-ExeOutput "$CLI\zoxide.exe" @('--version') };  Install = { param($f) Copy-CliExe $f @('zoxide.exe') } }
    jq      = @{ Detect = { Get-ExeOutput "$CLI\jq.exe" @('--version') };      Install = { param($f) Copy-CliExe $f @('jq.exe') } }
    nuget   = @{ Detect = { Get-FileProductVersion "$CLI\nuget.exe" };         Install = { param($f) Copy-CliExe $f @('nuget.exe') } }
    sqlite  = @{
        Detect  = { Get-ExeOutput "$CLI\sqlite3.exe" @('--version') }
        Match   = { param($got, $c) $got -like ('*' + (& $sqliteVer $c.version) + '*') }
        Install = { param($f) Copy-CliExe $f @('sqlite3.exe') }
    }
    # Typst (TikZarium v1.1.0, Ф1B Волна D): один exe из ZIP в PortableCLI; кэш пакетов
    # (@preview/cetz) живёт в профиле Admin и засевается первым импорт-компилированием.
    typst = @{ Detect = { Get-ExeOutput "$CLI\typst.exe" @('--version') }; Install = { param($f) Copy-CliExe $f @('typst.exe') } }
    # Ghostscript для asy -f pdf: без gswin64c asy молча висит на шипауте, а mgs 9.25 из MiKTeX
    # падает на EPS от asy 3.06. Не в PATH: asy находит его по ASYMPTOTE_GS.
    # Установщик Artifex с /S по SSH висел >10 мин без единого файла — NSIS-архив распаковывается 7-Zip.
    ghostscript = @{
        Detect  = { Get-ExeOutput "$DT\Ghostscript\current\bin\gswin64c.exe" @('--version') }
        Match   = { param($got, $c) $got -and (($got.Trim() -replace '\.', '') -eq $c.version) }
        Install = {
            param($f)
            $tmp = Join-Path $env:TEMP ('dt-' + [guid]::NewGuid().ToString('N'))
            try {
                Invoke-Exe "$env:ProgramFiles\7-Zip\7z.exe" "x -y -o`"$tmp`" `"$f`"" | Out-Null
                $root = Split-Path (Split-Path (Find-One $tmp 'gswin64c.exe'))
                if (Test-Path "$DT\Ghostscript\current") { Remove-Item "$DT\Ghostscript\current" -Recurse -Force }
                New-Item -ItemType Directory -Force -Path "$DT\Ghostscript" | Out-Null
                Copy-Item -LiteralPath $root -Destination "$DT\Ghostscript\current" -Recurse
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
            [Environment]::SetEnvironmentVariable('ASYMPTOTE_GS', "$DT\Ghostscript\current\bin\gswin64c.exe", 'Machine')
        }
    }
    # Standalone Asymptote (TikZarium Ф1B Волна D): miktex-asy 3.06 не тянет LaTeX-подписи
    # (plain_Label.asy: 321), внешняя сборка — работает. Не в PATH: TikZarium берёт asy по
    # TIKZARIUM_ASY; ASYMPTOTE_DIR обязателен, иначе asy не находит plain.asy.
    # NSIS-установщик распаковывается 7-Zip, как Ghostscript.
    asymptote = @{
        Detect  = { Get-ExeOutput "$DT\Asymptote\current\asy.exe" @('--version') }
        Install = {
            param($f)
            $tmp = Join-Path $env:TEMP ('dt-' + [guid]::NewGuid().ToString('N'))
            try {
                Invoke-Exe "$env:ProgramFiles\7-Zip\7z.exe" "x -y -o`"$tmp`" `"$f`"" | Out-Null
                if (Test-Path "$DT\Asymptote\current") { Remove-Item "$DT\Asymptote\current" -Recurse -Force }
                New-Item -ItemType Directory -Force -Path "$DT\Asymptote" | Out-Null
                Copy-Item -LiteralPath $tmp -Destination "$DT\Asymptote\current" -Recurse
                Remove-Item "$DT\Asymptote\current\`$PLUGINSDIR" -Recurse -Force -ErrorAction SilentlyContinue
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
            [Environment]::SetEnvironmentVariable('ASYMPTOTE_DIR', "$DT\Asymptote\current", 'Machine')
            [Environment]::SetEnvironmentVariable('TIKZARIUM_ASY', "$DT\Asymptote\current\asy.exe", 'Machine')
        }
    }
    miktex = @{
        Detect  = { Get-ExeOutput "$MiKTeXBin\miktex.exe" @('--version') }
        # Версия установщика — нижняя граница: miktex --admin packages update штатно поднимает
        # дистрибутив (22.12.2026: 25.12 → 26.5), и точное совпадение толкало бы Install к переустановке.
        Match   = { param($got, $c) $m = [regex]::Match([string]$got, '\(MiKTeX (\d+\.\d+)\)'); $m.Success -and ([version]$m.Groups[1].Value -ge [version]$c.version) }
        # Общая установка в изолированные корни; AutoInstall=0 — пакеты не ставятся молча во время компиляции.
        Install = {
            param($f)
            # 22.12.2026 Detect однажды вернул пусто при живом MiKTeX, и Install запустил установщик
            # поверх рабочего дерева. Существующее дерево не переустанавливается — только вручную.
            if (Test-Path -LiteralPath "$MiKTeXBin\miktex.exe") { throw "MiKTeX уже в $MiKTeXBin, а Detect не распознал версию — разобрать вручную, не переустанавливать" }
            Invoke-Exe $f ("--unattended --shared --auto-install=no " +
                "--common-install=`"$($MiKTeX.Install)`" --common-config=`"$($MiKTeX.Config)`" --common-data=`"$($MiKTeX.Data)`"") | Out-Null
            Add-MachinePath $MiKTeXBin
            Invoke-Exe "$MiKTeXBin\initexmf.exe" '--admin --set-config-value=[MPM]AutoInstall=0' | Out-Null
        }
    }
    vscode = @{
        Detect  = { $o = Get-ExeOutput "$env:ProgramFiles\Microsoft VS Code\bin\code.cmd" @('--version'); if ($o) { ($o -split "`r?`n")[0] } }
        Install = { param($f) Invoke-Exe $f '/VERYSILENT /NORESTART /MERGETASKS=!runcode,addtopath' | Out-Null }
    }
}

function Test-Match($id, $got) {
    if (-not $got) { return $false }
    $c = $Components[$id]; $r = $Recipes[$id]
    if ($r.Match) { return [bool](& $r.Match $got $c) }
    if ($c.version -eq 'stable') { return $true }
    $got -like "*$($c.version)*"
}

# ---------------------------------------------------------------- guards
$workers = @(Get-Process -Name 'Runner.Worker' -ErrorAction SilentlyContinue)
if ($Mode -ne 'Audit' -and $workers.Count) { throw 'ACTIVE_JOB: работает Runner.Worker.exe — дождаться Idle' }
$elevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if ($Mode -eq 'Install') {
    if (-not $ExpectedComputerName) { throw '-ExpectedComputerName обязателен для Install' }
    Assert-ComputerName $ExpectedComputerName
    Assert-Elevated
}
if ($Mode -eq 'TeXUser' -and $elevated) { throw 'TeXUser: нужен НЕ повышенный PowerShell (обычный токен). По SSH под Admin не выполнять.' }
foreach ($id in $Recipes.Keys) { if (-not $Components.ContainsKey($id)) { throw "Manifest: нет компонента '$id'" } }
"Manifest: $ManifestFile (generated $($Manifest.generated_utc) on $($Manifest.generated_on)); pins: $($Manifest.pins)"

# ---------------------------------------------------------------- Audit / Install
if ($Mode -in 'Audit', 'Install') {
    if ($Mode -eq 'Install') {
        $env:CARGO_HOME = $CargoHome; $env:RUSTUP_HOME = $RustupHome
    }
    foreach ($id in $Recipes.Keys) {
        $c = $Components[$id]; $r = $Recipes[$id]
        $got = & $r.Detect
        if ($Mode -eq 'Audit') {
            Add-Result $id $(if (Test-Match $id $got) { 'OK' } elseif ($got) { 'DIFF' } else { 'MISSING' }) "want=$($c.version) got=$(($got -split "`r?`n")[0])"
            continue
        }
        if ((Test-Match $id $got) -and -not $r.Always) { Add-Result $id 'SKIP' "already $(($got -split "`r?`n")[0])"; continue }
        try {
            $file = Get-Payload $c
            & $r.Install $file | Out-Null
            Update-ProcessPath
            $got = & $r.Detect
            if (-not (Test-Match $id $got)) { throw "после установки: '$got'" }
            Add-Result $id 'PASS' (($got -split "`r?`n")[0])
        } catch { Add-Result $id 'FAIL' $_.Exception.Message }
    }

    # Встроенное в Windows 11 — только фиксируется.
    $wv = (Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}' -ErrorAction SilentlyContinue).pv
    Add-Result 'webview2' $(if ($wv) { 'OK' } else { 'MISSING' }) "pv=$wv"
    $ssh = Get-ExeOutput "$env:SystemRoot\System32\OpenSSH\ssh.exe" @('-V')
    Add-Result 'openssh-client' $(if ($ssh) { 'OK' } else { 'MISSING' }) $ssh
}

# ---------------------------------------------------------------- Install smoke
if ($Mode -eq 'Install') {
    $smoke = "$LogDir\smoke-$stamp"
    New-Item -ItemType Directory -Force -Path $smoke | Out-Null

    # Rust + MSVC: настоящая сборка и запуск, а не наличие cargo в PATH.
    # cargo пишет прогресс в stderr — в PS 5.1 при ErrorActionPreference=Stop это прерывает блок.
    try {
        $prevEap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        Push-Location $smoke
        & "$CargoHome\bin\cargo.exe" new --bin rsmoke --vcs none 2>&1 | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "cargo new exit $LASTEXITCODE" }
        Set-Location rsmoke
        & "$CargoHome\bin\cargo.exe" build --release 2>&1 | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "cargo build exit $LASTEXITCODE" }
        $out = (& .\target\release\rsmoke.exe | Out-String).Trim()
        if ($out -ne 'Hello, world!') { throw "output '$out'" }
        Add-Result 'RUST_MSVC_SMOKE' 'PASS' ((Get-ExeOutput "$CargoHome\bin\rustc.exe" @('--version')))
    } catch { Add-Result 'RUST_MSVC_SMOKE' 'FAIL' $_.Exception.Message } finally { $ErrorActionPreference = $prevEap; Pop-Location }

    # NSIS: FlowBridge.nsi — стандартный x86 Unicode bootstrapper для x64 payload; EXE не запускается.
    try {
        $nsi = "$smoke\smoke.nsi"
        Set-Content -LiteralPath $nsi -Encoding ASCII -Value @(
            'Unicode true', 'Name "smoke"', "OutFile `"$smoke\nsis-smoke.exe`"", 'RequestExecutionLevel user',
            'Section', '  DetailPrint "pass"', 'SectionEnd')
        Invoke-Exe "$DT\NSIS\current\makensis.exe" "/V2 `"$nsi`"" | Out-Null
        if (-not (Test-Path "$smoke\nsis-smoke.exe")) { throw 'no output exe' }
        Add-Result 'NSIS_SMOKE' 'PASS' 'standard x86 Unicode bootstrapper: COMPILE PASS (exe не запускался)'
    } catch { Add-Result 'NSIS_SMOKE' 'FAIL' $_.Exception.Message }

    # Inno Setup 6: компиляция минимального скрипта (WhereIsIt installer собирается ISCC 6).
    try {
        $iss = "$smoke\smoke.iss"
        Set-Content -LiteralPath $iss -Encoding ASCII -Value @(
            '[Setup]', 'AppName=smoke', 'AppVersion=1.0', 'DefaultDirName={autopf}\smoke',
            "OutputDir=$smoke", 'OutputBaseFilename=inno-smoke', 'PrivilegesRequired=lowest',
            '[Files]', "Source: `"$iss`"; DestDir: `"{app}`"")
        Invoke-Exe "$PF86\Inno Setup 6\ISCC.exe" "/Q `"$iss`"" | Out-Null
        if (-not (Test-Path "$smoke\inno-smoke.exe")) { throw 'no output exe' }
        Add-Result 'INNO_SMOKE' 'PASS' 'COMPILE PASS (exe не запускался)'
    } catch { Add-Result 'INNO_SMOKE' 'FAIL' $_.Exception.Message }
}

# ---------------------------------------------------------------- TeXUser
if ($Mode -eq 'TeXUser') {
    Update-ProcessPath
    $MiktexExe = "$MiKTeXBin\miktex.exe"; $initexmf = "$MiKTeXBin\initexmf.exe"
    if (-not (Test-Path $MiktexExe)) { throw "MiKTeX не установлен: $MiktexExe (сначала -Mode Install)" }

    & $initexmf --set-config-value=[MPM]AutoInstall=0 | Out-Null
    $ai = (& $initexmf --show-config-value=[MPM]AutoInstall | Out-String).Trim()
    Add-Result 'MIKTEX_AUTOINSTALL' $(if ($ai -eq '0') { 'PASS' } else { 'FAIL' }) "AutoInstall=$ai"

    & $initexmf "--set-config-value=[MPM]RemoteRepository=$TeXRepository" | Out-Null
    $repo = (& $initexmf --show-config-value=[MPM]RemoteRepository | Out-String).Trim()
    Add-Result 'MIKTEX_REPOSITORY' $(if ($repo -eq $TeXRepository) { 'PASS' } else { 'FAIL' }) "RemoteRepository=$repo"

    # Состояние пакета — из `miktex packages info` (строка «isInstalled: true|false»; неизвестный
    # id — exit 1). Уже стоящий пакет повторно не ставится: MiKTeX считает это ошибкой.
    # LuaLaTeX-стек TikZarium (Ф1): без lua-uni-algos/luatexbase/ctablestack не собирается lualatex.fmt.
    $required = 'miktex-xetex-bin-x64-2.9', 'xetex', 'pgf', 'standalone', 'fontspec', 'unicode-math', 'lm-math', 'lm', 'dejavu',
                'lua-uni-algos', 'luaotfload', 'luatexbase', 'lualibs', 'ctablestack',
                'infwarerr', 'ltxcmds', 'etexcmds', 'kvoptions', 'kvsetkeys', 'kvdefinekeys', 'grfext'
    # Расширенный набор: корпус курсов МГУ (mathtools, tikz-dimline), матрица Doctor
    # (physics, tikz-timing, mhchem, chemgreek, modiagram, tkz-euclide, tikz-optics, stanli, quantikz), Ф2 UML.
    $optional = 'pgfplots', 'xcolor', 'hyperref', 'babel', 'beamer', 'amsmath', 'geometry', 'booktabs', 'siunitx',
                'microtype', 'latexmk', 'tikz-cd', 'tikz-3dplot', 'circuitikz', 'chemfig', 'forest', 'animate',
                'fancyhdr', 'polyglossia', 'mathtools', 'physics', 'tikz-dimline', 'tikz-timing', 'mhchem',
                'chemgreek', 'modiagram', 'tkz-euclide', 'tikz-optics', 'stanli', 'quantikz', 'tikz-feynman',
                'pgfgantt', 'pgf-umlcd', 'pgf-umlsd'
    function Get-TeXPkgState([string]$Id) {
        $prevEap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        try { $o = (& $MiktexExe packages info $Id 2>&1 | Out-String); $rc = $LASTEXITCODE }
        finally { $ErrorActionPreference = $prevEap }
        if ($rc -ne 0) { return 'unknown' }
        $m = [regex]::Match($o, '(?m)^isInstalled:\s*(true|false)')
        if (-not $m.Success) { return 'unknown' }
        if ($m.Groups[1].Value -eq 'true') { 'installed' } else { 'missing' }
    }
    function Install-TeXPkgs([string[]]$Ids) {
        foreach ($p in $Ids) {
            $s = Get-TeXPkgState $p
            if ($s -eq 'missing') {
                $prevEap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
                try { & $MiktexExe packages install $p 2>&1 | ForEach-Object { "$_" } | Out-Host }
                finally { $ErrorActionPreference = $prevEap }
            }
            [pscustomobject]@{ Id = $p; Before = $s; After = (Get-TeXPkgState $p) }
        }
    }
    $prevEap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { & $MiktexExe packages update-package-database 2>&1 | ForEach-Object { "$_" } | Out-Host }
    finally { $ErrorActionPreference = $prevEap }
    $req = @(Install-TeXPkgs $required)
    $bad = @($req | Where-Object After -ne 'installed')
    Add-Result 'MIKTEX_REQUIRED' $(if ($bad) { 'FAIL' } else { 'PASS' }) $(
        if ($bad) { 'not installed: ' + (($bad | ForEach-Object { "$($_.Id)=$($_.After)" }) -join ',') }
        else { 'installed now: ' + ((@($req | Where-Object Before -eq 'missing').Id) -join ',') })

    if ($SkipOptionalTeXPackages) {
        Add-Result 'MIKTEX_OPTIONAL' 'DEFERRED' 'Skipped by -SkipOptionalTeXPackages'
    } else {
        $opt = @(Install-TeXPkgs $optional)
        $ob = @($opt | Where-Object After -ne 'installed')
        Add-Result 'MIKTEX_OPTIONAL' $(if ($ob) { 'DEFERRED' } else { 'PASS' }) $(
            if ($ob) { 'не установлены (сеть/CTAN?): ' + (($ob | ForEach-Object { "$($_.Id)=$($_.After)" }) -join ',') } else { '' })
    }

    # LuaLaTeX: формат lualatex.fmt сам на basic-miktex не появляется — строится явно после пакетов.
    try {
        $prevEap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        try {
            & "$MiKTeXBin\initexmf.exe" --update-fndb 2>&1 | ForEach-Object { "$_" } | Out-Host
            & $MiktexExe formats build lualatex --engine luahbtex 2>&1 | ForEach-Object { "$_" } | Out-Host
            $fmtRc = $LASTEXITCODE
            $fmtList = (& $MiktexExe formats list 2>&1 | Out-String)
        } finally { $ErrorActionPreference = $prevEap }
        $fmtLine = (($fmtList -split "`r?`n") | Where-Object { $_ -match 'lualatex' } | Select-Object -First 1)
        Add-Result 'LUALATEX_FMT' $(if ($fmtRc -eq 0 -and $fmtLine) { 'PASS' } else { 'FAIL' }) "rc=$fmtRc $fmtLine"
    } catch { Add-Result 'LUALATEX_FMT' 'FAIL' $_.Exception.Message }

    # TikZ → XeLaTeX → PDF → независимый Poppler (не pdftotext из MiKTeX).
    try {
        $dir = "$LogDir\smoke-tex"
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        Set-Content -LiteralPath "$dir\smoke.tex" -Encoding ASCII -Value @(
            '\documentclass[tikz]{standalone}', '\begin{document}', '\begin{tikzpicture}',
            '\node[draw] {pass};', '\end{tikzpicture}', '\end{document}')
        Push-Location $dir
        $prevEap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        try { & "$MiKTeXBin\xelatex.exe" --disable-installer -interaction=nonstopmode -halt-on-error smoke.tex 2>&1 | Out-Null }
        finally { $ErrorActionPreference = $prevEap; Pop-Location }
        if (-not (Test-Path "$dir\smoke.pdf")) { throw 'no smoke.pdf' }
        $pop = [Environment]::GetEnvironmentVariable('POPPLER_BIN', 'Machine')
        $txt = (& "$pop\pdftotext.exe" "$dir\smoke.pdf" - | Out-String).Trim()
        if ($txt -ne 'pass') { throw "pdftotext: '$txt'" }
        Add-Result 'TEX_PDF_SMOKE' 'PASS' "$dir\smoke.pdf"
    } catch { Add-Result 'TEX_PDF_SMOKE' 'FAIL' $_.Exception.Message }
}

# ---------------------------------------------------------------- report
$json = "$LogDir\report-$Mode-$stamp.json"
[IO.File]::WriteAllText($json, ([pscustomobject]@{
    host = $env:COMPUTERNAME; user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    mode = $Mode; elevated = $elevated; manifest_generated = $Manifest.generated_utc; results = $Report
} | ConvertTo-Json -Depth 4), [Text.UTF8Encoding]::new($false))
$Report | Format-Table -AutoSize -Wrap | Out-Host
"Report: $json"
Stop-Transcript | Out-Null
if ($Mode -eq 'Install') {
    'Runner-службы видят новый Machine PATH только после рестарта (runbook DevTools, раздел 7) — в Idle-окне.'
}
if ($Report.Status -contains 'FAIL') { exit 1 }
"DEVTOOLS_${Mode}_PASS".ToUpper()
