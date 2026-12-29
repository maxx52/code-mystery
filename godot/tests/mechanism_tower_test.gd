extends Node

func run(world, capture: String) -> void:
	# In-memory prerequisites for this location, never written to disk.
	ProgressStore.done.assign(ProgressStore.LESSON_ORDER.slice(0,ProgressStore.LESSON_ORDER.find("function-parameters")))
	world._refresh_unlocks()
	var player: AcademyPlayer = world.player
	var hall = world.mechanism_tower
	if not hall.heart or hall.wheels.size() != 6:
		push_error("Missing heart or wheels")
		get_tree().quit(1)
		return
	if capture:
		var camera := Camera3D.new()
		world.add_child(camera)
		camera.global_position = hall.global_position + Vector3(1.4,4.65,-15.0)
		camera.look_at(hall.global_position + Vector3.UP*5.25)
		camera.fov = 46
		camera.make_current()
		for n in [0,6,7]:
			if n == 7:
				camera.global_position = hall.global_position+Vector3(.4,2.2,-3.3)
				camera.look_at(hall.global_position+Vector3.UP*2)
			hall.sync(n)
			world.lesson_artifacts["function-parameters"].nearby = true
			await get_tree().create_timer(.6).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(capture + str(n) + ".png")
		get_tree().quit()
		return
	await get_tree().physics_frame
	player.camera_pivot.rotation.y = 0
	for goal in [Vector2(1,18),Vector2(-1,23),Vector2(0,28.3)]:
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
	var ok := requests == ["function-parameters","function-parameters"] and player.global_position.z > 28.45 and player.global_position.z < 29.3
	for i in 7:
		hall.sync(i)
		for k in 6:
			ok = ok and hall.indicators[k].emission_enabled == (k<i)
	print("TOWER requests=", requests, " collision=", player.global_position, " result=", ok)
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
