[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [string] $Image,
    [ValidateSet(512, 1024, 2048)]
    [int] $TextureResolution = 512,
    [ValidateRange(1, 4)]
    [int] $Threads = 4,
    [ValidateSet('tower', 'academy', 'tree', 'heroine', 'pixel')]
    [string] $AssetType,
    [switch] $Unwrap,
    [switch] $Compare,
    [ValidateSet(512, 1024, 2048)]
    [int] $BakeResolution = 512,
    [string] $Distribution = 'Ubuntu'
)

$ErrorActionPreference = 'Stop'
$runtime = '/mnt/d/code-mystery-local-triposr'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$source = Get-Item -LiteralPath $Image
if ($source.PSIsContainer) { throw 'Image must be a file.' }

function Convert-ToLinuxPath([string] $Path) {
    $converted = & wsl.exe -d $Distribution --exec wslpath -a -u $Path.Replace('\', '/')
    if ($LASTEXITCODE -ne 0 -or -not $converted) { throw "Cannot resolve WSL path: $Path" }
    return $converted.Trim()
}

$work = Join-Path (Join-Path $project 'assets/source') ('triposr-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$runner = Convert-ToLinuxPath (Join-Path $PSScriptRoot 'triposr_cpu.py')
$precheckScript = Convert-ToLinuxPath (Join-Path $PSScriptRoot 'triposr_image_precheck.py')
$inputPath = Convert-ToLinuxPath $source.FullName
$outputPath = Convert-ToLinuxPath $work
Write-Host "TripoSR output: $work"
$precheckJson = & wsl.exe -d $Distribution --exec "$runtime/env/bin/python" $precheckScript $inputPath
$precheckExit = $LASTEXITCODE
$precheckJson | Set-Content -LiteralPath (Join-Path $work 'image-precheck.json') -Encoding utf8
if ($precheckExit -ne 0) { throw "Image precheck failed; see $(Join-Path $work 'image-precheck.json')." }
$precheck = $precheckJson | ConvertFrom-Json
if ($precheck.status -eq 'review') { Write-Warning "Image precheck recommends review: $($precheck.warnings -join '; ')" }
& wsl.exe -d $Distribution --exec "$runtime/env/bin/python" $runner $runtime $inputPath $outputPath $TextureResolution $Threads
if ($LASTEXITCODE -ne 0) { throw "TripoSR failed with exit code $LASTEXITCODE. See $work." }

$models = @(Get-ChildItem -LiteralPath $work -Filter 'mesh.obj' -File -Recurse)
if ($models.Count -ne 1) { throw "Expected one textured TripoSR mesh, found $($models.Count) in $work." }
$pipelineArguments = @($models[0].FullName)
if ($AssetType) { $pipelineArguments += @('--asset-type', $AssetType) }
if ($Unwrap) { $pipelineArguments += @('--unwrap', '--bake-resolution', "$BakeResolution") }
if ($Compare) { $pipelineArguments += '--compare' }
& node (Join-Path $PSScriptRoot 'pipeline.mjs') @pipelineArguments
if ($LASTEXITCODE -ne 0) { throw "Blender quality pipeline failed with exit code $LASTEXITCODE." }
