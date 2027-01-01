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
	if skeleton.get_bone_count() < 29:
		print("FAIL: incomplete skeleton")
		model.free()
		quit(1)
		return
	for label in expected_anims.slice(0, 6):
		if not anim_player.has_animation(label):
			print("FAIL: missing imported clip ", label)
			model.free()
			quit(1)
			return
	print("Imported clips: ", anim_player.get_animation_list())
	preload("res://scripts/characters/kira_gestures.gd").install(anim_player)
	for label in expected_anims:
		if not anim_player.has_animation(label) or anim_player.get_animation(label).get_track_count() == 0:
			print("FAIL: missing or empty runtime clip ", label)
			model.free()
			quit(1)
			return
	print("PASS: all ten runtime clips have tracks")
	model.free()
	quit(0)
