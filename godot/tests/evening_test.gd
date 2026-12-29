extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world = load("res://scenes/world/academy_redesign.tscn").instantiate()
	root.add_child(world)
	await process_frame
	for landmark in ["Portal Plaza Rune Stone Arch", "Astral Current", "Star Garden", "Distant Violet Peaks"]:
		var part := world.get_node_or_null(landmark) as MeshInstance3D
		if not part or not part.is_visible_in_tree() or not part.mesh or part.mesh.get_surface_count() != 1:
			push_error("Missing or unbatched entrance scenery: " + landmark)
			quit(1)
			return
	var toggle: Button = world.hud.find_child("Evening", true, false)
	if not toggle or world.academy_glass.is_empty() or get_nodes_in_group("entrance_lights").size() != 2:
		push_error("Missing sky controls, windows or lamps")
		quit(1)
		return
	if not toggle.button_pressed or not world.evening_mode or world.observatory.mesh.get_surface_count() != 2:
		push_error("Expected twilight and the two observatory surfaces on startup")
		quit(1)
		return
	toggle.button_pressed = false
	var initial: Vector3 = world.player.global_position
	for profile in 3:
		world._apply_graphics_profile(profile)
		var day: float = world.environment.ambient_light_energy
		toggle.button_pressed = true
		world._apply_graphics_profile((profile + 1) % 3)
		world._apply_graphics_profile(profile)
		if not world.environment.sky.sky_material.get_shader_parameter("evening") or world.environment.ambient_light_energy >= day:
			push_error("Evening lost on profile change")
			quit(1)
			return
		toggle.button_pressed = false
		if not is_equal_approx(day, world.environment.ambient_light_energy) or world.player.global_position != initial or world.evening_mode:
			push_error("Day state not restored")
			quit(1)
			return
	print("PASS: evening and day across three graphics profiles")
	quit(0)
