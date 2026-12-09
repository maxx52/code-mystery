extends Node3D
## Art-directed Academy showcase built from imported Quaternius CC0 assets.

const PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const PIXEL_SCENE := preload("res://scenes/characters/pixel.tscn")
const HUD_SCENE := preload("res://scenes/ui/world_hud.tscn")
const A := "res://assets/models/redesign/architecture/"
const N := "res://assets/models/redesign/nature/"

const QUESTS := ["portal", "library", "robot", "forest", "loops", "while"]
const QUEST_TITLES := ["Пробуждение портала", "Тайна книги", "Оживший робот", "Ворота леса", "Звёздный мост", "Тайна светлячков"]
const QUEST_COLORS := [Color("a56bff"), Color("6fc6ff"), Color("ffc56b"), Color("75e3b2"), Color("ffda72"), Color("b8f58f")]

var player: AcademyPlayer
var pixel: Node3D
var hud: AcademyWorldHUD
var nearby_site := ""
var quest_sites: Dictionary = {}
var quest_crystals: Dictionary = {}
var animated_props: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var environment: Environment
var sun_light: DirectionalLight3D
var grass_batches: Array[MultiMeshInstance3D] = []
var wind_grass: MultiMeshInstance3D
var graphics_profile := 1
var _performance_report_elapsed := 0.0
var _player_report_elapsed := 0.0

func _ready() -> void:
	rng.seed = 2_634_110
	_build_environment()
	_build_clouds()
	_build_academy()
	_build_courtyard()
	_build_nature()
	_build_lake_and_waterfall()
	_build_lesson_sites()
	_build_sky_magic()
	player = PLAYER_SCENE.instantiate()
	player.position = Vector3(3.1, 0.15, 14)
	add_child(player)
	player.camera_pivot.rotation = Vector3(-0.08, 0.09, 0)
	var spring_arm: SpringArm3D = player.get_node("CameraPivot/SpringArm3D")
	spring_arm.spring_length = 7.4
	var opening_camera: Camera3D = player.get_node("CameraPivot/SpringArm3D/Camera3D")
	opening_camera.fov = 52.0
	GodotVueBridge.report_camera_state(player.camera_pivot.rotation.y, player.camera_pivot.rotation.x, spring_arm.spring_length)
	pixel = PIXEL_SCENE.instantiate()
	pixel.position = Vector3(1.1, 1.8, 8)
	add_child(pixel)
	pixel.set("follow_target", player)
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	player.set_world_hud(hud)
	hud.cursor_release_requested.connect(player.release_mouse)
	player.graphics_profile_requested.connect(_apply_graphics_profile)
	player.interacted.connect(_interact)
	GodotVueBridge.quest_completed.connect(_complete_quest)
	GodotVueBridge.graphics_profile_requested.connect(_apply_graphics_profile)
	GodotVueBridge.progress_received.connect(_apply_progress)
	for quest_id in ProgressStore.done:
		_complete_quest(quest_id)
	GodotVueBridge.sync_progress()
	_apply_graphics_profile(1)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-six-views="):
			_capture_six_views(argument.trim_prefix("--capture-six-views="))
			break
		if argument.begins_with("--capture-image="):
			_capture_initial_frame(argument.trim_prefix("--capture-image="))
			break
		if argument.begins_with("--benchmark-seconds="):
			_run_fps_benchmark(maxi(1, int(argument.trim_prefix("--benchmark-seconds="))))
			break
		if argument == "--test-movement":
			var probe: Node = load("res://tests/movement_camera_test.gd").new()
			add_child(probe)
			probe.run(player)
			break

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	environment = Environment.new()
	var env := environment
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://shaders/storybook_sky.gdshader")
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.28
	env.ambient_light_color = Color("f0c9a8")
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.54
	env.fog_enabled = true
	env.fog_light_color = Color("bcafbb")
	env.fog_density = 0.00055
	env.fog_sky_affect = 0.0
	world.environment = env
	add_child(world)
	sun_light = DirectionalLight3D.new()
	sun_light.name = "Late Afternoon Sun"
	sun_light.rotation_degrees = Vector3(-42, -28, 0)
	sun_light.light_color = Color("ffd39d")
	sun_light.light_energy = 0.68
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 42.0
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_blend_splits = true
	add_child(sun_light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 10, 4)
	fill.light_color = Color("bdcfff")
	fill.light_energy = 0.2
	fill.omni_range = 38.0
	add_child(fill)

func _build_clouds() -> void:
	var cloud_material := ShaderMaterial.new()
	cloud_material.shader = load("res://shaders/wispy_cloud.gdshader")
	for index in range(7):
		var cloud := MeshInstance3D.new()
		cloud.name = "High Wispy Cloud %02d" % index
		var mesh := QuadMesh.new()
		mesh.size = Vector2(rng.randf_range(24.0, 38.0), rng.randf_range(4.0, 8.0))
		cloud.mesh = mesh
		cloud.position = Vector3(-54.0 + float(index) * 18.0, 16.0 + rng.randf_range(-1.5, 6.0), -48.0 - rng.randf_range(0.0, 24.0))
		cloud.rotation.y = rng.randf_range(-0.2, 0.2)
		cloud.material_override = cloud_material
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.visibility_range_end = 180.0
		add_child(cloud)

func _apply_graphics_profile(profile: int) -> void:
	graphics_profile = clampi(profile, 0, 2)
	var shadow_distance: float = [28.0, 42.0, 62.0][graphics_profile]
	var shadow_atlas: int = [512, 1024, 2048][graphics_profile]
	var cull_distance: float = [46.0, 82.0, 140.0][graphics_profile]
	if sun_light:
		sun_light.shadow_enabled = graphics_profile > 0
		sun_light.directional_shadow_max_distance = shadow_distance
		RenderingServer.directional_shadow_atlas_set_size(shadow_atlas, true)
	if environment:
		environment.ambient_light_energy = [0.3, 0.36, 0.4][graphics_profile]
		environment.fog_density = [0.0007, 0.00055, 0.00038][graphics_profile]
	for batch in grass_batches:
		batch.visibility_range_end = cull_distance
		batch.visibility_range_end_margin = 10.0
		batch.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var material := batch.material_override as ShaderMaterial
		if material:
			material.set_shader_parameter("wind_strength", [0.05, 0.14, 0.24][graphics_profile])
	for particles in get_tree().get_nodes_in_group("magic_particles"):
		if particles is CPUParticles3D:
			particles.amount = [8, 18, 30][graphics_profile]
	if wind_grass and wind_grass.multimesh:
		wind_grass.multimesh.visible_instance_count = [850, 1700, -1][graphics_profile]

func _capture_six_views(output_dir: String) -> void:
	var absolute_dir := ProjectSettings.globalize_path(output_dir) if output_dir.begins_with("user://") or output_dir.begins_with("res://") else output_dir
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var pivot := player.camera_pivot
	var original := pivot.rotation
	var spring := player.spring_arm.spring_length
	player.spring_arm.spring_length = 9.0
	for index in range(6):
		pivot.rotation.y = -PI * 0.5 + float(index) * TAU / 6.0
		pivot.rotation.x = -0.12
		await get_tree().create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		var path := absolute_dir.path_join("academy-view-%02d.png" % (index + 1))
		var result := get_viewport().get_texture().get_image().save_png(path)
		print("VIEW_CAPTURE %d %s %s" % [index + 1, path, error_string(result)])
	pivot.rotation = original
	player.spring_arm.spring_length = spring
	get_tree().quit()

func _create_storybook_sky() -> ImageTexture:
	var image := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		var v := float(y) / float(image.get_height() - 1)
		var upper := Color("314d83").lerp(Color("93a8c0"), clampf(v / 0.42, 0.0, 1.0))
		var horizon := Color("efc39d").lerp(Color("7f9b9b"), clampf((v - 0.56) / 0.44, 0.0, 1.0))
		var base := upper.lerp(horizon, smoothstep(0.39, 0.64, v))
		for x in range(image.get_width()):
			var u := float(x) / float(image.get_width() - 1)
			var dx := (u - 0.68) / 0.12
			var dy := (v - 0.51) / 0.075
			var glow := exp(-(dx * dx + dy * dy) * 2.3) * 0.45
			var cloud := maxf(0.0, sin(u * 35.0 + sin(v * 17.0)) - 0.82) * maxf(0.0, 1.0 - absf(v - 0.42) * 5.0) * 0.14
			var color := base.lerp(Color("ffe1bc"), glow + cloud)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func _build_academy() -> void:
	# Main hall: imported plaster, arched window and door wall sections, not proxy primitives.
	var front_z := -12.0
	for i in range(-3, 4):
		var model_name := "Wall_Plaster_Straight"
		if i == 0:
			model_name = "Wall_Plaster_Door_Round"
		elif abs(i) == 1 or abs(i) == 3:
			model_name = "Wall_Plaster_Window_Wide_Round"
		_place_arch(model_name, Vector3(float(i) * 2.0, 0, front_z))
		_place_arch("Wall_Plaster_Straight", Vector3(float(i) * 2.0, 3.08, front_z))
	_place_arch("Door_8_Round", Vector3(-0.55, 0.05, front_z - 0.28), 0.0, Vector3(1.32, 1.28, 1.0))
	# Glazed gable panels fill the roof's front opening and make the hall read as a real building.
	for x in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		var level := 5.42 + (2.0 - absf(x) * 0.32)
		var panel := "Wall_Plaster_Window_Wide_Round" if absf(x) <= 2.0 else "Wall_Plaster_Straight"
		_place_arch(panel, Vector3(x, level, -11.58), 0.0, Vector3(1, 0.94, 1))
	for i in range(-3, 4):
		_place_arch("Wall_Plaster_Straight", Vector3(float(i) * 2.0, 0, -20.0), PI)
		_place_arch("Wall_Plaster_Straight", Vector3(float(i) * 2.0, 3.08, -20.0), PI)
	for side in [-1.0, 1.0]:
		for i in range(1, 4):
			var z := front_z - float(i) * 2.0
			_place_arch("Wall_Plaster_Straight", Vector3(side * 7.0, 0, z), side * PI * 0.5)
			_place_arch("Wall_Plaster_Straight", Vector3(side * 7.0, 3.08, z), side * PI * 0.5)
	_place_arch("Roof_RoundTiles_8x12", Vector3(0, 5.25, -16), 0.0, Vector3(1.35, 1.0, 0.73), Color("8068cf"))
	_place_arch("Roof_Front_Brick6", Vector3(0, 4.65, -11.9), 0.0, Vector3(1.13, 1.0, 1.0), Color("c8ad83"))
	for side in [-1.0, 1.0]:
		var glass := _place_arch("Window_Wide_Round1", Vector3(side * 1.5, 4.05, -11.82), 0.0, Vector3(0.82, 0.82, 1.0), Color("74b9d1"))
		_tint_model(glass, Color("74b9d1"))
		for mesh_node in glass.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh_node.mesh.get_surface_count():
				var pane := mesh_node.get_active_material(surface) as StandardMaterial3D
				if pane:
					var glowing := pane.duplicate() as StandardMaterial3D
					glowing.emission_enabled = true
					glowing.emission = Color("4eabd1")
					glowing.emission_energy_multiplier = 0.28
					glowing.roughness = 0.3
					mesh_node.set_surface_override_material(surface, glowing)
	for side in [-1.0, 1.0]:
		_place_arch("Roof_RoundTiles_6x10", Vector3(side * 7.2, 4.0, -15.5), 0.0, Vector3(0.56, 0.78, 0.72), Color("8068cf"))
	# Balconies, dressed window frames and wrought ornaments establish human scale.
	for side in [-1.0, 1.0]:
		_place_arch("Balcony_Simple_Straight", Vector3(side * 4.0, 3.08, -11.45), 0.0, Vector3(1.12, 1.0, 1.0))
		_place_arch("Prop_MetalFence_Ornament", Vector3(side * 4.0, 3.24, -10.8), 0.0, Vector3(1.0, 0.7, 1.0), Color("e8c776"))
	_place_arch("Stairs_Exterior_Straight", Vector3(0, 0.0, -9.3), 0.0, Vector3(1.6, 1.0, 1.8))
	for side in [-1.0, 1.0]:
		_place_arch("Prop_Vine1", Vector3(side * 6.4, 0.05, -11.8), 0.0, Vector3(0.8, 1.25, 1.0))
		_place_arch("Prop_Vine4", Vector3(side * 6.5, 2.9, -11.7), 0.0, Vector3(0.85, 1.1, 1.0))
		_place_arch("Prop_Vine9", Vector3(side * 4.2, 0.1, -11.72), 0.0, Vector3(0.55, 0.8, 0.8))
		var lantern := OmniLight3D.new()
		lantern.name = "Warm Academy Lantern"
		lantern.position = Vector3(side * 6.0, 2.15, -9.4)
		lantern.light_color = Color("ffc56f")
		lantern.light_energy = 0.48
		lantern.omni_range = 5.2
		add_child(lantern)
	# Flanking hexagonal towers are assembled from textured wall modules and the kit's roof.
	for side in [-1.0, 1.0]:
		_build_tower(Vector3(side * 8.3, 0, -15.6), 2.0)
	# A small rear tower appears above the ridge to give the Academy a distinct skyline.
	_build_tower(Vector3(0, 1.0, -21.0), 1.6, 0.64)
	_build_academy_collision()

func _build_academy_collision() -> void:
	var body := StaticBody3D.new()
	body.name = "Academy Building Collision"
	add_child(body)
	# Leave the rounded front doorway open while blocking the wall sections around it.
	_add_box_collider(body, Vector3(-4.1, 1.55, -12.0), Vector3(5.8, 3.1, 0.45))
	_add_box_collider(body, Vector3(4.1, 1.55, -12.0), Vector3(5.8, 3.1, 0.45))
	_add_box_collider(body, Vector3(0.0, 2.85, -12.0), Vector3(2.4, 0.5, 0.45))
	_add_box_collider(body, Vector3(0.0, 4.5, -12.0), Vector3(14.0, 3.0, 0.45))
	_add_box_collider(body, Vector3(0.0, 1.55, -20.0), Vector3(14.0, 3.1, 0.45))
	_add_box_collider(body, Vector3(0.0, 4.5, -20.0), Vector3(14.0, 3.0, 0.45))
	for side in [-1.0, 1.0]:
		_add_box_collider(body, Vector3(side * 7.0, 1.55, -16.0), Vector3(0.45, 3.1, 8.0))
		_add_box_collider(body, Vector3(side * 7.0, 4.5, -16.0), Vector3(0.45, 3.0, 8.0))

func _add_box_collider(parent: Node3D, at: Vector3, dimensions: Vector3) -> void:
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dimensions
	collision.shape = box
	collision.position = at
	parent.add_child(collision)

func _build_tower(origin: Vector3, radius: float, roof_scale := 0.62) -> void:
	for level in range(3):
		for segment in range(6):
			var angle := TAU * float(segment) / 6.0
			var pos := origin + Vector3(sin(angle) * radius, float(level) * 3.02, cos(angle) * radius)
			var piece := "Wall_UnevenBrick_Straight" if level != 1 or segment % 2 == 0 else "Wall_Plaster_Window_Wide_Round"
			_place_arch(piece, pos, angle)
	_place_arch("Roof_Tower_RoundTiles", origin + Vector3(0, 8.7, 0), 0.0, Vector3.ONE * roof_scale, Color("7861bf"))
	_place_arch("Prop_MetalFence_Ornament", origin + Vector3(0, 8.3, radius), 0.0, Vector3(0.46, 0.65, 0.45), Color("f4d68c"))

func _place_arch(asset: String, at: Vector3, yaw := 0.0, scale_value := Vector3.ONE, tint := Color.WHITE) -> Node3D:
	var packed := load(A + asset + ".gltf") as PackedScene
	if packed == null:
		push_warning("Missing architecture asset: " + asset)
		return null
	var node := packed.instantiate() as Node3D
	node.position = at
	node.rotation.y = yaw
	node.scale = scale_value
	add_child(node)
	if asset.begins_with("Roof_"):
		_colorize_roof(node, tint)
	elif tint != Color.WHITE:
		_tint_model(node, tint)
	return node

func _colorize_roof(model: Node3D, color: Color) -> void:
	for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
		if mesh_node.mesh == null: continue
		for surface in mesh_node.mesh.get_surface_count():
			var original: Material = mesh_node.get_active_material(surface)
			var material := original.duplicate() as StandardMaterial3D if original is StandardMaterial3D else StandardMaterial3D.new()
			material.albedo_texture = null
			material.albedo_color = color
			material.roughness = 0.72
			material.metallic = 0.02
			mesh_node.set_surface_override_material(surface, material)

func _tint_model(model: Node3D, tint: Color) -> void:
	for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh_node.mesh.get_surface_count():
			var original: Material = mesh_node.get_active_material(surface)
			if original is StandardMaterial3D:
				var material := original.duplicate() as StandardMaterial3D
				material.albedo_color = tint
				mesh_node.set_surface_override_material(surface, material)

func _build_courtyard() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "Sculpted Meadow"
	var ground_mesh := _create_terrain_mesh(180.0, 64)
	ground.mesh = ground_mesh
	var grass_material := ShaderMaterial.new()
	grass_material.shader = load("res://shaders/meadow_ground.gdshader")
	grass_material.set_shader_parameter("grass_albedo", load("res://assets/textures/Grass001_1K-JPG_Color.jpg"))
	ground.material_override = grass_material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	var ground_body := StaticBody3D.new()
	ground_body.name = "Meadow Heightmap Collision"
	var ground_collision := CollisionShape3D.new()
	var heightmap := HeightMapShape3D.new()
	heightmap.map_width = 65
	heightmap.map_depth = 65
	var height_samples := PackedFloat32Array()
	height_samples.resize(heightmap.map_width * heightmap.map_depth)
	for z_index in range(heightmap.map_depth):
		for x_index in range(heightmap.map_width):
			var world_x := -90.0 + float(x_index) * (180.0 / float(heightmap.map_width - 1))
			var world_z := -90.0 + float(z_index) * (180.0 / float(heightmap.map_depth - 1))
			height_samples[z_index * heightmap.map_width + x_index] = _terrain_height(world_x, world_z)
	heightmap.map_data = height_samples
	ground_collision.shape = heightmap
	ground_collision.scale = Vector3(180.0 / float(heightmap.map_width - 1), 1.0, 180.0 / float(heightmap.map_depth - 1))
	ground_body.add_child(ground_collision)
	add_child(ground_body)
	# A real stone tile asset builds a gently bending arrival lane and a broad forecourt.
	var paving := {}
	for i in range(19):
		var z := 17.0 - float(i) * 1.55
		var bend := sin(float(i) * 0.18) * 1.4
		for lane in range(-2, 3):
			_store_transform(paving, "Floor_UnevenBrick", Vector3(bend + float(lane) * 1.7, 0.015, z), 0.0, Vector3(0.86, 1, 0.86))
	for x in range(-5, 6):
		for z in range(-2, 3):
			_store_transform(paving, "Floor_Brick", Vector3(float(x) * 1.68, 0.02, -10.0 + float(z) * 1.65), 0.0, Vector3(0.85, 1, 0.85))
	_scatter_asset_batches(A, paving, true)
	# Low stone edging and an inset reflecting basin frame the approach.
	var edge_rocks := {}
	for side in [-1.0, 1.0]:
		for i in range(8):
			var rock_type: String = ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3", "Rock_Medium_4"][i % 4]
			_store_transform(edge_rocks, rock_type, Vector3(side * (6.6 + sin(float(i) * 0.37) * 0.4), -0.02, 12.0 - float(i) * 1.7), rng.randf_range(-PI, PI), Vector3(0.26, 0.18, 0.24))
	_scatter_asset_batches(N, edge_rocks, false)
	_build_wind_grass()

func _create_terrain_mesh(size: float, segments: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := size / float(segments)
	for z_index in segments:
		var z0 := -size * 0.5 + float(z_index) * step
		var z1 := z0 + step
		for x_index in segments:
			var x0 := -size * 0.5 + float(x_index) * step
			var x1 := x0 + step
			var a := Vector3(x0, _terrain_height(x0, z0), z0)
			var b := Vector3(x1, _terrain_height(x1, z0), z0)
			var c := Vector3(x0, _terrain_height(x0, z1), z1)
			var d := Vector3(x1, _terrain_height(x1, z1), z1)
			surface.add_vertex(a); surface.add_vertex(c); surface.add_vertex(b)
			surface.add_vertex(b); surface.add_vertex(c); surface.add_vertex(d)
	surface.generate_normals()
	return surface.commit()

func _terrain_height(x: float, z: float) -> float:
	var distance_from_play_area := Vector2(x, z + 4.0).length()
	var rise := smoothstep(38.0, 62.0, distance_from_play_area)
	return rise * (sin(x * 0.075 + sin(z * 0.035)) * 0.62 + cos(z * 0.11 - x * 0.025) * 0.32)

func _build_wind_grass() -> void:
	var grass_mesh := _make_grass_tuft()
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.use_colors = true
	multimesh.mesh = grass_mesh
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var phases: Array[Color] = []
	for index in range(2400):
		var x := rng.randf_range(-32.0, 32.0)
		var z := rng.randf_range(-28.0, 34.0)
		if absf(x) < 6.4 and z > -17.0 and z < 22.0: continue
		if absf(x) < 14.0 and z < -8.0 and z > -25.0: continue
		var scale_value := rng.randf_range(0.45, 0.82)
		var yaw := rng.randf_range(-PI, PI)
		transforms.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_value), Vector3(x, _terrain_height(x, z), z)))
		colors.append(Color.from_hsv(rng.randf_range(0.25, 0.34), rng.randf_range(0.25, 0.48), rng.randf_range(0.66, 0.95)))
		phases.append(Color(rng.randf(), 0, 0, 1))
	multimesh.instance_count = transforms.size()
	for index in transforms.size():
		multimesh.set_instance_transform(index, transforms[index])
		multimesh.set_instance_color(index, colors[index])
		multimesh.set_instance_custom_data(index, phases[index])
	var grass := MultiMeshInstance3D.new()
	grass.name = "Wind Swept Meadow Grass"
	grass.multimesh = multimesh
	wind_grass = grass
	var grass_material := ShaderMaterial.new()
	grass_material.shader = load("res://shaders/wind_grass.gdshader")
	grass_material.set_shader_parameter("wind_strength", 0.14)
	grass.material_override = grass_material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass.visibility_range_end = 82.0
	add_child(grass)
	grass_batches.append(grass)

func _make_grass_tuft() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade_index in 3:
		var angle := TAU * float(blade_index) / 3.0
		var side := Vector3(cos(angle), 0, sin(angle)) * 0.038
		var bend := Vector3(cos(angle + 0.7), 0, sin(angle + 0.7)) * 0.085
		var bottom := Vector3.ZERO
		var left := bottom - side
		var right := bottom + side
		var tip := Vector3(0, 0.42 + 0.06 * float(blade_index % 2), 0) + bend
		surface.add_vertex(left); surface.add_vertex(right); surface.add_vertex(tip)
	surface.generate_normals()
	return surface.commit()

func _build_nature() -> void:
	# Layered tree masses create a natural frame; imported tree scenes keep their bark and leaf textures.
	var tree_types := ["CommonTree_1", "CommonTree_3", "CherryBlossom_3", "GiantPine_2"]
	var trees := {}
	var tree_collision_body := StaticBody3D.new()
	tree_collision_body.name = "Tree Trunk Collisions"
	for i in range(48):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := 31.0 - float(i) * 1.45
		var spread := rng.randf_range(18.5, 32.0)
		if z < -12.0 and z > -25.0: spread += 8.0
		var x := side * spread + rng.randf_range(-2.2, 2.2)
		var type_index := 3 if i % 11 in [0, 1] else (2 if i % 7 == 0 else (1 if i % 3 == 0 else 0))
		var scale_value := rng.randf_range(0.72, 1.06)
		if type_index == 2: scale_value *= 0.34
		if type_index == 3: scale_value *= 0.32
		_store_transform(trees, tree_types[type_index], Vector3(x, 0, z), rng.randf_range(-0.2, 0.2), Vector3.ONE * scale_value)
		var trunk_radius := maxf(0.12, scale_value * 0.18)
		var trunk_height := maxf(trunk_radius * 2.0, scale_value * 4.8)
		var trunk_shape := CapsuleShape3D.new()
		trunk_shape.radius = trunk_radius
		trunk_shape.height = trunk_height
		var trunk_collision := CollisionShape3D.new()
		trunk_collision.shape = trunk_shape
		trunk_collision.position = Vector3(x, trunk_height * 0.5, z)
		tree_collision_body.add_child(trunk_collision)
	add_child(tree_collision_body)
	_scatter_asset_batches(N, trees, false)
	var bushes := {}
	for i in range(34):
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(5.5, 12.0), 0.0, rng.randf_range(-6.0, 20.0))
		if absf(pos.z + 11.0) < 3.0 and absf(pos.x) < 8.0: continue
		_store_transform(bushes, "Bush_Large_Flowers" if i % 3 == 0 else "Bush_Common_Flowers", pos, rng.randf_range(-PI, PI), Vector3.ONE * rng.randf_range(0.25, 0.42))
	_scatter_asset_batches(N, bushes, false)
	var undergrowth := {}
	for i in range(92):
		var pos := Vector3(rng.randf_range(-16.5, 16.5), 0, rng.randf_range(3.0, 19.0))
		if absf(pos.x) < 4.1 and pos.z < 17.0: continue
		var plant: String = ["Flower_1_Group", "Flower_3_Group", "Grass_Common_Tall", "Grass_Wispy_Tall", "Fern_1"][i % 5]
		_store_transform(undergrowth, plant, pos, rng.randf_range(-PI, PI), Vector3.ONE * rng.randf_range(0.15, 0.3))
	_scatter_asset_batches(N, undergrowth, false)
	var ferns := {}
	for i in range(40):
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(7.5, 16.0), 0, rng.randf_range(5.0, 27.0))
		_store_transform(ferns, "Fern_1" if i % 2 == 0 else "Fern_2", pos, rng.randf_range(-PI, PI), Vector3.ONE * rng.randf_range(0.32, 0.6))
	_scatter_asset_batches(N, ferns, false)
	var mushrooms := {}
	for i in range(30):
		var pos := Vector3(rng.randf_range(-25.0, 25.0), 0, rng.randf_range(5.0, 30.0))
		if absf(pos.x) < 6.0 and pos.z < 22.0: continue
		var mushroom: String = ["Mushroom_Common", "Mushroom_RedCap", "Mushroom_Laetiporus"][i % 3]
		_store_transform(mushrooms, mushroom, pos, rng.randf_range(-PI, PI), Vector3.ONE * rng.randf_range(0.22, 0.42))
	_scatter_asset_batches(N, mushrooms, false)
	# Alpine boulders and firs dissolve into the distance behind the lake.
	var mountains := {}
	for i in range(15):
		var x := -44.0 + float(i) * 6.3
		var peak := rng.randf_range(0.72, 1.25)
		_store_transform(mountains, "Rock_Big_1" if i % 2 == 0 else "Rock_Big_2", Vector3(x, -0.3, -64.0 - rng.randf_range(0, 10)), rng.randf_range(-0.3, 0.3), Vector3(peak * 2.2, peak * 2.6, peak * 1.9))
	_scatter_asset_batches(N, mountains, false)

func _place_nature(asset: String, at: Vector3, yaw := 0.0, scale_value := Vector3.ONE) -> Node3D:
	var packed := load(N + asset + ".gltf") as PackedScene
	if packed == null:
		push_warning("Missing nature asset: " + asset)
		return null
	var node := packed.instantiate() as Node3D
	node.position = at
	node.rotation.y = yaw
	node.scale = scale_value
	add_child(node)
	return node

func _store_transform(groups: Dictionary, asset: String, at: Vector3, yaw: float, scale_value: Vector3) -> void:
	if not groups.has(asset): groups[asset] = []
	var basis := Basis(Vector3.UP, yaw).scaled(scale_value)
	groups[asset].append(Transform3D(basis, at))

func _scatter_asset_batches(resource_root: String, groups: Dictionary, cast_shadow: bool) -> void:
	for asset in groups:
		var packed := load(resource_root + asset + ".gltf") as PackedScene
		if packed == null: continue
		var template := packed.instantiate() as Node3D
		add_child(template)
		var placements: Array = groups[asset]
		for source_mesh in template.find_children("*", "MeshInstance3D", true, false):
			if source_mesh.mesh == null: continue
			var local_transform: Transform3D = template.global_transform.affine_inverse() * source_mesh.global_transform
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = source_mesh.mesh
			multimesh.instance_count = placements.size()
			for i in placements.size():
				multimesh.set_instance_transform(i, placements[i] * local_transform)
			var batch := MultiMeshInstance3D.new()
			batch.name = "Batch_" + asset + "_" + source_mesh.name
			batch.multimesh = multimesh
			batch.material_override = source_mesh.material_override
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch.visibility_range_end = 140.0
			batch.visibility_range_end_margin = 10.0
			batch.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(batch)
			grass_batches.append(batch)
		template.queue_free()

func _build_lake_and_waterfall() -> void:
	var pool := MeshInstance3D.new()
	pool.name = "Moonwell Pool"
	var pool_mesh := PlaneMesh.new()
	pool_mesh.size = Vector2(13.0, 10.0)
	pool.mesh = pool_mesh
	pool.position = Vector3(17.5, 0.12, -22.0)
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/shallow_water.gdshader")
	water.set_shader_parameter("water_color", Color("48a8b8"))
	pool.material_override = water
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	var waterfall := MeshInstance3D.new()
	waterfall.name = "Silverfall"
	var sheet := QuadMesh.new()
	sheet.size = Vector2(4.0, 6.2)
	waterfall.mesh = sheet
	waterfall.position = Vector3(17.5, 3.1, -28.0)
	var veil := ShaderMaterial.new()
	veil.shader = load("res://shaders/waterfall.gdshader")
	veil.set_shader_parameter("water_color", Color(0.38, 0.78, 0.91, 0.82))
	waterfall.material_override = veil
	waterfall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(waterfall)
	var waterfall_rocks := {}
	for i in range(8):
		_store_transform(waterfall_rocks, "Rock_Medium_2", Vector3(12.5 + float(i % 4) * 2.3, 0.0, -27.8 - float(i / 4) * 1.2), 0.0, Vector3(0.56, 0.7, 0.5))
	_scatter_asset_batches(N, waterfall_rocks, false)

func _build_lesson_sites() -> void:
	var positions := [Vector3(-11, 0.0, 8), Vector3(11, 0.0, 8), Vector3(-12, 0, -4), Vector3(12, 0, -7), Vector3(-7, 0, 5), Vector3(7, 0, 5)]
	for i in QUESTS.size():
		var quest_id: String = QUESTS[i]
		var at: Vector3 = positions[i]
		var crystal := MeshInstance3D.new()
		crystal.name = "Lesson Crystal " + quest_id
		var crystal_mesh := PrismMesh.new()
		crystal_mesh.size = Vector3(0.36, 0.68, 0.34)
		crystal.mesh = crystal_mesh
		crystal.position = at + Vector3(0, 0.82, 0)
		crystal.rotation_degrees = Vector3(0, 15, 5)
		var gem := StandardMaterial3D.new()
		gem.albedo_color = QUEST_COLORS[i].lightened(0.32)
		gem.metallic = 0.32
		gem.roughness = 0.2
		gem.emission_enabled = true
		gem.emission = QUEST_COLORS[i]
		gem.emission_energy_multiplier = 1.1
		crystal.material_override = gem
		crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(crystal)
		animated_props.append({"node": crystal, "origin": crystal.position, "phase": rng.randf_range(0, TAU)})
		quest_crystals[quest_id] = crystal
		var ring := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.38
		ring_mesh.outer_radius = 0.43
		ring.mesh = ring_mesh
		ring.position = at + Vector3(0, 0.35, 0)
		ring.material_override = gem
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		var area := Area3D.new()
		area.position = at
		area.set_meta("quest_id", quest_id)
		area.set_meta("title", QUEST_TITLES[i])
		var collision := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 2.4
		collision.shape = shape
		area.add_child(collision)
		area.body_entered.connect(_on_site_entered.bind(area))
		area.body_exited.connect(_on_site_exited.bind(area))
		add_child(area)
		quest_sites[quest_id] = area

func _build_sky_magic() -> void:
	for side in [-1.0, 1.0]:
		var portal := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 1.32
		ring.outer_radius = 1.52
		portal.mesh = ring
		portal.name = "Moon Gate"
		portal.position = Vector3(side * 15.3, 2.25, -3.2)
		portal.rotation.y = 0.08 * side
		portal.rotation.x = PI * 0.5
		var portal_core := MeshInstance3D.new()
		var portal_quad := QuadMesh.new()
		portal_quad.size = Vector2(2.62, 2.62)
		portal_core.mesh = portal_quad
		portal_core.name = "Runic Portal Veil"
		portal_core.position = portal.position + Vector3(0, 0, -0.035)
		var portal_material := ShaderMaterial.new()
		portal_material.shader = load("res://shaders/portal_surface.gdshader")
		portal_material.set_shader_parameter("portal_color", Color("8254dc"))
		portal_core.material_override = portal_material
		portal_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(portal_core)
		var magic := StandardMaterial3D.new()
		magic.albedo_color = Color("b58aff")
		magic.metallic = 0.28
		magic.roughness = 0.22
		magic.emission_enabled = true
		magic.emission = Color("8e5aff")
		magic.emission_energy_multiplier = 1.8
		portal.material_override = magic
		portal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(portal)
		var mist := CPUParticles3D.new()
		mist.add_to_group("magic_particles")
		mist.add_to_group("magic_particles")
		mist.position = portal.position
		mist.amount = 18
		mist.lifetime = 3.8
		mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		mist.emission_sphere_radius = 1.8
		mist.direction = Vector3(0, 1, 0)
		mist.spread = 180.0
		mist.gravity = Vector3(0, 0.18, 0)
		mist.initial_velocity_min = 0.08
		mist.initial_velocity_max = 0.42
		mist.scale_amount_min = 0.035
		mist.scale_amount_max = 0.09
		var draw := SphereMesh.new()
		draw.radius = 0.08
		draw.height = 0.16
		mist.mesh = draw
		var particle_mat := StandardMaterial3D.new()
		particle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		particle_mat.albedo_color = Color(0.71, 0.57, 1.0, 0.82)
		particle_mat.emission_enabled = true
		particle_mat.emission = Color("9d72ff")
		mist.material_override = particle_mat
		add_child(mist)

func _process(delta: float) -> void:
	var time := Time.get_ticks_msec() * 0.001
	for item in animated_props:
		var node: MeshInstance3D = item.node
		if is_instance_valid(node):
			node.position.y = item.origin.y + sin(time * 1.3 + item.phase) * 0.12
			node.rotation.y = sin(time * 0.45 + item.phase) * 0.45
	_performance_report_elapsed += delta
	if _performance_report_elapsed >= 1.0:
		_performance_report_elapsed = 0.0
		GodotVueBridge.report_performance(Engine.get_frames_per_second(), graphics_profile)
	if OS.has_feature("web") and player:
		_player_report_elapsed += delta
		if _player_report_elapsed >= 0.25:
			_player_report_elapsed = 0.0
			GodotVueBridge.report_player_state(player.global_position, player.velocity, player.is_on_floor())

func _on_site_entered(body: Node3D, area: Area3D) -> void:
	if body == player:
		nearby_site = str(area.get_meta("quest_id"))
		hud.show_hint("Нажми E · " + str(area.get_meta("title")))

func _on_site_exited(body: Node3D, area: Area3D) -> void:
	if body == player and nearby_site == str(area.get_meta("quest_id")):
		nearby_site = ""
		hud.show_hint("WASD · движение   Shift · бег   Space · прыжок   ЛКМ + движение · камера   E · исследовать")

func _interact() -> void:
	if not nearby_site.is_empty():
		hud.open_quest(nearby_site)

func _complete_quest(quest_id: String) -> void:
	ProgressStore.mark_complete(quest_id)
	if quest_crystals.has(quest_id):
		var crystal: MeshInstance3D = quest_crystals[quest_id]
		if is_instance_valid(crystal) and crystal.material_override is StandardMaterial3D:
			crystal.material_override.emission_energy_multiplier = 2.2

func _apply_progress(progress: Dictionary) -> void:
	for quest_id in progress.get("done", []):
		_complete_quest(str(quest_id))

func _capture_initial_frame(output_path: String) -> void:
	await get_tree().create_timer(4.0).timeout
	await RenderingServer.frame_post_draw
	var camera: Camera3D = player.get_node("CameraPivot/SpringArm3D/Camera3D")
	print("REDESIGN_DIAG camera=%s forward=%s root=%s meshes=%d" % [camera.global_position, -camera.global_basis.z, global_position, find_children("*", "MeshInstance3D", true, false).size()])
	var result := get_viewport().get_texture().get_image().save_png(output_path)
	print("Screenshot saved: %s (%s)" % [output_path, error_string(result)])
	get_tree().quit(0 if result == OK else 1)

func _run_fps_benchmark(seconds: int) -> void:
	await get_tree().create_timer(2.0).timeout
	var samples: Array[int] = []
	for _second in seconds:
		await get_tree().create_timer(1.0).timeout
		samples.append(Engine.get_frames_per_second())
	print("FPS_BENCHMARK resolution=1280x720 average=%d min=%d samples=%s" % [roundi(float(samples.reduce(func(a, b): return a + b, 0)) / samples.size()), samples.min(), str(samples)])
	get_tree().quit()
