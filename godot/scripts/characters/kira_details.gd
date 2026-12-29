extends RefCounted

var surface := SurfaceTool.new()
var count := 0
const GOLD := Color("ffcb63")

func dress(model: Node) -> void:
	var face := model.find_child("face", true, false) as Node3D
	if not face or face.get_node_or_null("Chestnut curls"):
		return
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-5, 6):
		var u := i / 5.0
		var length := .94 - .19 * absf(u) + .05 * sin(i * 4.1)
		var path := PackedVector3Array()
		for j in 23:
			var t := j / 22.0
			var x := u * (.13 + .21 * sin(t * 2.45)) + .046 * sin(10*t + i*.54) * t
			var z := -.19 - .225 * sin(minf(t*3.6,1.57)) + .14*u*u + .046*sin(8*t+i)
			path.append(Vector3(x,.31-length*t,z))
		_lock(path,.09,Color("54271e").lerp(Color("974529"),.45+.4*sin(i*7.2)))
	for side: float in [-1,1]:
		var fringe := PackedVector3Array()
		var braid := PackedVector3Array()
		for j in 19:
			var t := j/18.0
			fringe.append(Vector3(side*(.31*sin(t*1.94)-.036),.32-.52*t*t,.09+.132*sin(PI*t)-.026*t))
			braid.append(Vector3(side*.35*sin(PI*t),.22-.21*t,-.13+.34*cos(PI*t)))
		_lock(fringe,.058,Color("682d20"))
		_lock(braid,.017,GOLD)
		for k in 5:
			var p := braid[3+k*3]
			_lock(PackedVector3Array([p-Vector3.UP*.029,p,p+Vector3.UP*.029]),.027,GOLD)
	# A turquoise drop set in a gold four-point clasp.
	for k in 4:
		var ray := Vector3.UP.rotated(Vector3.BACK,k*PI*.5)
		var center := Vector3(0,.026,-.49)
		_lock(PackedVector3Array([center,center+ray*.057,center+ray*.12]),.036,GOLD)
	var pin := Vector3(0,.026,-.522)
	_lock(PackedVector3Array([pin-Vector3.UP*.07,pin,pin+Vector3.UP*.07]),.055,Color("49fff4"))
	# Follow the face ellipsoid so the smile stays above the cheeks.
	var smile := PackedVector3Array()
	for i in 17:
		var u := (i-8)/8.0
		var y := -.111+.028*u*u
		var x := .076*u
		smile.append(Vector3(x,y,.247*sqrt(1.0-x*x/.078-y*y/.102)))
	_lock(smile,.010,Color("92283d"))
	for side: float in [-1,1]:
		var lid := PackedVector3Array()
		for i in 17:
			var u := (i-8)/8.0
			lid.append(Vector3(side*(.105+.084*u),.054+.084*sqrt(1-u*u)+.009*u,.242-.019*u))
		_lock(lid,.009,Color("351729"))
		var gleam := Vector3(side*.105-.015,.075,.272)
		_lock(PackedVector3Array([gleam-Vector3.UP*.014,gleam,gleam+Vector3.UP*.014]),.013,Color.WHITE)
		var chain := PackedVector3Array()
		for i in 15:
			var t := i/14.0
			chain.append(Vector3(side*.21*t,-.47+.147*t,.15-.111*t*t))
		_lock(chain,.013,GOLD)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .56
	mat.emission_enabled = true
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = .32
	surface.set_material(mat)
	var curls := MeshInstance3D.new()
	curls.name = "Chestnut curls"
	curls.mesh = surface.commit()
	face.add_child(curls)

func _lock(path: PackedVector3Array, width: float, color: Color) -> void:
	var start := count
	for j in path.size():
		var tangent := (path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		var axis := tangent.cross(Vector3.BACK).normalized()
		var t := float(j)/(path.size()-1)
		var radius := width * (.035 + pow(sin(PI*t) if j < path.size()-1 else 0.0,.62))
		for k in 10:
			var normal := axis.rotated(tangent,TAU*k/10.0)
			surface.set_color(color.lightened(.14) if k == 2 or k == 7 else color)
			surface.set_normal(normal)
			surface.add_vertex(path[j]+normal*radius)
			count += 1
			if j:
				var a := start + (j-1)*10 + k
				var b := start + (j-1)*10 + (k+1)%10
				for idx in [a,a+10,b,b,a+10,b+10]:
					surface.add_index(idx)
