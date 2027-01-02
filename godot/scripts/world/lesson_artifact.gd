extends Node3D
## Visual response and feedback shared by the seven original Blender models.

var model: Node3D
var glow: OmniLight3D
var sparks: Array[MeshInstance3D] = []
var palette: Color
var nearby := false
var completed := false
var celebration := 0.0
var time := 0.0
var upright := false

func configure(scene: PackedScene, color: Color, anchored := false) -> void:
	palette = color
	upright = anchored
	model = scene.instantiate()
	add_child(model)
	glow = OmniLight3D.new()
	glow.light_color = palette
	glow.omni_range = 2.4
	glow.light_energy = 0.0
	glow.position.y = 0.65
	add_child(glow)
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.039
	spark_mesh.height = 0.078
	spark_mesh.radial_segments = 5
	spark_mesh.rings = 2
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = palette.lightened(0.35)
	for index in 10:
		var spark := MeshInstance3D.new()
		spark.mesh = spark_mesh
		spark.material_override = material
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spark.hide()
		add_child(spark)
		sparks.append(spark)

func reveal() -> void:
	# Reuse the sparkle effect without marking a newly unlocked task complete.
	celebration = 3.2

func complete(animate: bool) -> void:
	if not completed and animate:
		celebration = 3.2
	completed = true

func _process(delta: float) -> void:
	time += delta
	celebration = maxf(0, celebration - delta)
	var wave := sin(celebration / 3.2 * PI)
	var engaged := nearby or celebration > 0
	var light_level := 0.95 if engaged else (0.32 if completed else 0.06)
	glow.light_energy = move_toward(glow.light_energy, light_level + wave * 2.4, delta * 3)
	if not upright:
		model.position.y = sin(time * 1.8) * (0.12 if engaged else 0.055) + wave * 0.36
		model.rotation.y += delta * (0.73 if engaged else 0.19)
		model.scale = Vector3.ONE * (1.0 + wave * 0.25)
	for index in sparks.size():
		var spark := sparks[index]
		spark.visible = engaged
		if engaged:
			var angle := time * (0.8 + wave * 3) + TAU * float(index) / sparks.size()
			var radius := 0.76 + wave * 1.10
			spark.position = Vector3(cos(angle) * radius, 0.24 * sin(time * 2 + index) + wave * 1.3, sin(angle) * radius)

