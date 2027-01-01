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
	var skinned_mesh := model.find_child("geometry_0", true, false) as MeshInstance3D
	if skinned_mesh == null or skinned_mesh.mesh == null:
		print("FAIL: skinned body mesh missing")
		model.free()
		quit(1)
		return
	preload("res://scripts/characters/kira_fit.gd").prepare(skinned_mesh)
	var mesh_arrays := skinned_mesh.mesh.surface_get_arrays(0)
	var vertex_bones: PackedInt32Array = mesh_arrays[Mesh.ARRAY_BONES]
	var vertex_weights: PackedFloat32Array = mesh_arrays[Mesh.ARRAY_WEIGHTS]
	var vertex_count: int = mesh_arrays[Mesh.ARRAY_VERTEX].size()
	var used_bones := {}
	var normalized := true
	var indices_valid := vertex_bones.size() == vertex_count * 4 and vertex_weights.size() == vertex_count * 4
	for vertex in vertex_count:
		var weight_sum := 0.0
		for slot in 4:
			var at := vertex * 4 + slot
			var weight := vertex_weights[at]
			weight_sum += weight
			if weight > 0.0001:
				var bone := vertex_bones[at]
				indices_valid = indices_valid and bone >= 0 and bone < skeleton.get_bone_count()
				used_bones[bone] = true
		if weight_sum > 0.001 and absf(weight_sum - 1.0) > 0.025:
			normalized = false
	var unused_bones: Array[String] = []
	for bone_index in skeleton.get_bone_count():
		if not used_bones.has(bone_index): unused_bones.append(skeleton.get_bone_name(bone_index))
	print("KIRA_SKIN used_bones=%d/%d vertices=%d normalized=%s indices_valid=%s unused=%s" % [used_bones.size(), skeleton.get_bone_count(), vertex_count, normalized, indices_valid, str(unused_bones)])
	var permitted_unweighted_fingers := ["LeftPinky", "LeftRing", "RightIndex", "RightMiddle", "RightPinky", "RightRing", "RightThumb"]
	var unweighted_non_finger: Array[String] = []
	for bone_name in unused_bones:
		if not permitted_unweighted_fingers.has(bone_name): unweighted_non_finger.append(bone_name)
	if not normalized or not indices_valid or not unweighted_non_finger.is_empty():
		print("FAIL: invalid indices, unnormalized weights or unweighted body bones %s" % str(unweighted_non_finger))
		model.free()
		quit(1)
		return
	print("PASS: %d/%d body/finger bones have valid normalized influences" % [used_bones.size(), skeleton.get_bone_count()])
	if not unused_bones.is_empty():
		print("PARTIAL: unused finger controls have no mesh weight groups: %s" % str(unused_bones))
	model.free()
	quit(0)
