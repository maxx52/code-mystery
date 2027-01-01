extends SceneTree

func _init() -> void:
	var glb_path := "res://assets/models/kira_star.glb"
	var packed := load(glb_path) as PackedScene
	if packed == null:
		print("FAIL: Could not load kira_star.glb")
		quit(1)
		return
	var model := packed.instantiate() as Node3D
	if model == null:
		print("FAIL: Could not instantiate model")
		quit(1)
		return
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		print("FAIL: Skeleton3D not found")
		quit(1)
		return
	print("PASS: Skeleton3D found with %d bones" % skeleton.get_bone_count())
	var anim_player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player == null:
		print("FAIL: AnimationPlayer not found")
		quit(1)
		return
	var expected_anims := ["Idle", "Walk", "Run", "JumpStart", "JumpLoop", "Land", "Fall", "IdleLookAround", "IdleAdjustHair", "IdleMagic"]
	var found_count := 0
	for anim_name in expected_anims:
		for a in anim_player.get_animation_list():
			if a.to_lower() == anim_name.to_lower():
				found_count += 1
				print("PASS: Animation '%s' found" % anim_name)
				break
	if found_count < 10:
		print("FAIL: Only %d/10 animations found" % found_count)
		quit(1)
		return
	print("PASS: All 10 animations found")
	# Check animation tracks
	for anim_name in expected_anims:
		for a in anim_player.get_animation_list():
			if a.to_lower() == anim_name.to_lower():
				var anim := anim_player.get_animation(anim_name)
				var tracks := anim.get_track_count()
				if tracks == 0:
					print("FAIL: Animation '%s' has no tracks" % anim_name)
					quit(1)
					return
				print("PASS: Animation '%s' has %d tracks" % [anim_name, tracks])
				break
	print("PASS: All animations have tracks")
	print("ALL TESTS PASSED")
	quit(0)
