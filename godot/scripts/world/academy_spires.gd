extends MeshInstance3D
## Static crown of the rear hall. Two batched surfaces for stonework and glass.

const STONE := Color("f6dcbd")
const EDGE := Color("ffcb73")
const TILE := Color("513792")
const RECESS := Color("45265a")
const SIDES := 12
var masonry := SurfaceTool.new()
var panes := SurfaceTool.new()
var glass := StandardMaterial3D.new()

func build() -> void:
	name = "Academy Observatory"
	masonry.begin(Mesh.PRIMITIVE_TRIANGLES)
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	_spire(Vector3(0,0,-18.7), 1.65, 13.2, 6.3)
	for side in [-1,1]:
		_lantern(Vector3(side*3.35,0,13.25))
		_spire(Vector3(4.5*side,0,-17.7), 1.07, 10.1, 4.4)
		_spire(Vector3(2.27*side,0,-19.0), 0.71, 11.6, 3.2)
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.roughness = 0.72
	masonry.set_material(stone)
	glass.emission_enabled = true
	panes.set_material(glass)
	var batch := masonry.commit()
	panes.commit(batch)
	mesh = batch
	masonry = null
	panes = null

func set_evening(enabled: bool) -> void:
	for lamp in get_children():
		if lamp is OmniLight3D:
			lamp.light_energy = 2.5 if enabled else 0.0
			lamp.visible = enabled
	glass.albedo_color = Color("ffc06e") if enabled else Color("8ecae2")
	glass.emission = Color("ffbc58") if enabled else Color("5595b6")
	glass.emission_energy_multiplier = 1.9 if enabled else 0.18

func _quad(surface: SurfaceTool, tint: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	surface.set_color(tint)
	surface.set_normal((b-a).cross(d-a).normalized())
	for point in [a,c,b,a,d,c]:
		surface.add_vertex(point)

func _lathe(origin: Vector3, y: float, top: float, r: float, end: float, tint: Color) -> void:
	for i in SIDES:
		var a := Vector3.BACK.rotated(Vector3.UP,(i-0.5)*TAU/SIDES)
		var b := Vector3.BACK.rotated(Vector3.UP,(i+0.5)*TAU/SIDES)
		var base := origin + Vector3.UP*y
		var cap := origin + Vector3.UP*top
		_quad(masonry,tint,base+a*r,base+b*r,cap+b*end,cap+a*end)

func _spire(origin: Vector3, r: float, h: float, peak: float) -> void:
	_lathe(origin, 4.8, h, r, r, STONE)
	for level in [h-2.25*r,h-2.10*r,h-0.22*r,h-0.08*r]:
		_lathe(origin,level,level+0.09*r,r*1.04,r*1.08,EDGE)
	for i in range(0,SIDES,2):
		var face := Vector3.BACK.rotated(Vector3.UP,i*TAU/SIDES)
		var right := Vector3.UP.cross(face)
		var sill := origin + Vector3.UP*(h-1.96*r) + face*r*0.971
		for border in [true,false]:
			var span := right*r*(0.208 if border else 0.146)
			var foot := sill if border else sill + (face*0.012+Vector3.UP*0.08)*r
			var arch := foot + Vector3.UP*r*(1.15 if border else 1.04)
			var tip := arch + Vector3.UP*r*(0.38 if border else 0.29)
			var material := masonry if border else panes
			var tint := RECESS if border else Color.WHITE
			_quad(material,tint,foot-span,foot+span,arch+span,arch-span)
			_quad(material,tint,arch-span,arch+span,tip+span*0.04,tip-span*0.04)
		var bar := sill + face*0.025*r
		_quad(masonry,EDGE,bar-right*0.022*r,bar+right*0.022*r,bar+(right*0.022+Vector3.UP*1.39)*r,bar+(-right*0.022+Vector3.UP*1.39)*r)
	_lathe(origin,h,h+0.14*r,1.04*r,1.36*r,EDGE)
	var eave := h+0.14*r
	for tier in 8:
		var t := float(tier)/8.0
		var u := t+0.125
		_lathe(origin,eave+peak*t,eave+peak*u,r*(1.3*pow(1.0-t,1.38)+0.06),r*(1.3*pow(1.0-u,1.38)+0.03),TILE.lightened(0.035*(tier%2)))
	_lathe(origin,eave+peak*0.89,eave+peak+0.76,r*0.135,0.008,EDGE)
	_lathe(origin,eave+peak-0.1,eave+peak+0.12,0.05,0.17,EDGE)
	_lathe(origin,eave+peak+0.12,eave+peak+0.34,0.17,0.035,EDGE)

func _lantern(base: Vector3) -> void:
	_lathe(base,-0.05,0.16,0.32,0.29,RECESS)
	_lathe(base,0.16,0.23,0.30,0.22,EDGE)
	_lathe(base,0.23,0.94,0.20,0.105,RECESS)
	_lathe(base,0.94,1.05,0.15,0.32,EDGE)
	_lathe(base,1.05,1.1,0.32,0.27,RECESS)
	for i in SIDES:
		var dir := Vector3.BACK.rotated(Vector3.UP,i*TAU/SIDES)
		var other := dir.rotated(Vector3.UP,TAU/SIDES)
		var bottom := base + Vector3.UP*1.1
		var top := base + Vector3.UP*1.58
		_quad(panes,Color.WHITE,bottom+dir*0.21,bottom+other*0.21,top+other*0.27,top+dir*0.27)
		if i%2 == 0:
			var width := Vector3.UP.cross(dir)*0.024
			var foot := bottom+dir*0.225
			var head := top+dir*0.285
			_quad(masonry,RECESS,foot-width,foot+width,head+width,head-width)
	_lathe(base,1.58,1.63,0.32,0.37,EDGE)
	_lathe(base,1.63,1.83,0.37,0.11,TILE)
	_lathe(base,1.83,2.1,0.11,0.008,EDGE)
	var lamp := OmniLight3D.new()
	lamp.position = base + Vector3.UP*1.34
	lamp.light_color = Color("ff9557")
	lamp.omni_range = 4.7
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 16.0
	lamp.distance_fade_length = 5.0
	add_child(lamp)
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.4,2.4)
	halo.mesh = quad
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://shaders/lantern_halo.gdshader")
	halo.material_override = glow
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(halo)
