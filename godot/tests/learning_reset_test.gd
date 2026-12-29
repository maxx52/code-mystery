extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not OS.get_cmdline_user_args().has("--isolated-storage"):
		push_error("Run with a temporary Godot user data directory and --isolated-storage.")
		quit(2)
		return
	var world = load("res://scenes/world/academy_redesign.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var store = root.get_node("ProgressStore")
	var ids = world.lesson_artifacts.keys()
	for completed in [ids, ["portal"], []]:
		var data := {"done": completed}
		store.apply_external(data)
		world._apply_progress(data)
		for id in ids:
			var artifact = world.lesson_artifacts[id]
			if artifact.completed != completed.has(id) or (not artifact.completed and artifact.celebration > 0):
				push_error("Unexpected completion state for " + str(id))
				quit(1)
				return
	print("PASS: completion and scoped reset of ", ids.size(), " artifacts")
	quit()
