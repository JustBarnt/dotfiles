#Requires -Version 7.3
<#
.SYNOPSIS
  Puts the shared Claude Code settings and themes on this machine.
.DESCRIPTION
  Merges settings.shared.json, beside this script, into Claude Code's settings.json: each shared key replaces the local
  one, except permissions.deny, where missing rules are added and local ones stay. Keys not in the shared file (hooks,
  model, additionalDirectories) are left alone. A rule removed from the shared file stays on machines that have it.
  The previous settings.json is kept as settings.json.bak.
.PARAMETER ClaudeDir
  Claude Code's folder. Default: $env:CLAUDE_CONFIG_DIR, else ~/.claude.
#>
param(
  [string] $ClaudeDir = ($env:CLAUDE_CONFIG_DIR ? $env:CLAUDE_CONFIG_DIR : (Join-Path $HOME '.claude'))
)
$ErrorActionPreference = 'Stop'

$settingsPath = Join-Path $ClaudeDir 'settings.json'
$themes = Join-Path $ClaudeDir 'themes'
New-Item -ItemType Directory -Force $themes | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'themes' '*.json') $themes -Force
Write-Host "Themes copied to $themes"

# -AsHashtable keeps the keys in the file's order. A settings.json that doesn't parse stops the script here, unwritten.
$shared = Get-Content (Join-Path $PSScriptRoot 'settings.shared.json') -Raw | ConvertFrom-Json -AsHashtable
$old = (Test-Path $settingsPath) ? (Get-Content $settingsPath -Raw) : '{}'
$settings = $old | ConvertFrom-Json -AsHashtable
$before = $settings | ConvertTo-Json -Depth 20

foreach ($key in $shared.Keys) {
  if ($key -ne 'permissions') { $settings[$key] = $shared[$key] }
}
if (-not $settings.Contains('permissions')) { $settings['permissions'] = [ordered]@{} }
$deny = @($settings.permissions['deny'])
$missing = @($shared.permissions.deny | Where-Object { $_ -cnotin $deny })
if ($missing) { $settings.permissions['deny'] = @($deny + $missing | Where-Object { $_ }) }

$after = $settings | ConvertTo-Json -Depth 20
if ($after -ceq $before) {
  Write-Host 'settings.json is up to date'
} else {
  if (Test-Path $settingsPath) { Copy-Item $settingsPath "$settingsPath.bak" -Force }
  Set-Content $settingsPath $after
  Write-Host "settings.json updated ($($missing.Count) deny rules added)"
}

# The global instructions live in this folder; Claude Code reads them through an import in its own CLAUDE.md.
$claudeMd = Join-Path $ClaudeDir 'CLAUDE.md'
$import = '@~/.config/claude/CLAUDE.md'
if (-not (Test-Path $claudeMd)) {
  Set-Content $claudeMd $import
  Write-Host "Created $claudeMd"
} elseif (-not (Select-String -Path $claudeMd -SimpleMatch $import -Quiet)) {
  Write-Warning "$claudeMd doesn't import the shared instructions. Add this line: $import"
}
