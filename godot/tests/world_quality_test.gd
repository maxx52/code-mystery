extends Node

func run() -> void:
	var world := get_parent()
	var failures: Array[String] = []
	var deck := world.get_node("Starbridge Continuous Sloped Deck") as MeshInstance3D
	var arrays := deck.mesh.surface_get_arrays(0)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var old_order := SurfaceTool.new()
	old_order.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex in [Vector3.ZERO, Vector3.BACK, Vector3.RIGHT]:
		old_order.add_vertex(vertex)
	old_order.generate_normals()
	var old_normals: PackedVector3Array = old_order.commit().surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	print("BRIDGE normals previous=%s current=%s UV=%d" % [old_normals[0], normals[0], uv.size()])
	if old_normals[0].y > -0.95 or normals.is_empty() or uv.size() != normals.size():
		failures.append("bridge diagnosis or mesh attributes are invalid")
	for normal in normals:
		if normal.y < 0.75:
			failures.append("bridge has a back-facing top triangle")
			break
	if not deck.material_override.albedo_texture or not world.has_node("Starbridge Stone Fascia"):
		failures.append("bridge texture or stone sides missing")
	var expected_artifacts := ["portal", "library", "robot", "forest", "loops", "while", "alchemy", "arrays", "functions", "function-parameters", "creature-sanctuary", "magic-library"]
	var checked_artifacts := 0
	for id in expected_artifacts:
		var artifact: Node3D = world.lesson_artifacts.get(id)
		if artifact == null or artifact.model.find_children("*", "MeshInstance3D", true, false).is_empty():
			failures.append("missing Blender model for %s" % id)
			continue
		checked_artifacts += 1
		artifact.nearby = true
		artifact.call("_process", 0.5)
		if not artifact.sparks[0].visible:
			failures.append("proximity response missing for %s" % id)
	if world.lesson_artifacts.size() != expected_artifacts.size():
		failures.append("expected ten lesson artifacts, found %d" % world.lesson_artifacts.size())
	var fitted_doors := 0
	var benches := 0
	for child in world.get_children():
		if str(child.name).begins_with("Courtyard Bench"):
			benches += 1
			for mesh: MeshInstance3D in child.find_children("*", "MeshInstance3D", false, false):
				var bounds: Vector3 = mesh.mesh.get_aabb().size
				var matches_collider := child.get_children().any(func(part: Node) -> bool:
					if not part is CollisionShape3D or not part.position.is_equal_approx(mesh.position):
						return false
					var shape := part.shape as BoxShape3D
					return shape != null and shape.size.is_equal_approx(bounds)
				)
				if not matches_collider:
					failures.append("bench mesh and collider differ")
				if str(mesh.name).begins_with("Foot") and bounds.y > 0.0:
					var contacts := world.find_children("Bench Rest Paving*", "MeshInstance3D", false, false)
					var bottom: Vector3 = mesh.global_position - Vector3.UP * bounds.y / 2.0
					if not contacts.any(func(pad: MeshInstance3D) -> bool:
						var paving := pad.global_transform * pad.get_aabb()
						var horizontal := Vector2(bottom.x, bottom.z).distance_to(Vector2(paving.get_center().x, paving.get_center().z))
						return horizontal < 1.45 and absf(bottom.y - paving.position.y) < 0.001
					):
						failures.append("bench foot does not meet the paving")
			var point := Vector2(child.position.x, child.position.z)
			if world._near_lesson_or_route(point, 0.0, 3.2):
				failures.append("bench footprint is too close to a route")
		var door_meshes := child.find_children("Door_8_Round", "MeshInstance3D", true, false)
		door_meshes.append_array(child.find_children("Door_2_Round", "MeshInstance3D", true, false))
		for mesh: MeshInstance3D in door_meshes:
			fitted_doors += 1
			var center := (mesh.global_transform * mesh.get_aabb()).get_center()
			if absf(center.x - roundf(center.x / 30.0) * 30.0) > 0.025:
				failures.append("imported door mesh is off its stair/opening axis at %s" % center)
	if benches != 2 or fitted_doors != 3:
		failures.append("expected two benches and three fitted doors, got %d and %d" % [benches, fitted_doors])
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PASS: bridge top face and texture, bench footprints, aligned imported doors and %d interactive artifacts" % checked_artifacts)
	get_tree().quit(int(not failures.is_empty()))

