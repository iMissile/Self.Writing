#Requires -Version 5.1
<#
.SYNOPSIS
    Запускается на РАБОЧЕЙ СТАНЦИИ: определяет последние стабильные версии компонентов
    DevTools и пишет devtools.manifest.json (версия, URL, SHA-256, источник суммы).
    На хосте 04-Install-DevTools.ps1 ставит ровно записанное и сверяет SHA-256.

.DESCRIPTION
    sha_source:
      vendor-github-digest  — поле digest у asset'а релиза GitHub;
      vendor-shasums        — SHASUMS256.txt / .sha256 / API поставщика;
      computed              — поставщик SHA-256 не публикует; сумма снята здесь при скачивании,
                              на хосте дополнительно проверяется Authenticode.
    Линии Python 3.13 / Node 24 LTS / Inno Setup 6 закреплены решением владельца 21.12.2026
    (совместимость проектов); остальное — последний стабильный выпуск.
#>
[CmdletBinding()]
param(
    [string]$OutFile,
    [string]$Scratch = (Join-Path $env:TEMP 'devtools-manifest-scratch')
)
$ErrorActionPreference = 'Stop'
# В PS 5.1 $PSScriptRoot пуст в значениях параметров по умолчанию — только в теле.
if (-not $OutFile) { $OutFile = Join-Path $PSScriptRoot 'devtools.manifest.json' }
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol =
    [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$gh = @{ 'User-Agent' = 'win11-runners-kit'; 'Accept' = 'application/vnd.github+json' }
# Без токена у api.github.com 60 запросов в час на IP — меньше трёх прогонов сборки.
$tok = $env:GITHUB_TOKEN
if (-not $tok -and (Get-Command gh -ErrorAction SilentlyContinue)) { $tok = (& gh auth token 2>$null) }
if ($tok) { $gh['Authorization'] = "Bearer $tok" }
New-Item -ItemType Directory -Force -Path $Scratch | Out-Null

function Get-GhRelease([string]$Repo, [string]$TagLike = $null) {
    if (-not $TagLike) { return Invoke-RestMethod "https://api.github.com/repos/$Repo/releases/latest" -Headers $gh }
    $all = Invoke-RestMethod "https://api.github.com/repos/$Repo/releases?per_page=50" -Headers $gh
    $hit = @($all | Where-Object { $_.tag_name -like $TagLike -and -not $_.prerelease -and -not $_.draft })
    if (-not $hit) { throw "No release $TagLike in $Repo" }
    $hit[0]
}

# Ровно один asset по образцу: два кандидата — отказ, а не первый попавшийся.
# Версия берётся из тега; -VersionFromAsset — когда тег не версия (SP_54232_64bit, is-6_7_4).
function New-GhEntry([string]$Id, [string]$Repo, [string]$AssetRegex, [string]$TagLike = $null,
                     [string]$VersionRegex = '\d[\d.]*\d', [switch]$VersionFromAsset) {
    $r = Get-GhRelease $Repo $TagLike
    $a = @($r.assets | Where-Object { $_.name -match $AssetRegex })
    if ($a.Count -ne 1) { throw "$Id`: asset '$AssetRegex' в $($r.tag_name) найден $($a.Count) раз" }
    $d = [regex]::Match([string]$a[0].digest, '^sha256:([0-9a-f]{64})$')
    if (-not $d.Success) { throw "$Id`: нет sha256 digest у $($a[0].name)" }
    $src = if ($VersionFromAsset) { $a[0].name } else { $r.tag_name }
    $v = [regex]::Match($src, $VersionRegex)
    if (-not $v.Success) { throw "$Id`: версия '$VersionRegex' не найдена в '$src'" }
    [ordered]@{
        id = $Id; version = $v.Value; tag = $r.tag_name
        url = $a[0].browser_download_url; file = $a[0].name
        sha256 = $d.Groups[1].Value.ToUpper(); sha_source = 'vendor-github-digest'
    }
}

# -KeepUrl: в манифест пишется исходный URL, а не конечный после редиректа (MiKTeX → случайное
# зеркало CTAN; в runbook CTAN-зеркала давали timeout). Байты всё равно закреплены SHA-256.
function New-ComputedEntry([string]$Id, [string]$Version, [string]$Url, [string]$File = $null, [switch]$KeepUrl, [switch]$UnsignedPinned) {
    $resp = Invoke-WebRequest -Uri $Url -UseBasicParsing -Method Head -MaximumRedirection 10
    # PS 5.1: HttpWebResponse.ResponseUri; PS 7: HttpResponseMessage.RequestMessage.RequestUri.
    $final = [string]$resp.BaseResponse.ResponseUri
    if (-not $final) { $final = [string]$resp.BaseResponse.RequestMessage.RequestUri }
    if (-not $final) { $final = $Url }
    if (-not $File) { $File = [IO.Path]::GetFileName(([uri]$final).AbsolutePath) }
    $path = Join-Path $Scratch $File
    Invoke-WebRequest -Uri $final -UseBasicParsing -OutFile $path
    $entry = [ordered]@{
        id = $Id; version = $Version; url = $(if ($KeepUrl) { $Url } else { $final }); file = $File
        sha256 = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash; sha_source = 'computed'
    }
    # Поставщик не публикует SHA-256 и не подписывает установщик: байты закрепляет только
    # посчитанная при сборке сумма. Поле объявлено явно, чтобы 04 не требовал Authenticode молча.
    if ($UnsignedPinned) { $entry['signature'] = 'none-pinned-sha256' }
    $entry
}

$e = [Collections.Generic.List[object]]::new()

# --- GitHub-релизы: digest публикует сам GitHub ---
$e.Add((New-GhEntry 'runner'     'actions/runner'                      '^actions-runner-win-x64-[\d.]+\.zip$'))
$e.Add((New-GhEntry 'git'        'git-for-windows/git'                 '^Git-[\d.]+-64-bit\.exe$' -VersionRegex '\d[\d.]*\.windows\.\d+'))
$e.Add((New-GhEntry 'pwsh'       'PowerShell/PowerShell'               '^PowerShell-[\d.]+-win-x64\.zip$'))
$e.Add((New-GhEntry 'gh'         'cli/cli'                             '^gh_[\d.]+_windows_amd64\.msi$'))
$e.Add((New-GhEntry 'cmake'      'Kitware/CMake'                       '^cmake-[\d.]+-windows-x86_64\.msi$'))
$e.Add((New-GhEntry 'sevenzip'   'ip7z/7zip'                           '^7z\d+-x64\.msi$'))
$e.Add((New-GhEntry 'perl'       'StrawberryPerl/Perl-Dist-Strawberry' '^strawberry-perl-[\d.]+-64bit\.msi$' -VersionFromAsset))
$e.Add((New-GhEntry 'innosetup'  'jrsoftware/issrc'                    '^innosetup-6\.[\d.]+\.exe$' -TagLike 'is-6_*' -VersionFromAsset))
$e.Add((New-GhEntry 'poppler'    'oschwartz10612/poppler-windows'      '^Release-[\d.\-]+\.zip$' -VersionRegex '\d[\d.]*-\d+'))
# NSIS — сборка Tauri: SHA совпадает с принятой на VM-326272 (BA63DFFC…); SourceForge отдавал разные байты.
$e.Add((New-GhEntry 'nsis'       'tauri-apps/binary-releases'          '^nsis-3\.\d+\.zip$' -TagLike 'nsis-3.1*'))
$e.Add((New-GhEntry 'uv'         'astral-sh/uv'                        '^uv-x86_64-pc-windows-msvc\.zip$'))
$e.Add((New-GhEntry 'ripgrep'    'BurntSushi/ripgrep'                  '^ripgrep-[\d.]+-x86_64-pc-windows-msvc\.zip$'))
$e.Add((New-GhEntry 'fd'         'sharkdp/fd'                          '^fd-v[\d.]+-x86_64-pc-windows-msvc\.zip$'))
$e.Add((New-GhEntry 'fzf'        'junegunn/fzf'                        '^fzf-[\d.]+-windows_amd64\.zip$'))
$e.Add((New-GhEntry 'zoxide'     'ajeetdsouza/zoxide'                  '^zoxide-[\d.]+-x86_64-pc-windows-msvc\.zip$'))
$e.Add((New-GhEntry 'jq'         'jqlang/jq'                           '^jq-windows-amd64\.exe$'))
# Typst (TikZarium v1.1.0): ZIP с одним exe; кэш @preview/cetz засевается компиляцией (см. runbook 13.5).
$e.Add((New-GhEntry 'typst'      'typst/typst'                         '^typst-x86_64-pc-windows-msvc\.zip$'))
# Ghostscript (asy -f pdf): mgs 9.25 из MiKTeX не принимает EPS от asy 3.06 — shipout failed.
# Тег gs10081 — версия 10.08.1 без точек; Match в 04 сравнивает так же.
$e.Add((New-GhEntry 'ghostscript' 'ArtifexSoftware/ghostpdl-downloads'  '^gs\d+w64\.exe$'))
# Standalone Asymptote (TikZarium Ф1B Волна D): miktex-asy 3.06 падает на LaTeX-подписях
# (plain_Label.asy: 321), внешняя сборка с подписями работает. SourceForge: SHA-256 поставщик
# не публикует, установщик не подписан — сумма закреплена при сборке (22.12.2026: 3.16).
$e.Add((New-ComputedEntry 'asymptote' '3.16' 'https://downloads.sourceforge.net/project/asymptote/3.16/asymptote-3.16-setup.exe' 'asymptote-3.16-setup.exe' -KeepUrl -UnsignedPinned))

# --- Node 24 LTS: SHASUMS256.txt с nodejs.org ---
$idx = Invoke-RestMethod 'https://nodejs.org/dist/index.json'
$node = @($idx | Where-Object { $_.version -like 'v24.*' -and $_.lts })[0]
$nf = "node-$($node.version)-x64.msi"
$sums = (Invoke-WebRequest "https://nodejs.org/dist/$($node.version)/SHASUMS256.txt" -UseBasicParsing).Content
$nm = [regex]::Match($sums, "(?m)^([0-9a-f]{64})\s+$([regex]::Escape($nf))$")
if (-not $nm.Success) { throw "Node: нет $nf в SHASUMS256.txt" }
$e.Add([ordered]@{ id = 'node'; version = $node.version.TrimStart('v'); url = "https://nodejs.org/dist/$($node.version)/$nf"
    file = $nf; sha256 = $nm.Groups[1].Value.ToUpper(); sha_source = 'vendor-shasums' })

# --- Python 3.13.x: sha256_sum из API python.org ---
# Security-выпуски 3.13 (с 3.13.18, 25.10.2026) публикуются только исходниками:
# берётся новейший 3.13.x, у которого есть amd64.exe с sha256; пропущенные — в манифест.
$rels = Invoke-RestMethod 'https://www.python.org/api/v2/downloads/release/?is_published=true&pre_release=false'
$cands = @($rels | Where-Object { $_.name -match '^Python 3\.13\.\d+$' } |
           Sort-Object { [version]($_.name -replace '^Python ', '') } -Descending)
$skipped = [Collections.Generic.List[string]]::new()
$pyEntry = $null
foreach ($py in $cands) {
    $pyId = ($py.resource_uri.TrimEnd('/') -split '/')[-1]
    $files = Invoke-RestMethod "https://www.python.org/api/v2/downloads/release_file/?release=$pyId"
    $pf = @($files | Where-Object { $_.url -match '/python-3\.13\.\d+-amd64\.exe$' })
    if ($pf.Count -gt 1) { throw "Python: два amd64.exe у $($py.name)" }
    if ($pf.Count -eq 0 -or $pf[0].sha256_sum -notmatch '^[0-9a-f]{64}$') { $skipped.Add("$($py.name): нет amd64.exe с sha256"); continue }
    $pyEntry = [ordered]@{ id = 'python'; version = ($py.name -replace '^Python ', ''); url = $pf[0].url
        file = [IO.Path]::GetFileName($pf[0].url); sha256 = $pf[0].sha256_sum.ToUpper(); sha_source = 'vendor-shasums'
        skipped_newer = @($skipped) }
    break
}
if (-not $pyEntry) { throw 'Python: ни у одного 3.13.x нет amd64.exe с sha256' }
$e.Add($pyEntry)

# --- rustup-init: соседний .sha256; toolchain stable ставится rustup'ом на хосте ---
$ru = 'https://static.rust-lang.org/rustup/dist/x86_64-pc-windows-msvc/rustup-init.exe'
# PS 5.1 отдаёт Content как byte[] (ответ без charset), и -split по байтам даёт "48" вместо хеша.
$raw = (Invoke-WebRequest "$ru.sha256" -UseBasicParsing).Content
$rsText = if ($raw -is [byte[]]) { [Text.Encoding]::ASCII.GetString($raw) } else { [string]$raw }
$rs = ($rsText -split '\s+')[0]
if ($rs -notmatch '^[0-9a-f]{64}$') { throw "rustup: неожиданное содержимое .sha256: '$rs'" }
$e.Add([ordered]@{ id = 'rustup'; version = 'stable'; url = $ru; file = 'rustup-init.exe'
    sha256 = $rs.ToUpper(); sha_source = 'vendor-shasums' })

# --- NuGet: версионный URL из tools.json ---
$ng = @((Invoke-RestMethod 'https://dist.nuget.org/tools.json').'nuget.exe' | Where-Object stage -eq 'ReleasedAndBlessed')[0]
$e.Add((New-ComputedEntry 'nuget' $ng.version $ng.url 'nuget.exe'))

# --- SQLite: сайт публикует только SHA3-256 ---
$sq = (Invoke-WebRequest 'https://www.sqlite.org/download.html' -UseBasicParsing).Content
$sqm = [regex]::Match($sq, "'([0-9]{4}/sqlite-tools-win-x64-(\d+)\.zip)'")
if (-not $sqm.Success) { throw 'SQLite: ссылка на sqlite-tools-win-x64 не найдена' }
$e.Add((New-ComputedEntry 'sqlite' $sqm.Groups[2].Value "https://www.sqlite.org/$($sqm.Groups[1].Value)"))

# --- MiKTeX basic installer ---
$mk = (Invoke-WebRequest 'https://miktex.org/download' -UseBasicParsing).Content
# Ссылка на странице относительная (/download/ctan/...); 21.12.2026 basic-установщик — 25.12,
# до 26.x MiKTeX обновляется уже после установки.
$mkAll = @([regex]::Matches($mk, '(?:https://miktex\.org)?(/download/ctan/[\w./-]*/basic-miktex-([\d.]+)-x64\.exe)') |
           ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
if ($mkAll.Count -ne 1) { throw "MiKTeX: basic-miktex-*-x64.exe найден $($mkAll.Count) раз" }
$mkVer = [regex]::Match($mkAll[0], 'basic-miktex-([\d.]+)-x64').Groups[1].Value
$e.Add((New-ComputedEntry 'miktex' $mkVer "https://miktex.org$($mkAll[0])" -KeepUrl))

# --- Microsoft: только «latest»-ссылки; на хосте обязательна подпись Microsoft ---
$e.Add((New-ComputedEntry 'vsbuildtools' 'stable' 'https://aka.ms/vs/stable/vs_buildtools.exe' 'vs_buildtools.exe'))
$e.Add((New-ComputedEntry 'vscode' 'stable' 'https://update.code.visualstudio.com/latest/win32-x64/stable'))

$manifest = [ordered]@{
    generated_utc = [DateTime]::UtcNow.ToString('o')
    generated_on  = $env:COMPUTERNAME
    pins          = 'python=3.13.x; node=24.x LTS; innosetup=6.x (решение 21.12.2026); остальное latest stable'
    components    = $e
}
[IO.File]::WriteAllText($OutFile, ($manifest | ConvertTo-Json -Depth 5), [Text.UTF8Encoding]::new($false))
$e | ForEach-Object { [pscustomobject]$_ } | Format-Table id, version, sha_source, file -AutoSize | Out-Host
"MANIFEST_WRITTEN: $OutFile ($($e.Count) components)"
