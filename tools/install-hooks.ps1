# Installe les hooks git du depot (a relancer apres chaque clone).
# Usage : powershell -ExecutionPolicy Bypass -File tools\install-hooks.ps1

$root = (git rev-parse --show-toplevel)
if (-not $root) { Write-Error "Pas dans un depot git."; exit 1 }
$hooksDir = Join-Path $root (git rev-parse --git-path hooks)
New-Item -ItemType Directory -Force -Path $hooksDir | Out-Null

foreach ($h in 'pre-commit', 'commit-msg') {
  Copy-Item -Force (Join-Path $root "tools\hooks\$h") (Join-Path $hooksDir $h)
  Write-Host "Hook installe : $h"
}

$list = Join-Path $hooksDir 'forbidden-words.txt'
if (-not (Test-Path $list)) {
  Copy-Item (Join-Path $root 'tools\hooks\forbidden-words.example.txt') $list
  Write-Host "Liste creee : $list (a completer, elle reste locale)"
} else {
  Write-Host "Liste existante conservee : $list"
}
