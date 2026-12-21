#Requires -Version 5.1
<#
.SYNOPSIS
    Preflight хоста и синхронизация времени ДО регистрации runner'ов (runbook, раздел 2).

.EXAMPLE
    & 'C:\Setup\win11-runners-setup\01-Preflight-And-Time.ps1' -FixTime
#>
[CmdletBinding()]
param(
    # Без ключа скрипт только проверяет; с ключом — настраивает W32Time и делает resync.
    [switch]$FixTime,
    # tzutil меняет только отображение, часы UTC им не чинятся; пояс UTC — соглашение для CI.
    [switch]$SetUtcTimeZone,
    [int]$MinFreeGB = 20
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_common.ps1')
Assert-Elevated

$os = Get-CimInstance Win32_OperatingSystem
$freeGB = [Math]::Round((Get-PSDrive C).Free / 1GB, 1)
[pscustomobject]@{
    Computer   = $env:COMPUTERNAME
    User       = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    OS         = $os.Caption
    Build      = $os.BuildNumber
    Arch       = $os.OSArchitecture
    PSVersion  = $PSVersionTable.PSVersion.ToString()
    FreeGB_C   = $freeGB
    TimeZone   = (Get-TimeZone).Id
    DomainJoin = (Get-CimInstance Win32_ComputerSystem).PartOfDomain
} | Format-List | Out-Host

if ($os.Caption -notmatch 'Windows 11') { throw "OS_GUARD: ожидалась Windows 11, получено '$($os.Caption)'" }
if (-not [Environment]::Is64BitOperatingSystem) { throw 'OS_GUARD: нужна x64' }
if ($freeGB -lt $MinFreeGB) { throw "DISK: свободно $freeGB GB < $MinFreeGB GB" }

# Runner'у нужен только исходящий 443; входящий порт не открывается.
$net = 'github.com', 'api.github.com', 'pipelines.actions.githubusercontent.com',
       'objects.githubusercontent.com' | ForEach-Object {
    [pscustomobject]@{ Host = $_; Tcp443 = (Test-NetConnection $_ -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue) }
}
$net | Format-Table -AutoSize | Out-Host
if ($net.Tcp443 -contains $false) { throw 'NETWORK: нет исходящего 443 до GitHub' }

if ($SetUtcTimeZone) { tzutil /s 'UTC' }

if ($FixTime) {
    if ((Get-CimInstance Win32_ComputerSystem).PartOfDomain) {
        throw 'DOMAIN_TIME: машина в домене — время задаёт политика домена, ручной NTP не ставим'
    }
    Set-Service W32Time -StartupType Automatic
    if ((Get-Service W32Time).Status -eq 'Running') { Restart-Service W32Time } else { Start-Service W32Time }
    w32tm /config /manualpeerlist:"time.windows.com,0x8 time.cloudflare.com,0x8" /syncfromflags:manual /update | Out-Host
    w32tm /resync /rediscover | Out-Host
    Start-Sleep -Seconds 10
}
w32tm /query /source | Out-Host
w32tm /query /status | Out-Host

Assert-ClockSkew
'PREFLIGHT_PASS'
