extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var errors: Array[String] = []
	var world_resource := load("res://scenes/world/academy.tscn")
	if world_resource == null:
		push_error("FAIL: Academy main scene failed to load.")
		quit(1)
		return
	var world: Node = world_resource.instantiate()
	root.add_child(world)
	await process_frame
	if world.get_node_or_null("AcademyModularWorld") == null: errors.append("Academy modular world was not built")
	if world.get_node_or_null("Player") == null: errors.append("Third-person player is missing")
	if world.get_node_or_null("PixelCompanion") == null: errors.append("Pixel companion is missing")
	if world.quest_sites.size() < 6: errors.append("Expected six existing lesson interaction sites")
	var hero := load("res://assets/models/hero.glb")
	var dragon := load("res://assets/models/dragon.glb")
	if hero == null: errors.append("Hero GLB import failed")
	if dragon == null: errors.append("Pixel GLB import failed")
	var mesh_count := 0
	var stack: Array[Node] = [world]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D and node.mesh != null: mesh_count += 1
		stack.append_array(node.get_children())
	if mesh_count < 100: errors.append("Academy mesh count is unexpectedly low (%d)" % mesh_count)
	if errors.is_empty():
		print("PASS: scene, hero/Pixel GLB imports, six lesson points, procedural Academy meshes (%d)." % mesh_count)
		quit(0)
	else:
		for issue in errors: push_error("FAIL: " + issue)
		quit(1)
