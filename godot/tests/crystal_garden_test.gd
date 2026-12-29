extends Node

func run(player: AcademyPlayer) -> void:
	var world := get_parent()
	# In-memory prerequisites for this location, never written to disk.
	ProgressStore.done.assign(ProgressStore.LESSON_ORDER.slice(0,ProgressStore.LESSON_ORDER.find("arrays")))
	world._refresh_unlocks()
	var failed := false
	player.camera_pivot.rotation.y = 0.0
	for goal in [Vector2(0, 7), Vector2(0, 14), Vector2(-4, 19), Vector2(-8, 23), Vector2(-12, 25)]:
		if not await _walk_to(player, goal):
			push_error("Crystal garden route blocked at %s on approach to %s" % [player.global_position, goal])
			failed = true
			break
	var garden: Node3D = world.crystal_garden
	if garden.gems.size() != 5 or garden.motes.is_empty() or not world.lesson_artifacts.has("arrays"):
		push_error("The crystal garden is missing game objects")
		failed = true
	if world.nearby_site != "arrays" or not player.is_on_floor():
		push_error("The crystal pedestal could not be reached on foot")
		failed = true
	var requests: Array[String] = []
	var capture := func(id: String) -> void: requests.append(id)
	GodotVueBridge.quest_requested.connect(capture)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	player._unhandled_input(event)
	GodotVueBridge.quest_requested.disconnect(capture)
	if requests != ["arrays"]:
		push_error("The pedestal did not open the arrays lesson")
		failed = true
	garden.set_active_count(0, false)
	for count in range(1, 6):
		garden.set_active_count(count)
		await get_tree().create_timer(0.65).timeout
		for i in garden.gems.size():
			var glowing: bool = garden.materials[i].emission_energy_multiplier > 1.0
			if glowing != (i < count):
				push_error("Wrong crystal glowing at stage %d" % count)
				failed = true
	if garden.finale <= 0.0:
		push_error("The final garden animation did not start")
		failed = true
	if not failed:
		print("PASS: court to crystal garden on foot, five objects, pedestal interaction and final animation")
	get_tree().quit(int(failed))

func _walk_to(player: AcademyPlayer, goal: Vector2) -> bool:
	var actions := ["move_left", "move_right", "move_forward", "move_back"]
	for frame in 360:
		var offset := goal - Vector2(player.global_position.x, player.global_position.z)
		if offset.length() < 0.80:
			for action in actions:
				Input.action_release(action)
			return true
		var tests := [offset.x < -0.30, offset.x > 0.30, offset.y < -0.30, offset.y > 0.30]
		for i in actions.size():
			if tests[i]:
				Input.action_press(actions[i])
			else:
				Input.action_release(actions[i])
		await get_tree().physics_frame
	for action in actions:
		Input.action_release(action)
	return false
