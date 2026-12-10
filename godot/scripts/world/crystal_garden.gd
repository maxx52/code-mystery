extends Node3D

const COLORS := [Color("fa678a"), Color("ffbd55"), Color("6ce5a4"), Color("61ceff"), Color("bd8bff")]
var gems: Array[Node3D] = []
var materials: Array[StandardMaterial3D] = []
var motes: Array[MeshInstance3D] = []
var active_count := 0
var finale := 0.0
var time := 0.0

func _ready() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("3c3159")
	stone.metallic = 0.25
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 4.2
	floor_mesh.bottom_radius = 4.2
	floor_mesh.height = 0.10
	_piece(self, floor_mesh, Vector3(0, -0.035, -1.6), stone)
	var pedestal := CylinderMesh.new()
	pedestal.top_radius = 1.15
	pedestal.bottom_radius = 1.50
	pedestal.height = 0.95
	pedestal.radial_segments = 8
	_piece(self, pedestal, Vector3(0, 0.47, 0), stone).name = "Magic Pedestal"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.98
	ring.outer_radius = 1.13
	ring.rings = 24
	var magic := StandardMaterial3D.new()
	magic.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	magic.albedo_color = Color("dbacf9")
	_piece(self, ring, Vector3(0, 0.95, 0), magic)
	for i in COLORS.size():
		var angle := -PI + i * PI / 4.0
		var gem := Node3D.new()
		gem.name = "Crystal %d" % (i + 1)
		gem.position = Vector3(cos(angle) * 2.85, 0.85, sin(angle) * 2.85 - 0.65)
		add_child(gem)
		gems.append(gem)
		var material := StandardMaterial3D.new()
		material.metallic = 0.35
		material.roughness = 0.25
		material.emission_enabled = true
		material.emission = COLORS[i]
		materials.append(material)
		_gem_half(gem, material, 0.48, 0.0, 0.94, 0.46)
		_gem_half(gem, material, 0.0, 0.48, 0.65, -0.32)
	var spark := SphereMesh.new()
	spark.radius = 0.055
	spark.height = 0.11
	spark.radial_segments = 6
	spark.rings = 3
	for i in 20:
		motes.append(_piece(self, spark, Vector3.ZERO, magic))

func _gem_half(gem: Node3D, material: StandardMaterial3D, bottom: float, top: float, height: float, y: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 6
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	_piece(gem, mesh, Vector3(0, y, 0), material)

func _piece(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func set_active_count(count: int, animate := true) -> void:
	var old_count := active_count
	active_count = clampi(count, 0, COLORS.size())
	if active_count == COLORS.size() and old_count < active_count and animate:
		finale = 5.0

func _process(delta: float) -> void:
	time += delta
	finale = maxf(0.0, finale - delta)
	for i in gems.size():
		var lit := i < active_count
		var strength := materials[i].emission_energy_multiplier
		materials[i].albedo_color = COLORS[i] if lit else COLORS[i].darkened(0.66)
		materials[i].emission_energy_multiplier = move_toward(strength, 2.0 if lit else 0.08, delta * 4.0)
		gems[i].position.y = move_toward(gems[i].position.y, 1.25 + 0.16 * sin(time * 2.2 + i) if lit else 0.85, delta * 2.0)
		gems[i].rotation.y += delta * (0.85 if lit else 0.12)
	var burst := sin(finale * PI / 5.0)
	for i in motes.size():
		var angle := time * (0.45 + burst * 1.2) + TAU * float(i) / motes.size()
		var radius := 2.2 + 0.27 * (i % 5) + burst * 2.8
		motes[i].position = Vector3(cos(angle) * radius, 0.28 + 0.26 * (i % 7) + burst * 2.5, sin(angle) * radius - 1.0)
		motes[i].scale = Vector3.ONE * (0.55 + 0.4 * sin(time * 2.8 + i) + burst * 1.8)
