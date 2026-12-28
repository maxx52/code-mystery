extends MeshInstance3D
## Combine facade details in a single vertex-coloured mesh.
var relief := SurfaceTool.new()
var cube := BoxMesh.new().get_mesh_arrays()

func _finish() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.64
	relief.set_material(mat)
	mesh = relief.commit()
	relief = null
	cube.clear()

func _block(center: Vector3, size: Vector3, color: Color, angle := 0.0) -> void:
	var turn := Basis(Vector3.BACK, angle)
	relief.set_color(color)
	for i: int in cube[Mesh.ARRAY_INDEX]:
		relief.set_normal(turn * cube[Mesh.ARRAY_NORMAL][i])
		relief.set_uv(cube[Mesh.ARRAY_TEX_UV][i])
		relief.add_vertex(center + turn * (cube[Mesh.ARRAY_VERTEX][i] * size))
