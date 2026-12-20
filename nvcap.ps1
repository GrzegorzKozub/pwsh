<#
.SYNOPSIS
Blocks or unblocks NVIDIA's capture DLL in games.

.DESCRIPTION
Shows whether nvspcap64.dll (System32) and nvspcap.dll (SysWOW64) are blocked, after
blocking or unblocking them when asked. The NVIDIA App loads them into every game even
with its overlay off; they serve the overlay, Instant Replay, recording, screenshots,
Photo Mode, Game Filters, the performance overlay and RTX HDR.

.PARAMETER Block
Denies read and execute on the DLLs to Everyone, so games can't load them.

.PARAMETER Unblock
Removes the Everyone deny entries from the DLLs.

.NOTES
Same block as ZeroHook's. Driver updates replace the DLLs, undoing it.
#>

[CmdletBinding()]
param (
  [switch] $Block = $false,
  [switch] $Unblock = $false
)

$dlls = @(
  "$env:SystemRoot\System32\nvspcap64.dll"
  "$env:SystemRoot\SysWOW64\nvspcap.dll"
) | Where-Object { Test-Path $_ }

if ($Block) {
  sudo {
    foreach ($dll in $args) { icacls $dll /deny '*S-1-1-0:(RD,X)' | Out-Null }
  } -args $dlls
}

if ($Unblock) {
  sudo {
    foreach ($dll in $args) { icacls $dll /remove:d '*S-1-1-0' | Out-Null }
  } -args $dlls
}

foreach ($dll in $dlls) {
  $blocked = (Get-Acl $dll).Access |
    Where-Object { $_.AccessControlType -eq 'Deny' -and $_.IdentityReference -eq 'Everyone' }
  "$dll $(if ($blocked) { 'blocked' } else { 'not blocked' })"
}
