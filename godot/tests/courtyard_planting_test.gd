extends SceneTree

# Compare plant footprints against the actual projected paving triangles, not
# the placement helper, so the test catches discrepancies in both directions.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world: Node3D = load("res://scenes/world/academy_redesign.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var paving: Array = []
	for node in world.get_children():
		if node is MeshInstance3D and (str(node.name).begins_with("Winding Cobble Path Ribbon") or str(node.name).begins_with("Academy Court Continuous Paving") or str(node.name).begins_with("Bench Rest Paving")):
			var verts: PackedVector3Array = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var raw_indices = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
			var indices: PackedInt32Array = raw_indices if raw_indices != null else PackedInt32Array()
			var count: int = indices.size() if not indices.is_empty() else verts.size()
			for i in range(0, count, 3):
				var tri: Array[Vector2] = []
				for j in range(3):
					var vertex: Vector3 = node.transform * verts[indices[i + j] if not indices.is_empty() else i + j]
					tri.append(Vector2(vertex.x, vertex.z))
				paving.append(tri)
	var checked := 0
	var trunks := {}
	var failures: Array[String] = []
	for node in world.get_children():
		if not node is MultiMeshInstance3D:
			continue
		var tree := str(node.name).begins_with("Batch_CommonTree_1_") or str(node.name).begins_with("Batch_CherryBlossom_3_")
		for placement: Transform3D in node.get_meta("planting_positions", []):
			var pos: Vector3 = placement.origin
			if absf(pos.x) > 18.0 or pos.z < -10.0 or pos.z > 21.0:
				continue
			checked += 1
			if tree:
				trunks[pos] = true
			var point := Vector2(pos.x, pos.z)
			for tri: Array in paving:
				if Geometry2D.is_point_in_polygon(point, PackedVector2Array(tri)):
					failures.append("plant center on paving: %s" % point)
					break
				var too_close := false
				for edge in range(3):
					var closest := Geometry2D.get_closest_point_to_segment(point, tri[edge], tri[(edge + 1) % 3])
					if point.distance_to(closest) < (0.95 if tree else 0.25):
						too_close = true
						break
				if too_close:
					failures.append("plant too close to paving: %s" % point)
					break
	# Check the combined garden including leaves and petals against future routes.
	var garden := world.get_node("Star Garden") as MeshInstance3D
	var cells := {}
	for vertex: Vector3 in garden.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var position := garden.transform * vertex
		cells[Vector2(position.x, position.z).snapped(Vector2(.12, .12))] = true
	for cell: Vector2 in cells:
		if world._near_courtyard_paving(cell, .085):
			failures.append("garden reaches paving near %s" % cell)
			break
	if trunks.size() < 6 or paving.is_empty():
		failures.append("missing courtyard trees or paving")
	if checked == trunks.size():
		failures.append("no courtyard planting was tested")
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PASS: %d courtyard plants clear of actual paving triangles" % checked)
	quit(int(not failures.is_empty()))
