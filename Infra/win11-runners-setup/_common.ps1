#Requires -Version 5.1
# Общие объявления комплекта; подключается dot-source из 01–03, отдельно не запускается.

# Версии и SHA-256 всех загружаемых компонентов, включая сам runner, живут только в манифесте.
$script:ManifestFile  = Join-Path $PSScriptRoot 'devtools.manifest.json'
$script:RunnersRoot   = 'C:\GitHubRunners'
$script:CacheDir      = 'C:\Setup\cache'
$script:MaxSkewSec    = 120

# Имена и метки совпадают со старым хостом: новый хост заменяет VM-326272, workflow с
# runs-on: win11-* переезжают без правки репозиториев.
$script:Projects = [ordered]@{
    tikzarium  = @{ Repo = 'i-shutov/tikzarium';    Runner = 'win11-tikzarium'  }
    flowbridge = @{ Repo = 'i-shutov/flowbridge';   Runner = 'win11-flowbridge' }
    whereisit  = @{ Repo = 'i-shutov/whereisit-ai'; Runner = 'win11-whereisit'  }
}

function Assert-Elevated {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not ([Security.Principal.WindowsPrincipal]$id).IsInRole(
            [Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'NOT_ELEVATED: нужен повышенный Windows PowerShell (или SSH-сеанс администратора)'
    }
}

function Assert-ComputerName([string]$Expected) {
    if ($env:COMPUTERNAME -ne $Expected) {
        throw "HOST_GUARD: ожидался '$Expected', фактически '$env:COMPUTERNAME'"
    }
}

# Абсолютное UTC сверяется с заголовком Date у https://api.github.com/ (HTTP 200).
# Сдвиг ~8 ч на VM-326272 давал от GitHub ложный invalid_client / «registration deleted».
function Get-GitHubClockSkew {
    [Net.ServicePointManager]::SecurityProtocol =
        [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $r = Invoke-WebRequest -Uri 'https://api.github.com/' -UseBasicParsing `
        -Headers @{ 'User-Agent' = "$env:COMPUTERNAME-ClockCheck" }
    if ($r.StatusCode -ne 200) { throw "Unexpected HTTP $($r.StatusCode) from api.github.com" }
    $gh  = [DateTimeOffset]::Parse([string]$r.Headers['Date']).UtcDateTime
    $win = [DateTime]::UtcNow
    [pscustomobject]@{
        WindowsUTC  = $win.ToString('o')
        GitHubUTC   = $gh.ToString('o')
        SkewSeconds = [Math]::Round(($win - $gh).TotalSeconds, 1)
    }
}

function Assert-ClockSkew {
    $s = Get-GitHubClockSkew
    $s | Format-List | Out-Host
    if ([Math]::Abs($s.SkewSeconds) -gt $script:MaxSkewSec) {
        throw "CLOCK_SKEW_TOO_LARGE: $($s.SkewSeconds) s. Не регистрировать runner'ы."
    }
}

# Invoke-WebRequest в PS 5.1 на хосте 21.12.2026 висел на 0 байт >7 мин (Git, 75 МБ),
# а curl.exe из System32 скачал тот же файл за 4 с. Таймауты и повторы — явные.
function Save-Url([string]$Url, [string]$Path) {
    & "$env:SystemRoot\System32\curl.exe" -fsSL --retry 3 --retry-delay 5 --connect-timeout 20 --max-time 1800 -o $Path $Url
    if ($LASTEXITCODE -ne 0) {
        Remove-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
        throw "DOWNLOAD_FAIL (curl $LASTEXITCODE): $Url"
    }
}

function Get-ManifestComponent([string]$Id) {
    if (-not (Test-Path -LiteralPath $script:ManifestFile)) { throw "Missing $script:ManifestFile" }
    $m = Get-Content -LiteralPath $script:ManifestFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $hit = @($m.components | Where-Object id -eq $Id)
    if ($hit.Count -ne 1) { throw "Manifest: компонент '$Id' найден $($hit.Count) раз" }
    $hit[0]
}

function Select-Projects([string]$Project) {
    if ($Project -eq 'all') { return @($script:Projects.Keys) }
    if (-not $script:Projects.Contains($Project)) { throw "Unknown project '$Project'" }
    @($Project)
}
