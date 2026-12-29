extends RefCounted
## Low, non-colliding planting around the entry path. One surface for the whole bed.
var surface := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
const BLOOMS := [Color("c277ff"), Color("ff78b6"), Color("fff3bf"), Color("8874ff")]

func build(world: Node3D) -> void:
	rng.seed = 7134
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1, 1]:
		for bed in [Vector2(3.4,11), Vector2(3.8,13.8), Vector2(2.6,15.4),
				Vector2(2.1,16.9), Vector2(5.2,17), Vector2(8,19), Vector2(4,23), Vector2(11,26),
				Vector2(8.7,4), Vector2(7.5,7)]:
			var palette := rng.randi_range(0,3)
			for i in 36:
				var p: Vector2 = bed + Vector2.from_angle(rng.randf()*TAU) * sqrt(rng.randf()) * Vector2(1.7,1.15)
				p.x *= side
				if absf(p.x) < 1.15 or Vector2(absf(p.x),p.y).distance_to(Vector2(3.35,13.25)) < .55:
					continue
				if world._near_courtyard_paving(p,.51):
					continue
				var root := Vector3(p.x,world._terrain_height(p.x,p.y)-.025,p.y)
				var h := rng.randf_range(.19,.46)
				for k in 6:
					var direction := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/6 + i)
					var tip := root + direction*rng.randf_range(.14,.32) + Vector3.UP*h*rng.randf_range(.28,.82)
					_blade(root,tip,direction,.064,.076,Color("113039"),Color("61be79") if k%2 else Color("339892"))
				if rng.randf() < .48:
					_flower(root,h,BLOOMS[palette if i%4 else rng.randi_range(0,3)])
	surface.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = .38
	surface.set_material(mat)
	var bed_mesh := MeshInstance3D.new()
	bed_mesh.name = "Star Garden"
	bed_mesh.mesh = surface.commit()
	bed_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(bed_mesh)

func _flower(root: Vector3, height: float, color: Color) -> void:
	var center := root + Vector3.UP*height
	_blade(root,center,Vector3.RIGHT,.016,0,Color("164637"),Color("9dca57"))
	var tilt := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
	var size := rng.randf_range(.077,.132)
	for k in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/5).rotated(tilt,.61)
		_blade(center,center+ray*size+Vector3.UP*.04,ray,size*.41,-.009,color.darkened(.4),color.lightened(.23))
		_vertex(center+Vector3.UP*.034,Color("fffbc3"))
		_vertex(center+ray*.035,Color("ffb626"))
		_vertex(center+ray.rotated(Vector3.UP,TAU/5)*.035,Color("ffde54"))

func _blade(base: Vector3, tip: Vector3, axis: Vector3, width: float, arch: float, low: Color, high: Color) -> void:
	var mid := base.lerp(tip,.57)+Vector3.UP*arch
	var offset := axis.cross(Vector3.UP)*width
	for sign_x: float in [-1,1]:
		_vertex(base,low)
		_vertex(mid+offset*sign_x,high.lerp(low,.38))
		_vertex(tip,high)

func _vertex(point: Vector3, tint: Color) -> void:
	surface.set_color(tint)
	surface.add_vertex(point)
