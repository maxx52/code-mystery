extends Node

const ACTIONS := ["move_forward", "move_back", "move_left", "move_right"]


func run(player: AcademyPlayer) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var failures: Array[String] = []
	var forward_walk_distance := 0.0
	var world := get_parent()
	if world.get_node_or_null("Academy Building Collision") == null:
		failures.append("Academy walls have no collision body")
	var tree_collisions := world.get_node_or_null("Tree Trunk Collisions")
	if tree_collisions == null or tree_collisions.get_child_count() < 24:
		failures.append("tree trunk collision shapes are missing")
	print("PLAYER_START position=%s floor=%s layer=%d mask=%d" % [player.global_position, player.is_on_floor(), player.collision_layer, player.collision_mask])
	await get_tree().create_timer(0.5).timeout
	for action in ACTIONS:
		var before: Vector3 = player.global_position
		Input.action_press(action)
		if action == "move_back":
			var original_follow := player.camera_follow_smoothing
			# Reproduce the larger gap between body and pivot on a slow Web frame.
			player.camera_follow_smoothing = 7.0
			var shortest := player.spring_arm.spring_length
			for frame in 21:
				await get_tree().physics_frame
				shortest = minf(shortest, player.spring_arm.get_hit_length())
			player.camera_follow_smoothing = original_follow
			print("REVERSE_CAMERA shortest=%.3f" % shortest)
			if shortest < 2.0:
				failures.append("camera collapsed while backing up on the open path")
		else:
			await get_tree().create_timer(0.35).timeout
		Input.action_release(action)
		await get_tree().create_timer(0.18).timeout
		var displacement := player.global_position.distance_to(before)
		var collision_normal := player.get_slide_collision(0).get_normal() if player.get_slide_collision_count() > 0 else Vector3.ZERO
		var collider_name: String = str(player.get_slide_collision(0).get_collider().name) if player.get_slide_collision_count() > 0 else "none"
		print("MOVE_TEST %s displacement=%.3f position=%s velocity=%s floor=%s collision=%s collider=%s normal=%s" % [action, displacement, player.global_position, player.velocity, player.is_on_floor(), player.get_slide_collision_count(), collider_name, collision_normal])
		if action == "move_forward":
			forward_walk_distance = displacement
		if displacement < 0.3:
			failures.append("%s did not move the CharacterBody3D" % action)
	var run_start: Vector3 = player.global_position
	Input.action_press("move_forward")
	Input.action_press("run")
	await get_tree().create_timer(0.35).timeout
	Input.action_release("run")
	Input.action_release("move_forward")
	await get_tree().create_timer(0.18).timeout
	var run_distance := player.global_position.distance_to(run_start)
	print("RUN_TEST distance=%.3f walk_distance=%.3f" % [run_distance, forward_walk_distance])
	if run_distance < forward_walk_distance * 1.15:
		failures.append("run did not move faster than walking")
	var blocker := StaticBody3D.new()
	blocker.name = "Movement test blocker"
	var blocker_collision := CollisionShape3D.new()
	var blocker_box := BoxShape3D.new()
	blocker_box.size = Vector3(4.0, 3.0, 0.4)
	blocker_collision.shape = blocker_box
	blocker_collision.position.y = 1.5
	blocker.add_child(blocker_collision)
	blocker.position = player.global_position + Vector3(0, 0, -1.35)
	get_parent().add_child(blocker)
	await get_tree().physics_frame
	var obstacle_start: Vector3 = player.global_position
	Input.action_press("move_forward")
	await get_tree().create_timer(0.35).timeout
	Input.action_release("move_forward")
	var obstacle_displacement := player.global_position.distance_to(obstacle_start)
	var hit_test_wall := false
	for collision_index in player.get_slide_collision_count():
		if player.get_slide_collision(collision_index).get_collider() == blocker:
			hit_test_wall = true
	print("OBSTACLE_TEST displacement=%.3f blocked=%s" % [obstacle_displacement, hit_test_wall])
	if not hit_test_wall or obstacle_displacement > 1.2:
		failures.append("player did not stop at the obstacle collider")
	# A real obstacle between the player and camera must still shorten the arm.
	blocker.global_position = player.global_position + Vector3(0, 0, 3)
	await get_tree().create_timer(0.35).timeout
	var wall_distance := player.spring_arm.get_hit_length()
	print("CAMERA_WALL distance=%.3f" % wall_distance)
	if wall_distance < 2.0 or wall_distance > 3.2:
		failures.append("camera failed to stop in front of the test wall")
	blocker.queue_free()
	await get_tree().create_timer(0.2).timeout
	var y_before := player.global_position.y
	Input.action_press("jump")
	await get_tree().create_timer(0.18).timeout
	Input.action_release("jump")
	var jump_height := player.global_position.y - y_before
	print("JUMP_TEST height=%.3f grounded=%s" % [jump_height, player.is_on_floor()])
	if jump_height < 0.35:
		failures.append("jump did not raise the player")
	var camera: Node3D = player.camera_pivot
	var yaw_before_drag := camera.rotation.y
	var pitch_before_drag := camera.rotation.x
	var mouse_press := InputEventMouseButton.new()
	mouse_press.button_index = MOUSE_BUTTON_LEFT
	mouse_press.pressed = true
	player._unhandled_input(mouse_press)
	var drag_motion := InputEventMouseMotion.new()
	drag_motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag_motion.relative = Vector2(120.0, -55.0)
	player._unhandled_input(drag_motion)
	var yaw_after_drag := camera.rotation.y
	var pitch_after_drag := camera.rotation.x
	if is_equal_approx(yaw_before_drag, yaw_after_drag) or is_equal_approx(pitch_before_drag, pitch_after_drag):
		failures.append("left-button drag did not rotate the camera")
	var mouse_release := InputEventMouseButton.new()
	mouse_release.button_index = MOUSE_BUTTON_LEFT
	mouse_release.pressed = false
	player._input(mouse_release)
	var released_yaw := camera.rotation.y
	var released_pitch := camera.rotation.x
	var free_motion := InputEventMouseMotion.new()
	free_motion.relative = Vector2(-180.0, 100.0)
	player._unhandled_input(free_motion)
	if not is_equal_approx(released_yaw, camera.rotation.y) or not is_equal_approx(released_pitch, camera.rotation.x):
		failures.append("camera rotated after the left button was released")
	player._unhandled_input(mouse_press)
	player.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	if player._camera_dragging:
		failures.append("camera drag state survived application focus loss")
	var zoom_before := player.spring_arm.spring_length
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	player._unhandled_input(wheel)
	if player.spring_arm.spring_length >= zoom_before:
		failures.append("mouse wheel did not zoom toward the player")
	await get_tree().create_timer(1.0).timeout
	if absf(player.global_position.y - 0.15) > 0.2:
		failures.append("player did not settle on terrain; final y=%.3f" % player.global_position.y)
	if player.anim_player == null:
		failures.append("hero AnimationPlayer is missing")
	else:
		for clip_name in ["Idle", "Walk", "Run"]:
			var clip_found := false
			for imported_name in player.anim_player.get_animation_list():
				if imported_name.to_lower() == clip_name.to_lower():
					clip_found = true
					if player.anim_player.get_animation(imported_name).loop_mode != Animation.LOOP_LINEAR:
						failures.append("%s clip is not set to loop" % clip_name)
			if not clip_found:
				failures.append("hero GLB is missing %s animation" % clip_name)
	var walk_positions: Array[float] = []
	Input.action_press("move_forward")
	for _sample in 14:
		await get_tree().create_timer(0.2).timeout
		walk_positions.append(player.anim_player.current_animation_position)
		if player.current_motion_state_name != "Walk" or player.anim_player.current_animation.to_lower() != "walk":
			failures.append("continuous movement did not stay in Walk state (%s/%s)" % [player.current_motion_state_name, player.anim_player.current_animation])
	Input.action_release("move_forward")
	var walk_cycles := _count_animation_wraps(walk_positions)
	print("ANIMATION_TEST state=Walk samples=%s wraps=%d" % [walk_positions, walk_cycles])
	if walk_cycles < 2:
		failures.append("Walk clip did not loop continuously")
	var run_positions: Array[float] = []
	player.global_position = Vector3(0, float(world.call("_terrain_height", 0.0, 14.0)) + 0.06, 14)
	player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	await get_tree().create_timer(0.5).timeout
	if not player.is_on_floor():
		failures.append("hero did not settle before the Run-cycle check")
	Input.action_press("move_forward")
	Input.action_press("run")
	for _sample in 14:
		await get_tree().create_timer(0.2).timeout
		run_positions.append(player.anim_player.current_animation_position)
		if player.current_motion_state_name != "Run" or player.anim_player.current_animation.to_lower() != "run":
			failures.append("continuous movement did not stay in Run state (%s/%s)" % [player.current_motion_state_name, player.anim_player.current_animation])
	Input.action_release("run")
	Input.action_release("move_forward")
	var run_cycles := _count_animation_wraps(run_positions)
	print("ANIMATION_TEST state=Run samples=%s wraps=%d" % [run_positions, run_cycles])
	if run_cycles < 2:
		failures.append("Run clip did not loop continuously")
	var companion := world.get_node_or_null("PixelCompanion") as PixelFollower
	if companion == null or companion.animator == null:
		failures.append("Pixel flight AnimationPlayer is missing")
	else:
		var flight_clip := companion.animator.get_animation("Fly")
		if flight_clip.loop_mode != Animation.LOOP_LINEAR or not companion.animator.is_playing():
			failures.append("Pixel Fly clip is not continuously looping")
		var desired_pixel_position := player.global_position + player.visual_root.global_basis * companion.follow_offset
		if companion.global_position.distance_to(desired_pixel_position) > 5.0:
			failures.append("Pixel did not remain close to the heroine")
	for quest_id in ["portal", "library", "robot", "forest", "loops", "while"]:
		var site := world.quest_sites.get(quest_id) as Area3D
		if site == null or site.get_child_count() == 0:
			failures.append("lesson location is missing or not interactable: " + quest_id)
	if failures.is_empty():
		print("PASS: WASD, jump, collisions, looping hero/Pixel animation, and all six lesson sites.")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error("FAIL: " + failure)
		get_tree().quit(1)

func _count_animation_wraps(samples: Array[float]) -> int:
	var wraps := 0
	for index in range(1, samples.size()):
		if samples[index] + 0.1 < samples[index - 1]:
			wraps += 1
	return wraps
