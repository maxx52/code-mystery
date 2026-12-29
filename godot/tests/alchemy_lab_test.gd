extends Node

func run(player: AcademyPlayer) -> void:
	var world := get_parent()
	# In-memory prerequisites for this location, never written to disk.
	ProgressStore.done.assign(ProgressStore.LESSON_ORDER.slice(0,ProgressStore.LESSON_ORDER.find("alchemy")))
	world._refresh_unlocks()
	var failures: Array[String] = []
	player.camera_pivot.rotation.y = 0.0
	for goal in [
		Vector2(0, 7), Vector2(0, 1), Vector2(4, -3), Vector2(9, -6),
		Vector2(15, -9), Vector2(22, -11), Vector2(23, -17), Vector2(21, -24),
		Vector2(18, -30), Vector2(16, -33)
	]:
		if not await _walk_to(player, goal):
			failures.append("alchemy approach blocked at %s on the way to %s" % [player.global_position, goal])
			break
	if world.nearby_site != "alchemy" or not player.is_on_floor():
		failures.append("the alchemy lesson marker was not reachable on foot")
	if not world.lesson_artifacts.has("alchemy"):
		failures.append("the alchemy lesson artifact is missing")
	var parts: Dictionary = world.alchemy_parts
	for key in ["kettle", "bubbles"]:
		if not parts.has(key):
			failures.append("the lab is missing " + key)
	for key in ["tables", "shelves", "flasks", "books", "crystals"]:
		if not parts.has(key) or not parts[key] is Array or parts[key].is_empty():
			failures.append("the lab is missing " + key)
	for key in ["kettle", "tables", "shelves"]:
		if not parts.has(key):
			continue
		var bodies: Array = parts[key] if parts[key] is Array else [parts[key]]
		for body in bodies:
			if body.find_children("*", "CollisionShape3D", true, false).is_empty():
				failures.append("the lab prop has no collision: " + str(body.name))
	var requests: Array[String] = []
	var capture := func(id: String) -> void: requests.append(id)
	GodotVueBridge.quest_requested.connect(capture)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	player._unhandled_input(event)
	GodotVueBridge.quest_requested.disconnect(capture)
	if requests != ["alchemy"]:
		failures.append("E did not open the alchemy lesson")
	if not await _walk_to(player, Vector2(16, -37.4)):
		failures.append("the central passage through the laboratory is blocked")
	if not await _walk_to(player, Vector2(16, -33.4)):
		failures.append("the laboratory exit is blocked")
	if failures.is_empty():
		print("PASS: alchemy lab approach, prop collisions, artifact, E interaction and clear central passage")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error("FAIL: " + failure)
		get_tree().quit(1)

func _walk_to(player: AcademyPlayer, goal: Vector2) -> bool:
	var actions := ["move_left", "move_right", "move_forward", "move_back"]
	for frame in 420:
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
