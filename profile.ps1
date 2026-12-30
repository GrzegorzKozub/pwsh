# runs once from the prompt function (functions and aliases must be global)
function _defer {

  # stop on errors

  $ErrorActionPreference = 'Stop'

  # psreadline

  Set-PSReadLineOption -BellStyle None
  Set-PSReadLineOption -ContinuationPrompt ' • ' # • u+2022 bullet
  Set-PSReadLineOption -MaximumHistoryCount 100000
  Set-PSReadLineOption -PredictionSource History
  Set-PSReadLineOption -PromptText "`e[34m●• `e[0m", "`e[31m●• `e[0m" # ● u+25cf black circle

  [Console]::OutputEncoding = [Console]::InputEncoding = [Text.Encoding]::UTF8 # https://github.com/PowerShell/PSReadLine/issues/2866

  # terminal features

  # https://github.com/microsoft/terminal/issues/11057
  if ($env:WT_SESSION) {
    $env:COLORTERM = 'truecolor' # fix bat color tint
    # $env:TERM = "xterm-256color" # clear screen when neovim exits
  }

  # vi mode

  # https://learn.microsoft.com/en-us/windows/console/console-virtual-terminal-sequences

  if ($env:WT_SESSION) { Write-Host -NoNewline "`e[6 q" }

  Set-PSReadLineOption -EditMode Vi

  Set-PSReadLineKeyHandler -ViMode Command -Chord 'Ctrl+c' -ScriptBlock { # next line starts in insert mode
    [Microsoft.PowerShell.PSConsoleReadLine]::ViInsertMode()
    [Microsoft.PowerShell.PSConsoleReadLine]::CancelLine()
  }

  Set-PSReadLineKeyHandler -ViMode Command -Chord 'Ctrl+e' -Function ViEditVisually # was v by default

  # handled via wezterm and windows terminal
  # Set-PSReadLineKeyHandler -ViMode Command -Chord "Ctrl+v" -Function Paste
  # Set-PSReadLineKeyHandler -ViMode Insert -Chord "Ctrl+v" -Function Paste

  # dir colors (eza, lf)

  $lsColors = @(
    'rs=0', 'di=36', 'ln=34', 'pi=33', 'so=35', 'do=35', 'bd=33', 'cd=33', 'or=31', 'mi=0', 'tw=36', 'ow=36', 'st=36', 'ex=32',
    '*.AppImage=32', '*.flatpak=32',
    '*.nu=32', '*.sh=32', '*.zsh=32', '*.bat=32', '*.cmd=32', '*.exe=32', '*.ps1=32',
    '*.deb=33', '*.rpm=33',
    '*.7z=33', '*.gz=33', '*.rar=33', '*.tar=33', '*.zip=33',
    '*.cow=35', '*.fsa=35', '*.mrimg=35', '*.mrimgx=35', '*.wim=35',
    '*.iso=35',
    '*.ico=35', '*.jpeg=35', '*.jpg=35', '*.png=35', '*.svg=35',
    '*.flac=35', '*.m4a=35',
    '*.mkv=35', '*.mp4=35', '*.webm=35',
    '*.SRCINFO=37', '*.bun-version=37', '*.bunfig.toml=37', '*.cfnlintrc=37', '*.classpath=37', '*.claude.json=37', '*.dockerignore=37', '*.editorconfig=37', '*.env=37', '*.envrc=37', '*.eslintignore=37', '*.eslintrc=37', '*.eslintrc.js=37', '*.eslintrc.json=37', '*.factorypath=37', '*.git=37', '*.gitattributes=37', '*.gitignore=37', '*.gitkeep=37', '*.gitmodules=37', '*.lock=37', '*.luacheckrc=37', '*.luarc.json=37', '*.markdownlint.json=37', '*.npmrc=37', '*.nvmrc=37', '*.prettierignore=37', '*.prettierrc=37', '*.project=37', '*.pylintrc=37', '*.stylintrc=37', '*.stylua.toml=37', '*.taplo.toml=37', '*.vscodeignore=37', '*.yarnrc=37', '*.zprofile=37', '*.zshenv=37', '*.zshrc=37',
    '*.lmstudio-home-pointer=90',
    '*.backup=90', '*.bak=90', '*.log=90', '*.off=90', '*.old=90', '*.orig=90', '*.original=90', '*.part=90', '*.swp=90', '*.tmp=90'
  )
  $env:LS_COLORS = $lsColors -join ':'

  # eza

  $ezaColors = @(
    # permissions
    'oc=37',
    'ur=37', 'uw=37', 'ux=37', 'ue=37',
    'gr=37', 'gw=37', 'gx=37',
    'tr=37', 'tw=37', 'tx=37',
    'su=37', 'sf=37', 'xa=37',
    # size
    'nb=90', 'nk=37', 'nm=33', 'ng=31', 'nt=91',
    # owner & group
    'uu=90', 'uR=31', 'un=37', 'gu=90', 'gR=31', 'gn=37',
    # git
    'ga=32', 'gm=33', 'gd=31', 'gv=33', 'gt=33', 'gi=90', 'gc=91',
    'Gm=34', 'Go=34', 'Gc=30', 'Gd=33',
    # dates
    'da=37',
    # symlinks
    'bO=31',
    # mount points
    'mp=34;4',
    # media
    'im=35', 'vi=35', 'mu=35', 'lo=35',
    # cryptography
    'cr=33',
    # documents
    'do=0',
    # compressed
    'co=33',
    # temp
    'tm=90',
    # dev
    'bu=0', 'sc=0',
    # flags
    'ff=37'
  )
  $env:EZA_COLORS = $ezaColors -join ':'

  $env:EZA_ICONS_AUTO = 1
  $env:EZA_WINDOWS_ATTRIBUTES = 'short'

  function global:ls { eza.exe --all --group-directories-first --no-permissions --no-quotes $args }
  function global:la { eza.exe --all --group-directories-first --no-permissions --no-quotes --long $args }

  Remove-Alias -Name ls

  # fd

  function global:fd { fd.exe --exclude .git --hidden $args }

  # fzf

  $env:FZF_DEFAULT_OPTS = "
    --bind=ctrl-d:page-down,ctrl-u:page-up
    --bind=ctrl-r:toggle-raw,ctrl-w:toggle-wrap
    --bind=shift-down:preview-page-down,shift-up:preview-page-up
    --bind=alt-shift-down:preview-down,alt-shift-up:preview-up
    --border none
    --color dark
    --color fg:white,selected-fg:white,preview-fg:-1
    --color hl:yellow,selected-hl:yellow
    --color current-fg:-1,current-bg:-1,gutter:-1,current-hl:yellow
    --color info:bright-black
    --color border:bright-black,label:bright-black
    --color prompt:magenta,pointer:magenta,marker:magenta
    --color spinner:bright-black,header:bright-black
    --color nomatch:bright-black
    --ellipsis '…'
    --gutter ' ' --gutter-raw ' '
    --height 50%
    --info inline-right:''
    --layout reverse
    --margin 0
    --marker '▏'
    --marker-multi-line '▏▏▏'
    --no-bold
    --no-scrollbar
    --no-separator
    --padding 0
    --pointer '▎'
    --prompt ' '
    --scroll-off 4
    --tabstop 2
  " #  nf-fa-search

  function global:glo {
    $pager = git config core.pager
    git ls `
      --color=always `
      --format='%C(yellow)%h %C(auto)%s %C(cyan)%an %C(brightblack)%ar %C(auto)%D%C(reset)' `
      $args | `
        fzf `
        --ansi `
        --bind='enter:execute(git show {2})' `
        --bind='alt-p:change-preview-window(down|hidden|),alt-w:toggle-preview-wrap' `
        --height=100% `
        --preview "echo {} | cut -d' ' -f2 | xargs -I% git show --color=always % -- $args | $pager" `
        --preview-window='border:rounded,right:50%'
    return
  }

  # gsudo

  Set-Alias sudo gsudo -Scope Global

  # less

  $less = @(
    '--quit-if-one-screen', '--RAW-CONTROL-CHARS', '--tilde', '--use-color',
    '-DEr', '-DPw', '-DRk', '-DSkY', '-Dd-d', '-Du-d',
    # flagged colors
    '-D1rR', '-D2rR', '-D3rR', '-D4rR', '-D5rR', '-DBrR', '-DCrR', '-DHrR', '-DMrR', '-DNrR', '-DWrR', '-DkrR', '-DsrR'
    # not supported on windows: -DTk -DJrR
  )
  $env:LESS = $less -join ' '

  $env:LESSHISTFILE = '-'
  $env:PAGER = 'less'

  # mpv

  function global:music { mpv --no-resume-playback --shuffle 'D:\Music' }

  # neovim

  $env:EDITOR = $env:VISUAL = 'nvim'

  Set-Alias vim nvim -Scope Global
  Set-Alias v nvim -Scope Global

  # vscode

  Set-Alias c code -Scope Global

  # yazi

  $env:YAZI_ZOXIDE_OPTS = $env:FZF_DEFAULT_OPTS

  function global:_cd {
    param ([scriptblock]$Cmd)
    $tempFile = New-TemporaryFile
    & $Cmd $tempFile.FullName
    if (Test-Path -PathType Leaf $tempFile) {
      $dir = Get-Content $tempFile
      Remove-Item $tempFile
      if ((Test-Path -PathType Container "$dir") -and "$dir" -ne "$pwd") {
        Set-Location "$dir"
      }
    }
  }

  function global:y { _cd -Cmd { yazi.exe --cwd-file $args[0] } }

  foreach ($mode in 'Insert', 'Command') {
    Set-PSReadLineKeyHandler -ViMode $mode -Chord 'Ctrl+y' -ScriptBlock {
      if ([Microsoft.PowerShell.PSConsoleReadLine]::InViCommandMode()) {
        [Microsoft.PowerShell.PSConsoleReadLine]::ViInsertMode()
      }
      [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
      [Microsoft.PowerShell.PSConsoleReadLine]::Insert('y')
      [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
    }
  }

  # zed

  Set-Alias z zed -Scope Global

  # shutdown

  function global:shtdn { shutdown /t 0 /s }
  function global:reboot { shutdown /t 0 /r }
  function global:winre { shutdown /t 0 /r /o }

  function global:reflect {
    sudo {
      $entry = (bcdedit /enum osloader /v | Out-String) -split '\r?\n\s*\r?\n' |
        Where-Object { $_ -match '(?m)^description\s+Reflect\s*$' } |
        Select-Object -First 1
      if ($entry -notmatch '(?m)^identifier\s+(\{[^}]+\})') { exit 1 }

      bcdedit /set '{fwbootmgr}' bootsequence '{bootmgr}' | Out-Null # one time bios override
      if ($LASTEXITCODE) { exit $LASTEXITCODE }

      bcdedit /bootsequence $Matches[1] | Out-Null # one time windows boot manager override
      if ($LASTEXITCODE) { exit $LASTEXITCODE }

      shutdown /t 0 /r
    }
  }

  # unblock

  function global:unblock { Get-ChildItem . -File -Recurse | Unblock-File }

  # syntax highlighting

  Set-PSReadLineOption -Colors @{
    'Command' = [ConsoleColor]::DarkGreen
    'Comment' = [ConsoleColor]::Black
    'ContinuationPrompt' = [ConsoleColor]::DarkBlue
    'Default' = [ConsoleColor]::White
    'Emphasis' = [ConsoleColor]::DarkYellow
    'Error' = [ConsoleColor]::DarkRed
    'InlinePrediction' = [ConsoleColor]::DarkGray
    'Keyword' = [ConsoleColor]::DarkYellow
    'Member' = [ConsoleColor]::DarkYellow
    'Number' = [ConsoleColor]::White
    'Operator' = [ConsoleColor]::White
    'Parameter' = [ConsoleColor]::DarkBlue
    'Selection' = "`e[97;1m" # bold bright white
    'String' = [ConsoleColor]::DarkMagenta
    'Type' = [ConsoleColor]::DarkGreen
    'Variable' = [ConsoleColor]::DarkRed
  }

  # style

  $PSStyle.Formatting.Debug = $PSStyle.Foreground.White
  $PSStyle.Formatting.Error = $PSStyle.Foreground.Red
  $PSStyle.Formatting.ErrorAccent = "`e[31;1m" # bold red
  $PSStyle.Formatting.Verbose = $PSStyle.Foreground.BrightBlack
  $PSStyle.Formatting.Warning = $PSStyle.Foreground.Yellow

  $PSStyle.Formatting.CustomTableHeaderLabel = $PSStyle.Foreground.White
  $PSStyle.Formatting.FormatAccent = $PSStyle.Foreground.White
  $PSStyle.Formatting.TableHeader = $PSStyle.Foreground.White

  $PSStyle.Formatting.FeedbackName = $PSStyle.Foreground.BrightBlack
  $PSStyle.Formatting.FeedbackText = $PSStyle.Foreground.White

  $PSStyle.Progress.Style = $PSStyle.Foreground.White
  $PSStyle.Progress.UseOSCIndicator = $true

  $PSStyle.FileInfo.Directory = $PSStyle.Foreground.Cyan
  $PSStyle.FileInfo.Executable = $PSStyle.Foreground.Green
  $PSStyle.FileInfo.SymbolicLink = $PSStyle.Foreground.Blue

  $PSStyle.FileInfo.Extension.Clear()

  '.ps1' |
    ForEach-Object { $PSStyle.FileInfo.Extension.Add($_, $PSStyle.Foreground.Green) }
  '.7z', '.gz', '.rar', '.tar', '.zip' |
    ForEach-Object { $PSStyle.FileInfo.Extension.Add($_, $PSStyle.Foreground.Yellow) }
  '.cow', '.fsa', '.mrimg', '.wim' |
    ForEach-Object { $PSStyle.FileInfo.Extension.Add($_, $PSStyle.Foreground.Magenta) }
  '.iso' |
    ForEach-Object { $PSStyle.FileInfo.Extension.Add($_, $PSStyle.Foreground.Magenta) }
  '.ico', '.jpeg', '.jpg', '.png', '.svg' |
    ForEach-Object { $PSStyle.FileInfo.Extension.Add($_, $PSStyle.Foreground.Magenta) }
  '.flac', '.m4a' |
    ForEach-Object { $PSStyle.FileInfo.Extension.Add($_, $PSStyle.Foreground.Magenta) }
  '.mkv', '.mp4', '.webm' |
    ForEach-Object { $PSStyle.FileInfo.Extension.Add($_, $PSStyle.Foreground.Magenta) }
  '.dockerignore', '.editorconfig', '.env', '.eslintignore', '.eslintrc', '.git', '.gitattributes', '.gitignore', '.gitkeep', '.gitmodules', '.lock', '.luacheckrc', '.npmrc', '.nvmrc', '.prettierignore', '.prettierrc', '.pylintrc', '.vscodeignore' |
    ForEach-Object { $PSStyle.FileInfo.Extension.Add($_, $PSStyle.Foreground.White) }
  '.backup', '.bak', '.log', '.off', '.old', '.orig', '.original', '.part', '.swp', '.tmp' |
    ForEach-Object { $PSStyle.FileInfo.Extension.Add($_, $PSStyle.Foreground.BrightBlack) }

  # vi mode indicator

  Set-PSReadLineOption -ViModeIndicator Script -ViModeChangeHandler {
    Write-Host -NoNewline "`e[$(if ($args[0] -eq 'Command') { '2' } else { '6' }) q"
    if ($env:WT_SESSION) { Write-Host -NoNewline "`e[?25l`e[?25h" } # force cursor repaint as otherwise wt waits for focus change
    $script:viModeChanged = $true
    [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
    $script:viModeChanged = $false
  }

  # prompt

  foreach ($mode in 'Insert', 'Command') {
    Set-PSReadLineKeyHandler -ViMode $mode -Chord 'Enter' -ScriptBlock {
      try {
        if ([Microsoft.PowerShell.PSConsoleReadLine]::InViCommandMode()) { [Microsoft.PowerShell.PSConsoleReadLine]::ViInsertMode() }
        $errors = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$null, [ref]$null, [ref]$errors, [ref]$null)
        if ($errors.Count -eq 0) {
          if ("$pwd" -eq $script:transientDir) {
            $script:transientPrompt = $true
            [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
          } else { $script:transientDir = "$pwd" } # no transient prompt when dir changed
        }
      } finally {
        [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
      }
    }
  }

  # secrets

  & (Join-Path $PSScriptRoot 'secrets.ps1')

  # worktrunk (unused)

  # if ((Get-Command "wt" -CommandType Application -TotalCount 1 -ErrorAction Ignore).Source -like "D:\Apps\Common\*") {
  #   $_wt = Join-Path $PSScriptRoot "_wt.ps1"
  #   if (!(Test-Path $_wt)) { & wt config shell init powershell | Out-String | Set-Content $_wt }
  #   . $_wt
  # }

  Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -MaxTriggerCount 1 -Action {

    # completion (mostly unused)

    # foreach ($cmd in "bat", "fd", "hyperfine", "pastel", "rg", "yazi", "zoxide") {
    #   try { . "_$cmd.ps1" } catch {}
    # }

    foreach ($cmd in 'fd', 'rg') { try { . "_$cmd.ps1" } catch {} }

    . (Join-Path $PSScriptRoot '_git.ps1')

    # $cmpl = @{
    #   gh = { gh completion -s powershell }
    #   mise = {
    #     (mise completion powershell | Out-String).
    #       Replace('if ($offset -gt $extent.Text.Length) { $offset = $extent.Text.Length }', '').
    #       Replace('$extent.Text.Substring(0, $offset)', '$extent.Text.PadRight($offset).Substring(0, $offset)')
    #   }
    #   rclone = { rclone completion powershell }
    #   restic = { restic generate --powershell-completion - }
    #   uv = { uv generate-shell-completion powershell }
    #   yq = { yq completion powershell }
    # }

    # foreach ($cmd in $cmpl.Keys) {
    #   if (!(Get-Command $cmd -CommandType Application -TotalCount 1 -ErrorAction Ignore)) { continue }
    #   $file = Join-Path $PSScriptRoot "_$cmd.ps1"
    #   if (!(Test-Path $file)) { & $cmpl[$cmd] | Out-String | Set-Content $file }
    #   . $file
    # }

    # Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete

    # psfzf

    Import-Module 'PSFzf'
    Set-PsFzfOption `
      -PSReadlineChordReverseHistory 'ctrl+r' `
      -PSReadlineChordProvider 'ctrl+t' `
      -PSReadlineChordSetLocation 'alt+c'

    # zoxide

    if (Get-Command 'zoxide' -CommandType Application -TotalCount 1 -ErrorAction Ignore) {
      $env:_ZO_FZF_OPTS = $env:FZF_DEFAULT_OPTS
      $_zoxide = Join-Path $PSScriptRoot '_zoxide.ps1'
      if (!(Test-Path $_zoxide)) { zoxide init --cmd cd powershell | Out-String | Set-Content $_zoxide }
      . $_zoxide
    }

    # mise

    if (Get-Command 'mise' -CommandType Application -TotalCount 1 -ErrorAction Ignore) {
      mise env -s pwsh | Out-String | Invoke-Expression
    }

    Unregister-Event -SourceIdentifier PowerShell.OnIdle -ErrorAction SilentlyContinue
  } | Out-Null

} # _defer ends

# prompt

if ([Security.Principal.WindowsIdentity]::GetCurrent().Groups -contains 'S-1-5-32-544') {
  $script:admin = "$([char]0x1B)[33m󰒘$([char]0x1B)[0m " # 󰒘 nf-md-shield
}

function _viColor {
  if ([Microsoft.PowerShell.PSConsoleReadLine]::InViCommandMode()) {
    return $script:lastPrompt -replace '\e\[3[14]m(?=●•)', "`e[37m"
  }
  return $script:lastPrompt
}

function _gitState ($gitDir) {
  function read ($file) {
    $file = [IO.Path]::Combine($gitDir, $file)
    if ([IO.File]::Exists($file)) { [IO.File]::ReadAllText($file).Trim() }
  }
  function has ($file) { [IO.File]::Exists([IO.Path]::Combine($gitDir, $file)) }
  $name = $step = $total = $branch = $null
  if ([IO.Directory]::Exists([IO.Path]::Combine($gitDir, 'rebase-merge'))) {
    $name = 'rebase'
    $step, $total, $branch = (read 'rebase-merge/msgnum'), (read 'rebase-merge/end'), (read 'rebase-merge/head-name')
  } elseif ([IO.Directory]::Exists([IO.Path]::Combine($gitDir, 'rebase-apply'))) {
    $name = if (has 'rebase-apply/applying') { 'am' } else { 'rebase' }
    $step, $total, $branch = (read 'rebase-apply/next'), (read 'rebase-apply/last'), (read 'rebase-apply/head-name')
  } elseif (has 'MERGE_HEAD') { $name = 'merge' }
  elseif (has 'CHERRY_PICK_HEAD') { $name = 'cherry-pick' }
  elseif (has 'REVERT_HEAD') { $name = 'revert' }
  elseif ($todo = read 'sequencer/todo') { $name = if ($todo.StartsWith('revert')) { 'revert' } else { 'cherry-pick' } }
  elseif (has 'BISECT_LOG') { $name = 'bisect' }
  if ($name -and $step -and $total) { $name += " ${step}󰿟${total}" } # 󰿟 nf-md-slash_forward
  return @{ name = $name; branch = if ($branch -match '^refs/heads/(.+)') { $Matches[1] } }
}

function _git ($location) {
  if ($location.Provider.Name -ne 'FileSystem') { return '' }
  for ($dir = $location.ProviderPath; $dir; $dir = [IO.Path]::GetDirectoryName($dir)) {
    if ([IO.Path]::GetFileName($dir) -eq '.git') { return '' }
    $git = [IO.Path]::Combine($dir, '.git')
    if ([IO.Directory]::Exists($git) -or [IO.File]::Exists($git)) { break }
  }
  if (!$dir) { return '' }
  $worktree = ''
  if ([IO.File]::Exists($git)) {
    if ((Get-Content -LiteralPath $git -TotalCount 1) -match '^gitdir: (.+)') {
      $git = [IO.Path]::Combine($dir, $Matches[1])
      if ($git -match '[\\/]worktrees[\\/]([^\\/]+)$') { $worktree = "`e[94m$($Matches[1])`e[0m " }
    }
  }
  $state = _gitState $git
  # https://git-scm.com/docs/git-status#_porcelain_format_version_2
  $status = git status --porcelain=2 --branch --show-stash # --ignore-submodule
  foreach ($line in $status) {
    if ($line -match '# branch.oid (.*)') { $commit = $Matches[1] }
    if ($line -match '# branch.head (.*)') { $branch = $Matches[1] }
    if ($line -match '# branch.ab \+(.*) \-(.*)') {
      if ($Matches[1] -gt 0) { $ahead = $Matches[1] }
      if ($Matches[2] -gt 0) { $behind = $Matches[2] }
    }
    if ($line -match '# stash (.*)') { $stash = $Matches[1] }
    if ($line -match '^[12] ([\.AMDRCT])([\.AMDRCT])') {
      if ($Matches[1] -ne '.') { $staged++ }
      if ($Matches[2] -ne '.') { $unstaged++ }
    }
    if ($line -match '^u ') { $unmerged++ }
    if ($line -match '^\? ') { $untracked++ }
  }
  if ($state.branch) { $branch = $state.branch }
  if ($branch -eq '(detached)') {
    $tag = git tag --points-at HEAD --sort=-refname | Select-Object -First 1
    if ($tag.Length -gt 16) { $tag = "$($tag.Substring(0, 15))…" }
    $branchOrCommit = if ($tag) { "`e[35m$tag`e[0m " } else { "`e[33m$(-join $commit[0..6])`e[0m " }
  } else {
    if ($branch.Length -gt 16) { $branch = "$($branch.Substring(0, 15))…" }
    $branchOrCommit = "`e[34m$branch`e[0m "
  }
  $state = if ($state.name) { "`e[33m$($state.name)`e[0m " } else { '' }
  $behind = if ($behind) { "`e[33m󰁅$behind`e[0m " } else { '' } # 󰁅 nf-md-arrow_down
  $ahead = if ($ahead) { "`e[32m󰁝$ahead`e[0m " } else { '' } # 󰁝 nf-md-arrow_up
  $stash = if ($stash) { "`e[35m󰁍$stash`e[0m " } else { '' } # 󰁍 nf-md-arrow_left
  $unmerged = if ($unmerged) { "`e[31m×$unmerged`e[0m " } else { '' } # × u+00d7 multiplication sign
  $staged = if ($staged) { "`e[32m󰄬$staged`e[0m " } else { '' } # 󰄬 nf-md-check
  $unstaged = if ($unstaged) { "`e[33m󰜥$unstaged`e[0m " } else { '' } # 󰜥 nf-md-tilde
  $untracked = if ($untracked) { "`e[31m󰐕$untracked`e[0m " } else { '' } # 󰐕 nf-md-plus
  return " $worktree$branchOrCommit$state$behind$ahead$stash$unmerged$staged$unstaged$untracked"
}

function _osc7 ($location) {
  if ($location.Provider.Name -ne 'FileSystem') { return '' }
  if ($env:WT_SESSION) {
    # https://learn.microsoft.com/en-us/windows/terminal/tutorials/new-tab-same-directory
    return "$([char]27)]9;9;`"$($location.ProviderPath)`"$([char]27)\"
  } elseif ($env:TERM_PROGRAM -eq 'WezTerm') {
    # https://wezfurlong.org/wezterm/shell-integration.html?h=shell
    return "$([char]27)]7;file://${env:COMPUTERNAME}/$($location.ProviderPath -Replace '\\', '/')$([char]27)\"
  } else {
    return ''
  }
}

# osc 133 prompt navigation (wezterm and windows terminal)
function _osc133 ($prompt) {
  $start = if ($env:WT_SESSION) { 'A' } elseif ($env:TERM_PROGRAM -eq 'WezTerm') { 'P' } else { return $prompt }
  return "$([char]27)]133;$start$([char]27)\$prompt$([char]27)]133;B$([char]27)\"
}

# osc 133 output zones (wezterm)
if ($env:TERM_PROGRAM -eq 'WezTerm') {
  function PSConsoleHostReadLine {
    [Diagnostics.DebuggerHidden()] param()
    $lastRunStatus = $?
    Microsoft.PowerShell.Core\Set-StrictMode -Off
    [Microsoft.PowerShell.PSConsoleReadLine]::ReadLine($Host.Runspace, $ExecutionContext, $lastRunStatus)
    [Console]::Write("$([char]27)]133;C$([char]27)\$([char]27)[J")
  }
}

function prompt {
  $question = $global:?
  $exitCode = $global:LASTEXITCODE
  $char = "$([char]0x1B)[34m●•$([char]0x1B)[0m "
  if ($script:transientPrompt) {
    $script:transientPrompt = $false
    _osc133 $char
  } elseif ($script:viModeChanged) {
    _viColor
  } else {
    $location = $executionContext.SessionState.Path.CurrentLocation
    $path = $location.ProviderPath.Replace($HOME, '~')
    $folder = if ($path.EndsWith('\')) { $path } else { $path.Substring($path.LastIndexOf('\') + 1) }
    $Host.UI.RawUI.WindowTitle = $folder
    if ($path.Length -gt 32) { $path = $folder }
    $path = "$([char]0x1B)[36m$path$([char]0x1B)[0m"
    $prompt = "$script:admin$path$(_git $location)"
    # $mark = '' # color osc 133 marks by success/failure on windows terminal scrollbar
    if ($cmd = Get-History -Count 1) {
      # if ($env:WT_SESSION -and $cmd.Id -ne $script:markedId) {
      #   $script:markedId = $cmd.Id
      #   $mark = "$([char]27)]133;D;$(if ($question) { 0 } else { 1 })$([char]27)\"
      # }
      $time = [math]::Round(($cmd.EndExecutionTime - $cmd.StartExecutionTime).TotalMilliseconds)
      if (!$question) {
        $cmdletErr = try { $global:error[0] | Where-Object { $_ -ne $null } | Select-Object -ExpandProperty InvocationInfo } catch { $null }
        $err = if ($null -ne $cmdletErr -and $cmd.CommandLine -eq $cmdletErr.Line) { 1 } else { $exitCode }
        $char = $char.Replace('[34m', '[31m')
      }
      if ($time -gt 5000 -or $err) {
        $prompt += "`0"
        if ($time -gt 5000) {
          $time = [TimeSpan]::FromMilliseconds($time)
          $prompt += " $([char]0x1B)[35m"
          if ($time.Hours -gt 0) { $prompt += "$($time.Hours)h " }
          if ($time.Minutes -gt 0) { $prompt += "$($time.Minutes)m " }
          $prompt += "$($time.Seconds)s$([char]0x1B)[0m"
        }
        if ($err) {
          $prompt += " $([char]0x1B)[30m$err$([char]0x1B)[0m"
        }
        $len = [Globalization.StringInfo]::new([RegEx]::Replace($prompt, '\x1B(?:[@-Z\\-_]|\[[0-?]*[ -/]*[@-~])', '')).LengthInTextElements
        $pad = [System.String]::new(' ', $Host.UI.RawUI.WindowSize.Width - $len + 1)
        $prompt = $prompt.Replace("`0", $pad)
      }
    }
    $prompt += "`n$char"
    $prompt = $(_osc7 $location) + $(_osc133 $prompt)
    Set-PSReadLineOption -ExtraPromptLineCount ($prompt.Split("`n").Length - 1)
    $script:lastPrompt = $prompt
    # $mark + $(_viColor)
    _viColor
  }
  $global:LASTEXITCODE = $exitCode
  if ($global:? -ne $question) { if ($question) { 1 + 1 } else { Write-Error '' -ErrorAction Ignore } }
  if (!$script:delayedDone) { _defer; $script:delayedDone = $true }
}
