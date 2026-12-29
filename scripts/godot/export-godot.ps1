param([ValidateSet('Web','Windows Desktop')][string]$Preset='Web')
$ErrorActionPreference = 'Stop'
$GodotExe = 'D:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe'
$Project = Join-Path $PSScriptRoot '..\..\godot'
& $GodotExe --headless --path $Project --import
if ($LASTEXITCODE -ne 0) { throw 'Godot project import or script scan failed.' }
& $GodotExe --headless --path $Project --script (Join-Path $PSScriptRoot 'check-world.gd')
if ($LASTEXITCODE -ne 0) { throw 'World validation failed. Export cancelled. Check git status and the first script error above.' }
if ($Preset -eq 'Web') {
	New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '..\..\public\godot') | Out-Null
	& $GodotExe --headless --path $Project --export-release $Preset (Join-Path $PSScriptRoot '..\..\public\godot\index.html')
} else {
	New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '..\..\godot\build\windows') | Out-Null
	& $GodotExe --headless --path $Project --export-release $Preset (Join-Path $PSScriptRoot '..\..\godot\build\windows\CODE-MYSTERY-Academy.exe')
}
if ($LASTEXITCODE -ne 0) { throw "Godot export failed for preset '$Preset'." }
