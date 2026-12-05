param([switch]$Editor)
$ErrorActionPreference = 'Stop'
$GodotExe = 'D:\Tools\Godot\Godot_v4.7.2-stable_win64.exe'
$Project = Join-Path $PSScriptRoot '..\..\godot'
if (-not (Test-Path $GodotExe)) { throw "Godot 4.7.2 is not installed at $GodotExe" }
if ($Editor) { & $GodotExe --path $Project --editor }
else { & $GodotExe --path $Project }
exit $LASTEXITCODE
