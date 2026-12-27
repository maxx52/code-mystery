extends MeshInstance3D
## Relief assembled in facade-local coordinates. One surface for all static trim.
const INK := Color("292346")
const BRONZE := Color("865031")
const GOLD := Color("edb450")
const LIGHT := Color("fff3ae")
const JEWEL := Color("37b7ca")
var silk := ShaderMaterial.new()
var relief := SurfaceTool.new()
var cube := BoxMesh.new().get_mesh_arrays()

func _ready() -> void:
	silk.shader = preload("res://shaders/academy_banner.gdshader")
	relief.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Recessed brackets and gilded string courses.
	for y: float in [0.22, 3.04, 5.85]:
		var span := 6.05 if y < 1 else 7.12
		for side: float in [-1.0, 1.0]:
			var gap := 0.96 if y < 1 else 0.0
			var x := side * (span + gap * 2.0) * 0.5
			_block(Vector3(x, y - 0.08, 0.24), Vector3(span, 0.22, 0.46), INK)
			_block(Vector3(x, y + 0.04, 0.36), Vector3(span, 0.06, 0.48), GOLD)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.76
		_block(Vector3(x, 0.9, 0.21), Vector3(0.31, 1.8, 0.48), INK)
		_block(Vector3(x, 0.9, 0.46), Vector3(0.08, 1.8, 0.05), GOLD)
		for y: float in [0.14, 1.73]:
			_block(Vector3(x, y, 0.29), Vector3(0.42, 0.18, 0.53), BRONZE)
			_block(Vector3(x, y + 0.09, 0.29), Vector3(0.45, 0.05, 0.57), GOLD)
		_lamp(side * 1.14)
		_banner(side * 3.2, 5.74, 2.45, 0.84, 0.66)
		_banner(side * 8.3, 8.38, 2.7, 1.06, -1.65)
		for column: float in [3.2, 6.4]:
			for y: float in [0.31, 2.65]:
				_block(Vector3(side * column, y, 0.54), Vector3(0.48, 0.09, 0.49), BRONZE)
		# Balcony doors.
		_block(Vector3(side * 4.12, 4.04, 0.18), Vector3(1.02, 2.06, 0.13), INK)
		for dx: float in [-0.21, 0.21]:
			for y: float in [3.69, 4.51]:
				_block(Vector3(side * 4.12 + dx, y, 0.26), Vector3(0.35, 0.74, 0.04), Color("73949e"))
	for i in 25:
		var angle := PI * float(i) / 24.0
		var axis := Vector3(cos(angle), sin(angle), 0)
		var center := Vector3(0, 1.8, 0.25)
		_block(center + axis * 0.77, Vector3(0.32, 0.112, 0.46), INK, angle)
		_block(center + axis * 0.92, Vector3(0.055, 0.125, 0.51), GOLD, angle)
	_block(Vector3(0, 2.61, 0.54), Vector3(0.32,0.32,0.12), GOLD, PI / 4)
	_block(Vector3(0, 2.61, 0.62), Vector3(0.21,0.21,0.08), JEWEL, PI / 4)
	_astrolabe(Vector3(0, 4.49, 0.39))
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

func _lamp(x: float) -> void:
	_block(Vector3(x, 1.94, 0.39), Vector3(0.08,0.08,0.64), INK)
	_block(Vector3(x, 1.68, 0.68), Vector3(0.18,0.41,0.18), LIGHT)
	for y: float in [1.46, 1.9]:
		_block(Vector3(x, y, 0.68), Vector3(0.26,0.08,0.26), BRONZE)
	for dx: float in [-0.09,0.09]:
		_block(Vector3(x + dx, 1.68, 0.78), Vector3(0.025,0.41,0.025), GOLD)

func _astrolabe(center: Vector3) -> void:
	for i in 48:
		var angle := TAU * float(i) / 48.0
		var axis := Vector3(cos(angle), sin(angle), 0)
		_block(center + axis * 0.96, Vector3(0.16, 0.14, 0.24), BRONZE, angle)
		_block(center + axis * 0.91 + Vector3.BACK * 0.13, Vector3(0.07,0.13,0.04), GOLD, angle)
		if i % 4 == 0:
			_block(center + axis * 0.77 + Vector3.BACK * 0.14, Vector3(0.13,0.055,0.06), LIGHT, angle)
	for i in 8:
		_block(center + Vector3.BACK * (0.002 * i), Vector3(1.82,0.75,0.16), INK, PI * float(i) / 8.0)
	for i in 4:
		var length := 1.4 if i % 2 == 0 else 0.98
		_block(center + Vector3.BACK * (0.12 + i * 0.02), Vector3(length,0.085,0.04), GOLD, i * PI / 4.0)
	_block(center + Vector3.BACK * 0.23, Vector3(0.51,0.51,0.08), GOLD, PI / 4)
	_block(center + Vector3.BACK * 0.29, Vector3(0.37,0.37,0.08), JEWEL, PI / 4)

func _banner(x: float, y: float, height: float, width: float, z: float) -> void:
	_block(Vector3(x, y, z), Vector3(width + 0.3,0.07,0.09), GOLD)
	var cloth := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(width, height)
	panel.subdivide_width = 8
	panel.subdivide_depth = 14
	cloth.mesh = panel
	cloth.position = Vector3(x, y - height * 0.5, z)
	cloth.material_override = silk
	add_child(cloth)
