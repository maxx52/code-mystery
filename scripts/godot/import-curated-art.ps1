param(
	[string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
)

$ErrorActionPreference = 'Stop'

$architectureSource = Join-Path $ProjectRoot 'assets\source\freepacks\quaternius-medieval-village-megakit\glTF'
$natureSource = Join-Path $ProjectRoot 'assets\source\freepacks\quaternius-nature-library\quaternius\stylized-nature-megakit\glTF'
$architectureTarget = Join-Path $ProjectRoot 'godot\assets\models\redesign\architecture'
$natureTarget = Join-Path $ProjectRoot 'godot\assets\models\redesign\nature'

$architecture = @(
	'Wall_Plaster_Straight', 'Wall_Plaster_Window_Wide_Round', 'Wall_Plaster_Door_Round', 'Wall_Arch', 'Wall_UnevenBrick_Straight',
	'Floor_Brick', 'Floor_UnevenBrick', 'Roof_RoundTiles_6x10', 'Roof_RoundTiles_8x12', 'Roof_Tower_RoundTiles',
	'Roof_Front_Brick6', 'Roof_Front_Brick8', 'Roof_Dormer_RoundTile', 'DoorFrame_Round_Brick', 'Door_2_Round', 'Door_8_Round',
	'Stairs_Exterior_Straight', 'Balcony_Simple_Straight', 'Balcony_Simple_Corner', 'Window_Wide_Round1', 'WindowShutters_Wide_Round_Open',
	'Prop_Vine1', 'Prop_Vine4', 'Prop_Vine6', 'Prop_Vine9', 'Prop_MetalFence_Ornament', 'Prop_Brick1'
)
$nature = @(
	'CommonTree_1', 'CommonTree_3', 'CherryBlossom_3', 'GiantPine_2', 'Bush_Common_Flowers',
	'Bush_Large_Flowers', 'Flower_1_Group', 'Flower_3_Group', 'Grass_Common_Tall', 'Grass_Wispy_Tall',
	'Fern_1', 'Fern_2', 'Mushroom_Common', 'Mushroom_RedCap', 'Mushroom_Laetiporus', 'Rock_Big_1', 'Rock_Big_2', 'Rock_Medium_1', 'Rock_Medium_2', 'Rock_Medium_3', 'Rock_Medium_4', 'RockPath_Round_Wide', 'RockPath_Square_Wide'
)

function Copy-GltfWithDependencies([string]$SourceRoot, [string]$TargetRoot, [string[]]$Names) {
	New-Item -ItemType Directory -Force -Path $TargetRoot | Out-Null
	foreach ($name in $Names) {
		$gltf = Join-Path $SourceRoot ($name + '.gltf')
		if (-not (Test-Path -LiteralPath $gltf)) { throw "Missing selected model: $gltf" }
		Copy-Item -LiteralPath $gltf -Destination $TargetRoot -Force
		$document = Get-Content -LiteralPath $gltf -Raw | ConvertFrom-Json
		$uris = @($document.buffers | ForEach-Object { $_.uri }) + @($document.images | ForEach-Object { $_.uri })
		foreach ($uri in ($uris | Where-Object { $_ } | Select-Object -Unique)) {
			$relative = [Uri]::UnescapeDataString([string]$uri).Replace('/', '\')
			$dependency = Join-Path $SourceRoot $relative
			if (-not (Test-Path -LiteralPath $dependency)) { throw "Missing dependency '$uri' for $name" }
			Copy-Item -LiteralPath $dependency -Destination (Join-Path $TargetRoot $relative) -Force
		}
	}
}

Copy-GltfWithDependencies $architectureSource $architectureTarget $architecture
Copy-GltfWithDependencies $natureSource $natureTarget $nature
Copy-Item -LiteralPath (Join-Path (Split-Path $architectureSource -Parent) 'LICENSE') -Destination (Join-Path $architectureTarget 'LICENSE-CC0-1.0.txt') -Force
Copy-Item -LiteralPath (Join-Path (Split-Path $natureSource -Parent) 'License_Source.txt') -Destination (Join-Path $natureTarget 'LICENSE-CC0-1.0.txt') -Force
Write-Host "Imported $($architecture.Count) architectural and $($nature.Count) nature assets with source dependencies and CC0 notices."
