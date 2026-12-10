extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world = load("res://scenes/world/academy_redesign.tscn").instantiate()
	root.add_child(world)
	await create_timer(0.5).timeout
	var player: CharacterBody3D = world.player
	player.camera_pivot.rotation = Vector3.ZERO
	player.global_position = Vector3(0, world._terrain_height(0, 11) + 0.1, 11)
	player.velocity = Vector3.ZERO
	await create_timer(0.5).timeout
	var before: Vector3 = player.global_position
	Input.action_press("move_forward")
	await create_timer(1.3).timeout
	Input.action_release("move_forward")
	await create_timer(0.15).timeout
	var middle: Vector3 = player.global_position
	Input.action_press("move_back")
	await create_timer(1.3).timeout
	Input.action_release("move_back")
	var after: Vector3 = player.global_position
	print("PLAZA_SEAM before=%s middle=%s after=%s" % [before, middle, after])
	if before.z - middle.z < 3.0 or after.z - middle.z < 3.0:
		printerr("FAIL plaza crossing both directions")
		quit(1)
		return
	print("PASS plaza crossing both directions")
	quit(0)
