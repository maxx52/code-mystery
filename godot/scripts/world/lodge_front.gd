extends "res://scripts/world/facade_relief.gd"

const BRASS := Color("e6ad58")
const WOOD := Color("563541")
const PAPER := Color("fff0bc")
var workshop := false
var panes := SurfaceTool.new()
var glass := StandardMaterial3D.new()

func _ready() -> void:
	relief.begin(Mesh.PRIMITIVE_TRIANGLES)
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := Color("48353b") if workshop else Color("20365a")
	var accent := Color("b66337") if workshop else Color("31718a")
	for y: float in [3.05, 5.94]:
		_block(Vector3(0,y,0.22), Vector3(14.1,0.27,0.55), trim)
		_block(Vector3(0,y+0.12,0.31), Vector3(14.15,0.055,0.56), BRASS)
	for side: float in [-1,1]:
		for offset: float in [1.32, 3.03, 5.07, 6.82]:
			var x := offset * side
			_block(Vector3(x,3,0.19), Vector3(0.16,6,0.37), trim)
			_block(Vector3(x,0.32,0.21), Vector3(0.35,0.64,0.43), WOOD)
			_block(Vector3(x,2.77,0.22), Vector3(0.29,0.14,0.42), BRASS)
		for x: float in [2.16,4.05]:
			_window(x * side, trim, accent)
		_block(Vector3(side * 5.94,4.47,0.23), Vector3(0.15,2.94,0.26), trim, side * 0.53)
		_block(Vector3(side * 0.78,1.22,0.21), Vector3(0.2,2.44,0.4), trim)
		_block(Vector3(side * 1.07,1.85,0.41), Vector3(0.28,0.51,0.24), WOOD)
		_pane(Vector3(side * 1.07,1.85,0.55), Vector3(0.19,0.36,0.07))
		_block(Vector3(side * 0.69,2.8,0.61), Vector3(1.59,0.17,1.32), accent, -side * 0.36)
		_block(Vector3(side * 0.69,2.8,1.28), Vector3(1.62,0.11,0.08), BRASS, -side * 0.36)
	_block(Vector3(0,4.52,0.23), Vector3(2.62,2.66,0.27), trim)
	if workshop:
		_gear()
		_block(Vector3(4.5,6.65,-2.4),Vector3(1.08,4.1,1.1),WOOD)
		for y: float in [7.6,8.52]:
			_block(Vector3(4.5,y,-2.4),Vector3(1.29,0.24,1.31),accent)
	else:
		_book()
	_finish()
	var glazing := MeshInstance3D.new()
	glazing.name = "Leadlight"
	glass.emission_enabled = true
	set_evening(false)
	panes.set_material(glass)
	glazing.mesh = panes.commit()
	glazing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glazing)
	panes = null

func _pane(center: Vector3, size: Vector3) -> void:
	for i: int in cube[Mesh.ARRAY_INDEX]:
		panes.set_normal(cube[Mesh.ARRAY_NORMAL][i])
		panes.set_uv(cube[Mesh.ARRAY_TEX_UV][i])
		panes.add_vertex(center + cube[Mesh.ARRAY_VERTEX][i] * size)

func set_evening(enabled: bool) -> void:
	glass.albedo_color = Color("e29948") if workshop else Color("67bdd6")
	glass.emission = Color("ff9c36") if workshop else Color("8bddff")
	glass.emission_energy_multiplier = 0.85 if enabled else 0.14

func _window(x: float, trim: Color, accent: Color) -> void:
	_block(Vector3(x,4.42,0.21), Vector3(1.39,2.11,0.26), trim)
	_pane(Vector3(x,4.42,0.35), Vector3(1.14,1.89,0.055))
	_block(Vector3(x,4.42,0.4),Vector3(0.07,1.96,0.09),trim)
	for y: float in [4.1,4.86]:
		_block(Vector3(x,y,0.4),Vector3(1.2,0.075,0.1),trim)
	_block(Vector3(x,3.39,0.38),Vector3(1.56,0.16,0.56),accent)
	_block(Vector3(x,5.51,0.32),Vector3(1.52,0.095,0.34),BRASS)
	if not workshop:
		_block(Vector3(x,4.86,0.48),Vector3(0.21,0.21,0.05),BRASS,PI/4)

func _gear() -> void:
	var center := Vector3(0,4.49,0.52)
	for i in 36:
		var angle := TAU * i / 36.0
		var axis := Vector3(cos(angle),sin(angle),0)
		_block(center + axis * 0.79,Vector3(0.19,0.15,0.21),BRASS,angle)
		if i % 3 == 0:
			_block(center + axis * 0.98,Vector3(0.24,0.21,0.18),BRASS,angle)
	for i in 3:
		_block(center, Vector3(1.49,0.11,0.14 + i * 0.01),BRASS,PI*i/3.0)
	_block(center,Vector3(0.48,0.48,0.32),WOOD,PI/4)
	_block(center,Vector3(0.29,0.29,0.38),BRASS,PI/4)

func _book() -> void:
	for side: float in [-1,1]:
		var angle := side * 0.22
		_block(Vector3(side*0.52,4.37,0.46),Vector3(1.09,1.25,0.14),BRASS,angle)
		_block(Vector3(side*0.5,4.44,0.56),Vector3(0.94,1.1,0.1),PAPER,angle)
		for row in 4:
			_block(Vector3(side*0.5,4.17+row*0.18,0.63),Vector3(0.61,0.045,0.04),WOOD,angle)
	_block(Vector3(0,5.39,0.51),Vector3(0.26,0.26,0.12),BRASS,PI/4)
