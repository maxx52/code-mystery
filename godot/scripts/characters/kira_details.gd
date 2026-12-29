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
		var length := 1.07 - .15 * absf(u) + .05 * sin(i * 4.1)
		var path := PackedVector3Array()
		for j in 23:
			var t := j / 22.0
			var x := u * (.13 + .282 * sin(t * 2.05)) + .077 * sin(15*t + i*.48) * t
			var z := -.19 - .225 * sin(minf(t*3.6,1.57)) + .14*u*u + .066*sin(13*t+i)-.065*t
			path.append(Vector3(x,.31-length*t,z))
		_lock(path,.09,Color("54271e").lerp(Color("974529"),.45+.4*sin(i*7.2)))
	for side: float in [-1,1]:
		var fringe := PackedVector3Array()
		var braid := PackedVector3Array()
		for j in 19:
			var t := j/18.0
			fringe.append(Vector3(side*(.31*sin(t*1.94)-.036),.32-.52*t*t,.09+.132*sin(PI*t)-.026*t))
			braid.append(Vector3(side*.35*sin(PI*t),.22-.21*t,-.13+.34*cos(PI*t)))
		_lock(fringe,.065,Color("682d20"))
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
	_star(Vector3(-.238,.191,.229),.09)
	_star(Vector3(-.294,.095,.189),.035)
	_finish(face,"Chestnut curls")
	var body := face.get_parent()
	for part in ["skirt","hem","cape","brooch","lockL","lockR"]:
		body.get_node(part).hide()
	body.get_node("nose").scale = Vector3(.66,.65,.56)
	_tint(body,["torso","sleeveL","sleeveR","leggingL","leggingR"],Color("4e2483"))
	_tint(body,["bootL","bootR","toeL","toeR"],Color("43233b"))
	_tint(body,["buckle"],Color("32eadd"))
	_cloth(body,false)
	_cloth(body,true)
	for side in ["L","R"]:
		_begin()
		for j in 4:
			for sign_x: float in [-1,1]:
				var y := -.405-j*.057
				_lock(PackedVector3Array([Vector3(sign_x*.061,y,.134),Vector3(0,y-.029,.16),Vector3(-sign_x*.061,y-.058,.149)]),.009,GOLD)
		_finish(body.get_node("leg"+side),"Gold lacing")
	_begin()
	for side: float in [-1,1]:
		_star(Vector3(side*.211,1.535,.158),.074)
	for row in 2:
		var chain := PackedVector3Array()
		for j in 21:
			var u := (j-10)*.1
			chain.append(Vector3(u*.21,1.53-(.086+row*.054)*(1-u*u),.195-.045*u*u))
		_lock(chain,.009,GOLD)
	_star(Vector3(0,1.32,.19),.061)
	_finish(body,"Star mantle clasps")

func _begin() -> void:
	surface = SurfaceTool.new()
	count = 0
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func _star(center: Vector3, size: float) -> void:
	for i in 5:
		var ray := Vector3.UP.rotated(Vector3.BACK,TAU*i/5)
		_lock(PackedVector3Array([center-ray*size*.24,center+ray*size*.27,center+ray*size]),size*.29,GOLD)

func _finish(parent: Node, title: String) -> void:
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
	curls.name = title
	curls.mesh = surface.commit()
	parent.add_child(curls)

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

func _cloth(body: Node, cloak: bool) -> void:
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 25:
		var t := row/24.0
		for col in 97:
			var u := col/96.0
			var a := lerpf(.88+1.04*t,TAU-.88-1.04*t,u) if cloak else TAU*(u-.5)
			var pleat := cos(a*14.0+t*.6)
			var radius := .228+.293*pow(t,1.36)+.039*pleat*t
			var y := 1.146-.59*t+.024*pleat*t
			if cloak:
				radius = .25+.485*t+.046*pleat*t+.065*sin(PI*t)
				y = 1.594-1.23*t+.049*pleat*t+.14*t*pow(absf(u*2-1),4)
			var pos := Vector3(sin(a)*radius,y,cos(a)*radius*.76)
			if cloak:
				pos.z -= .19*t
			cloth.set_uv(Vector2(u,t))
			cloth.add_vertex(pos)
			if row and col:
				var k := row*97+col
				for idx in [k-98,k-97,k,k-98,k,k-1]:
					cloth.add_index(idx)
	cloth.generate_normals()
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shaders/kira_velvet.gdshader")
	fabric.set_shader_parameter("cloak",cloak)
	cloth.set_material(fabric)
	var garment := MeshInstance3D.new()
	garment.name = "Star mantle" if cloak else "Constellation skirt"
	garment.mesh = cloth.commit()
	body.add_child(garment)

func _tint(body: Node, parts: Array, dye: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = dye
	mat.emission_enabled = true
	mat.emission = dye
	mat.emission_energy_multiplier = .32
	mat.roughness = .62
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for part in parts:
		var mesh := body.find_child(part,true,false) as MeshInstance3D
		if mesh:
			mesh.material_override = mat
