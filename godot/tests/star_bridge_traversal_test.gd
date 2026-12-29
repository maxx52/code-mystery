extends Node

# A repeating idle timer rounds each 100 ms interval up to the next render
# frame. Over 55 intervals that can carry the test far beyond the bank.
func _advance_tenth() -> void:
	for tick in roundi(Engine.physics_ticks_per_second / 10.0):
		await get_tree().physics_frame

func run(player: AcademyPlayer) -> void:
	await get_tree().process_frame
	var world := get_parent()
	# In-memory prerequisites for this location, never written to disk.
	ProgressStore.done.assign(ProgressStore.LESSON_ORDER.slice(0,ProgressStore.LESSON_ORDER.find("loops")))
	world._refresh_unlocks()
	var failures: Array[String] = []
	var center: Vector3 = world.QUEST_POSITIONS["loops"]
	var deck := world.get_node_or_null("Starbridge Continuous Sloped Deck") as MeshInstance3D
	var deck_body := world.get_node_or_null("Starbridge Continuous Walkable Collision") as StaticBody3D
	var rail_body := world.get_node_or_null("Starbridge Balustrade Collision") as StaticBody3D
	if deck == null or deck.mesh == null:
		failures.append("continuous bridge deck mesh is missing")
	if deck_body == null or deck_body.get_child_count() != 80:
		failures.append("continuous bridge collision body is missing")
	if rail_body == null or rail_body.get_child_count() < 60:
		failures.append("bridge balustrade colliders are missing")
	if str(world.quest_sites["loops"].get_meta("quest_id")) != "loops":
		failures.append("the existing Star Bridge lesson ID changed")
	for x in [center.x - 8.1, center.x, center.x + 8.1]:
		var surface_y: float = world._bridge_deck_height(x, center.z)
		var left_y: float = world._bridge_deck_height(x, center.z - 1.0)
		var right_y: float = world._bridge_deck_height(x, center.z + 1.0)
		if not is_finite(surface_y) or absf(left_y - right_y) > 0.02:
			failures.append("deck surface is discontinuous across its width at x=%.2f" % x)
	var previous_height: float = world._bridge_deck_height(center.x - 10.1, center.z)
	for sample in range(1, 202):
		var x := center.x - 10.1 + float(sample) * 0.1
		var current_height: float = world._bridge_deck_height(x, center.z)
		if absf(current_height - previous_height) > 0.08:
			failures.append("bridge ramp has a height step near x=%.2f" % x)
			break
		previous_height = current_height
	var original_yaw := player.camera_pivot.rotation.y
	var original_position := player.global_position
	player.camera_pivot.rotation.y = 0.0
	player.global_position = Vector3(0.0, world._terrain_height(0.0, 14.0) + 0.06, 14.0)
	player.camera_pivot.global_position = player.global_position + Vector3(0, 1.52, 0)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.35).timeout
	if not player.is_on_floor():
		failures.append("character could not stand at the Academy approach")
	# Walk on foot from the normal spawn area to the west bridge ramp.
	Input.action_press("move_back")
	for _frame in 20:
		await _advance_tenth()
	Input.action_release("move_back")
	Input.action_press("move_right")
	for _frame in 44:
		await _advance_tenth()
	Input.action_release("move_right")
	Input.action_press("move_right")
	for _frame in 10:
		await _advance_tenth()
	Input.action_release("move_right")
	var approach_position: Vector3 = player.global_position
	print("BRIDGE_APPROACH position=%s grounded=%s" % [approach_position, player.is_on_floor()])
	if approach_position.x < center.x - 12.1 or absf(approach_position.z - center.z) > 2.0:
		failures.append("character did not reach the west ramp on foot")
	var start_x: float = player.global_position.x
	var minimum_y := player.global_position.y
	var airborne_samples := 0
	Input.action_press("move_right")
	for _frame in 55:
		await _advance_tenth()
		minimum_y = minf(minimum_y, player.global_position.y)
		if not player.is_on_floor(): airborne_samples += 1
	Input.action_release("move_right")
	var far_bank_x: float = player.global_position.x
	print("BRIDGE_WALK_CROSS start_x=%.2f far_x=%.2f position=%s velocity=%s minimum_y=%.2f" % [start_x, far_bank_x, player.global_position, player.velocity, minimum_y])
	for collision_index in player.get_slide_collision_count():
		var collision := player.get_slide_collision(collision_index)
		print("BRIDGE_COLLISION collider=%s normal=%s" % [collision.get_collider().name, collision.get_normal()])
	if far_bank_x < center.x + 10.0:
		failures.append("walk did not reach the opposite bank without jumping")
	if minimum_y < -0.5:
		failures.append("character fell below the bridge deck during the crossing")
	if airborne_samples > 2:
		failures.append("character lost ground contact during the bridge crossing (%d samples)" % airborne_samples)
	var returned_minimum_y := player.global_position.y
	Input.action_press("move_left")
	for _frame in 70:
		await _advance_tenth()
		returned_minimum_y = minf(returned_minimum_y, player.global_position.y)
	Input.action_release("move_left")
	var return_x: float = player.global_position.x
	print("BRIDGE_WALK_RETURN x=%.2f minimum_y=%.2f" % [return_x, returned_minimum_y])
	if return_x > center.x - 9.5 or returned_minimum_y < -0.5:
		failures.append("walk did not return across the bridge safely")
	Input.action_press("run")
	Input.action_press("move_right")
	for _frame in 50:
		await _advance_tenth()
	Input.action_release("move_right")
	Input.action_release("run")
	var run_far_x: float = player.global_position.x
	print("BRIDGE_RUN_CROSS x=%.2f" % run_far_x)
	if run_far_x < center.x + 9.5:
		failures.append("run did not cross the bridge to the other bank")
	player.global_position = Vector3(center.x, world._bridge_deck_height(center.x, center.z) + 0.08, center.z)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.5).timeout
	if str(world.nearby_site) != "loops":
		failures.append("the Star Bridge lesson trigger was not reachable on the deck")
	var requested_quests: Array[String] = []
	var progress_before: Array = ProgressStore.done.duplicate()
	var callback := func(quest_id: String) -> void:
		requested_quests.append(quest_id)
	GodotVueBridge.quest_requested.connect(callback)
	var interact_key := InputEventKey.new()
	interact_key.keycode = KEY_E
	interact_key.physical_keycode = KEY_E
	interact_key.pressed = true
	print("BRIDGE_INTERACT key_action=%s nearby=%s" % [interact_key.is_action_pressed("interact"), world.nearby_site])
	player._unhandled_input(interact_key)
	if not requested_quests.has("loops"):
		failures.append("E did not request the existing loops lesson")
	if ProgressStore.done != progress_before:
		failures.append("opening the lesson unexpectedly changed saved progress")
	GodotVueBridge.quest_requested.disconnect(callback)
	player.global_position = original_position
	player.velocity = Vector3.ZERO
	player.camera_pivot.rotation.y = original_yaw
	if failures.is_empty():
		print("PASS: Star Bridge approach, walk across and back, run across, fall protection, and existing loops lesson interaction.")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error("FAIL: " + failure)
		get_tree().quit(1)
