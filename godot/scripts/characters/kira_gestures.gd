extends RefCounted

# Preserve imported curves and rest orientations. Only synthesize missing clips.
static func install(player: AnimationPlayer) -> void:
	var library := player.get_animation_library("")
	if not library or not library.has_animation("Idle"):
		return
	# Imported clips are shared across instances. Never bake another shoulder
	# offset into a previously generated Idle after a costume switch.
	var local := AnimationLibrary.new()
	for label in library.get_animation_list():
		local.add_animation(label, library.get_animation(label).duplicate(true))
	player.remove_animation_library("")
	player.add_animation_library("", local)
	library = local
	_restore_cycles(library)
	var poses := {
		"IdleLookAround": {"Head": Vector3(-5, 32, 3), "Hips": Vector3(0, 5, 0)},
		"IdleAdjustHair": {"Head": Vector3(4, -7, -8), "RightArm": Vector3(-48, 0, 49), "RightForearm": Vector3(-85, 12, 32), "RightHand": Vector3(10, -5, -12)},
		"IdleMagic": {"Head": Vector3(13, 14, 0), "RightArm": Vector3(-30, 0, 26), "RightForearm": Vector3(-45, -8, 0), "RightHand": Vector3(12, 0, 0)},
		"Fall": {"LeftArm": Vector3(-21, 0, -13), "RightArm": Vector3(15, 0, 11), "Head": Vector3(12, 0, 0)}
	}
	for name in poses:
		if library.has_animation(name):
			continue
		var clip := library.get_animation("Idle").duplicate(true) as Animation
		clip.resource_name = name
		for i in clip.get_track_count():
			if clip.track_get_type(i) != Animation.TYPE_ROTATION_3D:
				continue
			var bone := str(clip.track_get_path(i).get_concatenated_subnames())
			if not poses[name].has(bone):
				continue
			var angles: Vector3 = poses[name][bone]
			var rest: Quaternion = clip.track_get_key_value(i, 0)
			while clip.track_get_key_count(i):
				clip.track_remove_key(i, 0)
			for k in 25:
				var t := k / 24.0
				var weight := smoothstep(0.0, 0.36, t) * (1.0 - smoothstep(0.68, 1.0, t))
				if name == "IdleLookAround":
					weight = sin(TAU * t) * sin(PI * t)
				elif name == "Fall":
					weight = 0.9 + 0.1 * sin(TAU * t)
				clip.rotation_track_insert_key(i, t * clip.length, rest * Quaternion.from_euler(angles * (PI / 180.0) * weight))
		library.add_animation(name, clip)

# The current export has constant rotation tracks. Leave authored motion intact.
static func _restore_cycles(library: AnimationLibrary) -> void:
	for label in ["Idle", "Walk", "Run", "JumpStart", "JumpLoop", "Land"]:
		if not library.has_animation(label):
			continue
		var clip := library.get_animation(label)
		var running: bool = label == "Run"
		for i in clip.get_track_count():
			if clip.track_get_type(i) != Animation.TYPE_ROTATION_3D or clip.track_get_key_count(i) == 0:
				continue
			var bone := str(clip.track_get_path(i).get_concatenated_subnames())
			var rest: Quaternion = clip.track_get_key_value(i, 0)
			var animated := false
			for key in range(1, clip.track_get_key_count(i)):
				if rest.angle_to(clip.track_get_key_value(i, key)) > 0.003:
					animated = true
					break
			if animated:
				continue
			var side := -1.0 if bone.begins_with("Left") else 1.0
			var angles: Array[Vector3] = []
			for k in 33:
				var phase := TAU * k / 32.0
				var swing := side * cos(phase)
				var pose := Vector3.ZERO
				if label in ["JumpStart","JumpLoop","Land"]:
					# Only fill constant arm tracks in the imported ballistic clips.
					if bone.ends_with("Arm"):
						pose.z = -side * (27.0 if label == "Land" else 24.0)
						pose.x = -12.0 if label == "Land" else side * 22.0
					elif bone.ends_with("Forearm"):
						pose.x = -38.0
					else:
						break
				elif bone.ends_with("Arm"):
					# Hands down by the sides (relaxed), never spread in an A-pose.
					pose.z = -side * (35.0 + (0.7 * sin(phase) if label == "Idle" else 0.0))
					pose.x = -5.0 if label == "Idle" else -swing * (32.0 if running else 20.0)
					pose.y = 0.0
				elif bone.ends_with("Forearm"):
					pose.z = side * 0.5
					pose.x = -32.0 if label == "Idle" else -(48.0 if running else 23.0) - 7.0 * swing
				elif label == "Idle":
					if bone == "Head": pose.x = 1.6 * sin(phase)
					if bone == "Hips": pose.z = 0.8 * sin(phase)
				elif bone == "Hips":
					pose = Vector3(-7.0 if running else -2.0, 5.0 * swing, 2.8 * sin(phase))
				elif bone == "Skirt":
					pose.x = 4.0 * sin(2.0 * phase)
				elif bone == "Spine":
					pose.y = -4.0 * cos(phase)
				else:
					break
				angles.append(pose)
			if angles.is_empty():
				continue
			while clip.track_get_key_count(i):
				clip.track_remove_key(i, 0)
			clip.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
			for k in angles.size():
				clip.rotation_track_insert_key(i, clip.length * k / 32.0, rest * Quaternion.from_euler(angles[k] * (PI / 180.0)))

static func make_star(skeleton: Skeleton3D) -> MeshInstance3D:
	var anchor := BoneAttachment3D.new()
	anchor.name = "MagicAttachment"
	skeleton.add_child(anchor)
	anchor.bone_name = "RightHand"
	var star := MeshInstance3D.new()
	star.name = "MagicStar"
	anchor.add_child(star)
	star.position = Vector3(0, 0.15, 0.04)
	star.hide()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a := Vector3.UP.rotated(Vector3.BACK, i * TAU / 10) * (0.11 if i % 2 == 0 else 0.047)
		var b := Vector3.UP.rotated(Vector3.BACK, (i+1) * TAU / 10) * (0.047 if i % 2 == 0 else 0.11)
		for side in [-1, 1]:
			surface.set_color(Color("fff7bd"))
			surface.add_vertex(Vector3(0, 0, 0.032 * side))
			surface.set_color(Color("ffb73a") if i % 2 else Color("50f6ed"))
			surface.add_vertex(a)
			surface.add_vertex(b)
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.set_material(mat)
	star.mesh = surface.commit()
	var mote := SphereMesh.new()
	mote.radius = 0.009
	mote.height = 0.018
	mote.radial_segments = 6
	mote.rings = 3
	mote.material = mat
	for i in 6:
		var spark := MeshInstance3D.new()
		spark.mesh = mote
		star.add_child(spark)
	return star
