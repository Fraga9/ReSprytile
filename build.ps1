# build.ps1 - produce ReSprytile.zip from the current working tree.
#
# Usage:
#   .\build.ps1            # build the zip
#   .\build.ps1 -Validate  # build, then run `blender --command extension validate`
#
# The zip is structured with a single ReSprytile/ top-level folder containing all
# runtime files. blender_manifest.toml is included for Extensions Platform installs
# (Blender 4.2+); bl_info in __init__.py covers the legacy install path.

param(
    [switch]$Validate
)

$ErrorActionPreference = "Stop"

$projectRoot = $PSScriptRoot
$staging     = "$env:TEMP\ReSprytile_build"
$dest        = "$staging\ReSprytile"
$zipPath     = "$projectRoot\ReSprytile.zip"

# Top-level entries we never want inside the distributed zip.
# (Subdirectory __pycache__ folders are removed in a separate pass below.)
$exclude = @(
    '.git', '__pycache__',
    '.gitignore', '.gitattributes',
    'ReSprytile.zip', 'build.ps1',
    'memory',
    'references.txt', 'CodeOfConduct.md', 'contributing.md'
)

Remove-Item $staging -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $dest -Force | Out-Null

Get-ChildItem -Path $projectRoot -Force | Where-Object { $exclude -notcontains $_.Name } | ForEach-Object {
    Copy-Item -Path $_.FullName -Destination $dest -Recurse -Force
}

Get-ChildItem -Path $dest -Recurse -Force -Directory -Filter "__pycache__" | Remove-Item -Recurse -Force

Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
Compress-Archive -Path $dest -DestinationPath $zipPath -CompressionLevel Optimal

$sizeKB = [math]::Round((Get-Item $zipPath).Length / 1KB, 1)
"Built: $zipPath ($sizeKB KB)"

if ($Validate) {
    $blender = "C:\Program Files\Blender Foundation\Blender 5.1\blender.exe"
    if (-not (Test-Path $blender)) {
        Write-Warning "Blender not found at $blender - skipping validation."
        return
    }
    "---"
    "Validating..."
    & $blender --command extension validate $zipPath 2>&1 | Select-Object -Last 10
}
