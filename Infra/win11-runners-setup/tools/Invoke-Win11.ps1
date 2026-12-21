# Удалённый запуск PowerShell-фрагмента на win11-runners (маршрут /32 через Ethernet в обход Happ).
param([Parameter(Mandatory)][string]$Script)
$enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes(
    "[Console]::OutputEncoding = [Text.Encoding]::UTF8`r`n" + $Script))
[Console]::OutputEncoding = [Text.Encoding]::UTF8
ssh win11-runners "powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand $enc" 2>&1
