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
	var ids = store.LESSON_ORDER
	var requests: Array[String] = []
	root.get_node("GodotVueBridge").quest_requested.connect(func(id): requests.append(id))
	for count in range(ids.size()+1):
		var completed = ids.slice(0,count)
		var snapshot := {"done": completed}
		store.apply_external(snapshot)
		world._apply_progress(snapshot)
		requests.clear()
		for i in ids.size():
			var id = ids[i]
			var visible: bool = i <= count
			var artifact = world.lesson_artifacts[id]
			var area = world.quest_sites[id]
			if artifact.is_visible_in_tree() != visible or area.monitoring != visible or world.hud.lesson_buttons[id].visible != visible:
				push_error("Unlock mismatch: %s after %d" % [id,count])
				quit(1)
				return
			world._on_site_entered(world.player,area)
			world._interact()
			world._on_site_exited(world.player,area)
		if requests != ids.slice(0,count+1):
			push_error("Wrong E requests: "+str(requests))
			quit(1)
			return
	world._on_site_entered(world.player,world.quest_sites["magic-library"])
	for completed in [ids.slice(1),ids, ["portal"], []]:
		var data := {"done": completed}
		store.apply_external(data)
		world._apply_progress(data)
		if not world.nearby_site.is_empty() or world.flying_books[0].visible != (completed == ids):
			push_error("Stale interaction after reset")
			quit(1)
			return
		for id in ids:
			if world.lesson_artifacts[id].visible != (ids.find(id) <= (ids.size() if completed == ids else int(completed.has("portal")))):
				push_error("Unexpected visibility for " + id)
				quit(1)
				return
			var artifact = world.lesson_artifacts[id]
			if artifact.completed != completed.has(id) or (not artifact.completed and artifact.celebration > 0):
				push_error("Unexpected completion state for " + str(id))
				quit(1)
				return
	print("PASS: completion and scoped reset of ", ids.size(), " artifacts")
	quit()
