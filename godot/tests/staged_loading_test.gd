extends SceneTree

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not OS.get_cmdline_user_args().has("--isolated-storage"):
		quit(2)
		return
	var queue := preload("res://scripts/world/decor_queue.gd").new()
	var hidden := MeshInstance3D.new()
	hidden.hide()
	root.add_child(hidden)
	queue.defer_draw(hidden)
	var far := MeshInstance3D.new()
	far.layers = 5
	root.add_child(far)
	queue.defer_draw(far)
	var trees := MultiMeshInstance3D.new()
	root.add_child(trees)
	queue.defer_draw(trees)
	check(hidden.layers == 1 and not hidden.visible and trees.layers == 0 and far.layers == 0, "opt-in meshes only")
	far.hide()
	trees.layers = 4
	check(not queue.advance(1) and trees.layers == 4, "respect profile changes during reveal")
	check(queue.advance(1) and far.layers == 5 and not far.visible, "preserve new visibility and original layers")
	var world = load("res://scenes/world/academy_redesign.tscn").instantiate()
	world._decor_pending = true
	root.add_child(world)
	var store = root.get_node("ProgressStore")
	var bridge = root.get_node("GodotVueBridge")
	var portal = world.lesson_artifacts["portal"]
	var library = world.lesson_artifacts["library"]
	check(world.get_node("Distant Violet Peaks").layers == 0 and portal.is_visible_in_tree() and player_mesh_visible(world.player), "only distant scenery waits")
	var decor := MultiMeshInstance3D.new()
	world.add_child(decor)
	world._decor.defer_draw(decor)
	world._on_first_draw()
	check(world._essential_drawn, "portal and terrain enabled with actors")
	for completed in [[], ["portal"], []]:
		var data := {"done": completed}
		store.apply_external(data)
		bridge.progress_received.emit(data)
		if not completed.is_empty():
			check(library.celebration > 0 and not library.completed, "reveal without completion")
		bridge.graphics_profile_requested.emit(completed.size())
		await physics_frame
		await process_frame
		check(portal.is_visible_in_tree() and library.is_visible_in_tree() == (not completed.is_empty()), "lesson sync " + str(completed))
	for i in 30:
		await physics_frame
	check(world.player.is_on_floor() and world.player.is_visible_in_tree() and world.pixel.is_visible_in_tree(), "solid spawn and actors")
	check(world._playable and not world._decor_pending and decor.layers == 1 and world.is_processing(), "draw queue drained while world keeps processing")
	var before: Vector3 = world.player.global_position
	Input.action_press("move_forward")
	for i in 24:
		await physics_frame
	Input.action_release("move_forward")
	check(world.player.global_position.distance_to(before) > 0.5, "movement after reveal")
	quit(1 if failures else 0)

func player_mesh_visible(player: Node) -> bool:
	var body := player.find_child("geometry_0", true, false) as MeshInstance3D
	return body != null and body.layers != 0 and body.is_visible_in_tree()
