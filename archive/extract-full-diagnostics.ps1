#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$base64File = Join-Path $root 'full-diagnostics.zip.base64.txt'
$zipFile = Join-Path $root 'full-diagnostics.zip'
$outputDir = Join-Path $root 'full-diagnostics'
if (-not (Test-Path -LiteralPath $base64File)) { throw "找不到 $base64File" }
if (Test-Path -LiteralPath $zipFile) { throw "目标已存在，未覆盖：$zipFile" }
if (Test-Path -LiteralPath $outputDir) { throw "目标已存在，未覆盖：$outputDir" }
$base64 = (Get-Content -LiteralPath $base64File -Raw) -replace '\s', ''
[System.IO.File]::WriteAllBytes($zipFile, [Convert]::FromBase64String($base64))
Expand-Archive -LiteralPath $zipFile -DestinationPath $outputDir
Write-Host "已解压到 $outputDir" -ForegroundColor Green
Write-Host '历史脚本仅供复盘，不要批量运行。'
