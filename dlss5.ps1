<#
.SYNOPSIS
Downloads the latest DLSS 5 Neural Rendering mods, ready to copy into a game.

.DESCRIPTION
Downloads each selected mod into its own folder in E:\Mods\DLSS5, laid out to be copied
as is into the game folder that holds ReShade's dxgi.dll. A folder is replaced only once its
mod downloaded completely. Every mod gets NVIDIA's signed nvngx_dlssnr.dll (the RTX 50
runtime, newest in RHI's list); the script refuses one that isn't signed by NVIDIA.

  GITCUplift  GITC Uplift ReShade add-on (ghostinthecamera/GITC-Uplift), checked against its SHA256SUMS.txt
  NRNexus     NR Nexus ReShade add-on (williamstosh/DLSS5-NR-Nexus), without its bundled ReShade
  ShortFuse   ShortFuse's RenoDX DLSS add-on, from RHI's mirror (RankFTW/rhi-repo)
  OptiScaler  OptiScaler NR fork (ShyVortex/OptiScaler-NR-PreSR-MFG) as winmm.dll, so ReShade keeps dxgi.dll,
              checked against its SHA256SUMS.txt, without its RTX 20-40 frame generation unlockers

Selects all mods when no switch is given.

.PARAMETER GITCUplift
Downloads GITC Uplift.

.PARAMETER NRNexus
Downloads NR Nexus.

.PARAMETER ShortFuse
Downloads ShortFuse's RenoDX DLSS add-on.

.PARAMETER OptiScaler
Downloads the OptiScaler NR fork.
#>

param (
  [switch] $GITCUplift = $false,
  [switch] $NRNexus = $false,
  [switch] $ShortFuse = $false,
  [switch] $OptiScaler = $false
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$root = 'E:\Mods\DLSS5'
$temp = Join-Path ([IO.Path]::GetTempPath()) "dlss5-$([guid]::NewGuid())"
$nrDll = 'nvngx_dlssnr.dll'
$notes = [Collections.Generic.List[string]]::new()

if (!($GITCUplift -or $NRNexus -or $ShortFuse -or $OptiScaler)) {
  $GITCUplift = $NRNexus = $ShortFuse = $OptiScaler = $true
}

function Get-Json([string] $Url) {
  fetch.ps1 -Url $Url | Out-String | ConvertFrom-Json
}

function Get-Asset($Release, [string] $Pattern) {
  $asset = $Release.assets | Where-Object name -Match $Pattern | Select-Object -First 1
  if (!$asset) { throw "$($Release.html_url) has no asset matching $Pattern" }
  $asset
}

# Downloads a ZIP and extracts it into its own folder; returns the folder
function Expand-Zip([string] $Url, [string] $Name, [string] $Sha256) {
  $zip = Join-Path $temp "$Name.zip"
  $dir = Join-Path $temp $Name
  fetch.ps1 -Url $Url -File $zip
  if ($Sha256 -and (Get-FileHash $zip).Hash -ne $Sha256) { throw "$Url fails its SHA-256 check" }
  Expand-Archive $zip $dir
  Remove-Item $zip
  $dir
}

# Checks files under Dir against a SHA256SUMS.txt (lines "<hash> *<path>")
function Test-Sums([string] $Dir, [string[]] $Lines, [string[]] $Skip = @()) {
  $sums = @{}
  foreach ($line in $Lines) {
    if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') { $sums[$Matches[2]] = $Matches[1] }
  }
  if ($sums.Count -eq 0) { throw 'SHA256SUMS.txt lists no files' }
  foreach ($file in $sums.Keys) {
    if ($file -in $Skip) { continue }
    $path = Join-Path $Dir $file
    if (!(Test-Path -LiteralPath $path) -or (Get-FileHash -LiteralPath $path).Hash -ne $sums[$file]) {
      throw "$file fails its SHA-256 check"
    }
  }
  $sums
}

function Copy-Into([string] $Source, [string] $Destination) {
  New-Item -ItemType Directory $Destination -Force | Out-Null
  Copy-Item $Source $Destination -Recurse
}

# NVIDIA's signed NR runtime: the newest entry in RHI's list without a GPU note, such as
# "310.9.16" (the "(20/30/40/50)" builds are modified for older cards and unsigned)
$script:nrPath = $null
function Get-NrDll {
  if ($script:nrPath) { return $script:nrPath }
  $manifest = Get-Json 'https://raw.githubusercontent.com/RankFTW/RHI/main/dlss_manifest.json'
  $entry = $manifest.dlssnr | Where-Object version -Match '^[\d.]+$' | Select-Object -First 1
  if (!$entry) { throw "RHI's DLSS manifest lists no plain NVIDIA NR runtime" }
  Write-Host "NR DLL $($entry.version)"
  $dir = Expand-Zip $entry.url 'nr'
  $dll = Get-ChildItem $dir -Recurse -Filter $nrDll | Select-Object -First 1
  if (!$dll) { throw "$($entry.url) has no $nrDll" }
  $signature = Get-AuthenticodeSignature $dll.FullName
  if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch '\bO=NVIDIA Corporation\b') {
    throw "$nrDll $($entry.version) isn't signed by NVIDIA ($($signature.Status))"
  }
  $script:nrPath = $dll.FullName
  $script:nrPath
}

# Builds a mod folder next to the old one and swaps it in once complete
function Publish([string] $Name, [scriptblock] $Build) {
  $out = Join-Path $root $Name
  $stage = "$out.tmp"
  if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
  New-Item -ItemType Directory $stage | Out-Null
  try {
    & $Build $stage
    if (Test-Path $out) { Remove-Item $out -Recurse -Force }
    Rename-Item $stage $Name
  } finally {
    if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
  }
}

try {
  New-Item -ItemType Directory $temp, $root -Force | Out-Null

  if ($GITCUplift) {
    Publish 'GITCUplift' {
      param ($stage)
      $release = Get-Json 'https://api.github.com/repos/ghostinthecamera/GITC-Uplift/releases/latest'
      Write-Host "GITC Uplift $($release.tag_name)"
      $zip = Get-Asset $release '^GITC-Uplift.*\.zip$'
      $sums = fetch.ps1 -Url (Get-Asset $release '^SHA256SUMS\.txt$').browser_download_url
      $zipSum = $sums | Where-Object { $_ -match "^([0-9a-fA-F]{64})\s+\*?$([regex]::Escape($zip.name))\s*$" } |
        ForEach-Object { $Matches[1] } | Select-Object -First 1
      if (!$zipSum) { throw "SHA256SUMS.txt doesn't list $($zip.name)" }
      $dir = Expand-Zip $zip.browser_download_url 'uplift' $zipSum
      Test-Sums $dir $sums -Skip $zip.name | Out-Null

      foreach ($file in 'gitc-uplift.addon64', 'gitc-uplift-helper64.exe') {
        Copy-Into (Join-Path $dir "Addons\$file") $stage
      }
      foreach ($file in 'Uplift.fx', 'UpliftMask.fx') {
        Copy-Into (Join-Path $dir "Shaders\$file") (Join-Path $stage 'reshade-shaders\Shaders')
      }
      Copy-Into (Get-NrDll) (Join-Path $stage 'GITC-Uplift')
      $notes.Add("GITC Uplift $($release.tag_name): in ReShade (Home), GITC Uplift tab, tick Enable. NR starts off every launch.")
    }
  }

  if ($NRNexus) {
    Publish 'NRNexus' {
      param ($stage)
      $release = Get-Json 'https://api.github.com/repos/williamstosh/DLSS5-NR-Nexus/releases/latest'
      Write-Host "NR Nexus $($release.tag_name)"
      $zip = Get-Asset $release '^NR-Nexus-.*-windows-x64\.zip$'
      $dir = Expand-Zip $zip.browser_download_url 'nexus'
      Copy-Into (Join-Path $dir 'renodx-dlss5.addon64') $stage
      Copy-Into (Join-Path $dir 'NR-Nexus') $stage
      # NR Nexus tries NR-Nexus\ first
      Copy-Item (Get-NrDll) (Join-Path $stage "NR-Nexus\$nrDll") -Force
      $notes.Add("NR Nexus $($release.tag_name): in ReShade (Home), Add-ons, NR Nexus. F11 shows NR and frame generation status.")
    }
  }

  if ($ShortFuse) {
    Publish 'ShortFuse' {
      param ($stage)
      $release = Get-Json 'https://api.github.com/repos/RankFTW/rhi-repo/releases?per_page=100' |
        ForEach-Object { $_ } | Where-Object tag_name -Like 'renodx-dlss-SF-*' |
        Sort-Object { [datetime] $_.published_at } -Descending | Select-Object -First 1
      if (!$release) { throw "RHI's mirror has no ShortFuse release" }
      $version = $release.tag_name -replace '^renodx-dlss-SF-', ''
      Write-Host "ShortFuse $version"
      $zip = Get-Asset $release '\.zip$'
      $dir = Expand-Zip $zip.browser_download_url 'shortfuse'
      $addon = Get-ChildItem $dir -Recurse -Filter 'renodx-dlss.addon64' | Select-Object -First 1
      if (!$addon) { throw "$($zip.name) has no renodx-dlss.addon64" }
      Copy-Into $addon.FullName $stage
      Copy-Into (Get-NrDll) $stage
      $notes.Add("ShortFuse $($version): add LoadFromDllMain=renodx-dlss.addon64 under [ADDON] in the game's ReShade.ini, then ReShade (Home), Add-ons, RenoDX DLSS.")
    }
  }

  if ($OptiScaler) {
    Publish 'OptiScaler' {
      param ($stage)
      $release = Get-Json 'https://api.github.com/repos/ShyVortex/OptiScaler-NR-PreSR-MFG/releases/latest'
      Write-Host "OptiScaler NR $($release.tag_name)"
      $zip = Get-Asset $release '^OptiScaler-NR-v[\d.]+\.zip$'
      $dir = Expand-Zip $zip.browser_download_url 'optiscaler'
      Test-Sums $dir (Get-Content (Join-Path $dir 'SHA256SUMS.txt')) | Out-Null

      Copy-Item (Join-Path $dir 'OptiScaler.dll') (Join-Path $stage 'winmm.dll')
      Copy-Item (Join-Path $dir 'OptiScaler.ini') $stage
      Copy-Into (Join-Path $dir 'OptiScaler') $stage
      # Frame generation unlockers for RTX 20-40, unused on RTX 50
      foreach ($path in 'dlssg_sm86', 'nvsmooth30.dll', 'licenses\LICENSE.nvsmooth30.txt', 'licenses\SOURCE.nvsmooth30.txt') {
        $full = Join-Path $stage "OptiScaler\$path"
        if (Test-Path $full) { Remove-Item $full -Recurse -Force }
      }
      Copy-Into (Get-NrDll) $stage
      $notes.Add("OptiScaler NR $($release.tag_name): in game press Insert, enable Neural Rendering and start with one pass.")
    }
  }

  Write-Host "`nDone: $root"
  foreach ($note in $notes) { Write-Host "- $note" }
} finally {
  if (Test-Path $temp) { Remove-Item $temp -Recurse -Force }
}
