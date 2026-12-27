extends MeshInstance3D
## Soft contact patches share one transparent surface on all profiles.
var surface := SurfaceTool.new()

func build(benches: Array, fountain: Vector3, portal: Vector3) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for seat: Vector3 in benches:
		_patch(seat, Vector2(1.33, 0.69), 0.45)
		for x: float in [-0.7, 0.7]:
			_patch(seat + Vector3.RIGHT * x, Vector2(0.35, 0.55), 0.42)
	_patch(fountain, Vector2(2.6, 2.6), 0.82, 0.68)
	for side: float in [-1, 1]:
		_patch(portal + Vector3(side * 1.15, 0, -1), Vector2(0.96, 0.78), 0.55)
	_patch(portal + Vector3(1.65, 0, 0.58), Vector2(0.63, 0.42), 0.38)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(mat)
	mesh = surface.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 48.0
	surface = null

func _patch(center: Vector3, radii: Vector2, opacity: float, core := 0.18) -> void:
	var origin := center + Vector3.UP * 0.012
	for i in 32:
		var a := Vector2.from_angle(TAU * i / 32.0) * radii
		var b := Vector2.from_angle(TAU * (i + 1) / 32.0) * radii
		var u := Vector3(a.x, 0, a.y)
		var v := Vector3(b.x, 0, b.y)
		for point: Vector3 in [Vector3.ZERO, u * core, v * core, u * core, u, v, v, v * core, u * core]:
			var alpha := 0.0 if point == u or point == v else opacity
			surface.set_color(Color(0.084, 0.052, 0.135, alpha))
			surface.set_normal(Vector3.UP)
			surface.set_uv(Vector2.ZERO)
			surface.add_vertex(origin + point)
