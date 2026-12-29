extends Node

func run(world, capture: String) -> void:
	# In-memory prerequisites for this location, never written to disk.
	ProgressStore.done.assign(ProgressStore.LESSON_ORDER.slice(0,ProgressStore.LESSON_ORDER.find("magic-library")))
	world._refresh_unlocks()
	if capture:
		if capture.ends_with("restored.png"):
			ProgressStore.library_count = 6
		var camera := Camera3D.new()
		world.add_child(camera)
		var center: Vector3 = world.lesson_artifacts["magic-library"].global_position
		camera.global_position = center + Vector3(1.7,4.2,-11)
		camera.look_at(center+Vector3.UP*.4)
		camera.fov = 53
		camera.make_current()
		world.lesson_artifacts["magic-library"].nearby = true
		await get_tree().create_timer(2.4).timeout
		await RenderingServer.frame_post_draw
		var error := get_viewport().get_texture().get_image().save_png(capture)
		get_tree().quit(error)
		return
	var player: AcademyPlayer = world.player
	await get_tree().physics_frame
	player.camera_pivot.rotation.y = 0
	for goal in [Vector2(1,18),Vector2(-6,22),Vector2(-6,29),Vector2(-12,31),Vector2(-12,34.4)]:
		if not await _walk_to(player, goal):
			push_error("Blocked approach %s" % player.global_position)
			get_tree().quit(1)
			return
	var requests: Array[String] = []
	var observe := func(id: String) -> void: requests.append(id)
	GodotVueBridge.quest_requested.connect(observe)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	for beta in [false,true]:
		player.set_beta_character(beta,false)
		world.pixel.set_beta_character(beta,false)
		await get_tree().physics_frame
		player._unhandled_input(key)
	GodotVueBridge.quest_requested.disconnect(observe)
	Input.action_press("move_back")
	for tick in 50: await get_tree().physics_frame
	Input.action_release("move_back")
	var ok: bool = requests == ["magic-library","magic-library"] and player.global_position.z > 34.5 and player.global_position.z < 35.4 and world.library_seals.size() == 6 and world.library_leaf != null
	print("LIBRARY requests=", requests, " collision=", player.global_position, " result=", ok)
	get_tree().quit(0 if ok else 1)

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
