extends SceneTree
## The editor can exit successfully after reporting a script parse error.
func _initialize() -> void:
	var world := load("res://scripts/world/academy_redesign_world.gd") as Script
	if world == null or not world.can_instantiate():
		push_error("Academy script failed to compile. Check the first Godot error above.")
		quit(1)
		return
	var scene := load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene
	if scene == null or not scene.can_instantiate():
		push_error("Academy main scene could not load.")
		quit(1)
		return
	quit(0)
