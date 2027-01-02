extends Node3D

var p: AcademyPlayer
var failures := 0
var landings := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func check_cycles(label: String, speed: float) -> void:
	var previous := p.animation_position()
	var loops := 0
	var continuous := true
	for i in 145:
		await frames(1)
		var current := p.animation_position()
		if current < previous:
			loops += 1
		continuous = continuous and p.active_animation == label and p.gait.active and absf(p.gait.get("parameters/blend_position") - speed) < 0.05
		previous = current
	check(continuous and loops >= 2, label + " continuous cycles")

func platform(y: float, z: float, depth: float) -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 1, depth)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, y - 0.5, z)
	add_child(floor_body)

func check_classic_pose() -> void:
	var model := p._current_character_model()
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	for side in ["Left", "Right"]:
		var wrist := skeleton.get_bone_global_pose(skeleton.find_bone(side + "Hand")).origin
		check(absf(wrist.x) > 0.43 and absf(wrist.x) < 0.59 and wrist.y < 1.12, side + " relaxed wrist")
	var part := model.find_child("geometry_0", true, false) as MeshInstance3D
	var arrays := part.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var valid := true
	var eyes := [false, false]
	for i in vertices.size():
		var vertex := vertices[i]
		if absf(vertex.x) > 0.8 and vertex.y > 0.95:
			for k in range(i * 4, i * 4 + 4):
				var joint := str(part.skin.get_bind_name(joints[k]))
				if joint.begins_with("Left" if vertex.x > 0 else "Right"):
					valid = false
		var point := colors[i]
		if point.b > 0.16 and point.b < 0.22 and absf(point.g - 0.5) < 0.03 and absf(absf(point.r - 0.5) - 0.076) < 0.03:
			eyes[int(point.r > 0.5)] = true
	check(valid, "hand weights stay on the same side")
	check(eyes.all(func(value): return value), "portrait coordinates cover both eyes before harmonizing")
	MaterialHarmonizer.harmonize_tree(model)
	var harmonized_part := model.find_child("geometry_0", true, false) as MeshInstance3D
	var harmonized_colors: PackedColorArray = harmonized_part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var harmonized_eyes := [false, false]
	for point in harmonized_colors:
		if point.b > 0.16 and point.b < 0.22 and absf(point.g - 0.5) < 0.03 and absf(absf(point.r - 0.5) - 0.076) < 0.03:
			harmonized_eyes[int(point.r > 0.5)] = true
	check(harmonized_part.material_override is ShaderMaterial, "custom Kira shader remains assigned after harmonizing")
	check(harmonized_eyes.all(func(value): return value), "Kira portrait vertex COLOR survives world harmonizing")
	# Verify actual skinned vertices, not only the two wrist pivots.
	var skin_matrices: Array[Transform3D] = []
	for b in part.skin.get_bind_count():
		var bone := skeleton.find_bone(part.skin.get_bind_name(b))
		skin_matrices.append(skeleton.get_bone_global_pose(bone) * part.skin.get_bind_pose(b))
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	for side in [-1, 1]:
		var center := Vector3.ZERO
		var count := 0
		for i in vertices.size():
			if vertices[i].x * side < 0.84 or vertices[i].y < 0.95:
				continue
			for k in range(i * 4, i * 4 + 4):
				center += (skin_matrices[joints[k]] * vertices[i]) * weights[k]
			count += 1
		center /= maxf(count, 1)
		print("SKIN hand ", side, " ", center, " vertices ", count)
		check(count > 30 and absf(center.x) > 0.42 and absf(center.x) < 0.61 and center.y < 0.99, "relaxed hand surface " + str(side))

func _ready() -> void:
	platform(0, 0, 240)
	platform(2, 20, 4)
	p = preload("res://scenes/characters/player.tscn").instantiate()
	add_child(p)
	p.set_beta_character(false, false)
	p.state_anim_player.animation_started.connect(func(clip):
		if clip == &"Land": landings += 1)
	await frames(20)
	check(p.is_on_floor() and p.gait.active, "ground idle")
	check_classic_pose()
	p._next_idle_time = 0.05
	await frames(6)
	check(p.action_animation in p._idle_animations, "automatic gesture")
	p._cancel_idle()
	for clip in ["IdleLookAround", "IdleAdjustHair", "IdleMagic"]:
		p.play_character_action(clip)
		await frames(75)
		check(p.anim_player.is_playing() and p.action_animation == clip and not p.gait.active, clip)
		if clip == "IdleMagic":
			check(p.magic_star.is_visible_in_tree() and p.magic_star.scale.x > 0.8, "visible star")
			var anchor := p.magic_star.get_parent() as BoneAttachment3D
			var skel := anchor.get_parent() as Skeleton3D
			check(anchor.bone_name == &"RightHand" and anchor.transform.is_equal_approx(skel.get_bone_global_pose(skel.find_bone("RightHand"))), "hand attachment")
		await frames(118)
		check(p.gait.active and p.action_animation.is_empty() and not p.magic_star.visible, "return to idle")
	p.play_character_action("IdleMagic")
	await frames(50)
	GodotVueBridge.modal_changed.emit(true)
	check(not p.magic_star.visible and p.action_animation.is_empty(), "modal interrupts magic")
	GodotVueBridge.modal_changed.emit(false)
	p.play_character_action("IdleMagic")
	await frames(40)
	Input.action_press("move_forward")
	await frames(14)
	check(p.gait.active and p.active_animation == "Walk" and not p.magic_star.visible, "walk interrupts magic")
	var sk := p.find_child("Skeleton3D", true, false) as Skeleton3D
	var arm := sk.find_bone("RightArm")
	var before := sk.get_bone_pose_rotation(arm)
	var position_before := p.animation_position()
	var leg := sk.find_bone("RightThigh")
	var leg_before := sk.get_bone_pose_rotation(leg)
	await frames(17)
	check(p.animation_position() > position_before and leg_before.angle_to(sk.get_bone_pose_rotation(leg)) > 0.02, "walk advances and moves leg")
	check(before.angle_to(sk.get_bone_pose_rotation(arm)) > 0.02, "walk moves arm")
	await check_cycles("Walk", p.walk_speed)
	Input.action_press("run")
	await frames(15)
	check(p.active_animation == "Run" and p.gait.active, "run")
	before = sk.get_bone_pose_rotation(arm)
	await frames(11)
	check(before.angle_to(sk.get_bone_pose_rotation(arm)) > 0.02 and p.animation_position() > 0, "running pose")
	await check_cycles("Run", p.run_speed)
	Input.action_release("run")
	Input.action_release("move_forward")
	await frames(28)
	check(p.active_animation == "Idle", "stop")
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	check(p.active_animation == "JumpStart", "jump start")
	await frames(22)
	check(p.active_animation == "JumpLoop", "jump loop")
	await frames(14)
	check(p.active_animation == "Fall", "fall")
	await frames(50)
	check(landings == 1 and p.gait.active, "single landing")
	p.position = Vector3(0, 2.01, 20)
	await frames(15)
	Input.action_press("move_forward")
	await frames(49)
	check(p.active_animation == "Fall" and not p.is_on_floor(), "walk off ledge")
	Input.action_release("move_forward")
	await frames(60)
	check(landings == 2 and p.is_on_floor(), "land below ledge")
	p.play_character_action("IdleMagic")
	await frames(40)
	p.set_beta_character(true, false)
	await frames(10)
	check(p.gait.active and p.magic_star == null, "beta")
	p.set_beta_character(false, false)
	await frames(10)
	check(p.gait.active and is_instance_valid(p.magic_star) and not p.magic_star.visible, "classic")
	check_classic_pose()
	var directions := [["move_forward"], ["move_left"], ["move_back"], ["move_right"], ["move_forward", "move_left"], ["move_forward", "move_right"], ["move_back", "move_left"], ["move_back", "move_right"]]
	for actions: Array in directions:
		var before_position := p.global_position
		for action: String in actions: Input.action_press(action)
		await frames(14)
		for action: String in actions: Input.action_release(action)
		await frames(4)
		check(Vector2(p.global_position.x - before_position.x, p.global_position.z - before_position.z).length() > 0.15, "direction moves: " + str(actions))
	p._cancel_idle()
	p._next_idle_time = 0.35
	var was_a_pose := false
	var idle_skeleton := p._current_character_model().find_child("Skeleton3D", true, false) as Skeleton3D
	for _frame in 1800:
		await frames(1)
		var left_wrist := idle_skeleton.get_bone_global_pose(idle_skeleton.find_bone("LeftHand")).origin
		var right_wrist := idle_skeleton.get_bone_global_pose(idle_skeleton.find_bone("RightHand")).origin
		if left_wrist.y > 1.25 and right_wrist.y > 1.25 and absf(left_wrist.x) > 0.65 and absf(right_wrist.x) > 0.65:
			was_a_pose = true
	check(not was_a_pose, "no A-pose during 30 seconds of idle and gestures")
	var companion := preload("res://scenes/characters/pixel.tscn").instantiate() as PixelFollower
	add_child(companion)
	companion.follow_target = p
	companion.global_position = p.global_position + Vector3(0, 2, 6)
	await frames(360)
	var rest_distance := companion.global_position.distance_to(p.global_position)
	check(rest_distance < 2.5, "Pixel returns to normal 1–2m shoulder orbit")
	var peak_distance := rest_distance
	Input.action_press("move_forward")
	Input.action_press("run")
	for _frame in 90:
		await frames(1)
		peak_distance = maxf(peak_distance, companion.global_position.distance_to(p.global_position))
	Input.action_release("move_forward")
	Input.action_release("run")
	await frames(120)
	var recovery_distance := companion.global_position.distance_to(p.global_position)
	check(peak_distance < 4.5 and recovery_distance < 2.5, "Pixel catches up smoothly after a fast run")
	get_tree().quit(1 if failures else 0)
