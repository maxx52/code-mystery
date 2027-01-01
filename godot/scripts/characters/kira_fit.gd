extends RefCounted

# Classic Kira only. Keep the imported mesh shared and untouched.
static func prepare(part: MeshInstance3D) -> void:
	var source := part.mesh as ArrayMesh
	if not source or not part.skin or source.get_surface_count() != 1 or source.get_blend_shape_count():
		return
	var binds := {}
	for i in part.skin.get_bind_count():
		binds[str(part.skin.get_bind_name(i))] = i
	if not binds.has("RightHand") or not binds.has("LeftHand"):
		return
	var arrays := source.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	if bones.size() != points.size() * 4:
		return
	var face := PackedColorArray()
	face.resize(points.size())
	for i in points.size():
		var p := points[i]
		# The export weights both hands to LeftThumb, LeftIndex and LeftMiddle.
		if absf(p.x) > 0.60 and p.y > 0.95:
			for k in range(i * 4, i * 4 + 4):
				var name := str(part.skin.get_bind_name(bones[k]))
				var wrong_side := (p.x > 0 and name.begins_with("Left")) or (p.x < 0 and name.begins_with("Right"))
				if wrong_side:
					var target_side := "Right" if p.x > 0 else "Left"
					var opposite_prefix := "Left" if p.x > 0 else "Right"
					var same_anatomical_bone := target_side + name.trim_prefix(opposite_prefix)
					var fallback := target_side + "Hand"
					bones[k] = int(binds.get(same_anatomical_bone, binds[fallback]))
		# A smooth lift at the tip of the fringe. Keep the forehead fixed.
		var fringe := smoothstep(0.222, 0.255, p.z) * (1.0 - smoothstep(0.035, 0.14, absf(p.x + 0.078)))
		fringe *= smoothstep(1.86, 1.97, p.y) * (1.0 - smoothstep(2.0, 2.16, p.y))
		points[i] += Vector3(-0.012, 0.041, 0) * fringe
		# Continuous bind-space coordinates across the eye's two UV islands.
		face[i] = Color(clampf(p.x + 0.5, 0, 1), clampf(p.y - 1.47, 0, 1), clampf(p.z, 0, 1), 1)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_COLOR] = face
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	fitted.surface_set_material(0, source.surface_get_material(0))
	part.mesh = fitted
