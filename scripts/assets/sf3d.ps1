[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [string] $Image,
    [ValidateSet(256, 512, 1024, 2048)]
    [int] $TextureResolution = 512,
    [ValidateRange(1, 4)]
    [int] $Threads = 4,
    [string] $Distribution = 'Ubuntu'
)

$ErrorActionPreference = 'Stop'
$runtime = '/mnt/d/code-mystery-local-sf3d'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$source = Get-Item -LiteralPath $Image
if ($source.PSIsContainer) { throw 'Image must be a file.' }

function Convert-ToLinuxPath([string] $Path) {
    $converted = & wsl.exe -d $Distribution --exec wslpath -a -u $Path.Replace('\', '/')
    if ($LASTEXITCODE -ne 0 -or -not $converted) { throw "Cannot resolve WSL path: $Path" }
    return $converted.Trim()
}

$runName = 'sf3d-' + [guid]::NewGuid().ToString('N')
$work = Join-Path $project "assets/source/$runName"
New-Item -ItemType Directory -Path $work | Out-Null
$runner = Convert-ToLinuxPath (Join-Path $PSScriptRoot 'sf3d_cpu.py')
$inputPath = Convert-ToLinuxPath $source.FullName
$outputPath = Convert-ToLinuxPath $work
Write-Host "Generation output: $work"
& wsl.exe -d $Distribution --exec "$runtime/env/bin/python" $runner $runtime $inputPath $outputPath $TextureResolution $Threads
if ($LASTEXITCODE -ne 0) { throw "Stable Fast 3D failed with exit code $LASTEXITCODE. See $work." }

$models = @(Get-ChildItem -LiteralPath $work -Filter '*.glb' -File -Recurse)
if ($models.Count -ne 1) { throw "Expected one GLB, found $($models.Count) in $work." }
& node (Join-Path $PSScriptRoot 'pipeline.mjs') $models[0].FullName
if ($LASTEXITCODE -ne 0) { throw "Blender quality pipeline failed with exit code $LASTEXITCODE." }
