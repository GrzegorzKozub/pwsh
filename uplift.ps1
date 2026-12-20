<#
.SYNOPSIS
Downloads the latest GITC Uplift files, ready to copy into a game.

.DESCRIPTION
Downloads what RHI deploys for GITC Uplift and lays it out the way RHI installs it, in
Downloads\GITC-Uplift (replaced on every run, and only once everything downloaded):

  game\                              copy into the game folder, beside ReShade's DLL
    gitc-uplift.addon64              the add-on (DLSS games are all 64-bit)
    gitc-uplift-helper64.exe         its helper
    GITC-Uplift\nvngx_dlssnr.dll     the NR DLL RHI offers first (works on RTX 20 to 50)
    reshade-shaders\Shaders\         Uplift.fx and UpliftMask.fx
  README.txt                         install steps and versions

The Uplift release and every file in it are checked against its SHA256SUMS.txt.
#>

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$downloads = (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path
$out = Join-Path $downloads 'GITC-Uplift'
$stage = "$out.tmp"
$temp = Join-Path ([IO.Path]::GetTempPath()) "uplift-$([guid]::NewGuid())"

function Copy-Into([string] $Source, [string] $Destination) {
  New-Item -ItemType Directory $Destination -Force | Out-Null
  Copy-Item $Source $Destination
}

try {
  New-Item -ItemType Directory $temp | Out-Null
  if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
  $game = Join-Path $stage 'game'

  # GITC Uplift

  $release = fetch.ps1 -Url 'https://api.github.com/repos/ghostinthecamera/GITC-Uplift/releases/latest' |
    Out-String | ConvertFrom-Json
  $upliftVersion = $release.tag_name.TrimStart('v', 'V')
  $zipAsset = $release.assets | Where-Object name -Match '^GITC-Uplift.*\.zip$' | Select-Object -First 1
  $sumsAsset = $release.assets | Where-Object name -EQ 'SHA256SUMS.txt' | Select-Object -First 1
  if (!$zipAsset -or !$sumsAsset) { throw "GITC Uplift $upliftVersion has no ZIP or SHA256SUMS.txt" }
  Write-Host "GITC Uplift $upliftVersion"

  $sums = @{}
  foreach ($line in (fetch.ps1 -Url $sumsAsset.browser_download_url)) {
    if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') { $sums[$Matches[2]] = $Matches[1] }
  }
  if (!$sums.ContainsKey($zipAsset.name)) { throw "SHA256SUMS.txt doesn't list $($zipAsset.name)" }

  $uplift = Join-Path $temp 'uplift'
  New-Item -ItemType Directory $uplift | Out-Null
  $zip = Join-Path $temp $zipAsset.name
  fetch.ps1 -Url $zipAsset.browser_download_url -File $zip
  if ((Get-FileHash $zip).Hash -ne $sums[$zipAsset.name]) { throw "$($zipAsset.name) fails its SHA-256 check" }
  Expand-Archive $zip $uplift
  foreach ($file in $sums.Keys) {
    if ($file -eq $zipAsset.name) { continue }
    $path = Join-Path $uplift $file
    if (!(Test-Path $path) -or (Get-FileHash $path).Hash -ne $sums[$file]) { throw "$file fails its SHA-256 check" }
  }

  $addons = Join-Path $uplift 'Addons'
  foreach ($file in 'gitc-uplift.addon64', 'gitc-uplift-helper64.exe') {
    Copy-Into (Join-Path $addons $file) $game
  }
  foreach ($file in 'Uplift.fx', 'UpliftMask.fx') {
    Copy-Into (Join-Path $uplift "Shaders\$file") (Join-Path $game 'reshade-shaders\Shaders')
  }

  # NR DLL: the first in RHI's list, as RHI picks by default

  $manifest = fetch.ps1 -Url 'https://raw.githubusercontent.com/RankFTW/RHI/main/dlss_manifest.json' |
    Out-String | ConvertFrom-Json
  $nr = $manifest.dlssnr | Select-Object -First 1
  if (!$nr) { throw "RHI's DLSS manifest lists no NR DLL" }
  Write-Host "NR DLL $($nr.version)"
  $dir = Join-Path $temp 'nr'
  $zip = Join-Path $temp 'nr.zip'
  fetch.ps1 -Url $nr.url -File $zip
  Expand-Archive $zip $dir
  $dll = Get-ChildItem $dir -Recurse -Filter 'nvngx_dlssnr.dll' | Select-Object -First 1
  if (!$dll) { throw "$($nr.url) has no nvngx_dlssnr.dll" }
  Copy-Into $dll.FullName (Join-Path $game 'GITC-Uplift')

  $readme = @"
GITC Uplift $upliftVersion
NR DLL $($nr.version)

1. Copy everything in game\ into the game's ReShade folder (beside its dxgi.dll,
   d3d11.dll or ReShade64.dll). ReShade must be the build with full add-on support.
2. In the game, open ReShade (Home), go to the GITC Uplift tab and tick Enable.
   NR starts off every time the game starts.

Updating: copy the add-on and the helper together (they must come from the same
release), then fully restart the game.

https://github.com/ghostinthecamera/GITC-Uplift#readme
"@
  [IO.File]::WriteAllText((Join-Path $stage 'README.txt'), $readme.Replace("`r`n", "`n"))

  if (Test-Path $out) { Remove-Item $out -Recurse -Force }
  Rename-Item $stage (Split-Path $out -Leaf)
  Write-Host "Done: $out"
} finally {
  if (Test-Path $temp) { Remove-Item $temp -Recurse -Force }
  if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
}
