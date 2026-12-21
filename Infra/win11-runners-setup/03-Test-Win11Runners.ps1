#Requires -Version 5.1
<#
.SYNOPSIS
    Локальная приёмка трёх runner-служб. READY — только локальный факт; Online/Idle
    проверяется отдельно в GitHub, а статус службы его не доказывает.

.EXAMPLE
    & 'C:\Setup\win11-runners-setup\03-Test-Win11Runners.ps1'; Start-Sleep 25
    & 'C:\Setup\win11-runners-setup\03-Test-Win11Runners.ps1'
#>
[CmdletBinding()]
param(
    [ValidateSet('all', 'tikzarium', 'flowbridge', 'whereisit')]
    [string]$Project = 'all',
    # Учётная запись служб; по умолчанию — тот, кто запускает проверку.
    [string]$ExpectedAccount = "$env:COMPUTERNAME\$env:USERNAME"
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_common.ps1')

# Сравнение по SID: '.\Admin' и 'HOST\Admin' — одна учётная запись под двумя написаниями.
function Get-Sid([string]$name) {
    try { ([Security.Principal.NTAccount]($name -replace '^\.\\', "$env:COMPUTERNAME\")).Translate([Security.Principal.SecurityIdentifier]).Value }
    catch { $null }
}
$expectedSid = Get-Sid $ExpectedAccount
if (-not $expectedSid) { throw "Unknown account $ExpectedAccount" }

$rows = foreach ($key in (Select-Projects $Project)) {
    $p = $Projects[$key]
    $dir = Join-Path $RunnersRoot $p.Runner
    $why = [Collections.Generic.List[string]]::new()
    $svc = $null

    $runnerFile = Join-Path $dir '.runner'
    if (Test-Path -LiteralPath $runnerFile) {
        $cfg = Get-Content -LiteralPath $runnerFile -Raw | ConvertFrom-Json
        if ($cfg.agentName -ne $p.Runner) { $why.Add("agentName=$($cfg.agentName)") }
        if ($cfg.gitHubUrl -ne "https://github.com/$($p.Repo)") { $why.Add("gitHubUrl=$($cfg.gitHubUrl)") }
    } else { $why.Add('no .runner') }
    if (-not (Test-Path -LiteralPath (Join-Path $dir '.credentials'))) { $why.Add('no .credentials') }

    $serviceFile = Join-Path $dir '.service'
    if (Test-Path -LiteralPath $serviceFile) {
        $name = (Get-Content -LiteralPath $serviceFile -Raw).Trim()
        $svc = Get-CimInstance Win32_Service -Filter "Name='$name'"
        if (-not $svc) { $why.Add("service $name missing") }
        else {
            if ($svc.PathName -notlike "*$dir\bin\RunnerService.exe*") { $why.Add('service path') }
            if ($svc.State -ne 'Running') { $why.Add("state=$($svc.State)") }
            if ($svc.StartMode -ne 'Auto') { $why.Add("start=$($svc.StartMode)") }
            if ((Get-Sid $svc.StartName) -ne $expectedSid) { $why.Add("account=$($svc.StartName)") }
        }
    } else { $why.Add('no .service') }

    [pscustomobject]@{
        Runner    = $p.Runner
        Check     = if ($why.Count) { 'FAIL' } else { 'READY' }
        State     = $svc.State
        StartMode = $svc.StartMode
        Account   = $svc.StartName
        Problems  = $why -join '; '
    }
}
"Host: $env:COMPUTERNAME | Expected service account: $ExpectedAccount"
$rows | Format-Table -AutoSize | Out-Host
if ($rows.Check -contains 'FAIL') { exit 1 }
'LOCAL_READY_PASS (GitHub Online/Idle проверить отдельно)'
