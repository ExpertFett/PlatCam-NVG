<#  Build the PlatCam NVG distributable zip.
      powershell -ExecutionPolicy Bypass -File Tools\build_release.ps1 1.0
    Stages the user-facing files into dist\PlatCamNVG-v<ver>\ and zips them.
#>
param([Parameter(Mandatory=$true)][string]$Version)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Definition)
$Include = @('PlatCamNVG-Installer.ps1','Install PlatCam NVG.bat','Uninstall PlatCam NVG.bat','README.txt')

$name  = "PlatCamNVG-v$Version"
$stage = Join-Path $Root "dist\$name"
$zip   = Join-Path $Root "dist\$name.zip"

if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Path $stage -Force | Out-Null
foreach ($f in $Include) {
    $src = Join-Path $Root $f
    if (-not (Test-Path $src)) { throw "Missing: $src" }
    Copy-Item $src (Join-Path $stage $f) -Force
}
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $stage -DestinationPath $zip -CompressionLevel Optimal
Write-Host "zip: $zip ($([math]::Round((Get-Item $zip).Length/1KB,1)) KB)"
