<#
.SYNOPSIS
  Mengemas backend/api dan skema SQL menjadi ZIP siap unggah ke cPanel.
#>
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$distDir = Join-Path $root 'dist'
$stageDir = Join-Path $distDir 'cpanel_stage'
$zipPath = Join-Path $distDir 'wakaf-api-cpanel.zip'

if (Test-Path $stageDir) { Remove-Item $stageDir -Recurse -Force }
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

New-Item -ItemType Directory -Path $stageDir -Force | Out-Null
Copy-Item -Path (Join-Path $PSScriptRoot 'api') -Destination $stageDir -Recurse -Force
Copy-Item -Path (Join-Path $PSScriptRoot 'database\wakaf_pesantren.sql') -Destination (Join-Path $stageDir 'wakaf_pesantren.sql') -Force

Compress-Archive -Path (Join-Path $stageDir '*') -DestinationPath $zipPath -Force
Remove-Item $stageDir -Recurse -Force

Write-Host "Paket cPanel berhasil dibuat: $zipPath"
