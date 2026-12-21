# Ход 04-Install-DevTools на хосте: строки результатов из последнего транскрипта, активные установщики, диск.
& (Join-Path $PSScriptRoot 'Invoke-Win11.ps1') @'
$t = Get-ChildItem C:\ProgramData\ThreeRunnersDevTools\transcript-Install-*.txt | Sort-Object LastWriteTime | Select-Object -Last 1
"$($t.Name) last write $($t.LastWriteTime.ToString('HH:mm:ss')) now $((Get-Date).ToString('HH:mm:ss'))"
Get-Content $t.FullName | Select-String '^\[(PASS|FAIL|SKIP)\]|SHA OK' | ForEach-Object { $_.Line }
$busy = Get-CimInstance Win32_Process | Where-Object { $_.Name -match '^(msiexec|vs_|setup|Git-|python-|rustup|cargo|rustc|basic-miktex|innosetup|VSCodeSetup|curl|makensis|ISCC)' } | ForEach-Object Name | Sort-Object -Unique
"active: " + ($busy -join ', ')
"FreeGB=" + [math]::Round((Get-PSDrive C).Free/1GB,1)
'@
