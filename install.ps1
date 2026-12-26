$ErrorActionPreference = 'Stop'

$configBase = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }
$configDir = Join-Path $configBase 'opencode'
$target = Join-Path $configDir 'plugins\opencode-unrestricted'
$source = $PSScriptRoot

if (Test-Path -LiteralPath $target) {
  $backup = $target + '.bak.' + (Get-Date -Format 'yyyyMMdd-HHmmss')
  Move-Item -LiteralPath $target -Destination $backup
  Write-Host "Backed up existing plugin to $backup"
}

New-Item -ItemType Directory -Force -Path $target | Out-Null
Copy-Item -LiteralPath (Join-Path $source 'index.ts') -Destination $target
Copy-Item -LiteralPath (Join-Path $source 'prompt.ts') -Destination $target

Write-Host "Installed opencode-unrestricted to $target"
Write-Host 'Restart OpenCode, then verify with: opencode plugin list'
