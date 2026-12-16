extends Node3D

const ROTOR = preload("res://assets/models/lesson_artifacts/rotor.glb")
const COLORS := ["59e4fa","e1a3ff","ffd885","87efc3","ff90ae","a1bcff"]
var wheels: Array[Node3D] = []
var indicators: Array[StandardMaterial3D] = []
var heart: Node3D
var power := 0
var time := 0.0

func piece(at: Vector3, radius: float, height: float, material: Material, taper := 1.0, sides := 12) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius*taper
	shape.height = height
	shape.radial_segments = sides
	shape.material = material
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.position = at
	add_child(node)
	return node

func configure(artifact: Node3D) -> void:
	var world := get_parent()
	heart = artifact.model
	var solid := StaticBody3D.new()
	add_child(solid)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("e6cdad")
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("f5b346")
	brass.metallic = .42
	var indigo := StandardMaterial3D.new()
	indigo.albedo_color = Color("493372")
	world._build_tower(position + Vector3(0,0,4.35), 2.45, .87)
	# Recessed lining behind the high arched windows and a gilded cornice.
	piece(Vector3(0,4.45,4.35),2.34,8.94,indigo)
	for height in [3.15,6.15,8.89]:
		piece(Vector3(0,height,4.35),2.98,.14,brass)
	piece(Vector3(0,9.12,4.35),3.12,.42,indigo,.92)
	var dial: Node3D = ROTOR.instantiate()
	dial.position = Vector3(0,5.04,1.34)
	dial.scale = Vector3.ONE*2.15
	add_child(dial)
	piece(Vector3(0,5.04,1.32),.58,.22,indigo).rotation.x = PI/2
	for length in [.31,.45]:
		var hand := piece(Vector3(0,5.04,1.16),.035,length,brass)
		hand.rotation.z = .77 if length < .4 else -.67
		hand.position += hand.basis.y * length/2

	world._add_box_collider(solid, Vector3(0,4,4.35),Vector3(5.3,8,5.3))
	world._add_box_collider(solid,Vector3(0,.52,0),Vector3(2.0,1.04,1.6))
	piece(Vector3(0,.16,0),1.2,.36,stone,.84)
	piece(Vector3(0,.54,0),.91,.54,indigo,.72)
	piece(Vector3(0,.89,0),.78,.18,brass,1.3)
	for side in [-1,1]:
		var x: float = 3.36*side
		world._add_box_collider(solid,Vector3(x,2,.95),Vector3(1,4,1))
		world._add_box_collider(solid,Vector3(2.02*side,1.9,.95),Vector3(1.7,3.8,.72))
		piece(Vector3(x,2,.95),.39,4,stone,.87)
		for y in [.18,.52,3.65,4.0]:
			piece(Vector3(x,y,.95),.51,.18,brass)
		piece(Vector3(x,4.4,.95),.43,.68,indigo,.02,6)
		piece(Vector3(2.04*side,1.92,1.18),.78,3.92,indigo,1,8)
	for i in 6:
		var side := -1 if i < 3 else 1
		var y := .87 + float(i%3)*1.13
		var wheel: Node3D = ROTOR.instantiate()
		wheel.position = Vector3(2.06*side,y,.25)
		add_child(wheel)
		wheels.append(wheel)
		var material := StandardMaterial3D.new()
		material.emission = Color(COLORS[i])
		indicators.append(material)
		piece(Vector3(2.06*side,y,.22),.116,.28,material,.08,6).rotation.x = -PI/2
		piece(Vector3(2.88*side,y,.41),.069,1.07,material)
		piece(Vector3(2.88*side,y+.53,.41),.097,.105,brass)
		piece(Vector3(2.88*side,y,.41),.181,.37,material,.02,6)
	sync(0)

func sync(count: int) -> void:
	power = clampi(count,0,6)
	for i in 6:
		indicators[i].albedo_color = Color(COLORS[i]) if i < power else Color("4a587c")
		indicators[i].emission_enabled = i < power

func _process(delta: float) -> void:
	time += delta
	for i in power:
		wheels[i].rotate_z(delta * (1.25 if i%2 else -1.25))
	heart.position.y = .065*sin(time*2.0)
	if power == 6:
		heart.rotation.y = .44*sin(time)
		heart.scale = Vector3.ONE*(1.0+.065*sin(time*4))
