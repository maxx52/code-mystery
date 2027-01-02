extends Node3D
## Art-directed Academy showcase built from imported Quaternius CC0 assets.

const PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const PIXEL_SCENE := preload("res://scenes/characters/pixel.tscn")
const CRYSTAL_GARDEN := preload("res://scripts/world/crystal_garden.gd")
const HUD_SCENE := preload("res://scenes/ui/world_hud.tscn")
const A := "res://assets/models/redesign/architecture/"
const N := "res://assets/models/redesign/nature/"

const GARDEN_TREES := [Vector2(12.8, 2.2), Vector2(16.5, 0.3), Vector2(15.0, 6.8)]
const REST_AREAS := [Vector2(-6.5, 12.6), Vector2(6.7, 13.0)]
const LESSON_ARTIFACT := preload("res://scripts/world/lesson_artifact.gd")
const ARTIFACT_PATH := "res://assets/models/lesson_artifacts/"
const KIRA_BUILD_ID := preload("res://scripts/integration/godot_vue_bridge.gd").BUILD_ID
const QUESTS := ["portal", "library", "robot", "forest", "loops", "while"]
const QUEST_TITLES := ["Площадь портала", "Волшебная библиотека", "Мастерская механизмов", "Древние лесные ворота", "Звёздный мост", "Поляна светлячков"]
const QUEST_COLORS := [Color("a56bff"), Color("6fc6ff"), Color("ffc56b"), Color("75e3b2"), Color("ffda72"), Color("b8f58f")]
const QUEST_POSITIONS := {
	"portal": Vector3(3.0, 0, 1.5),
	"library": Vector3(-30, 0, -16),
	"robot": Vector3(30, 0, -16),
	"forest": Vector3(-32, 0, 22),
	"loops": Vector3(32, 0, 22),
	"while": Vector3(0, 0, 52),
	"arrays": Vector3(-13, 0, 25),
	"alchemy": Vector3(16, 0, -34),
	"functions": Vector3(10, 0, 18),
	"function-parameters": Vector3(0, 0, 30),
	"creature-sanctuary": Vector3(12, 0, 33),
	"magic-library": Vector3(-12, 0, 36)
}

var mechanism_tower: Node3D
var spell_hall: Node3D
var crystal_garden: Node3D
var player: AcademyPlayer
var pixel: Node3D
var hud: AcademyWorldHUD
var nearby_site := ""
var location_parts: Dictionary = {}
var quest_sites: Dictionary = {}
var lesson_artifacts: Dictionary = {}
var progress_initialized := false
var animated_props: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var academy_glass: Array[StandardMaterial3D] = []
var evening_mode := false
var observatory := preload("res://scripts/world/academy_spires.gd").new()
var environment: Environment
var sun_light: DirectionalLight3D
var grass_batches: Array[MultiMeshInstance3D] = []
var courtyard_grass: MultiMeshInstance3D
var wind_grass: MultiMeshInstance3D
var graphics_profile := 1
var _performance_report_elapsed := 0.0
var _frame_time_window: Array[float] = []
var _player_report_elapsed := 0.0
var route_paths: Array = []
var paving_routes: Array = []
var paving_circles: Array = []
var alchemy_parts: Dictionary = {}
var _material_cache: Dictionary = {}
var _unlock_state: Dictionary = {}
var _reveal_scales: Dictionary = {}
var _reveal_tween: Tween
var _reveal_particles: CPUParticles3D
var _decor := preload("res://scripts/world/decor_queue.gd").new()
var _first_draw := false
var _essential_drawn := false
var _playable := false
var _decor_pending := OS.has_feature("web")

func _cached_material(key: String, make: Callable) -> Material:
	if not _material_cache.has(key):
		_material_cache[key] = make.call()
	return _material_cache[key]

func _startup_mark(stage: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("performance.mark('academy-" + stage + "')", true)

func _ready() -> void:
	_startup_mark("ready-start")
	rng.seed = 2_634_110
	_build_environment()
	_build_clouds()
	_startup_mark("sky")
	_build_academy()
	_startup_mark("architecture")
	_build_courtyard()
	_build_lesson_architecture()
	_build_nature()
	_startup_mark("nature")
	_build_lake_and_waterfall()
	_build_lesson_sites()
	_build_location("arrays", _build_crystal_site)
	_build_location("functions", _build_spell_hall)
	_build_location("function-parameters", _build_mechanism_tower)
	_build_location("creature-sanctuary", _build_sanctuary)
	_build_location("magic-library", _build_magic_library)
	preload("res://scripts/world/star_garden.gd").new().build(self)
	_build_sky_magic()
	_startup_mark("world")
	player = PLAYER_SCENE.instantiate()
	player.position = Vector3(0, _terrain_height(0, 14) + 0.06, 14)
	add_child(player)
	player.camera_pivot.rotation = Vector3(0.095, 0.24, 0)
	var spring_arm: SpringArm3D = player.get_node("CameraPivot/SpringArm3D")
	spring_arm.spring_length = 5.2
	var opening_camera: Camera3D = player.get_node("CameraPivot/SpringArm3D/Camera3D")
	opening_camera.fov = 54.0
	GodotVueBridge.report_camera_state(player.camera_pivot.rotation.y, player.camera_pivot.rotation.x, spring_arm.spring_length)
	pixel = PIXEL_SCENE.instantiate()
	add_child(pixel)
	var follower := pixel as PixelFollower
	follower.follow_offset.x = 1.15
	follower.follow_target = player
	follower.global_position = player.global_position + player.visual_root.global_basis * follower.follow_offset
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	hud.reveal_skip_requested.connect(_skip_location_reveal)
	player.set_world_hud(hud)
	hud.evening_changed.connect(_set_evening)
	hud.character_style_changed.connect(pixel.set_beta_character)
	pixel.set_beta_character(_character_beta_enabled(), false)
	_startup_mark("characters")
	hud.cursor_release_requested.connect(player.release_mouse)
	player.graphics_profile_requested.connect(_apply_graphics_profile)
	player.interacted.connect(_interact)
	GodotVueBridge.quest_completed.connect(_complete_quest)
	GodotVueBridge.graphics_profile_requested.connect(_apply_graphics_profile)
	GodotVueBridge.progress_received.connect(_apply_progress)
	GodotVueBridge.pixel_state_requested.connect(pixel.set_emotion_state)
	GodotVueBridge.character_style_requested.connect(_set_character_style)
	for quest_id in ProgressStore.done:
		_complete_quest(quest_id, false)
	_refresh_unlocks()
	GodotVueBridge.sync_progress()
	_apply_graphics_profile(1)
	MaterialHarmonizer.harmonize_tree(self)
	if OS.is_debug_build():
		_report_kira_build_diagnostics()
	_startup_mark("bridge")
	if OS.has_feature("web"):
		RenderingServer.frame_post_draw.connect(_on_first_draw, CONNECT_ONE_SHOT)
	if "--day" not in OS.get_cmdline_user_args():
		hud.find_child("Evening", true, false).button_pressed = true
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-plaza-views="):
			_capture_plaza_views(argument.trim_prefix("--capture-plaza-views="))
			break
		if argument.begins_with("--capture-six-views="):
			_capture_six_views(argument.trim_prefix("--capture-six-views="))
			break
		if argument.begins_with("--capture-image="):
			_capture_initial_frame(argument.trim_prefix("--capture-image="))
			break
		if argument.begins_with("--capture-alchemy="):
			_capture_alchemy_view(argument.trim_prefix("--capture-alchemy="))
			break
		if argument.begins_with("--capture-character-diagnostics="):
			_capture_character_diagnostics(argument.trim_prefix("--capture-character-diagnostics="))
			break
		if argument.begins_with("--benchmark-seconds="):
			_run_fps_benchmark(maxi(1, int(argument.trim_prefix("--benchmark-seconds="))))
			break
		if argument.begins_with("--profile83="):
			var probe83: Node = load("res://tests/profile83.gd").new()
			add_child(probe83)
			probe83.run.call_deferred(self, argument.get_slice("=", 1))
			break
		if argument == "--test-movement":
			var probe: Node = load("res://tests/movement_camera_test.gd").new()
			add_child(probe)
			probe.run(player)
			break
		if argument == "--test-library12" or argument.begins_with("--capture-library12="):
			var probe: Node = load("res://tests/library12_test.gd").new()
			add_child(probe)
			probe.run(self, "" if argument == "--test-library12" else argument.get_slice("=", 1))
			break
		if argument == "--test-sanctuary" or argument.begins_with("--capture-sanctuary="):
			var probe: Node = load("res://tests/sanctuary_test.gd").new()
			add_child(probe)
			probe.run(self, "" if argument == "--test-sanctuary" else argument.get_slice("=", 1))
			break
		if argument == "--test-world-quality":
			var quality_probe: Node = load("res://tests/world_quality_test.gd").new()
			add_child(quality_probe)
			quality_probe.run()
			break
		if argument == "--test-crystal-garden":
			var garden_probe: Node = load("res://tests/crystal_garden_test.gd").new()
			add_child(garden_probe)
			garden_probe.run(player)
			break
		if argument == "--test-character-style":
			var character_probe: Node = load("res://tests/character_style_test.gd").new()
			add_child(character_probe)
			character_probe.run(player, pixel)
			break
		if argument == "--test-star-bridge":
			var bridge_probe: Node = load("res://tests/star_bridge_traversal_test.gd").new()
			add_child(bridge_probe)
			bridge_probe.run(player)
			break
		if argument.begins_with("--capture-tower=") or argument == "--test-tower":
			var test: Node = load("res://tests/mechanism_tower_test.gd").new()
			add_child(test)
			test.run(self, "" if argument == "--test-tower" else argument.get_slice("=", 1))
			break
		if argument.begins_with("--capture-spells=") or argument == "--test-spells":
			var check: Node = load("res://tests/spell_hall_test.gd").new()
			add_child(check)
			check.run(self, "" if argument == "--test-spells" else argument.get_slice("=", 1))
			break
		if argument == "--test-alchemy-lab":
			var alchemy_probe: Node = load("res://tests/alchemy_lab_test.gd").new()
			add_child(alchemy_probe)
			alchemy_probe.run(player)
			break

func _character_beta_enabled() -> bool:
	var config := ConfigFile.new()
	return config.load("user://character_settings.cfg") == OK and bool(config.get_value("characters", "beta", false))

func _set_character_style(use_beta: bool) -> void:
	if hud:
		hud.character_style_changed.emit(use_beta)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	environment = Environment.new()
	var env := environment
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://shaders/storybook_sky.gdshader")
	sky_material.set_shader_parameter("cloud_alpha_map", load("res://assets/textures/academy_sky_clouds.png"))
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.34
	env.ambient_light_color = Color("ffe8c8")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.90
	env.fog_enabled = true
	env.fog_light_color = Color("d8c8b0")
	env.fog_density = 0.00048
	env.fog_sky_affect = 0.0
	world.environment = env
	add_child(world)
	sun_light = DirectionalLight3D.new()
	sun_light.name = "Golden Hour Sun"
	sun_light.rotation_degrees = Vector3(-46, -30, 0)
	sun_light.light_color = Color("ffd8a8")
	sun_light.light_energy = 1.05
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 48.0
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_blend_splits = true
	add_child(sun_light)
	var fill := OmniLight3D.new()
	fill.name = "Warm Fill Light"
	fill.position = Vector3(0, 12, 6)
	fill.light_color = Color("ffe4c8")
	fill.light_energy = 0.18
	fill.omni_range = 42.0
	add_child(fill)

func _build_clouds() -> void:
	# Avoid broad transparent quads which read as blurry rectangles from the ground.
	pass

func _report_kira_build_diagnostics() -> void:
	if not is_instance_valid(player): return
	var model: Node3D = player._current_character_model()
	var mesh := model.find_child("geometry_0", true, false) as MeshInstance3D if model else null
	if mesh == null or mesh.mesh == null:
		print("KIRA_DIAG build=%s model=%s mesh=missing" % [KIRA_BUILD_ID, model.name if model else "missing"])
		return
	var colors: PackedColorArray = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var left_eye := false
	var right_eye := false
	for color in colors:
		if color.b > 0.16 and color.b < 0.22 and absf(color.g - 0.5) < 0.03 and absf(absf(color.r - 0.5) - 0.076) < 0.03:
			if color.r < 0.5: left_eye = true
			else: right_eye = true
	var shader_name := "none"
	if mesh.material_override is ShaderMaterial:
		shader_name = str((mesh.material_override as ShaderMaterial).shader.resource_path)
	print("KIRA_DIAG build=%s style=%s model=%s shader=%s color_vertices=%d left_eye=%s right_eye=%s" % [KIRA_BUILD_ID, "beta" if player._using_beta_character() else "classic", model.name, shader_name, colors.size(), left_eye, right_eye])

func _on_first_draw() -> void:
	_startup_mark("draw") # Older diagnostic clients.
	_startup_mark("first_frame")
	_first_draw = true
	_measure_essential_draw()

func _measure_essential_draw() -> void:
	var ground := get_node("Sculpted Meadow") as MeshInstance3D
	var portal := get_node("Portal Plaza Shimmer") as MeshInstance3D
	if not (player.is_visible_in_tree() and pixel.is_visible_in_tree()
			and ground.is_visible_in_tree() and ground.layers != 0
			and portal.is_visible_in_tree() and portal.layers != 0):
		RenderingServer.frame_post_draw.connect(_measure_essential_draw, CONNECT_ONE_SHOT)
		return
	_essential_drawn = true
	_startup_mark("essential_world_ready")

func _advance_startup() -> void:
	if not _playable and _essential_drawn and progress_initialized and not player._modal_open \
			and player.is_physics_processing() and player.is_on_floor():
		_playable = true
		_startup_mark("first_playable_frame")
	if _decor_pending and _decor.advance():
		_decor_pending = false
		RenderingServer.frame_post_draw.connect(_startup_mark.bind("full_visible_world_ready"), CONNECT_ONE_SHOT)

func _set_evening(enabled: bool) -> void:
	evening_mode = enabled
	observatory.set_evening(enabled)
	var sky := environment.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter("evening", enabled)
	sun_light.light_color = Color("d4b8ff") if enabled else Color("ffd8a8")
	sun_light.light_energy = 0.48 if enabled else 1.05
	environment.ambient_light_color = Color("8a78c4") if enabled else Color("ffe8c8")
	environment.fog_light_color = Color("7a6a94") if enabled else Color("d8c8b0")
	for lamp in get_tree().get_nodes_in_group("entrance_lights"):
		lamp.light_energy = 1.45 if enabled else 0.26
	get_tree().call_group("lodge_fronts", "set_evening", enabled)
	for glass: StandardMaterial3D in academy_glass:
		glass.emission = Color("ffac49") if enabled else Color("65aabf")
		glass.emission_energy_multiplier = 1.35 if enabled else 0.14
	_update_ambient()

func _update_ambient() -> void:
	environment.ambient_light_energy = [0.3, 0.36, 0.4][graphics_profile] * (0.62 if evening_mode else 1.0)

func _apply_graphics_profile(profile: int) -> void:
	graphics_profile = clampi(profile, 0, 2)
	var shadow_distance: float = [0.0, 0.0, 48.0][graphics_profile]
	var shadow_atlas: int = [512, 512, 1024][graphics_profile]
	var cull_distance: float = [46.0, 82.0, 140.0][graphics_profile]
	if sun_light:
		# Compatibility shadows are expensive on integrated GPUs; reserve them for High.
		sun_light.shadow_enabled = graphics_profile == 2
		sun_light.directional_shadow_max_distance = shadow_distance
		RenderingServer.directional_shadow_atlas_set_size(shadow_atlas, true)
	if environment:
		_update_ambient()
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
			particles.amount = [12, 32, 48][graphics_profile]
	if courtyard_grass:
		courtyard_grass.visibility_range_end = [22.0, 34.0, 44.0][graphics_profile]
	if wind_grass and wind_grass.multimesh:
		wind_grass.multimesh.visible_instance_count = mini([1900, 2800, -1][graphics_profile], wind_grass.multimesh.instance_count)

func _capture_six_views(output_dir: String) -> void:
	var absolute_dir := ProjectSettings.globalize_path(output_dir) if output_dir.begins_with("user://") or output_dir.begins_with("res://") else output_dir
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var pivot := player.camera_pivot
	var original_rotation := pivot.rotation
	var original_position := player.global_position
	var original_visual_yaw := player.visual_root.rotation.y
	var spring := player.spring_arm.spring_length
	player.spring_arm.spring_length = 10.5
	var file_names := ["01-portal-plaza.png", "02-library.png", "03-robot-workshop.png", "04-forest-gate.png", "05-star-bridge.png", "06-firefly-glen.png"]
	for index in QUESTS.size():
		var quest_id: String = QUESTS[index]
		var center: Vector3 = QUEST_POSITIONS[quest_id]
		var start := Vector3(center.x, _terrain_height(center.x, center.z + 10.0) + 0.05, center.z + 10.0)
		var view_yaw := 0.0
		if quest_id == "loops":
			start = Vector3(center.x - 1.0, 0.0, center.z + 1.8)
			start.y = _bridge_deck_height(start.x, start.z) + 0.08
		elif quest_id == "while":
			start = Vector3(-10.0, _terrain_height(-10.0, center.z + 10.0) + 0.05, center.z + 10.0)
			view_yaw = PI * 0.25
		player.global_position = start
		player.velocity = Vector3.ZERO
		player.visual_root.rotation.y = PI
		pivot.global_position = start + Vector3(0, 1.52, 0)
		pivot.rotation = Vector3(-0.09, view_yaw, 0.0)
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var path := absolute_dir.path_join(file_names[index])
		var result := get_viewport().get_texture().get_image().save_png(path)
		print("LOCATION_CAPTURE %s %s" % [quest_id, path])
	pivot.rotation = original_rotation
	pivot.global_position = original_position + Vector3(0, 1.52, 0)
	player.global_position = original_position
	player.visual_root.rotation.y = original_visual_yaw
	player.spring_arm.spring_length = spring
	get_tree().quit()

func _capture_alchemy_view(output_path: String) -> void:
	var absolute_path := ProjectSettings.globalize_path(output_path) if output_path.begins_with("user://") or output_path.begins_with("res://") else output_path
	var center: Vector3 = QUEST_POSITIONS["alchemy"]
	var start := Vector3(center.x, _terrain_height(center.x, center.z + 7.0) + 0.06, center.z + 7.0)
	player.global_position = start
	player.velocity = Vector3.ZERO
	player.visual_root.rotation.y = PI
	player.camera_pivot.global_position = start + Vector3(0, 1.52, 0)
	player.camera_pivot.rotation = Vector3(-0.11, 0.0, 0.0)
	player.spring_arm.spring_length = 12.5
	await get_tree().create_timer(1.4).timeout
	await RenderingServer.frame_post_draw
	var result := get_viewport().get_texture().get_image().save_png(absolute_path)
	print("ALCHEMY_CAPTURE %s result=%s" % [absolute_path, error_string(result)])
	get_tree().quit(0 if result == OK else 1)

func _capture_plaza_views(output_dir: String) -> void:
	var absolute_dir := ProjectSettings.globalize_path(output_dir) if output_dir.begins_with("user://") or output_dir.begins_with("res://") else output_dir
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var pivot := player.camera_pivot
	var spring := player.spring_arm.spring_length
	var actor_visibility := player.visible
	var pixel_visibility := pixel.visible
	var views := [
		{"name": "01-square-overview.png", "player": Vector3(0, 0, 15), "yaw": 0.0, "pitch": -0.16, "zoom": 13.0},
		{"name": "02-academy-close.png", "player": Vector3(5, 0, -3), "yaw": 0.0, "pitch": -0.06, "zoom": 10.0, "hide_actor": true},
		{"name": "03-grand-entrance.png", "player": Vector3(0, 0, -5), "yaw": 0.0, "pitch": -0.04, "zoom": 6.0, "hide_actor": true},
		{"name": "04-rune-portal.png", "player": Vector3(3, 0, 9), "yaw": 0.0, "pitch": -0.12, "zoom": 7.0, "hide_actor": true},
		{"name": "05-fountain-garden.png", "player": Vector3(-11, 0, 9), "yaw": -0.62, "pitch": -0.12, "zoom": 7.0, "hide_actor": true},
		{"name": "06-high-court.png", "player": Vector3(0, 0, 8.0), "yaw": 0.0, "pitch": -0.72, "zoom": 19.0, "hide_actor": true}
	]
	for view in views:
		var pos: Vector3 = view.player
		player.visible = not bool(view.get("hide_actor", false))
		pixel.visible = not bool(view.get("hide_actor", false))
		pos.y = _terrain_height(pos.x, pos.z) + 0.06
		player.global_position = pos
		player.velocity = Vector3.ZERO
		pivot.global_position = pos + Vector3(0, 1.52, 0)
		pivot.rotation = Vector3(view.pitch, view.yaw, 0.0)
		player.spring_arm.spring_length = view.zoom
		await get_tree().create_timer(1.1).timeout
		await RenderingServer.frame_post_draw
		var path := absolute_dir.path_join(view.name)
		var result := get_viewport().get_texture().get_image().save_png(path)
		print("PLAZA_CAPTURE %s %s result=%s" % [view.name, path, error_string(result)])
	player.spring_arm.spring_length = spring
	player.visible = actor_visibility
	pixel.visible = pixel_visibility
	get_tree().quit()

func _capture_character_diagnostics(output_dir: String) -> void:
	var absolute_dir := ProjectSettings.globalize_path(output_dir) if output_dir.begins_with("user://") or output_dir.begins_with("res://") else output_dir
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var beta := not output_dir.ends_with("classic")
	player.set_beta_character(beta, false)
	pixel.set_beta_character(beta, false)
	player.set_physics_process(false)
	pixel.set_process(false)
	var pivot := player.camera_pivot
	var spring := player.spring_arm.spring_length
	var original_position := player.global_position
	var original_visual_yaw := player.visual_root.rotation.y
	var start := Vector3(0.0, _terrain_height(0.0, 12.0) + 0.06, 12.0)
	player.global_position = start
	player.velocity = Vector3.ZERO
	player.visual_root.rotation.y = PI
	pixel.global_position = start + Vector3(1.05, 1.35, 0.95)
	pixel.rotation = Vector3(0, 0, 0)
	pixel.set_emotion_state("idle")
	var shots := [
		{"name": "01-kira-beta-front.png", "yaw": 0.0, "pitch": -0.06, "zoom": 4.3, "height": 1.35, "facing": 0.0},
		{"name": "02-kira-beta-back.png", "yaw": 0.0, "pitch": -0.06, "zoom": 4.3, "height": 1.35, "facing": PI},
		{"name": "03-kira-beta-side.png", "yaw": 0.0, "pitch": -0.06, "zoom": 4.3, "height": 1.35, "facing": PI * 0.5},
		{"name": "04-kira-beta-face.png", "yaw": 0.0, "pitch": 0.02, "zoom": 1.5, "height": 1.62, "facing": 0.0}
	]
	for shot in shots:
		player.visual_root.rotation.y = float(shot.facing)
		pivot.global_position = player.global_position + Vector3(0, float(shot.height), 0)
		pivot.rotation = Vector3(float(shot.pitch), float(shot.yaw), 0.0)
		player.spring_arm.spring_length = float(shot.zoom)
		await get_tree().create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		var path := absolute_dir.path_join(str(shot.name))
		var result := get_viewport().get_texture().get_image().save_png(path)
		print("CHARACTER_CAPTURE %s %s result=%s" % [shot.name, path, error_string(result)])
	# Pixel close-ups: the camera rig follows Kira, so hide her and frame Pixel in her place.
	pixel.global_position = player.global_position + Vector3(0.0, 1.32, 0.0)
	pixel.rotation = Vector3(0, 0, 0)
	pixel.set_emotion_state("idle")
	player.visible = false
	pivot.rotation = Vector3(0.02, 0.0, 0.0)
	player.spring_arm.spring_length = 1.0
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var pixel_face_path := absolute_dir.path_join("05-pixel-beta-face.png")
	var pixel_face_result := get_viewport().get_texture().get_image().save_png(pixel_face_path)
	print("CHARACTER_CAPTURE 05-pixel-beta-face.png %s result=%s" % [pixel_face_path, error_string(pixel_face_result)])
	pivot.rotation = Vector3(0.06, 0.0, 0.0)
	player.spring_arm.spring_length = 2.15
	await RenderingServer.frame_post_draw
	var pixel_flight_path := absolute_dir.path_join("06-pixel-beta-flight.png")
	var pixel_flight_result := get_viewport().get_texture().get_image().save_png(pixel_flight_path)
	print("CHARACTER_CAPTURE 06-pixel-beta-flight.png %s result=%s" % [pixel_flight_path, error_string(pixel_flight_result)])
	for pose in ["front","side","back","joy"]:
		pixel.rotation.y = {"front":0.0,"side":PI/2,"back":PI,"joy":0.0}[pose]
		if pose == "joy": pixel.set_emotion_state("success")
		await get_tree().create_timer(0.45).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(absolute_dir.path_join("pixel-"+pose+".png"))
	pixel.set_emotion_state("idle")
	player.visible = true
	# Kira mid-stride so locomotion can be reviewed from a still image.
	player.visual_root.rotation.y = PI * 0.5
	pivot.global_position = player.global_position + Vector3(0, 1.3, 0)
	pivot.rotation = Vector3(-0.04, 0.0, 0.0)
	player.spring_arm.spring_length = 4.3
	if player.anim_player and player.anim_player.has_animation("Walk"):
		player._set_locomotion_animation("Walk", 1.0)
	await get_tree().create_timer(0.55).timeout
	await RenderingServer.frame_post_draw
	var walk_path := absolute_dir.path_join("07-kira-beta-walking.png")
	var walk_result := get_viewport().get_texture().get_image().save_png(walk_path)
	print("CHARACTER_CAPTURE 07-kira-beta-walking.png %s result=%s" % [walk_path, error_string(walk_result)])
	# Artifact interaction: stand at the portal artifact and show its proximity response.
	for key in ["portal","alchemy"]:
		var artifact: Node3D = lesson_artifacts.get(key)
		if artifact == null: continue
		var artifact_position: Vector3 = artifact.global_position
		player.global_position = artifact_position + Vector3(0.0, -0.75, 2.8)
		player.visual_root.rotation.y = 0.0
		pivot.global_position = player.global_position + Vector3(0, 1.5, 0)
		pivot.rotation = Vector3(-0.1, 0.0, 0.0)
		player.spring_arm.spring_length = 4.6
		artifact.nearby = true
		artifact.call("_process", 0.5)
		pixel.global_position = player.global_position + Vector3(1.05, 1.35, 0.95)
		pixel.rotation = Vector3(0, 0, 0)
		await get_tree().create_timer(1.1).timeout
		await RenderingServer.frame_post_draw
		var artifact_path := absolute_dir.path_join("08-"+key+".png")
		var artifact_result := get_viewport().get_texture().get_image().save_png(artifact_path)
		print("CHARACTER_CAPTURE 08-artifact-interaction.png %s result=%s" % [artifact_path, error_string(artifact_result)])
		artifact.nearby = false
	# Both characters in front of the academy.
	player.global_position = Vector3(2.0, _terrain_height(2.0, 8.0) + 0.06, 8.0)
	player.visual_root.rotation.y = 0.0
	pixel.global_position = player.global_position + Vector3(1.45, 1.3, 0.9)
	pixel.rotation = Vector3(0, 0, 0)
	pixel.set_emotion_state("idle")
	pivot.global_position = player.global_position + Vector3(0, 1.35, 0)
	pivot.rotation = Vector3(-0.07, 0.0, 0.0)
	player.spring_arm.spring_length = 7.2
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	var pair_path := absolute_dir.path_join("09-characters-near-academy.png")
	var pair_result := get_viewport().get_texture().get_image().save_png(pair_path)
	print("CHARACTER_CAPTURE 09-characters-near-academy.png %s result=%s" % [pair_path, error_string(pair_result)])
	player.global_position = original_position
	player.visual_root.rotation.y = original_visual_yaw
	player.spring_arm.spring_length = spring
	player.set_physics_process(true)
	pixel.set_process(true)
	get_tree().quit(0)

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
	# Fairy-tale academy castle assembled from CC0 plaster, glazing and roofs.
	# Multi-level silhouette with towers, spires, arched windows and golden details.
	var front_z := -12.0
	_seal_building(Vector3(0, 0, -16), Vector2(14, 8), Color("b9a489"))
	for i in range(-3, 4):
		var x := float(i) * 2.0
		var wall := "Wall_Plaster_Door_Round" if i == 0 else ("Wall_Plaster_Window_Wide_Round" if abs(i) == 1 or abs(i) == 3 else "Wall_Plaster_Straight")
		_place_arch(wall, Vector3(x, 0.0, front_z), 0.0, Vector3.ONE, Color("e8dccf"))
		var upper_wall := "Wall_Plaster_Window_Wide_Round" if abs(i) == 1 or abs(i) == 3 else "Wall_Plaster_Straight"
		_place_arch(upper_wall, Vector3(x, 3.02, front_z), 0.0, Vector3.ONE, Color("f2ead8"))
		_place_arch("Wall_Plaster_Straight", Vector3(x, 0.0, -20.0), PI, Vector3.ONE, Color("d8c9ae"))
		_place_arch("Wall_Plaster_Straight", Vector3(x, 3.02, -20.0), PI, Vector3.ONE, Color("eaddc8"))
	for side: float in [-1.0, 1.0]:
		for segment in range(1, 4):
			var z := front_z - float(segment) * 2.0
			var wall := "Wall_Plaster_Window_Wide_Round" if segment == 2 else "Wall_Plaster_Straight"
			_place_arch(wall, Vector3(side * 7.0, 0.0, z), side * PI * 0.5, Vector3.ONE, Color("e8dccf"))
			if segment == 2:
				_fit_arch("Window_Wide_Round1", Vector3(side * 7.03, 1.0, z), side * PI * 0.5, Vector3(1.02, 0.99, 1.0), Color("7fb6c0"))
			_place_arch("Wall_Plaster_Straight", Vector3(side * 7.0, 3.02, z), side * PI * 0.5, Vector3.ONE, Color("f2ead8"))
	_build_textured_gable(0.0, front_z + 0.16, 14.0, 5.94, 9.05, Color("f0e3cf"))
	_build_textured_gable(0.0, -20.16, 14.0, 5.94, 9.05, Color("e3d4bd"))
	_place_arch("Roof_RoundTiles_8x12", Vector3(0, 5.12, -16.0), 0.0, Vector3(1.48, 1.0, 0.78), Color("5a3f7a"))
	_place_arch("Roof_Dormer_RoundTile", Vector3(0, 7.95, -16.0), 0.0, Vector3(0.95, 0.62, 0.55), Color("7c5a9b"))
	_add_academy_cornice(Vector3(0, 5.85, -11.48), 14.4, Color("d9b86a"))
	_add_academy_cornice(Vector3(0, 3.04, -11.48), 14.4, Color("cfae72"))
	_add_academy_cornice(Vector3(0, 8.62, -11.48), 14.4, Color("e8dccf"))
	for x in [-6.4, -3.2, 3.2, 6.4]:
		_add_academy_column(Vector3(x, 0.0, -11.46))
	_add_stained_glass(Vector3(0, 6.18, front_z + 0.23), 1.08, Color("c78df0"))
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_add_stained_glass(Vector3(x, 1.01, front_z + 0.04), 1.01, Color("7fb6c0"))
		_add_stained_glass(Vector3(x, 4.03, front_z + 0.04), 1.01, Color("f0b98a"))
	_fit_arch("Door_8_Round", Vector3(0.0, -0.02, front_z - 0.02), 0.0, Vector3(1.18, 1.10, 1.0), Color("8c6241"))
	var stairs := _fit_arch("Stairs_Exterior_Straight", Vector3(0, -0.29, -10.62), 0.0, Vector3(1.32, 0.40, 1.30), Color("e0c9a2"))
	for flight in stairs.find_children("*","MeshInstance3D",true,false):
		AcademyPlayer.Feet.register_surface(flight)
	_build_castle_towers()
	_build_buttresses()
	_build_parapet_battlements()
	_build_magic_symbols()
	for side: float in [-1.0, 1.0]:
		_place_arch("Balcony_Simple_Straight", Vector3(side * 4.0, 3.05, -11.35), 0.0, Vector3(1.05, 0.92, 0.92))
		_place_arch("Prop_MetalFence_Ornament", Vector3(side * 4.0, 3.32, -10.94), 0.0, Vector3(0.8, 0.55, 0.55), Color("e9c875"))
		_place_arch("Prop_Vine1", Vector3(side * 6.35, 0.05, -11.7), 0.0, Vector3(0.72, 1.18, 0.8))
		_place_arch("Prop_Vine4", Vector3(side * 6.45, 2.7, -11.7), 0.0, Vector3(0.72, 0.9, 0.8))
		var lantern := OmniLight3D.new()
		lantern.add_to_group("entrance_lights")
		lantern.name = "Academy Entrance Lantern"
		lantern.position = Vector3(side * 1.14, 1.68, -11.08)
		lantern.light_color = Color("ffd58a")
		lantern.light_energy = 0.24
		lantern.omni_range = 1.75
		add_child(lantern)
	var entrance := preload("res://scripts/world/academy_entrance.gd").new()
	entrance.name = "Academy Star Gate"
	entrance.position.z = front_z
	add_child(entrance)
	observatory.build()
	add_child(observatory)
	_build_academy_collision()

func _add_stained_glass(at: Vector3, scale_value: float, color: Color = Color("8fcfd5")) -> void:
	var window := _fit_arch("Window_Wide_Round1", at, 0.0, Vector3(scale_value, scale_value, 0.40), color)
	if window == null: return
	for mesh_node in window.find_children("*", "MeshInstance3D", true, false):
		if mesh_node.mesh == null: continue
		for surface in mesh_node.mesh.get_surface_count():
			var original: Material = mesh_node.get_active_material(surface)
			var glass := _cached_material("glass:%d:%d:%s" % [original.get_instance_id(), surface, color.to_html()], func() -> Material:
				var material := original.duplicate() as StandardMaterial3D if original is StandardMaterial3D else StandardMaterial3D.new()
				material.albedo_color = color
				material.roughness = 0.28
				material.emission_enabled = true
				material.emission = color.lightened(0.35)
				material.emission_energy_multiplier = 0.14
				academy_glass.append(material)
				return material)
			mesh_node.set_surface_override_material(surface, glass)

func _build_academy_collision() -> void:
	var body := StaticBody3D.new()
	body.name = "Academy Building Collision"
	add_child(body)
	_add_box_collider(body, Vector3(0.0, 1.55, -12.10), Vector3(14.0, 3.1, 0.30))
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
			var piece := "Wall_Plaster_Window_Wide_Round" if level == 1 and segment % 3 == 0 else "Wall_Plaster_Straight"
			_place_arch(piece, pos, angle, Vector3.ONE, Color("f0e5cf"))
	_place_arch("Roof_Tower_RoundTiles", origin + Vector3(0, 8.7, 0), 0.0, Vector3.ONE * roof_scale, Color("7861bf"))
	_place_arch("Prop_MetalFence_Ornament", origin + Vector3(0, 8.3, radius), 0.0, Vector3(0.46, 0.65, 0.45), Color("f4d68c"))

func _build_castle_towers() -> void:
	# Corner towers of varying height with stone spires and golden filigree.
	var tower_data := [
		{"pos": Vector3(-8.3, 0.0, -16.0), "height": 12.0, "roof_scale": 0.72, "roof_color": Color("5a3f7a")},
		{"pos": Vector3(8.3, 0.0, -16.0), "height": 12.0, "roof_scale": 0.72, "roof_color": Color("5a3f7a")},
		{"pos": Vector3(-10.5, 0.0, -23.0), "height": 9.5, "roof_scale": 0.55, "roof_color": Color("6c4e8a")},
		{"pos": Vector3(10.5, 0.0, -23.0), "height": 9.5, "roof_scale": 0.55, "roof_color": Color("6c4e8a")},
	]
	for data in tower_data:
		var pos := data.pos as Vector3
		var height := data.height as float
		var roof_scale := data.roof_scale as float
		var roof_color := data.roof_color as Color
		# Main tower shaft with three tiers.
		for level in range(4):
			var y := float(level) * 2.95
			for segment in range(6):
				var angle := TAU * float(segment) / 6.0
				var r := 2.0
				var tpos := pos + Vector3(sin(angle) * r, y, cos(angle) * r)
				var piece := "Wall_Plaster_Window_Wide_Round" if level == 2 and segment % 3 == 0 else "Wall_Plaster_Straight"
				var tint := Color("e8dccf") if level < 3 else Color("d8c9ae")
				_place_arch(piece, tpos, angle, Vector3.ONE, tint)
		# Stone spire on top.
		_place_arch("Roof_Tower_RoundTiles", pos + Vector3(0, height + 0.3, 0), 0.0, Vector3.ONE * roof_scale, roof_color)
		_place_arch("Roof_Tower_RoundTiles", pos + Vector3(0, height + 2.1, 0), 0.0, Vector3.ONE * (roof_scale * 0.62), Color("7c5a9b"))
		# Golden course lines.
		for y in [0.0, 2.95, 5.9, 8.85]:
			_add_gold_course(pos, 2.3, y)
		# Corner lanterns.
		for side: float in [-1.0, 1.0]:
			for front: float in [-1.0, 1.0]:
				var lantern := OmniLight3D.new()
				lantern.name = "Tower Lantern"
				lantern.position = pos + Vector3(side * 1.45, 4.2, front * 1.45)
				lantern.light_color = Color("ffd58a")
				lantern.light_energy = 0.18
				lantern.omni_range = 3.2
				add_child(lantern)

func _build_buttresses() -> void:
	# Stone flying buttresses along the sides of the academy hall.
	var butt_data := [
		{"side": -1.0, "z": -14.0},
		{"side": -1.0, "z": -18.5},
		{"side": 1.0, "z": -14.0},
		{"side": 1.0, "z": -18.5},
	]
	for data in butt_data:
		var side := data.side as float
		var z := data.z as float
		var x := side * 7.55
		var buttress := MeshInstance3D.new()
		buttress.name = "Stone Buttress"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.7, 4.2, 1.4)
		buttress.mesh = mesh
		buttress.position = Vector3(x, 1.9, z)
		var stone_mat := _cached_material("buttress-stone", func() -> Material:
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("c8b99a")
			m.roughness = 0.82
			return m)
		buttress.material_override = stone_mat
		add_child(buttress)
		# Decorative arch connecting buttress to wall.
		var arch := MeshInstance3D.new()
		arch.name = "Buttress Arch"
		var amesh := BoxMesh.new()
		amesh.size = Vector3(0.7, 0.5, 1.4)
		arch.mesh = amesh
		arch.position = Vector3(x, 4.1, z)
		arch.material_override = stone_mat
		add_child(arch)
		# Gold accent at the top.
		var cap := MeshInstance3D.new()
		cap.name = "Buttress Cap"
		var cmesh := BoxMesh.new()
		cmesh.size = Vector3(0.78, 0.18, 1.5)
		cap.mesh = cmesh
		cap.position = Vector3(x, 4.32, z)
		var gold_mat := _cached_material("buttress-cap-gold", func() -> Material:
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("e9c875")
			m.metallic = 0.45
			m.roughness = 0.32
			return m)
		cap.material_override = gold_mat
		add_child(cap)

func _build_parapet_battlements() -> void:
	# Crenellated parapet along the front roof edge.
	var crenel_width := 0.55
	var crenel_height := 0.75
	var gap := 0.75
	var start_x := -6.6
	var end_x := 6.6
	var y := 5.95
	var z := -11.6
	var stone_mat := _cached_material("parapet-stone", func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("d8c9ae")
		m.roughness = 0.8
		return m)
	var x := start_x
	while x < end_x:
		var block := MeshInstance3D.new()
		block.name = "Parapet Crenel"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(crenel_width, crenel_height, 0.3)
		block.mesh = mesh
		block.position = Vector3(x, y + crenel_height * 0.5, z)
		block.material_override = stone_mat
		add_child(block)
		x += crenel_width + gap

func _build_magic_symbols() -> void:
	# Glowing magical runes on the academy facade.
	var rune_positions := [
		Vector3(-4.0, 1.5, -11.55),
		Vector3(0.0, 4.2, -11.55),
		Vector3(4.0, 1.5, -11.55),
		Vector3(-5.5, 6.8, -11.55),
		Vector3(5.5, 6.8, -11.55),
	]
	var rune_color := Color("a56bff")
	for pos in rune_positions:
		var rune := MeshInstance3D.new()
		rune.name = "Magic Rune"
		var glyph := TorusMesh.new()
		glyph.inner_radius = 0.12
		glyph.outer_radius = 0.22
		rune.mesh = glyph
		rune.position = pos
		var rune_mat := StandardMaterial3D.new()
		rune_mat.albedo_color = rune_color
		rune_mat.metallic = 0.4
		rune_mat.roughness = 0.28
		rune_mat.emission_enabled = true
		rune_mat.emission = rune_color
		rune_mat.emission_energy_multiplier = 0.5
		rune.material_override = rune_mat
		rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rune)
		# Inner glow dot.
		var dot := MeshInstance3D.new()
		dot.name = "Rune Core"
		var dmesh := SphereMesh.new()
		dmesh.radius = 0.06
		dot.mesh = dmesh
		dot.position = pos
		var dot_mat := StandardMaterial3D.new()
		dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dot_mat.albedo_color = Color("ffffff")
		dot_mat.emission_enabled = true
		dot_mat.emission = Color("ffffff")
		dot_mat.emission_energy_multiplier = 1.2
		dot.material_override = dot_mat
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)

func _add_gold_course(pos: Vector3, radius: float, y: float) -> void:
	var line := MeshInstance3D.new()
	line.name = "Tower Gold Course"
	var mesh := TorusMesh.new()
	mesh.outer_radius = radius + 0.04
	mesh.inner_radius = radius - 0.04
	mesh.rings = 24
	mesh.ring_segments = 6
	line.mesh = mesh
	line.position = pos + Vector3(0, y, 0)
	var gold_mat := _cached_material("tower-gold-course", func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("e9c875")
		m.metallic = 0.55
		m.roughness = 0.28
		return m)
	line.material_override = gold_mat
	add_child(line)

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
	elif asset.begins_with("Wall_Plaster"):
		_style_academy_wall(node, tint)
	elif asset == "Prop_MetalFence_Ornament":
		_style_gold_ornament(node, tint)
	elif tint != Color.WHITE:
		_tint_model(node, tint)
	return node

func _fit_arch(asset: String, at: Vector3, yaw: float, dimensions: Vector3, tint: Color) -> Node3D:
	var model := _place_arch(asset, at, yaw, dimensions, tint)
	if model == null:
		return null
	var bounds := AABB()
	var first := true
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	for item: MeshInstance3D in meshes:
		var part := item.global_transform * item.get_aabb()
		bounds = part if first else bounds.merge(part)
		first = false
	if not first:
		var center := bounds.get_center()
		model.global_position += at - Vector3(center.x, bounds.position.y, center.z)
	return model

func _facade_box(label: String, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = at
	part.material_override = material
	add_child(part)
	return part

func _seal_building(at: Vector3, footprint: Vector2, color: Color) -> void:
	var stone_key := color.to_html()
	var stone := _cached_material("foundation:" + stone_key, func() -> Material:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(stone_key)
		material.albedo_texture = load(A + "T_Plaster_BaseColor.png")
		material.uv1_scale = Vector3(4.0, 2.0, 1.0)
		return material)
	var base := at.y - 0.65
	for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		base = minf(base, _terrain_height(at.x + footprint.x * corner.x * 0.5, at.z + footprint.y * corner.y * 0.5) - 0.14)
	var top := at.y + 0.045
	_facade_box("Continuous masonry foundation", Vector3(at.x, (top + base) * 0.5, at.z), Vector3(footprint.x + 0.03, top - base, footprint.y + 0.03), stone)
	var backing := _cached_material("foundation-backing:" + stone_key, func() -> Material:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(stone_key).darkened(0.42)
		material.albedo_texture = load(A + "T_Plaster_BaseColor.png")
		material.uv1_scale = Vector3(4.0, 2.0, 1.0)
		return material)
	_facade_box("Opaque building interior backing", at + Vector3(0, 2.95, 0), Vector3(footprint.x - 0.52, 5.9, footprint.y - 0.74), backing)

func _colorize_roof(model: Node3D, color: Color) -> void:
	for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
		if mesh_node.mesh == null: continue
		for surface in mesh_node.mesh.get_surface_count():
			var original: Material = mesh_node.get_active_material(surface)
			var material := _cached_material("roof:%d:%d" % [original.get_instance_id(), surface], func() -> Material:
				var shared := original.duplicate() as StandardMaterial3D if original is StandardMaterial3D else StandardMaterial3D.new()
				shared.albedo_texture = load("res://assets/textures/academy_roof_lavender.png")
				shared.albedo_color = Color("f1e7ff")
				shared.roughness = 0.72
				shared.metallic = 0.02
				return shared)
			mesh_node.set_surface_override_material(surface, material)

func _style_academy_wall(model: Node3D, tint: Color) -> void:
	for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
		if mesh_node.mesh == null: continue
		for surface in mesh_node.mesh.get_surface_count():
			var original: Material = mesh_node.get_active_material(surface)
			if not original is StandardMaterial3D: continue
			var source := original as StandardMaterial3D
			var material := _cached_material("wall:%d:%d" % [source.get_instance_id(), surface], func() -> Material:
				var shared := source.duplicate() as StandardMaterial3D
				if surface == 0 or source.resource_name.contains("WoodTrim"):
					# Re-read the pack's prominent timber framing as pale carved stone trim.
					shared.albedo_texture = null
					shared.albedo_color = Color("e7deca")
					shared.roughness = 0.82
				else:
					shared.albedo_texture = load("res://assets/textures/academy_plaster_light.png")
					shared.albedo_color = Color("fffaf0")
					shared.roughness = 0.88
				return shared)
			mesh_node.set_surface_override_material(surface, material)

func _add_academy_cornice(at: Vector3, width: float, color: Color) -> void:
	var trim := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.14, 0.22)
	trim.mesh = mesh
	trim.position = at
	var material := _cached_material("cornice:" + color.to_html(), func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_color = color
		shared.metallic = 0.12
		shared.roughness = 0.48
		return shared)
	trim.material_override = material
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trim)

func _add_academy_column(at: Vector3) -> void:
	var material := _cached_material("academy-column", func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_color = Color("e9e0cf")
		shared.roughness = 0.72
		return shared)
	var shaft := MeshInstance3D.new()
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.top_radius = 0.18
	shaft_mesh.bottom_radius = 0.24
	shaft_mesh.height = 2.92
	shaft_mesh.radial_segments = 16
	shaft.mesh = shaft_mesh
	shaft.position = at + Vector3(0, 1.46, 0)
	shaft.material_override = material
	add_child(shaft)
	for y in [0.12, 2.78]:
		var capital := MeshInstance3D.new()
		var cap_mesh := BoxMesh.new()
		cap_mesh.size = Vector3(0.52, 0.18, 0.46)
		capital.mesh = cap_mesh
		capital.position = at + Vector3(0, y, 0)
		capital.material_override = material
		add_child(capital)

func _style_gold_ornament(model: Node3D, tint: Color) -> void:
	for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
		if mesh_node.mesh == null: continue
		for surface in mesh_node.mesh.get_surface_count():
			var original: Material = mesh_node.get_active_material(surface)
			var tint_key := tint.to_html()
			var material := _cached_material("gold:%d:%d:%s" % [original.get_instance_id(), surface, tint_key], func() -> Material:
				var shared := original.duplicate() as StandardMaterial3D if original is StandardMaterial3D else StandardMaterial3D.new()
				shared.albedo_texture = null
				shared.albedo_color = Color(tint_key) if tint_key != Color.WHITE.to_html() else Color("dfbd72")
				shared.metallic = 0.42
				shared.roughness = 0.36
				return shared)
			mesh_node.set_surface_override_material(surface, material)

func _tint_model(model: Node3D, tint: Color) -> void:
	var tint_key := tint.to_html()
	for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh_node.mesh.get_surface_count():
			var original: Material = mesh_node.get_active_material(surface)
			if original is StandardMaterial3D:
				var material := _cached_material("tint:%d:%d:%s" % [original.get_instance_id(), surface, tint_key], func() -> Material:
					var shared := original.duplicate() as StandardMaterial3D
					shared.albedo_color = Color(tint_key)
					return shared)
				mesh_node.set_surface_override_material(surface, material)

func _build_courtyard() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "Sculpted Meadow"
	var ground_mesh := _create_terrain_mesh(180.0, 96)
	ground.mesh = ground_mesh
	var grass_material := ShaderMaterial.new()
	grass_material.shader = load("res://shaders/meadow_ground.gdshader")
	grass_material.set_shader_parameter("grass_albedo", load("res://assets/textures/Grass001_1K-JPG_Color.jpg"))
	grass_material.set_shader_parameter("grove", PackedVector2Array(GARDEN_TREES))
	ground.material_override = grass_material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	var ground_body := StaticBody3D.new()
	ground_body.name = "Meadow Heightmap Collision"
	var ground_collision := CollisionShape3D.new()
	var heightmap := HeightMapShape3D.new()
	heightmap.map_width = 97
	heightmap.map_depth = 97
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
	_build_path_network()
	_build_portal_plaza()
	_build_central_gardens()
	_build_wind_grass()

func _build_path_network() -> void:
	# One mesh per route: no cobble tile batches under a second ribbon.
	# A slightly raised circular court cleanly receives the curved road ends.
	var routes := {
		"creature-sanctuary": [Vector3(1,0,18), Vector3(4,0,23), Vector3(12,0,27), Vector3(12,0,32)],
		"portal": [Vector3(0, 0, 14), Vector3(0, 0, 10), Vector3(2, 0, 6), Vector3(0, 0, 1.5), Vector3(0, 0, -6), Vector3(0, 0, -9)],
		"library": [Vector3(-4, 0, 0), Vector3(-11, 0, -1), Vector3(-18, 0, -7), Vector3(-24, 0, -12), Vector3(-30, 0, -16), Vector3(-30, 0, -19.65)],
		"robot": [Vector3(4, 0, 0), Vector3(11, 0, -1), Vector3(18, 0, -7), Vector3(24, 0, -12), Vector3(30, 0, -16), Vector3(30, 0, -19.65)],
		"forest": [Vector3(-4, 0, 3), Vector3(-10, 0, 10), Vector3(-18, 0, 16), Vector3(-25, 0, 20), Vector3(-32, 0, 22)],
		# The west approach now arrives at the buried start of the bridge ramp.
		"loops": [Vector3(4, 0, 4), Vector3(11, 0, 10), Vector3(16, 0, 14), Vector3(18, 0, 18), Vector3(19.9, 0, 22)],
		"arrays": [Vector3(0, 0, 9.0), Vector3(0, 0, 14), Vector3(-4, 0, 19), Vector3(-8, 0, 23), Vector3(-9.7, 0, 24.3)],
		"while": [Vector3(40, 0, 22), Vector3(42, 0, 26), Vector3(38, 0, 32), Vector3(30, 0, 40), Vector3(16, 0, 47), Vector3(0, 0, 52)],
		"functions": [Vector3(0,0,14), Vector3(3,0,17), Vector3(6,0,21.6), Vector3(9,0,21.8), Vector3(10,0,19.5)],
		"function-parameters": [Vector3(0,0,14), Vector3(1,0,18), Vector3(-1,0,23), Vector3(0,0,29)],
		# The alchemy lab sits behind the workshop with a broad, level approach.
		"alchemy": [Vector3(24, 0, -12), Vector3(22, 0, -20), Vector3(19, 0, -27), Vector3(16, 0, -34)]
	}
	route_paths = []
	paving_routes = []
	paving_circles = []
	_build_paved_plaza(Vector3(0, _terrain_height(0, 1.5) + 0.13, 1.5), 8.0)
	for id in routes:
		# The terrain collider below these decorative ribbons is the walkable surface.
		# Thin one-sided concave path colliders created invisible lips at route junctions.
		# Reserve the full network for planting even while the actual path is hidden.
		_build_location(id, _build_path_ribbon.bind(routes[id], 3.4, false))
	# Keep planting and props clear of the full bridge deck as well as its paths.
	route_paths.append([Vector3(19.8, 0, QUEST_POSITIONS["loops"].z), Vector3(44.2, 0, QUEST_POSITIONS["loops"].z)])

func _build_paved_plaza(center: Vector3, radius: float, surface_name := "Academy Court Continuous Paving", tint := Color("e0d5ca"), flat := false) -> void:
	paving_circles.append({"center": Vector2(center.x, center.z), "radius": radius})
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sections := 96
	for index in range(sections):
		var angle_a := TAU * float(index) / float(sections)
		var angle_b := TAU * float(index + 1) / float(sections)
		var a_xz := Vector2(center.x + cos(angle_a) * radius, center.z + sin(angle_a) * radius)
		var b_xz := Vector2(center.x + cos(angle_b) * radius, center.z + sin(angle_b) * radius)
		var a := Vector3(a_xz.x, center.y if flat else _terrain_height(a_xz.x, a_xz.y) + 0.13, a_xz.y)
		var b := Vector3(b_xz.x, center.y if flat else _terrain_height(b_xz.x, b_xz.y) + 0.13, b_xz.y)
		# World-projected UVs preserve one consistent cobble size at every radius.
		for data in [[center, Vector2(center.x, center.z) * 0.33], [b, b_xz * 0.33], [a, a_xz * 0.33]]:
			surface.set_uv(data[1])
			surface.add_vertex(data[0])
	surface.generate_normals()
	var plaza := MeshInstance3D.new()
	plaza.name = surface_name
	plaza.mesh = surface.commit()
	var material := _cached_material("plaza:" + tint.to_html(), func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_texture = load("res://assets/textures/academy_cobblestone_light.png")
		shared.albedo_color = tint
		shared.roughness = 0.9
		shared.cull_mode = BaseMaterial3D.CULL_DISABLED
		return shared)
	plaza.material_override = material
	plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plaza, true)
	AcademyPlayer.Feet.register_surface(plaza)
	# The terrain provides the single continuous collision surface at plaza seams.

func _build_path_ribbon(points: Array, width: float, add_collision := true) -> void:
	if points.size() < 2:
		return
	var centers: Array[Vector3] = []
	for segment in range(points.size() - 1):
		var p0: Vector3 = points[maxi(0, segment - 1)]
		var p1: Vector3 = points[segment]
		var p2: Vector3 = points[segment + 1]
		var p3: Vector3 = points[mini(points.size() - 1, segment + 2)]
		var steps := maxi(2, ceili(p1.distance_to(p2) / 0.85))
		for sample in range(steps + 1):
			if segment > 0 and sample == 0:
				continue
			var t := float(sample) / float(steps)
			var t2 := t * t
			var t3 := t2 * t
			var point := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			point.y = _terrain_height(point.x, point.z) + 0.06
			centers.append(point)
	# Reserve the actual sampled curve, not only its straight control segments.
	route_paths.append(centers)
	paving_routes.append({"centers": centers, "half_width": width * 0.5})
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left_edges: Array[Vector3] = []
	var right_edges: Array[Vector3] = []
	for index in centers.size():
		var previous: Vector3 = centers[maxi(0, index - 1)]
		var following: Vector3 = centers[mini(centers.size() - 1, index + 1)]
		var tangent := Vector3(following.x - previous.x, 0.0, following.z - previous.z).normalized()
		var across := Vector3(tangent.z, 0.0, -tangent.x) * width * 0.5
		var left := centers[index] - across
		var right := centers[index] + across
		left.y = _terrain_height(left.x, left.z) + 0.06
		right.y = _terrain_height(right.x, right.z) + 0.06
		left_edges.append(left)
		right_edges.append(right)
	# Same world-space mapping on ribbons, junctions, end caps and plaza.
	for i in range(centers.size() - 1):
		var a := left_edges[i]
		var b := right_edges[i]
		var c := left_edges[i + 1]
		var d := right_edges[i + 1]
		for point: Vector3 in [a, b, c, b, d, c]:
			surface.set_uv(Vector2(point.x, point.z) * 0.33)
			surface.add_vertex(point)
	_add_road_end_cap(surface, centers[0], centers[0] - centers[1], width)
	_add_road_end_cap(surface, centers[-1], centers[-1] - centers[-2], width)
	surface.generate_normals()
	var ribbon := MeshInstance3D.new()
	ribbon.name = "Winding Cobble Path Ribbon"
	ribbon.mesh = surface.commit()
	var material := _cached_material("path-ribbon", func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_texture = load("res://assets/textures/academy_cobblestone_light.png")
		shared.albedo_color = Color("e0d5ca")
		shared.cull_mode = BaseMaterial3D.CULL_DISABLED
		shared.roughness = 0.92
		return shared)
	ribbon.material_override = material
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ribbon)
	AcademyPlayer.Feet.register_surface(ribbon)
	if add_collision:
		_add_walkable_surface_collision(ribbon.mesh, "Academy Route Paving Collision")

func _add_road_end_cap(surface: SurfaceTool, center: Vector3, outward: Vector3, width: float) -> void:
	outward.y = 0.0
	outward = outward.normalized()
	var lateral := Vector3(outward.z, 0.0, -outward.x)
	var half_width := width * 0.5
	var sections := 12
	var center_y := _terrain_height(center.x, center.z) + 0.06
	for index in range(sections):
		var angle_a := -PI * 0.5 + PI * float(index) / float(sections)
		var angle_b := -PI * 0.5 + PI * float(index + 1) / float(sections)
		var point_a := center + (outward * cos(angle_a) + lateral * sin(angle_a)) * half_width
		var point_b := center + (outward * cos(angle_b) + lateral * sin(angle_b)) * half_width
		point_a.y = _terrain_height(point_a.x, point_a.z) + 0.06
		point_b.y = _terrain_height(point_b.x, point_b.z) + 0.06
		for point in [Vector3(center.x, center_y, center.z), point_a, point_b]:
			surface.set_uv(Vector2(point.x, point.z) * 0.33)
			surface.add_vertex(point)

func _add_walkable_surface_collision(mesh: Mesh, body_name: String) -> void:
	var shape := mesh.create_trimesh_shape()
	var body := StaticBody3D.new()
	body.name = body_name
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _add_curved_path(groups: Dictionary, points: Array, lane_count: int) -> void:
	if points.size() < 2:
		return
	for segment in range(points.size() - 1):
		var p0: Vector3 = points[maxi(0, segment - 1)]
		var p1: Vector3 = points[segment]
		var p2: Vector3 = points[segment + 1]
		var p3: Vector3 = points[mini(points.size() - 1, segment + 2)]
		var sample_count := maxi(2, ceili(p1.distance_to(p2) / 1.55))
		for sample in range(sample_count):
			if segment > 0 and sample == 0:
				continue
			var t := float(sample) / float(sample_count)
			var t2 := t * t
			var t3 := t2 * t
			var center := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			var tangent := (p2 - p1).normalized()
			var yaw := atan2(tangent.x, tangent.z)
			var across := Vector3(tangent.z, 0, -tangent.x)
			for lane in range(lane_count):
				var lane_offset := float(lane) - float(lane_count - 1) * 0.5
				var at := center + across * lane_offset * 1.28
				_store_transform(groups, "Floor_UnevenBrick", at + Vector3(0, 0.01, 0), yaw, Vector3(0.72, 1, 0.72))

func _build_portal_plaza() -> void:
	var center := QUEST_POSITIONS["portal"] as Vector3
	var floor_y := _terrain_height(center.x, center.z)
	var portal_site := Area3D.new()
	portal_site.name = "Lesson Area portal"
	portal_site.position = Vector3(center.x, floor_y, center.z)
	portal_site.set_meta("quest_id", "portal")
	portal_site.set_meta("title", QUEST_TITLES[0])
	var portal_collision := CollisionShape3D.new()
	var portal_radius := SphereShape3D.new()
	portal_radius.radius = 2.4
	portal_collision.shape = portal_radius
	portal_site.add_child(portal_collision)
	portal_site.body_entered.connect(_on_site_entered.bind(portal_site))
	portal_site.body_exited.connect(_on_site_exited.bind(portal_site))
	add_child(portal_site)
	quest_sites["portal"] = portal_site
	_add_lesson_artifact("portal", Vector3(center.x + 1.65, floor_y + 0.79, center.z + 0.58), QUEST_COLORS[0])
	var frame := preload("res://scripts/world/astral_gate.gd").new()
	frame.name = "Portal Plaza Rune Stone Arch"
	frame.position = Vector3(center.x, floor_y, center.z - 1.0)
	add_child(frame)
	# Recess the portal veil behind the stone plane; the torus never intersects it.
	var ring := MeshInstance3D.new()
	ring.name = "Central Portal Rune Rim"
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.27
	ring_mesh.outer_radius = 1.39
	ring.mesh = ring_mesh
	ring.position = Vector3(center.x, floor_y + 2.38, center.z - 1.09)
	ring.rotation.x = PI * 0.5
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color("ffd986")
	ring_material.metallic = 0.42
	ring_material.roughness = 0.28
	ring_material.emission_enabled = true
	ring_material.emission = Color("ffbe51")
	ring_material.emission_energy_multiplier = 0.7
	ring.material_override = ring_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var veil := MeshInstance3D.new()
	veil.name = "Portal Plaza Shimmer"
	var veil_mesh := QuadMesh.new()
	veil_mesh.size = Vector2(3.99, 3.99)
	veil.mesh = veil_mesh
	veil.position = ring.position + Vector3(0, 0, -0.035)
	# QuadMesh already faces +Z, unlike the horizontal TorusMesh.
	var veil_material := ShaderMaterial.new()
	veil_material.shader = load("res://shaders/portal_surface.gdshader")
	veil.material_override = veil_material
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(veil)
	var light := OmniLight3D.new()
	light.name = "Portal Turquoise Bounce"
	light.position = ring.position + Vector3(0, 0, 0.7)
	light.light_color = Color("46faff")
	light.light_energy = 2.4
	light.omni_range = 6.0
	add_child(light)

func _connect_fountain(source: Vector3, target: Vector3) -> void:
	var path := Curve3D.new()
	path.add_point(source,Vector3.ZERO,Vector3(1.0,3.4,0))
	path.add_point(source.lerp(target,.42)+Vector3.UP*1.44,Vector3(-1.3,1.1,0),Vector3(1.3,-1.1,0))
	path.add_point(target,Vector3(-1.5,-1.52,1.2))
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := path.get_baked_length()
	for i in 97:
		var u := float(i)/96.0
		var point := path.sample_baked(length*u,true)
		var tangent := path.sample_baked(maxf(0,length*u-.04)).direction_to(path.sample_baked(minf(length,length*u+.04)))
		for v in [0.0,1.0]:
			strip.set_uv(Vector2(u,v))
			strip.set_normal(tangent)
			strip.add_vertex(point)
		if i>0:
			for k in [0,1,2,2,1,3]:
				strip.add_index(2*(i-1)+k)
	var current := MeshInstance3D.new()
	current.name = "Astral Current"
	current.mesh = strip.commit()
	current.extra_cull_margin = 1.0
	current.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var silk := ShaderMaterial.new()
	silk.shader = preload("res://shaders/astral_current.gdshader")
	current.material_override = silk
	add_child(current)

func _build_central_gardens() -> void:
	var ground := _terrain_height(0.0, 1.5)
	var fountain := Vector3(-5.0, ground, 2.4)
	_build_fountain(fountain)
	var seats: Array[Vector3] = []
	# Formal planting islands frame the portal and leave the lesson approach clear.
	var plants := {}
	for side: float in [-1.0, 1.0]:
		for index in range(8):
			var angle := TAU * float(index) / 8.0
			var x := side * (10.45 + cos(angle) * 1.12)
			var z := 3.1 + sin(angle) * 0.89
			if not _near_courtyard_paving(Vector2(x, z), 0.8):
				_store_transform(plants, "Bush_Common_Flowers", Vector3(x, 0.0, z), angle, Vector3.ONE * 0.34)
		# Stagger the trees between the paths, keeping the view of the doors open.
		for offset: Vector2 in GARDEN_TREES:
			var point := Vector2(side * offset.x, offset.y)
			if _near_courtyard_paving(point, 1.0):
				continue
			var blossom := offset.x < 13.0
			var asset := "CherryBlossom_3" if blossom else "CommonTree_1"
			var size := 0.53 if blossom else 0.78
			_store_transform(plants, asset, Vector3(point.x, 0, point.y), side * offset.y, Vector3.ONE * size)
	_scatter_asset_batches(N, plants, false)
	for point: Vector2 in REST_AREAS:
		var y := _terrain_height(point.x, point.y) + 0.13
		var at := Vector3(point.x, y, point.y)
		_build_paved_plaza(at, 1.45, "Bench Rest Paving", Color("d5bd98"), true)
		_build_courtyard_bench(at, PI if point.x > 0 else 0.0)
		seats.append(at)
	var shade := preload("res://scripts/world/courtyard_shade.gd").new()
	shade.name = "Courtyard Contact Shade"
	var level := Vector3.UP * (ground + 0.13)
	shade.build(seats, fountain + Vector3.UP * 0.13, QUEST_POSITIONS["portal"] + level)
	add_child(shade)

func _build_fountain(origin: Vector3) -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("e7dfd1")
	stone.roughness = 0.78
	stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	var basin := MeshInstance3D.new()
	basin.name = "Carved Courtyard Fountain Basin"
	basin.mesh = _make_fountain_basin(2.0, 0.56, 48)
	basin.position = origin
	basin.material_override = stone
	add_child(basin)
	var water := MeshInstance3D.new()
	water.name = "Turquoise Fountain Water"
	var water_mesh := CylinderMesh.new()
	water_mesh.top_radius = 1.72
	water_mesh.bottom_radius = 1.72
	water_mesh.height = 0.035
	water.mesh = water_mesh
	water.position = origin + Vector3(0, 0.43, 0)
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://shaders/fountain_water.gdshader")
	water.material_override = water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	var shaft := MeshInstance3D.new()
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.top_radius = 0.19
	shaft_mesh.bottom_radius = 0.31
	shaft_mesh.height = 0.84
	shaft.mesh = shaft_mesh
	shaft.position = origin + Vector3(0, 0.86, 0)
	shaft.material_override = stone
	add_child(shaft)
	var upper_bowl := MeshInstance3D.new()
	upper_bowl.mesh = _make_fountain_basin(0.9, 0.28, 36)
	upper_bowl.position = origin + Vector3(0, 1.25, 0)
	upper_bowl.material_override = stone
	add_child(upper_bowl)
	# A fine warm metal rim ties the fountain to the academy's gold details.
	var trim := MeshInstance3D.new()
	trim.name = "Fountain Golden Rim"
	var trim_mesh := TorusMesh.new()
	trim_mesh.inner_radius = 1.91
	trim_mesh.outer_radius = 1.96
	trim.mesh = trim_mesh
	trim.position = origin + Vector3(0, 0.56, 0)
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("b99656")
	trim_mat.metallic = 0.55
	trim_mat.roughness = 0.5
	trim.material_override = trim_mat
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trim)
	var streams := MeshInstance3D.new()
	streams.name = "Fountain Arcing Water"
	streams.mesh = _make_fountain_streams()
	streams.position = origin
	var stream_material := ShaderMaterial.new()
	stream_material.shader = load("res://shaders/fountain_stream.gdshader")
	streams.material_override = stream_material
	streams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(streams)
	var gem := MeshInstance3D.new()
	var gem_mesh := SphereMesh.new()
	gem_mesh.radius = 0.32
	gem_mesh.height = 0.66
	gem.mesh = gem_mesh
	gem.position = origin + Vector3(0, 1.72, 0)
	var gem_mat := StandardMaterial3D.new()
	gem_mat.albedo_color = Color("b8f5ed")
	gem_mat.emission_enabled = true
	gem_mat.emission = Color("55d9dc")
	gem_mat.emission_energy_multiplier = 0.55
	gem_mat.roughness = 0.22
	gem.material_override = gem_mat
	add_child(gem)
	_connect_fountain(gem.position,get_node("Portal Plaza Shimmer").position + Vector3.BACK*.28)

func _make_fountain_streams() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 18
	for arm in range(4):
		var angle := TAU * float(arm) / 4.0 + PI * 0.25
		var outward := Vector3(cos(angle), 0.0, sin(angle))
		var sideways := Vector3(-sin(angle), 0.0, cos(angle))
		for i in range(segments):
			var a := float(i) / float(segments)
			var b := float(i + 1) / float(segments)
			var p := outward * lerpf(0.31, 1.24, a) + Vector3.UP * (lerpf(1.45, 0.45, a) + sin(PI * a) * 0.38)
			var q := outward * lerpf(0.31, 1.24, b) + Vector3.UP * (lerpf(1.45, 0.45, b) + sin(PI * b) * 0.38)
			var width_a := lerpf(0.035, 0.07, a)
			var width_b := lerpf(0.035, 0.07, b)
			for data in [[p - sideways * width_a, Vector2(0, a)], [p + sideways * width_a, Vector2(1, a)], [q - sideways * width_b, Vector2(0, b)], [p + sideways * width_a, Vector2(1, a)], [q + sideways * width_b, Vector2(1, b)], [q - sideways * width_b, Vector2(0, b)]]:
				surface.set_uv(data[1])
				surface.add_vertex(data[0])
	surface.generate_normals()
	return surface.commit()

func _make_fountain_basin(radius: float, height: float, segments: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(segments):
		var a0 := TAU * float(index) / float(segments)
		var a1 := TAU * float(index + 1) / float(segments)
		var outer0 := Vector3(cos(a0) * radius, height, sin(a0) * radius)
		var outer1 := Vector3(cos(a1) * radius, height, sin(a1) * radius)
		var inner0 := Vector3(cos(a0) * (radius - 0.28), height - 0.08, sin(a0) * (radius - 0.28))
		var inner1 := Vector3(cos(a1) * (radius - 0.28), height - 0.08, sin(a1) * (radius - 0.28))
		var base0 := Vector3(cos(a0) * (radius - 0.16), 0.0, sin(a0) * (radius - 0.16))
		var base1 := Vector3(cos(a1) * (radius - 0.16), 0.0, sin(a1) * (radius - 0.16))
		for point in [base0, outer0, base1, base1, outer0, outer1, outer0, inner0, outer1, outer1, inner0, inner1]:
			surface.add_vertex(point)
	surface.generate_normals()
	return surface.commit()

func _build_courtyard_bench(origin: Vector3, yaw: float) -> void:
	var bench := StaticBody3D.new()
	bench.name = "Courtyard Bench"
	bench.position = origin
	bench.rotation.y = yaw
	add_child(bench, true)
	var wood := _cached_material("bench-wood", func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_color = Color("ac774c")
		shared.albedo_texture = load(A + "T_WoodTrim_BaseColor.png")
		shared.normal_enabled = true
		shared.normal_texture = load(A + "T_WoodTrim_Normal.png")
		shared.roughness = 0.72
		return shared)
	var metal := _cached_material("bench-metal", func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_color = Color("63503e")
		shared.metallic = 0.68
		shared.roughness = 0.42
		return shared)
	for index in 3:
		_bench_part(bench, "Seat slat", Vector3(0, 0.48, -0.18 + index * 0.18), Vector3(1.74, 0.075, 0.17), wood)
		_bench_part(bench, "Back slat", Vector3(0, 0.64 + index * 0.17, -0.31), Vector3(1.74, 0.15, 0.085), wood)
	for side: float in [-1, 1]:
		for z: float in [-0.245, 0.25]:
			var x := side * 0.70
			_bench_part(bench, "Foot", Vector3(x, 0.027, z), Vector3(0.18, 0.054, 0.20), metal)
			_bench_part(bench, "Leg", Vector3(x, 0.24, z), Vector3(0.095, 0.46, 0.095), metal)
		var x := side * 0.70
		_bench_part(bench, "Side brace", Vector3(x, 0.19, 0), Vector3(0.075, 0.07, 0.51), metal)
		_bench_part(bench, "Back support", Vector3(x, 0.71, -0.32), Vector3(0.095, 0.53, 0.11), metal)
		_bench_part(bench, "Arm support", Vector3(x, 0.61, 0.23), Vector3(0.086, 0.24, 0.09), metal)
		_bench_part(bench, "Wooden armrest", Vector3(x, 0.74, 0.0), Vector3(0.14, 0.085, 0.58), wood)

func _bench_part(bench: StaticBody3D, label: String, at: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.name = label
	part.position = at
	part.mesh = mesh
	part.material_override = material
	bench.add_child(part, true)
	_add_box_collider(bench, at, size)

# Builders add several siblings to the world, including independent lights,
# static bodies, trim and particles. Keep their paths intact for existing scripts.
func _build_location(id: String, build: Callable) -> void:
	var start := get_child_count()
	build.call()
	if not location_parts.has(id):
		location_parts[id] = []
	for index in range(start, get_child_count()):
		var part := get_child(index) as Node3D
		if part and not part.is_queued_for_deletion() and not part is Area3D:
			location_parts[id].append(part)

func _build_lesson_architecture() -> void:
	_build_location("library", _build_library_lodge.bind((QUEST_POSITIONS["library"] as Vector3) + Vector3(0, 0, -9.0)))
	_build_location("robot", _build_robot_workshop.bind((QUEST_POSITIONS["robot"] as Vector3) + Vector3(0, 0, -9.0)))
	_build_location("forest", _build_ancient_forest_gate.bind(QUEST_POSITIONS["forest"] as Vector3))
	_build_location("loops", _build_star_bridge.bind(QUEST_POSITIONS["loops"] as Vector3))
	_build_location("while", _build_firefly_glen.bind(QUEST_POSITIONS["while"] as Vector3))
	_build_location("alchemy", _build_alchemy_lab.bind(QUEST_POSITIONS["alchemy"] as Vector3))

func _dress_lodge(origin: Vector3, workshop: bool) -> void:
	var facade := preload("res://scripts/world/lodge_front.gd").new()
	facade.position = origin
	facade.name = "Foundry" if workshop else "Reading Room"
	facade.workshop = workshop
	add_child(facade)
	facade.add_to_group("lodge_fronts")

func _build_library_lodge(center: Vector3) -> void:
	var ground := _terrain_height(center.x, center.z)
	var front_z := center.z + 4.0
	_dress_lodge(Vector3(center.x, ground, front_z), false)
	_seal_building(Vector3(center.x, ground, center.z), Vector2(14, 8), Color("b89f80"))
	for segment in range(-3, 4):
		var x := center.x + float(segment) * 2.0
		var wall := "Wall_Plaster_Door_Round" if segment == 0 else ("Wall_Plaster_Window_Wide_Round" if abs(segment) == 2 else "Wall_Plaster_Straight")
		_place_arch(wall, Vector3(x, ground, front_z), 0, Vector3.ONE, Color("ded1b2"))
		if abs(segment) == 2:
			_fit_arch("Window_Wide_Round1", Vector3(x, ground + 1.01, front_z + 0.04), 0.0, Vector3.ONE, Color("76adcb"))
		_place_arch("Wall_Plaster_Straight", Vector3(x, ground + 3.05, front_z), 0, Vector3.ONE, Color("ded1b2"))
		_place_arch("Wall_Plaster_Straight", Vector3(x, ground, center.z - 4.0), PI, Vector3.ONE, Color("c8b99a"))
		_place_arch("Wall_Plaster_Straight", Vector3(x, ground + 3.02, center.z - 4.0), PI, Vector3.ONE, Color("d0c0a3"))
	for side in [-1.0, 1.0]:
		for segment in range(4):
			var z := center.z - 3.0 + float(segment) * 2.0
			_place_arch("Wall_Plaster_Straight", Vector3(center.x + side * 7.0, ground, z), side * PI * 0.5, Vector3.ONE, Color("d5c6a5"))
			_place_arch("Wall_Plaster_Straight", Vector3(center.x + side * 7.0, ground + 3.05, z), side * PI * 0.5, Vector3.ONE, Color("d5c6a5"))
	_fit_arch("Door_2_Round", Vector3(center.x, ground - 0.02, front_z - 0.02), 0, Vector3(1.18, 1.10, 1), Color("8b6849"))
	_place_arch("Roof_RoundTiles_8x12", Vector3(center.x, ground + 4.45, center.z), 0, Vector3(1.35, 0.9, 0.86), Color("6785bd"))
	_build_textured_gable(center.x, front_z + 0.52, 12.0, ground + 6.08, ground + 8.65, Color("e4d7b8"))
	_place_arch("Window_Wide_Round1", Vector3(center.x, ground + 7.02, front_z + 0.72), 0.0, Vector3(0.86, 0.86, 1.0), Color("77c2d7"))
	var body := StaticBody3D.new()
	body.name = "Library Lodge Collision"
	add_child(body)
	_add_box_collider(body, Vector3(center.x, ground + 1.5, front_z - 0.10), Vector3(14.0, 3.0, 0.30))
	_add_box_collider(body, Vector3(center.x, ground + 1.5, center.z - 4.0), Vector3(14.0, 3.0, 0.45))
	for side in [-1.0, 1.0]:
		_add_box_collider(body, Vector3(center.x + side * 7.0, ground + 1.5, center.z), Vector3(0.45, 3.0, 8.0))
	for side in [-1.0, 1.0]:
		var lamp := OmniLight3D.new()
		lamp.name = "Library Reading Lantern"
		lamp.position = Vector3(center.x + side * 5.1, ground + 2.25, front_z + 0.55)
		lamp.light_color = Color("ffc778")
		lamp.light_energy = 0.26
		lamp.omni_range = 4.2
		add_child(lamp)

func _build_robot_workshop(center: Vector3) -> void:
	var ground := _terrain_height(center.x, center.z)
	var front_z := center.z + 4.0
	_dress_lodge(Vector3(center.x, ground, front_z), true)
	_seal_building(Vector3(center.x, ground, center.z), Vector2(14, 8), Color("b89f80"))
	for segment in range(-3, 4):
		var x := center.x + float(segment) * 2.0
		var wall := "Wall_UnevenBrick_Straight" if abs(segment) == 3 else ("Wall_Plaster_Door_Round" if segment == 0 else "Wall_Plaster_Window_Wide_Round")
		_place_arch(wall, Vector3(x, ground, front_z), 0, Vector3.ONE, Color("bd9d71"))
		if abs(segment) in [1, 2]:
			_fit_arch("Window_Wide_Round1", Vector3(x, ground + 1.01, front_z + 0.04), 0.0, Vector3.ONE, Color("d5a25e"))
		_place_arch("Wall_Plaster_Straight", Vector3(x, ground + 3.05, front_z), 0, Vector3.ONE, Color("d4bd94"))
		_place_arch("Wall_UnevenBrick_Straight", Vector3(x, ground, center.z - 4.0), PI, Vector3.ONE)
		_place_arch("Wall_Plaster_Straight", Vector3(x, ground + 3.02, center.z - 4.0), PI, Vector3.ONE, Color("d5bd90"))
	for side in [-1.0, 1.0]:
		for segment in range(4):
			var z := center.z - 3.0 + float(segment) * 2.0
			_place_arch("Wall_UnevenBrick_Straight", Vector3(center.x + side * 7.0, ground, z), side * PI * 0.5)
			_place_arch("Wall_Plaster_Straight", Vector3(center.x + side * 7.0, ground + 3.05, z), side * PI * 0.5, Vector3.ONE, Color("d5bd90"))
	_fit_arch("Door_8_Round", Vector3(center.x, ground - 0.02, front_z - 0.02), 0, Vector3(1.18, 1.10, 1), Color("885736"))
	_place_arch("Roof_RoundTiles_8x12", Vector3(center.x, ground + 4.4, center.z), 0, Vector3(1.38, 0.95, 0.85), Color("b66c58"))
	_build_textured_gable(center.x, front_z + 0.52, 12.0, ground + 6.08, ground + 8.65, Color("dfc596"))
	_place_arch("Window_Wide_Round1", Vector3(center.x, ground + 7.02, front_z + 0.72), 0.0, Vector3(0.86, 0.86, 1.0), Color("f0ad65"))
	var body := StaticBody3D.new()
	body.name = "Robot Workshop Collision"
	add_child(body)
	_add_box_collider(body, Vector3(center.x, ground + 1.5, front_z - 0.10), Vector3(14.0, 3.0, 0.30))
	_add_box_collider(body, Vector3(center.x, ground + 1.5, center.z - 4.0), Vector3(14.0, 3.0, 0.45))
	for side in [-1.0, 1.0]:
		_add_box_collider(body, Vector3(center.x + side * 7.0, ground + 1.5, center.z), Vector3(0.45, 3.0, 8.0))

func _build_textured_gable(center_x: float, front_z: float, width: float, base_y: float, peak_y: float, tint: Color) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := Vector3(center_x - width * 0.5, base_y, front_z)
	var right := Vector3(center_x + width * 0.5, base_y, front_z)
	var peak := Vector3(center_x, peak_y, front_z)
	for vertex_data in [[left, Vector2(0, 0)], [right, Vector2(1, 0)], [peak, Vector2(0.5, 1)]]:
		surface.set_uv(vertex_data[1])
		surface.add_vertex(vertex_data[0])
	surface.generate_normals()
	var gable := MeshInstance3D.new()
	gable.name = "Textured Plaster Gable"
	gable.mesh = surface.commit()
	var material := _cached_material("gable:" + tint.to_html(), func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_texture = load(A + "T_Plaster_BaseColor.png")
		shared.albedo_color = tint
		shared.uv1_scale = Vector3(2.6, 2.6, 1.0)
		shared.cull_mode = BaseMaterial3D.CULL_DISABLED
		shared.roughness = 0.9
		return shared)
	gable.material_override = material
	gable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gable)

func _build_ancient_forest_gate(center: Vector3) -> void:
	var ground := _terrain_height(center.x, center.z)
	var gate := _place_arch("DoorFrame_Round_Brick", Vector3(center.x, ground, center.z), 0, Vector3(2.3, 2.1, 1.25), Color("9c8670"))
	if gate:
		gate.name = "Ancient Forest Stone Gate"
	_place_arch("Prop_Vine4", Vector3(center.x - 3.8, ground + 0.3, center.z + 0.25), 0, Vector3(1.6, 1.8, 1.4))
	_place_arch("Prop_Vine9", Vector3(center.x + 3.9, ground + 0.2, center.z + 0.2), PI, Vector3(1.4, 1.7, 1.3))
	for side in [-1.0, 1.0]:
		var rune := MeshInstance3D.new()
		rune.name = "Forest Gate Rune"
		var rune_mesh := TorusMesh.new()
		rune_mesh.inner_radius = 0.18
		rune_mesh.outer_radius = 0.23
		rune.mesh = rune_mesh
		rune.position = Vector3(center.x + side * 3.0, ground + 2.4, center.z + 0.65)
		rune.material_override = _emissive_material(Color("72dca7"), 0.5)
		add_child(rune)

func _build_star_bridge(center: Vector3) -> void:
	var deck_surface := SurfaceTool.new()
	deck_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x_min := center.x - 12.1
	var x_max := center.x + 12.1
	var longitudinal_segments := 80
	var cross_segments := 8
	var deck_half_width := 2.04
	for x_index in range(longitudinal_segments):
		var x0 := lerpf(x_min, x_max, float(x_index) / float(longitudinal_segments))
		var x1 := lerpf(x_min, x_max, float(x_index + 1) / float(longitudinal_segments))
		for z_index in range(cross_segments):
			var z0 := center.z - deck_half_width + 2.0 * deck_half_width * float(z_index) / float(cross_segments)
			var z1 := center.z - deck_half_width + 2.0 * deck_half_width * float(z_index + 1) / float(cross_segments)
			var a := Vector3(x0, _bridge_deck_height(x0, z0), z0)
			var b := Vector3(x1, _bridge_deck_height(x1, z0), z0)
			var c := Vector3(x0, _bridge_deck_height(x0, z1), z1)
			var d := Vector3(x1, _bridge_deck_height(x1, z1), z1)
			# Godot's clockwise front face for this X/Z quad points up.
			for vertex_data in [[a, Vector2(x0, z0) * 0.34], [b, Vector2(x1, z0) * 0.34], [c, Vector2(x0, z1) * 0.34], [b, Vector2(x1, z0) * 0.34], [d, Vector2(x1, z1) * 0.34], [c, Vector2(x0, z1) * 0.34]]:
				deck_surface.set_uv(vertex_data[1])
				deck_surface.add_vertex(vertex_data[0])
	deck_surface.generate_normals()
	var deck_mesh := deck_surface.commit()
	var deck := MeshInstance3D.new()
	deck.name = "Starbridge Continuous Sloped Deck"
	deck.mesh = deck_mesh
	var paving := _cached_material("bridge-deck", func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_texture = load("res://assets/textures/academy_cobblestone_light.png")
		shared.albedo_color = Color("f4e3c4")
		shared.roughness = 0.88
		return shared)
	deck.material_override = paving
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(deck)
	AcademyPlayer.Feet.register_surface(deck)
	_build_bridge_stonework(center, x_min, x_max, deck_half_width)
	var bridge_collision := StaticBody3D.new()
	bridge_collision.name = "Starbridge Continuous Walkable Collision"
	var collision_step := (x_max - x_min) / float(longitudinal_segments)
	for segment in longitudinal_segments:
		var segment_x := x_min + (float(segment) + 0.5) * collision_step
		var top_y := _bridge_collision_height(segment_x, center.z)
		var segment_collision := CollisionShape3D.new()
		segment_collision.name = "Bridge Floor %02d" % segment
		var segment_shape := BoxShape3D.new()
		segment_shape.size = Vector3(collision_step + 0.015, 0.22, deck_half_width * 2.0)
		segment_collision.shape = segment_shape
		segment_collision.position = Vector3(segment_x, top_y - 0.11, center.z)
		bridge_collision.add_child(segment_collision)
	add_child(bridge_collision)
	# Stone uprights and paired brass rails keep the full 3.9 m walking lane open.
	var rail_body := StaticBody3D.new()
	rail_body.name = "Starbridge Balustrade Collision"
	add_child(rail_body)
	var rail_start := center.x - 8.1
	var rail_end := center.x + 8.1
	var rail_segments := 12
	for side: float in [-1.0, 1.0]:
		var rail_z := center.z + side * 2.12
		for post_index in range(rail_segments + 1):
			var post_x := lerpf(rail_start, rail_end, float(post_index) / float(rail_segments))
			var deck_y := _bridge_deck_height(post_x, rail_z)
			var post_mesh := CylinderMesh.new()
			post_mesh.top_radius = 0.11
			post_mesh.bottom_radius = 0.16
			post_mesh.height = 0.82
			var post := MeshInstance3D.new()
			post.name = "Starbridge Stone Baluster"
			post.mesh = post_mesh
			post.position = Vector3(post_x, deck_y + 0.41, rail_z)
			post.material_override = _emissive_material(Color("e9cf89"), 0.12)
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(post)
			var post_collision := CollisionShape3D.new()
			var post_shape := CylinderShape3D.new()
			post_shape.radius = 0.14
			post_shape.height = 0.82
			post_collision.shape = post_shape
			post_collision.position = post.position
			rail_body.add_child(post_collision)
			if post_index < rail_segments:
				var next_x := lerpf(rail_start, rail_end, float(post_index + 1) / float(rail_segments))
				var span := next_x - post_x
				var middle_x := (post_x + next_x) * 0.5
				var middle_y := _bridge_deck_height(middle_x, rail_z)
				for rail_height in [0.48, 0.76]:
					var rail_mesh := CylinderMesh.new()
					rail_mesh.top_radius = 0.065 if rail_height > 0.5 else 0.085
					rail_mesh.bottom_radius = rail_mesh.top_radius
					rail_mesh.height = span + 0.04
					var rail := MeshInstance3D.new()
					rail.name = "Starbridge Brass Handrail"
					rail.mesh = rail_mesh
					rail.rotation.z = PI * 0.5
					rail.position = Vector3(middle_x, middle_y + rail_height, rail_z)
					rail.material_override = _emissive_material(Color("e9cf89"), 0.2)
					rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(rail)
					var rail_collision := CollisionShape3D.new()
					var rail_shape := BoxShape3D.new()
					rail_shape.size = Vector3(span + 0.05, 0.15, 0.15)
					rail_collision.shape = rail_shape
					rail_collision.position = rail.position
					rail_body.add_child(rail_collision)
				if post_index % 2 == 0:
					var light := OmniLight3D.new()
					light.name = "Starbridge Waylight"
					light.position = post.position + Vector3(0, 0.65, 0)
					light.light_color = Color("f6d990")
					light.light_energy = 0.22
					light.omni_range = 3.0
					add_child(light)

func _build_bridge_stonework(center: Vector3, west: float, east: float, half_width: float) -> void:
	var masonry := _cached_material("bridge-stonework", func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_color = Color("ac9b86")
		shared.albedo_texture = load(A + "T_UnevenBrick_BaseColor.png")
		shared.normal_enabled = true
		shared.normal_texture = load(A + "T_UnevenBrick_Normal.png")
		shared.roughness = 0.89
		return shared)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment in 80:
		var x0 := lerpf(west, east, float(segment) / 80.0)
		var x1 := lerpf(west, east, float(segment + 1) / 80.0)
		for side: float in [-1, 1]:
			var z := center.z + side * half_width
			var a := Vector3(x0, _bridge_deck_height(x0, z), z)
			var b := Vector3(x1, _bridge_deck_height(x1, z), z)
			var c := a - Vector3.UP * 0.44
			var d := b - Vector3.UP * 0.44
			var vertices := [a, c, b, b, c, d] if side < 0 else [a, b, c, b, d, c]
			for point: Vector3 in vertices:
				surface.set_uv(Vector2(point.x, point.y) * 0.62)
				surface.add_vertex(point)
		var left := center.z - half_width
		var right := center.z + half_width
		var a := Vector3(x0, _bridge_deck_height(x0, left) - 0.44, left)
		var b := Vector3(x1, _bridge_deck_height(x1, left) - 0.44, left)
		var c := Vector3(x0, _bridge_deck_height(x0, right) - 0.44, right)
		var d := Vector3(x1, _bridge_deck_height(x1, right) - 0.44, right)
		for point: Vector3 in [a, c, b, b, c, d]:
			surface.set_uv(Vector2(point.x, point.z) * 0.62)
			surface.add_vertex(point)
	surface.generate_normals()
	var apron := MeshInstance3D.new()
	apron.name = "Starbridge Stone Fascia"
	apron.mesh = surface.commit()
	apron.material_override = masonry
	add_child(apron)
	for offset: float in [-6.7, -2.35, 2.35, 6.7]:
		var x := center.x + offset
		var top := _bridge_deck_height(x, center.z) - 0.31
		var base := minf(top - 0.45, _terrain_height(x, center.z) - 0.24)
		_facade_box("Starbridge Masonry Pier", Vector3(x, (top + base) * 0.5, center.z), Vector3(1.0, top - base, 3.8), masonry)
		_facade_box("Starbridge Pier Capital", Vector3(x, top - 0.08, center.z), Vector3(1.35, 0.26, 4.12), masonry)

func _build_firefly_glen(center: Vector3) -> void:
	var ground := _terrain_height(center.x, center.z)
	var lights := CPUParticles3D.new()
	lights.name = "Firefly Meadow Lights"
	lights.add_to_group("magic_particles")
	lights.position = Vector3(center.x, ground + 0.7, center.z)
	lights.amount = 32
	lights.lifetime = 6.0
	lights.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	lights.emission_sphere_radius = 8.0
	lights.direction = Vector3.UP
	lights.spread = 180.0
	lights.gravity = Vector3(0, 0.01, 0)
	lights.initial_velocity_min = 0.025
	lights.initial_velocity_max = 0.09
	lights.scale_amount_min = 0.75
	lights.scale_amount_max = 1.35
	lights.color = Color("d5ff9b")
	var mote := SphereMesh.new()
	mote.radius = 0.08
	mote.height = 0.16
	lights.mesh = mote
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("d5ff9b")
	glow.emission_enabled = true
	glow.emission = Color("c4ff7c")
	glow.emission_energy_multiplier = 2.6
	lights.material_override = glow
	add_child(lights)
	var center_stone := MeshInstance3D.new()
	center_stone.name = "Firefly Reading Stone"
	var disc := TorusMesh.new()
	disc.inner_radius = 1.1
	disc.outer_radius = 1.25
	center_stone.mesh = disc
	center_stone.position = Vector3(center.x, ground + 0.12, center.z)
	center_stone.material_override = _emissive_material(Color("9bdc84"), 0.28)
	add_child(center_stone)
	for index in range(8):
		var angle := TAU * float(index) / 8.0
		var firefly := MeshInstance3D.new()
		firefly.name = "Floating Firefly %02d" % index
		var mote_mesh := SphereMesh.new()
		mote_mesh.radius = 0.095
		mote_mesh.height = 0.19
		firefly.mesh = mote_mesh
		firefly.position = Vector3(center.x + cos(angle) * 3.8, ground + 1.15 + float(index % 3) * 0.22, center.z + sin(angle) * 3.2)
		firefly.material_override = _emissive_material(Color("e5ff91"), 2.4)
		firefly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(firefly)
		animated_props.append({"node": firefly, "origin": firefly.position, "phase": angle})

func _build_alchemy_lab(front: Vector3) -> void:
	var center := Vector3(front.x, 0.0, front.z - 5.5)
	var ground := _terrain_height(center.x, center.z)
	_build_paved_plaza(Vector3(center.x, _terrain_height(center.x, center.z) + 0.13, center.z), 5.5, "Alchemy Laboratory Paving", Color("c9b6d8"))
	var wall_tint := Color("c7b3cf")
	for x_offset: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		_place_arch("Wall_Plaster_Straight", Vector3(center.x + x_offset, ground, center.z - 3.7), 0.0, Vector3.ONE, wall_tint)
	for side: float in [-1.0, 1.0]:
		for z_offset: float in [-3.0, -1.0]:
			_place_arch("Wall_Plaster_Straight", Vector3(center.x + side * 5.0, ground, center.z + z_offset), side * PI * 0.5, Vector3.ONE, wall_tint)
	_place_arch("Roof_RoundTiles_8x12", Vector3(center.x, ground + 2.98, center.z - 1.6), 0.0, Vector3(0.94, 0.56, 0.80), Color("6b58a8"))
	var beam := StandardMaterial3D.new()
	beam.albedo_color = Color("5b3a28")
	beam.roughness = 0.78
	_facade_box("Alchemy Front Beam", Vector3(center.x, ground + 2.86, center.z - 0.05), Vector3(10.4, 0.24, 0.26), beam)
	for side: float in [-1.0, 1.0]:
		_facade_box("Alchemy Side Beam", Vector3(center.x + side * 5.05, ground + 2.86, center.z - 2.0), Vector3(0.24, 0.24, 4.2), beam)
	_build_textured_gable(center.x, center.z + 0.02, 10.0, ground + 2.88, ground + 4.92, wall_tint)
	_build_textured_gable(center.x, center.z - 3.74, 10.0, ground + 2.88, ground + 4.92, wall_tint)
	_place_arch("Wall_Plaster_Window_Wide_Round", Vector3(center.x - 2.0, ground + 0.0, center.z - 3.68), 0.0, Vector3.ONE, Color("d4c2dd"))
	_fit_arch("Window_Wide_Round1", Vector3(center.x - 2.0, ground + 1.01, center.z - 3.63), 0.0, Vector3.ONE, Color("8fd8cf"))
	var collision := StaticBody3D.new()
	collision.name = "Alchemy Laboratory Collision"
	add_child(collision)
	_add_box_collider(collision, Vector3(center.x, ground + 1.5, center.z - 3.7), Vector3(10.4, 3.0, 0.32))
	for side: float in [-1.0, 1.0]:
		_add_box_collider(collision, Vector3(center.x + side * 5.0, ground + 1.5, center.z - 2.0), Vector3(0.32, 3.0, 3.6))
	for side: float in [-1.0, 1.0]:
		var lantern := OmniLight3D.new()
		lantern.name = "Alchemy Hanging Lantern"
		lantern.position = Vector3(center.x + side * 4.1, ground + 2.4, center.z - 1.0)
		lantern.light_color = Color("a9ffd1")
		lantern.light_energy = 0.32
		lantern.omni_range = 4.5
		add_child(lantern)
	_build_lab_table(Vector3(center.x - 3.0, ground, center.z - 0.4), 0.10)
	_build_lab_table(Vector3(center.x + 3.0, ground, center.z - 0.7), -0.12)
	_build_lab_shelf(Vector3(center.x - 2.8, ground, center.z - 3.25))
	_build_lab_cauldron(Vector3(center.x, ground, center.z - 2.55))
	for side: float in [-1.0, 1.0]:
		_build_lab_crystal(Vector3(center.x + side * 4.25, ground, center.z + 1.7), Color("bd8bff") if side < 0.0 else Color("6ce5a4"))
	_build_lab_flasks(Vector3(center.x - 3.0, ground + 0.96, center.z - 0.4))
	_build_lab_books(Vector3(center.x + 3.0, ground + 0.96, center.z - 0.7))

func _build_lab_table(base: Vector3, yaw: float) -> void:
	var table := StaticBody3D.new()
	table.name = "Alchemy Wooden Table"
	table.position = base
	table.rotation.y = yaw
	add_child(table)
	var wood := _cached_material("lab-table-wood", func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_color = Color("7b4c35")
		shared.roughness = 0.82
		shared.albedo_texture = load(A + "T_WoodTrim_BaseColor.png")
		return shared)
	var top := MeshInstance3D.new()
	top.name = "Alchemy Table Top"
	var top_mesh := BoxMesh.new()
	top_mesh.size = Vector3(2.6, 0.16, 1.05)
	top.mesh = top_mesh
	top.position = Vector3(0, 0.98, 0)
	top.material_override = wood
	table.add_child(top)
	_add_box_collider(table, Vector3(0, 0.98, 0), Vector3(2.6, 0.16, 1.05))
	for x: float in [-1.05, 1.05]:
		for z: float in [-0.36, 0.36]:
			var leg := MeshInstance3D.new()
			leg.name = "Alchemy Table Leg"
			var leg_mesh := BoxMesh.new()
			leg_mesh.size = Vector3(0.14, 0.9, 0.14)
			leg.mesh = leg_mesh
			leg.position = Vector3(x, 0.46, z)
			leg.material_override = wood
			table.add_child(leg)
			_add_box_collider(table, leg.position, Vector3(0.14, 0.9, 0.14))
	alchemy_parts["tables"] = alchemy_parts.get("tables", []) + [table]

func _build_lab_shelf(base: Vector3) -> void:
	var shelf := StaticBody3D.new()
	shelf.name = "Alchemy Potion Shelf"
	shelf.position = base
	add_child(shelf)
	var wood := _cached_material("lab-shelf-wood", func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_color = Color("5e3b2a")
		shared.roughness = 0.8
		return shared)
	for height: float in [0.65, 1.25, 1.85]:
		var plank := MeshInstance3D.new()
		plank.name = "Potion Shelf Plank"
		var plank_mesh := BoxMesh.new()
		plank_mesh.size = Vector3(2.4, 0.10, 0.55)
		plank.mesh = plank_mesh
		plank.position = Vector3(0, height, 0)
		plank.material_override = wood
		shelf.add_child(plank)
		_add_box_collider(shelf, plank.position, Vector3(2.4, 0.10, 0.55))
	for x: float in [-1.12, 1.12]:
		var support := MeshInstance3D.new()
		support.name = "Potion Shelf Support"
		var support_mesh := BoxMesh.new()
		support_mesh.size = Vector3(0.12, 2.2, 0.6)
		support.mesh = support_mesh
		support.position = Vector3(x, 1.1, 0)
		support.material_override = wood
		shelf.add_child(support)
		_add_box_collider(shelf, support.position, Vector3(0.12, 2.2, 0.6))
	var colors := [Color("fa678a"), Color("ffbd55"), Color("6ce5a4"), Color("61ceff"), Color("bd8bff")]
	var flasks: Array = alchemy_parts.get("flasks", [])
	for index in range(10):
		var row := int(index / 4)
		var column := index % 4
		var bottle := _lab_bottle(Vector3(-0.82 + column * 0.55, 0.74 + row * 0.60, 0.0), colors[index % colors.size()])
		bottle.position += shelf.position
		add_child(bottle)
		flasks.append(bottle)
	alchemy_parts["shelves"] = alchemy_parts.get("shelves", []) + [shelf]
	alchemy_parts["flasks"] = flasks

func _lab_bottle(at: Vector3, color: Color) -> MeshInstance3D:
	var bottle := MeshInstance3D.new()
	bottle.name = "Alchemy Glass Flask"
	var flask := CylinderMesh.new()
	flask.top_radius = 0.055
	flask.bottom_radius = 0.13
	flask.height = 0.30
	flask.radial_segments = 10
	bottle.mesh = flask
	bottle.position = at
	var color_key := color.to_html()
	var material := _cached_material("bottle:" + color_key, func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_color = Color(color_key)
		shared.roughness = 0.18
		shared.metallic = 0.1
		shared.emission_enabled = true
		shared.emission = Color(color_key)
		shared.emission_energy_multiplier = 1.15
		return shared)
	bottle.material_override = material
	bottle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bottle

func _build_lab_cauldron(base: Vector3) -> void:
	var cauldron := StaticBody3D.new()
	cauldron.name = "Alchemy Cauldron"
	cauldron.position = base
	add_child(cauldron)
	var iron := _cached_material("cauldron-iron", func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.albedo_color = Color("2b2838")
		shared.metallic = 0.72
		shared.roughness = 0.34
		return shared)
	var body := MeshInstance3D.new()
	body.name = "Cauldron Body"
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.78
	body_mesh.bottom_radius = 0.52
	body_mesh.height = 1.05
	body_mesh.radial_segments = 24
	body.mesh = body_mesh
	body.position = Vector3(0, 0.66, 0)
	body.material_override = iron
	cauldron.add_child(body)
	_add_box_collider(cauldron, Vector3(0, 0.66, 0), Vector3(1.55, 1.12, 1.55))
	var rim := MeshInstance3D.new()
	rim.name = "Cauldron Brass Rim"
	var rim_mesh := TorusMesh.new()
	rim_mesh.inner_radius = 0.72
	rim_mesh.outer_radius = 0.86
	rim.mesh = rim_mesh
	rim.position = Vector3(0, 1.20, 0)
	rim.material_override = _emissive_material(Color("d9a441"), 0.32)
	cauldron.add_child(rim)
	var brew := MeshInstance3D.new()
	brew.name = "Glowing Alchemy Brew"
	var brew_mesh := CylinderMesh.new()
	brew_mesh.top_radius = 0.70
	brew_mesh.bottom_radius = 0.70
	brew_mesh.height = 0.06
	brew_mesh.radial_segments = 24
	brew.mesh = brew_mesh
	brew.position = Vector3(0, 1.16, 0)
	brew.material_override = _emissive_material(Color("6cf0b0"), 2.2)
	cauldron.add_child(brew)
	for index in range(3):
		var angle := TAU * float(index) / 3.0
		var leg := MeshInstance3D.new()
		leg.name = "Cauldron Iron Leg"
		var leg_mesh := CylinderMesh.new()
		leg_mesh.top_radius = 0.07
		leg_mesh.bottom_radius = 0.09
		leg_mesh.height = 0.38
		leg_mesh.radial_segments = 8
		leg.mesh = leg_mesh
		leg.position = Vector3(cos(angle) * 0.34, 0.19, sin(angle) * 0.34)
		leg.material_override = iron
		cauldron.add_child(leg)
	var light := OmniLight3D.new()
	light.name = "Cauldron Glow"
	light.position = Vector3(0, 1.4, 0)
	light.light_color = Color("6cf0b0")
	light.light_energy = 1.0
	light.omni_range = 4.2
	cauldron.add_child(light)
	var bubbles := CPUParticles3D.new()
	bubbles.name = "Cauldron Bubbles"
	bubbles.add_to_group("magic_particles")
	bubbles.position = Vector3(0, 1.22, 0)
	bubbles.amount = 28
	bubbles.lifetime = 2.2
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.62
	bubbles.direction = Vector3.UP
	bubbles.spread = 16.0
	bubbles.gravity = Vector3(0, 1.35, 0)
	bubbles.initial_velocity_min = 0.28
	bubbles.initial_velocity_max = 0.72
	bubbles.scale_amount_min = 0.45
	bubbles.scale_amount_max = 1.15
	bubbles.color = Color("a8ffd8")
	var bubble_mesh := SphereMesh.new()
	bubble_mesh.radius = 0.075
	bubble_mesh.height = 0.15
	bubbles.mesh = bubble_mesh
	bubbles.material_override = _emissive_material(Color("8cf5cb"), 2.4)
	cauldron.add_child(bubbles)
	alchemy_parts["kettle"] = cauldron
	alchemy_parts["bubbles"] = bubbles

func _build_lab_crystal(base: Vector3, color: Color) -> void:
	var pedestal := MeshInstance3D.new()
	pedestal.name = "Alchemy Crystal Pedestal"
	var stone := CylinderMesh.new()
	stone.top_radius = 0.34
	stone.bottom_radius = 0.42
	stone.height = 0.55
	stone.radial_segments = 8
	pedestal.mesh = stone
	pedestal.position = base + Vector3(0, 0.28, 0)
	pedestal.material_override = _emissive_material(Color("6d5b86"), 0.05)
	add_child(pedestal)
	var crystal := MeshInstance3D.new()
	crystal.name = "Glowing Alchemy Crystal"
	var shard := CylinderMesh.new()
	shard.top_radius = 0.0
	shard.bottom_radius = 0.24
	shard.height = 1.05
	shard.radial_segments = 6
	crystal.mesh = shard
	crystal.position = base + Vector3(0, 1.08, 0)
	crystal.material_override = _emissive_material(color, 1.9)
	crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crystal)
	animated_props.append({"node": crystal, "origin": crystal.position, "phase": base.x})
	alchemy_parts["crystals"] = alchemy_parts.get("crystals", []) + [crystal]

func _build_lab_flasks(base: Vector3) -> void:
	var colors := [Color("8cf5cb"), Color("ff9ec4"), Color("9fc8ff")]
	var flasks: Array = alchemy_parts.get("flasks", [])
	for index in range(colors.size()):
		var flask := _lab_bottle(base + Vector3(-0.7 + index * 0.68, 0.04, 0.10), colors[index])
		flask.scale = Vector3(1.25, 1.15, 1.25)
		add_child(flask)
		flasks.append(flask)
	alchemy_parts["flasks"] = flasks

func _build_lab_books(base: Vector3) -> void:
	var books: Array = []
	var covers := [Color("6f4aa8"), Color("b85c78"), Color("3c7f8c")]
	for index in range(3):
		var book := MeshInstance3D.new()
		book.name = "Alchemy Magic Book"
		var cover := BoxMesh.new()
		cover.size = Vector3(0.52, 0.09, 0.38)
		book.mesh = cover
		book.position = base + Vector3(-0.55 + index * 0.52, 0.05 + index * 0.02, -0.16)
		book.rotation.y = -0.18 + index * 0.15
		var material := _cached_material("book-cover:%d" % index, func() -> Material:
			var shared := StandardMaterial3D.new()
			shared.albedo_color = covers[index]
			shared.roughness = 0.62
			return shared)
		book.material_override = material
		add_child(book)
		var pages := _facade_box("Alchemy Book Pages", book.position + Vector3(0, 0.055, 0), Vector3(0.45, 0.035, 0.32), _emissive_material(Color("f4e0b0"), 0.05))
		pages.rotation.y = book.rotation.y
		books.append(book)
	alchemy_parts["books"] = books

func _emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var color_key := color.to_html()
	return _cached_material("emissive:%s:%s" % [color_key, str(energy)], func() -> Material:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(color_key)
		material.roughness = 0.42
		material.metallic = 0.22
		material.emission_enabled = true
		material.emission = Color(color_key)
		material.emission_energy_multiplier = energy
		return material) as StandardMaterial3D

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
	var rise := smoothstep(14.0, 88.0, distance_from_play_area)
	var broad_rolls := sin(x * 0.075 + sin(z * 0.035)) * 1.2 + cos(z * 0.11 - x * 0.025) * 0.64
	var ridge := exp(-pow((x + 57.0) / 17.0, 2.0) - pow((z - 4.0) / 30.0, 2.0)) * 2.4
	var hillside := exp(-pow((x - 3.0) / 23.0, 2.0) - pow((z - 73.0) / 15.0, 2.0)) * 1.85
	var northern_ridge := exp(-pow((z + 82.0) / 19.0, 2.0)) * (5.5 + 2.3 * sin(x * 0.055) * sin(x * 0.13))
	var northern_foothills := exp(-pow((z + 52.0) / 20.0, 2.0)) * (1.1 + 0.65 * cos(x * 0.09))
	var river_channel := exp(-pow((x - 32.0) / 3.7, 2.0)) * exp(-pow((z - 22.0) / 26.0, 4.0)) * 1.85
	return rise * (0.25 + broad_rolls + ridge + hillside + northern_foothills + northern_ridge) - river_channel

func _build_wind_grass() -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var phases: Array[Color] = []
	# Keep short grasses in drifts beside the benches and under the cherry trees.
	# Independent seed keeps the rest of the world stable.
	var garden := RandomNumberGenerator.new()
	garden.seed = 7134
	for side: float in [-1, 1]:
		for bed: Vector2 in [Vector2(4.0,12.4), Vector2(6.2,9.7), Vector2(10.9,3.8), Vector2(13.4,1.9), Vector2(9.4,14.4)]:
			for i in 84:
				var p := bed + Vector2.from_angle(garden.randf() * TAU) * Vector2(2.45,1.44) * sqrt(garden.randf())
				p.x *= side
				if _near_courtyard_paving(p, 0.43) or p.distance_to(Vector2(10,18)) < 3.2:
					continue
				var size := garden.randf_range(0.25, 0.58)
				var basis := Basis(Vector3.UP, garden.randf() * TAU).scaled(Vector3.ONE * size)
				transforms.append(Transform3D(basis, Vector3(p.x, _terrain_height(p.x, p.y) - 0.015, p.y)))
				colors.append(Color(garden.randf_range(0.24, 0.78), 1, 1))
				phases.append(Color(garden.randf(), 0, 0, 1))
	_add_grass_batch(transforms, colors, phases, true)
	transforms.clear()
	colors.clear()
	phases.clear()
	for index in range(3600):
		var x := rng.randf_range(-62.0, 62.0)
		var z := rng.randf_range(-64.0, 72.0)
		if _is_reserved_space(Vector2(x, z)): continue
		var scale_value := rng.randf_range(0.45, 0.82)
		var yaw := rng.randf_range(-PI, PI)
		transforms.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_value), Vector3(x, _terrain_height(x, z), z)))
		colors.append(Color.from_hsv(rng.randf_range(0.25, 0.34), rng.randf_range(0.25, 0.48), rng.randf_range(0.66, 0.95)))
		phases.append(Color(rng.randf(), 0, 0, 1))
	_add_grass_batch(transforms, colors, phases, false)

func _add_grass_batch(transforms: Array[Transform3D], colors: Array[Color], phases: Array[Color], detailed: bool) -> void:
	var grass_mesh := _make_grass_tuft(detailed)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.use_colors = true
	multimesh.mesh = grass_mesh
	multimesh.instance_count = transforms.size()
	for index in transforms.size():
		multimesh.set_instance_transform(index, transforms[index])
		multimesh.set_instance_color(index, colors[index])
		multimesh.set_instance_custom_data(index, phases[index])
	var grass := MultiMeshInstance3D.new()
	grass.name = "Wind Swept Meadow Grass"
	grass.multimesh = multimesh
	if detailed:
		grass.name = "Courtyard Grass"
		courtyard_grass = grass
	else:
		wind_grass = grass
	var grass_material := ShaderMaterial.new()
	grass_material.shader = load("res://shaders/wind_grass.gdshader")
	grass_material.set_shader_parameter("wind_strength", 0.14)
	grass.material_override = grass_material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass.visibility_range_end = 82.0
	add_child(grass)
	grass_batches.append(grass)

func _is_reserved_space(point: Vector2) -> bool:
	var river_center: Vector3 = QUEST_POSITIONS["loops"]
	if absf(point.x - river_center.x) < 4.3 and absf(point.y - river_center.z) < 14.0:
		if _terrain_height(point.x, point.y) < _river_surface_height(river_center, point.y) + 0.06:
			return true
	for rest: Vector2 in REST_AREAS:
		if point.distance_to(rest) < 1.65:
			return true
	if absf(absf(point.x) - 30.0) < 7.5 and absf(point.y + 25.0) < 4.5:
		return true
	if absf(point.x) < 11.5 and point.y < -7.0 and point.y > -28.0:
		return true
	if absf(point.x - 16.0) < 8.0 and point.y < -30.0 and point.y > -46.0:
		return true
	for quest_id in QUEST_POSITIONS:
		var center: Vector3 = QUEST_POSITIONS[quest_id]
		var clear_radius := 9.0 if quest_id in ["portal", "library", "robot"] else 7.5
		if point.distance_to(Vector2(center.x, center.z)) < clear_radius:
			return true
	for route in route_paths:
		for segment in range(route.size() - 1):
			var a := Vector2(route[segment].x, route[segment].z)
			var b := Vector2(route[segment + 1].x, route[segment + 1].z)
			var edge := b - a
			var t := clampf((point - a).dot(edge) / maxf(edge.length_squared(), 0.001), 0.0, 1.0)
			if point.distance_to(a + edge * t) < 3.3:
				return true
	return false

func _make_grass_tuft(detailed: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade_index in (7 if detailed else 3):
		var angle := 2.39996 * blade_index
		var axis := Vector3(cos(angle), 0, sin(angle))
		var side := Vector3(-axis.z, 0, axis.x) * 0.036
		var base := axis * (0.045 + 0.046 * (blade_index % 4))
		var height := 0.32 + 0.064 * ((blade_index * 3) % 5)
		var knee := base + Vector3.UP * height * 0.53 + axis * 0.052
		var tip := base + Vector3.UP * height + axis * 0.19
		if not detailed:
			for vertex: Vector3 in [base - side, base + side, tip]:
				surface.set_uv(Vector2(0, vertex.y / height))
				surface.add_vertex(vertex)
			continue
		for point: Vector3 in [base - side, base + side, knee - side * 0.61, knee - side * 0.61, base + side, knee + side * 0.61, knee - side * 0.61, knee + side * 0.61, tip]:
			surface.set_uv(Vector2(0, point.y / height))
			surface.add_vertex(point)
	surface.generate_normals()
	return surface.commit()

func _build_nature() -> void:
	# Trees form named groves around the forest gate, library garden and firefly glade.
	var trees := {}
	_add_grove(trees, Vector2(-44.0, 22.0), 14, 13.5, "forest")
	_add_grove(trees, Vector2(0.0, 54.0), 18, 15.0, "fireflies")
	_add_grove(trees, Vector2(-37.0, -17.0), 9, 12.0, "library")
	_add_grove(trees, Vector2(48.0, 5.0), 10, 13.0, "hillside")
	# Grove framing the academy towers and observatory.
	_add_grove(trees, Vector2(-22.0, -36.0), 8, 9.5, "academy_edge")
	_add_grove(trees, Vector2(22.0, -36.0), 8, 9.5, "academy_edge")
	_add_grove(trees, Vector2(-8.0, -52.0), 6, 8.0, "academy_edge")
	_scatter_asset_batches(N, trees, false, true)
	var tree_collision_body := StaticBody3D.new()
	tree_collision_body.name = "Tree Trunk Collisions"
	for asset in trees:
		for transform: Transform3D in trees[asset]:
			var scale_value := transform.basis.get_scale().x
			var trunk_radius := maxf(0.12, scale_value * 0.18)
			var trunk_height := maxf(trunk_radius * 2.0, scale_value * 4.8)
			var trunk_shape := CapsuleShape3D.new()
			trunk_shape.radius = trunk_radius
			trunk_shape.height = trunk_height
			var trunk_collision := CollisionShape3D.new()
			trunk_collision.shape = trunk_shape
			trunk_collision.position = Vector3(transform.origin.x, transform.origin.y + trunk_height * 0.5, transform.origin.z)
			tree_collision_body.add_child(trunk_collision)
	add_child(tree_collision_body)
	# Each garden bed is a small, deliberate cluster next to its lesson landmark.
	var flowers := {}
	# Low flower drifts frame the arrival court without blocking benches or routes.
	_add_courtyard_flowers(flowers, Vector2(-3.45, 12.6))
	_add_courtyard_flowers(flowers, Vector2(3.45, 12.6))
	_add_courtyard_flowers(flowers, Vector2(-6.0, 9.0))
	_add_courtyard_flowers(flowers, Vector2(6.0, 9.0))
	_add_flower_bed(flowers, Vector2(-39.0, -8.0), 13, "Flower_1_Group", 4.0)
	_add_flower_bed(flowers, Vector2(39.0, -8.0), 12, "Flower_3_Group", 4.0)
	_add_flower_bed(flowers, Vector2(-43.0, 29.0), 26, "Bush_Large_Flowers", 6.5)
	_add_flower_bed(flowers, Vector2(-12.0, 53.0), 18, "Flower_3_Group", 7.5)
	_add_flower_bed(flowers, Vector2(12.0, 53.0), 18, "Flower_1_Group", 7.5)
	# Flower clusters around academy towers.
	_add_flower_bed(flowers, Vector2(-16.0, -28.0), 10, "Flower_1_Group", 3.0)
	_add_flower_bed(flowers, Vector2(16.0, -28.0), 10, "Flower_3_Group", 3.0)
	# Low layered beds outside the two lesson approaches.
	for lodge: float in [-30, 30]:
		for side: float in [-1, 1]:
			for i in 12:
				var x := lodge + side * (2.1 + i * 0.39)
				var z := -19.15 + 0.28 * sin(i * 0.8)
				if _near_courtyard_paving(Vector2(x, z), 0.85):
					continue
				var bush := i % 3 == 0
				var kind := "Bush_Common_Flowers" if bush else ("Flower_1_Group" if lodge < 0 else "Flower_3_Group")
				_store_transform(flowers, kind, Vector3(x, 0, z), i * 2.4, Vector3.ONE * (0.46 if bush else 0.32))
	_scatter_asset_batches(N, flowers, false)
	var ferns := {}
	_add_flower_bed(ferns, Vector2(-40.0, 14.0), 15, "Fern_1", 5.5)
	_add_flower_bed(ferns, Vector2(-38.0, 30.0), 12, "Fern_2", 4.5)
	_add_flower_bed(ferns, Vector2(37.0, 31.0), 14, "Grass_Wispy_Tall", 4.5)
	# Ferns in shaded groves near forest gate.
	_add_flower_bed(ferns, Vector2(-46.0, 26.0), 10, "Fern_1", 4.0)
	_add_flower_bed(ferns, Vector2(44.0, 12.0), 10, "Fern_2", 4.0)
	_scatter_asset_batches(N, ferns, false, true)
	var mushrooms := {}
	_add_flower_bed(mushrooms, Vector2(-40.0, 21.0), 14, "Mushroom_RedCap", 4.5)
	_add_flower_bed(mushrooms, Vector2(6.5, 57.0), 11, "Mushroom_Laetiporus", 4.5)
	_add_flower_bed(mushrooms, Vector2(-48.0, 34.0), 9, "Mushroom_RedCap", 3.5)
	_scatter_asset_batches(N, mushrooms, false, true)
	var banks := {}
	for side: float in [-1.0, 1.0]:
		for index in range(16):
			var z := 3.0 + float(index) * 2.9
			var x := 32.0 + side * (3.4 + sin(float(index) * 0.82) * 0.66)
			if _near_lesson_or_route(Vector2(x, z), 0.0, 5.2):
				continue
			var rock := "Rock_Big_1" if index % 4 == 0 else "Rock_Medium_%d" % (index % 4 + 1)
			_store_transform(banks, rock, Vector3(x, -0.14, z), float(index) * 0.63, Vector3(0.51, 0.33, 0.57))
			_store_transform(banks, "Grass_Wispy_Tall", Vector3(x + side * 0.56, 0, z + 0.71), float(index) * 0.36, Vector3.ONE * 0.39)
	# Mossy rocks along the riverbank and near water.
	var moss_rocks := {}
	for index in range(20):
		var angle := TAU * float(index) / 20.0
		var r := 14.0 + float(index % 5) * 1.8
		var x := 28.0 + cos(angle) * r
		var z := -18.0 + sin(angle) * r
		if _near_lesson_or_route(Vector2(x, z), 0.0, 6.0):
			continue
		var rock := "Rock_Medium_%d" % (index % 4 + 1)
		_store_transform(moss_rocks, rock, Vector3(x, -0.10, z), float(index) * 0.5, Vector3(0.45, 0.30, 0.52))
	_scatter_asset_batches(N, moss_rocks, false, true)
	_scatter_asset_batches(N, banks, false, true)
	var ridges := preload("res://scripts/world/valley_ridges.gd").new()
	ridges.build()
	add_child(ridges)
	if _decor_pending:
		_decor.defer_draw(ridges)
	var distant_firs := {}
	# Distant firs on the left side.
	for index in range(16):
		var x := -66.0 + float(index) * 9.0
		_store_transform(distant_firs, "GiantPine_2", Vector3(x, 0.0, -62.0 - float(index % 4) * 3.0), 0, Vector3.ONE * 0.66)
	# Distant firs on the right side too.
	for index in range(12):
		var x := 58.0 + float(index) * 9.0
		_store_transform(distant_firs, "GiantPine_2", Vector3(x, 0.0, -58.0 - float(index % 3) * 4.0), 0, Vector3.ONE * 0.62)
	_scatter_asset_batches(N, distant_firs, false, true)

func _add_courtyard_flowers(groups: Dictionary, center: Vector2) -> void:
	for index in range(32):
		var angle := float(index) * 2.399963
		var radius := 0.45 + sqrt(float(index) / 31.0) * 2.5
		var point := center + Vector2(cos(angle) * radius, sin(angle) * radius * 0.65)
		if Vector2(absf(point.x),point.y).distance_to(Vector2(3.35,13.25)) < 0.56:
			continue
		if _near_courtyard_paving(point, 0.55) or _near_lesson_or_route(point, 5.0, 2.5):
			continue
		var near_bench := false
		for rest: Vector2 in REST_AREAS:
			if point.distance_to(rest) < 2.3:
				near_bench = true
				break
		if near_bench:
			continue
		var asset := "Flower_1_Group" if index % 3 != 0 else "Flower_3_Group"
		var size := 0.22 + float(index % 5) * 0.018
		_store_transform(groups, asset, Vector3(point.x, 0.0, point.y), angle, Vector3.ONE * size)

func _near_courtyard_paving(point: Vector2, margin: float) -> bool:
	# Circles and sampled ribbon centres are the same geometry used to build the
	# paving. Include the plant's footprint so leaves stay off the cobbles too.
	for circle: Dictionary in paving_circles:
		if point.distance_to(circle.center) < float(circle.radius) + margin:
			return true
	for route: Dictionary in paving_routes:
		var centers: Array = route.centers
		for i in range(centers.size() - 1):
			var a := Vector2(centers[i].x, centers[i].z)
			var b := Vector2(centers[i + 1].x, centers[i + 1].z)
			var edge := b - a
			var t := clampf((point - a).dot(edge) / maxf(edge.length_squared(), 0.000001), 0.0, 1.0)
			if point.distance_to(a + edge * t) < float(route.half_width) + margin:
				return true
	return false

func _add_grove(groups: Dictionary, center: Vector2, count: int, radius: float, theme: String) -> void:
	for index in range(count):
		var angle := TAU * float(index) / float(count) + float(count) * 0.13
		var ring := radius + float(index % 3) * 1.35
		var x := center.x + cos(angle) * ring
		var z := center.y + sin(angle) * ring * 0.76
		if _near_lesson_or_route(Vector2(x, z), 11.5, 5.0):
			continue
		if theme == "hillside" and x < 37 and z > 5:
			x = 38.0
		if theme == "academy_edge":
			x = clampf(x, -52.0, 52.0)
			z = clampf(z, -55.0, 60.0)
		var asset := "CommonTree_1"
		var size := 0.88 + float((index * 3) % 5) * 0.07
		if theme == "forest":
			asset = "GiantPine_2" if index % 3 == 0 else "CommonTree_3"
			size *= 0.46 if asset == "GiantPine_2" else 0.82
		elif theme == "fireflies":
			asset = "CherryBlossom_3" if index % 4 == 0 else "CommonTree_1"
			size *= 0.42 if asset == "CherryBlossom_3" else 0.86
		elif theme == "library":
			asset = "CherryBlossom_3" if index % 2 == 0 else "CommonTree_1"
			size *= 0.38 if asset == "CherryBlossom_3" else 0.78
		elif theme == "academy_edge":
			asset = "CommonTree_3" if index % 2 == 0 else "GiantPine_2"
			size *= 0.40 if asset == "GiantPine_2" else 0.84
		else:
			asset = "GiantPine_2" if index % 2 == 0 else "CommonTree_3"
			size *= 0.44 if asset == "GiantPine_2" else 0.92
		_store_transform(groups, asset, Vector3(x, 0, z), -angle * 0.12, Vector3.ONE * size)

func _add_flower_bed(groups: Dictionary, center: Vector2, count: int, asset: String, radius: float) -> void:
	for index in range(count):
		var angle := TAU * float(index) / float(count)
		var ring := radius * (0.32 + float(index % 5) * 0.13)
		var x := center.x + cos(angle) * ring
		var z := center.y + sin(angle) * ring * 0.72
		if _near_lesson_or_route(Vector2(x, z), 5.0, 2.2):
			continue
		var size := 0.25 + float(index % 4) * 0.035
		_store_transform(groups, asset, Vector3(x, 0, z), angle, Vector3.ONE * size)

func _near_lesson_or_route(point: Vector2, lesson_clearance: float, route_clearance: float) -> bool:
	for quest_id in QUEST_POSITIONS:
		var center: Vector3 = QUEST_POSITIONS[quest_id]
		if point.distance_to(Vector2(center.x, center.z)) < lesson_clearance:
			return true
	for route in route_paths:
		for segment in range(route.size() - 1):
			var a := Vector2(route[segment].x, route[segment].z)
			var b := Vector2(route[segment + 1].x, route[segment + 1].z)
			var edge := b - a
			var t := clampf((point - a).dot(edge) / maxf(edge.length_squared(), 0.001), 0.0, 1.0)
			if point.distance_to(a + edge * t) < route_clearance:
				return true
	return false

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
	var grounded := Vector3(at.x, _terrain_height(at.x, at.z) + at.y, at.z)
	groups[asset].append(Transform3D(basis, grounded))

func _scatter_asset_batches(resource_root: String, groups: Dictionary, cast_shadow: bool, secondary := false) -> void:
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
			if asset in ["CherryBlossom_3", "CommonTree_1", "Bush_Common_Flowers", "Flower_1_Group", "Flower_3_Group"]:
				batch.set_meta("planting_positions", placements)
			batch.material_override = source_mesh.material_override
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch.visibility_range_end = 140.0
			batch.visibility_range_end_margin = 10.0
			batch.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(batch)
			if secondary and _decor_pending:
				_decor.defer_draw(batch)
			grass_batches.append(batch)
		template.queue_free()

func _river_surface_height(center: Vector3, z: float) -> float:
	var taper := 1.0 - smoothstep(11.9, 14.0, absf(z - center.z))
	return _terrain_height(center.x, z) + lerpf(-0.15, 0.57, taper) + 0.035 * sin(z * 0.8)

func _build_lake_and_waterfall() -> void:
	var center: Vector3 = QUEST_POSITIONS["loops"]
	var pool := MeshInstance3D.new()
	pool.name = "Starbridge River"
	var river := SurfaceTool.new()
	river.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment in 56:
		var t0 := float(segment) / 56.0
		var t1 := float(segment + 1) / 56.0
		for point: Vector2 in [Vector2(0, t0), Vector2(1, t0), Vector2(0, t1), Vector2(1, t0), Vector2(1, t1), Vector2(0, t1)]:
			var z := center.z + lerpf(-14.0, 14.0, point.y)
			var width := 4.0 + sin(point.y * 17.0) * 0.24
			var x := center.x + lerpf(-width, width, point.x)
			river.set_uv(point)
			river.add_vertex(Vector3(x, _river_surface_height(center, z), z))
	river.generate_normals()
	pool.mesh = river.commit()
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/shallow_water.gdshader")
	water.set_shader_parameter("water_color", Color("48a8b8"))
	pool.material_override = water
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	var waterfall := MeshInstance3D.new()
	waterfall.name = "Starbridge Silverfall"
	# Water leaves the lip horizontally and accelerates down to the actual river level.
	var landing_z := center.z - 10.5
	var landing := _river_surface_height(center, landing_z)
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 16:
		for col in 24:
			for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				var uv := (Vector2(col,row)+corner)/Vector2(24,16)
				var lateral := uv.x*2.0-1.0
				var x := center.x+lateral*(2.45-uv.y*0.18)
				var z := landing_z-2.85*(1.0-uv.y)+0.13*sin(7.0*lateral)
				var y := landing-0.32+(3.9+0.12*cos(lateral*8.0))*(1.0-uv.y*uv.y)
				sheet.set_uv(uv)
				sheet.add_vertex(Vector3(x,y,z))
	sheet.generate_normals()
	waterfall.mesh = sheet.commit()
	var veil := ShaderMaterial.new()
	veil.shader = load("res://shaders/waterfall.gdshader")
	veil.set_shader_parameter("water_color", Color(0.38, 0.78, 0.91, 0.82))
	waterfall.material_override = veil
	waterfall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(waterfall)
	# Mist spray at the waterfall base.
	var mist := CPUParticles3D.new()
	mist.name = "Silverfall Mist"
	mist.add_to_group("magic_particles")
	mist.position = Vector3(center.x, landing + 0.15, landing_z - 3.5)
	mist.amount = 40
	mist.lifetime = 2.4
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = 1.8
	mist.direction = Vector3.UP
	mist.spread = 45.0
	mist.gravity = Vector3(0, -1.6, 0)
	mist.initial_velocity_min = 0.6
	mist.initial_velocity_max = 1.4
	mist.scale_amount_min = 0.25
	mist.scale_amount_max = 0.55
	mist.color = Color(0.88, 0.94, 1.0)
	var mist_mesh := SphereMesh.new()
	mist_mesh.radius = 0.08
	mist_mesh.height = 0.16
	mist.mesh = mist_mesh
	var mist_mat := StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.albedo_color = Color(0.92, 0.96, 1.0)
	mist_mat.emission_enabled = true
	mist_mat.emission = Color(0.88, 0.94, 1.0)
	mist_mat.emission_energy_multiplier = 1.8
	mist.material_override = mist_mat
	add_child(mist)
	var waterfall_rocks := {}
	for i in range(-2,3):
		var pos := Vector3(center.x+i*1.86, -0.3, landing_z-4.05+0.24*cos(i*4.0))
		var height := 1.05 if abs(i)<2 else (1.19 if i<0 else 1.30)
		_store_transform(waterfall_rocks,"Rock_Big_1",pos,i*1.27,Vector3(0.82,height,0.89))
	for side in [-1,1]:
		for i in 4:
			var bank := Vector3(center.x+side*(3.52+0.3*sin(i)), -0.25, landing_z-2.5+i*1.28)
			_store_transform(waterfall_rocks,"Rock_Big_2",bank,i*0.59,Vector3(0.54,1.22-i*0.26+0.12*sin(2.4*i+side),0.59))
	var ledge := StaticBody3D.new()
	ledge.name = "Silverfall Ledge"
	add_child(ledge)
	_add_box_collider(ledge,Vector3(center.x,landing+1.05,landing_z-3.5),Vector3(8.7,4.0,3.8))
	_scatter_asset_batches(N, waterfall_rocks, false, true)

func _build_lesson_sites() -> void:
	for i in QUESTS.size():
		var quest_id: String = QUESTS[i]
		var at: Vector3 = QUEST_POSITIONS[quest_id]
		var ground := _terrain_height(at.x, at.z)
		if quest_id == "loops":
			ground = _bridge_deck_height(at.x, at.z)
		if quest_id == "portal":
			continue
		var offset := Vector3(0, 1.04, 0)
		if quest_id == "loops":
			offset.z = -1.60
		_add_lesson_artifact(quest_id, Vector3(at.x, ground, at.z) + offset, QUEST_COLORS[i])
		var area := Area3D.new()
		area.position = Vector3(at.x, ground, at.z)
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
	var alchemy_at: Vector3 = QUEST_POSITIONS["alchemy"]
	var alchemy_ground := _terrain_height(alchemy_at.x, alchemy_at.z)
	_add_lesson_artifact("alchemy", Vector3(alchemy_at.x, alchemy_ground + 1.04, alchemy_at.z), Color("7bf5c4"))
	var alchemy_area := Area3D.new()
	alchemy_area.name = "Alchemy Lesson Interaction"
	alchemy_area.position = Vector3(alchemy_at.x, alchemy_ground, alchemy_at.z)
	alchemy_area.set_meta("quest_id", "alchemy")
	alchemy_area.set_meta("title", "Алхимическая лаборатория")
	var alchemy_collision := CollisionShape3D.new()
	var alchemy_shape := SphereShape3D.new()
	alchemy_shape.radius = 2.6
	alchemy_collision.shape = alchemy_shape
	alchemy_area.add_child(alchemy_collision)
	alchemy_area.body_entered.connect(_on_site_entered.bind(alchemy_area))
	alchemy_area.body_exited.connect(_on_site_exited.bind(alchemy_area))
	add_child(alchemy_area)
	quest_sites["alchemy"] = alchemy_area

func _build_crystal_site() -> void:
	var at: Vector3 = QUEST_POSITIONS["arrays"]
	at.y = _terrain_height(at.x, at.z)
	var floor_center := Vector3(at.x, _terrain_height(at.x, at.z - 1.6) + 0.13, at.z - 1.6)
	_build_paved_plaza(floor_center, 4.2, "Crystal Garden Paving", Color("bba6d7"))
	crystal_garden = CRYSTAL_GARDEN.new()
	crystal_garden.name = "Crystal Garden"
	crystal_garden.position = at
	add_child(crystal_garden)
	crystal_garden.set_active_count(ProgressStore.array_count, false)
	var area := Area3D.new()
	area.name = "Crystal Pedestal Interaction"
	area.position = at
	area.set_meta("quest_id", "arrays")
	area.set_meta("title", "Сад кристаллов")
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 2.45
	collision.shape = shape
	area.add_child(collision)
	area.body_entered.connect(_on_site_entered.bind(area))
	area.body_exited.connect(_on_site_exited.bind(area))
	add_child(area)
	quest_sites["arrays"] = area
	_add_lesson_artifact("arrays", at, Color("ce89f3"), true)

func _build_spell_hall() -> void:
	var at: Vector3 = QUEST_POSITIONS["functions"]
	at.y = _terrain_height(at.x, at.z)
	_build_paved_plaza(at + Vector3.UP * 0.06, 3.95, "Spell Hall Paving")
	_add_lesson_artifact("functions", at + Vector3.UP * 1.65, Color("69edff"), true)
	spell_hall = preload("res://scripts/world/spell_hall.gd").new()
	spell_hall.position = at
	add_child(spell_hall)
	spell_hall.configure(lesson_artifacts.functions)
	spell_hall.sync(ProgressStore.spell_count, false)
	_add_study_zone("functions", "Зал древних заклинаний", at)

var residents: Array[Node3D] = []
var sanctuary_lights: Array[MeshInstance3D] = []

var library_seals: Array[MeshInstance3D] = []
var flying_books: Array[Node3D] = []
var library_dim: Material
var library_glow: Material
var library_leaf: Node3D
var library_origin: Vector3

func _build_magic_library() -> void:
	var id := "magic-library"
	var at: Vector3 = QUEST_POSITIONS[id]
	at.y = _terrain_height(at.x,at.z)
	library_origin = at
	_build_paved_plaza(at+Vector3.UP*.055, 5.2, "Archive", Color("9bcfdb"))
	var hall := StaticBody3D.new()
	hall.position = at
	add_child(hall)
	hall.add_child((load(ARTIFACT_PATH+"library-gallery.glb") as PackedScene).instantiate())
	_add_box_collider(hall, Vector3.UP*.7,Vector3(1.48,1.4,1.48))
	for side in [-1,1]:
		_add_box_collider(hall, Vector3(side*3.55,1.45,.45),Vector3(.92,3.2,5.4))
		_add_box_collider(hall, Vector3(side*2.14,.55,.4),Vector3(1.25,1.12,2))
		for z in [-2.7,3.35]:
			_add_box_collider(hall,Vector3(side*2.85,1.7,z),Vector3(.66,3.6,.66))
	_add_lesson_artifact(id,at+Vector3.UP*1.83,Color("65ffe1"),true)
	_add_study_zone(id,"Магическая книга знаний",at)
	var artifact = lesson_artifacts[id]
	library_leaf = artifact.model.find_child("LeftLeaf",true,false)
	if library_leaf:
		library_leaf.rotation.z = -2.96
	artifact.model.rotation.x = -.35
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Color("46ffed")
	glow.emission_energy_multiplier = 3
	for i in 6:
		var seal := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = .105
		ring.outer_radius = .16
		ring.rings = 16
		ring.ring_segments = 8
		seal.mesh = ring
		seal.rotation.x = PI/2
		seal.position = Vector3((i-2.5)*.39,2.77+.22*cos(i-2.5),-.18)
		hall.add_child(seal)
		library_seals.append(seal)
	for i in 4:
		var volume := (load(ARTIFACT_PATH+id+".glb") as PackedScene).instantiate() as Node3D
		volume.scale = Vector3.ONE*.42
		add_child(volume)
		flying_books.append(volume)
	var dim := StandardMaterial3D.new()
	dim.albedo_color = Color("795c91")
	library_dim = dim
	library_glow = glow
	for seal in library_seals:
		seal.material_override = glow

func _update_library(time: float, delta: float) -> void:
	var restored := ProgressStore.library_count == 6
	if library_leaf:
		library_leaf.rotation.z = move_toward(library_leaf.rotation.z, -.12 if restored else -2.96, delta*1.6)
	for i in library_seals.size():
		library_seals[i].scale = Vector3.ONE*(1.0 if i < ProgressStore.library_count else .8)
		library_seals[i].material_override = library_glow if i < ProgressStore.library_count else library_dim
	for i in flying_books.size():
		var a := i*PI*.5+time*(.36 if restored else .08)
		flying_books[i].position = library_origin+Vector3(1.94*cos(a), (3.45 if restored else 2.26)+sin(time*1.7+i)*(.48 if restored else .12), 1.65*sin(a))
		flying_books[i].rotation = Vector3(.35,a,.22*sin(a))

func _build_sanctuary() -> void:
	var id := "creature-sanctuary"
	var at: Vector3 = QUEST_POSITIONS[id]
	at.y = _terrain_height(at.x, at.z)
	_build_paved_plaza(at+Vector3.UP*.055, 4.7, "Sanctuary", Color("9bdbab"))
	var body := StaticBody3D.new()
	body.position = at
	add_child(body)
	_add_box_collider(body, Vector3.UP*.55, Vector3(1.25,1.1,1.25))
	for side in [-1,1]:
		_add_box_collider(body, Vector3(side*4, .45, 0), Vector3(.14,.9,5.4))
		_add_box_collider(body, Vector3(side*2.7,.75,1.8), Vector3(1.6,1.5,1.6))
		_add_box_collider(body, Vector3(side*1.35,1.45,-3), Vector3(.25,2.9,.25))
	var offsets := [Vector3.ZERO,Vector3(-2,.1,-.35),Vector3(2,.1,-.35),Vector3(0,1.4,2.3)]
	var names := ["garden","foal","drake","firebird"]
	for i in names.size():
		var model := load(ARTIFACT_PATH+"sanctuary-"+names[i]+".glb") as PackedScene
		var pet := model.instantiate() as Node3D
		body.add_child(pet)
		pet.position = offsets[i]
		pet.rotation.y = PI
		if i: residents.append(pet)
	var gem := SphereMesh.new()
	gem.radius = .075
	gem.height = .15
	var glow := _cached_material("sanctuary-glow", func() -> Material:
		var shared := StandardMaterial3D.new()
		shared.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shared.albedo_color = Color("7ffff5")
		return shared)
	gem.material = glow
	for i in 6:
		var light := MeshInstance3D.new()
		light.mesh = gem
		light.position = Vector3(sin(i*TAU/6)*.57,.62,cos(i*TAU/6)*.57)
		body.add_child(light)
		sanctuary_lights.append(light)
	_add_lesson_artifact(id,at+Vector3.UP*1.68,Color("53ffdf"))
	_add_study_zone(id,"Хранилище волшебных существ",at)

func _build_mechanism_tower() -> void:
	var at: Vector3 = QUEST_POSITIONS["function-parameters"]
	at.y = _terrain_height(at.x,at.z)
	_build_paved_plaza(at+Vector3.UP*.065,4.2,"Clockwork Terrace")
	_add_lesson_artifact("function-parameters", at+Vector3.UP*2.08, Color("64f0ff"), true)
	mechanism_tower = preload("res://scripts/world/mechanism_tower.gd").new()
	mechanism_tower.position = at
	add_child(mechanism_tower)
	mechanism_tower.configure(lesson_artifacts["function-parameters"])
	mechanism_tower.sync(ProgressStore.tower_count)
	_add_study_zone("function-parameters", "Башня магических механизмов", at)

func _add_study_zone(id: String, title: String, at: Vector3) -> void:
	var area := Area3D.new()
	area.name = id + " Interaction"
	area.position = at
	area.set_meta("quest_id", id)
	area.set_meta("title", title)
	var trigger := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 2.85
	trigger.shape = shape
	area.add_child(trigger)
	area.body_entered.connect(_on_site_entered.bind(area))
	area.body_exited.connect(_on_site_exited.bind(area))
	add_child(area)
	quest_sites[id] = area

func _add_lesson_artifact(id: String, at: Vector3, color: Color, anchored := false) -> void:
	var model := load(ARTIFACT_PATH + id + ".glb") as PackedScene
	if model == null:
		push_error("Missing artifact for " + id)
		return
	var artifact := LESSON_ARTIFACT.new()
	artifact.visible = ProgressStore.unlocked(id)
	artifact.name = "Lesson Artifact " + id
	artifact.position = at
	add_child(artifact)
	artifact.configure(model, color, anchored)
	lesson_artifacts[id] = artifact

func _bridge_deck_height(x: float, z: float) -> float:
	var center: Vector3 = QUEST_POSITIONS["loops"]
	var west_bank := center.x - 8.1
	var east_bank := center.x + 8.1
	var west_height := _terrain_height(west_bank, center.z) + 0.03
	var east_height := _terrain_height(east_bank, center.z) + 0.03
	if x < west_bank:
		return _terrain_height(x, z) + 0.03
	if x > east_bank:
		return _terrain_height(x, z) + 0.03
	var across := clampf((x - west_bank) / (east_bank - west_bank), 0.0, 1.0)
	var interpolated_bank_height := lerpf(west_height, east_height, across)
	var arch := 0.46 * 4.0 * across * (1.0 - across)
	return interpolated_bank_height + arch

func _bridge_collision_height(x: float, z: float) -> float:
	var center: Vector3 = QUEST_POSITIONS["loops"]
	var west_bank := center.x - 8.1
	var east_bank := center.x + 8.1
	var west_height := _terrain_height(west_bank, center.z) - 0.03
	var east_height := _terrain_height(east_bank, center.z) - 0.03
	if x < west_bank or x > east_bank:
		# Keep the collision ramp just below the heightfield so the seam cannot
		# become a vertical lip; the terrain remains the support until the deck rises.
		return _terrain_height(x, z) - 0.03
	var across := clampf((x - west_bank) / (east_bank - west_bank), 0.0, 1.0)
	var interpolated_bank_height := lerpf(west_height, east_height, across)
	var arch := 0.46 * 4.0 * across * (1.0 - across)
	return interpolated_bank_height + arch

func _build_sky_magic() -> void:
	var center: Vector3 = QUEST_POSITIONS["portal"]
	var mist := CPUParticles3D.new()
	mist.name = "Portal Plaza Starlight"
	mist.add_to_group("magic_particles")
	mist.position = Vector3(center.x, _terrain_height(center.x, center.z) + 1.6, center.z - 1.1)
	mist.amount = 18
	mist.lifetime = 3.8
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = 1.7
	mist.direction = Vector3(0, 1, 0)
	mist.spread = 180.0
	mist.gravity = Vector3(0, 0.18, 0)
	mist.initial_velocity_min = 0.08
	mist.initial_velocity_max = 0.42
	mist.scale_amount_min = 0.035
	mist.scale_amount_max = 0.09
	var mote := SphereMesh.new()
	mote.radius = 0.08
	mote.height = 0.16
	mist.mesh = mote
	var particle_material := StandardMaterial3D.new()
	particle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particle_material.albedo_color = Color(0.71, 0.57, 1.0, 0.82)
	particle_material.emission_enabled = true
	particle_material.emission = Color("9d72ff")
	mist.material_override = particle_material
	add_child(mist)

func _process(delta: float) -> void:
	if _first_draw and (_decor_pending or not _playable):
		_advance_startup()
	_frame_time_window.append(delta * 1000.0)
	var time := Time.get_ticks_msec() * 0.001
	if lesson_artifacts["magic-library"].visible:
		_update_library(time,delta)
	for i in sanctuary_lights.size():
		sanctuary_lights[i].visible = lesson_artifacts["creature-sanctuary"].visible and i < ProgressStore.sanctuary_count
	for i in residents.size():
		var happy := ProgressStore.done.has("creature-sanctuary")
		residents[i].position.y = (1.4 if i==2 else .1) + abs(sin(time*4+i))*(.52 if happy else .06)
	for item in animated_props:
		var node: MeshInstance3D = item.node
		if is_instance_valid(node) and node.is_visible_in_tree():
			node.position.y = item.origin.y + sin(time * 1.3 + item.phase) * 0.12
			node.rotation.y = sin(time * 0.45 + item.phase) * 0.45
	_performance_report_elapsed += delta
	if _performance_report_elapsed >= 1.0:
		_performance_report_elapsed = 0.0
		var sorted_frame_times: Array[float] = []
		sorted_frame_times.append_array(_frame_time_window)
		sorted_frame_times.sort()
		var p99_index := clampi(ceili(float(sorted_frame_times.size()) * 0.99) - 1, 0, maxi(0, sorted_frame_times.size() - 1))
		var p99_frame_ms := sorted_frame_times[p99_index] if not sorted_frame_times.is_empty() else 0.0
		GodotVueBridge.report_performance(Engine.get_frames_per_second(), graphics_profile, p99_frame_ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), OS.get_static_memory_usage())
		_frame_time_window.clear()
	if OS.has_feature("web") and player:
		_player_report_elapsed += delta
		if _player_report_elapsed >= 0.075:
			_player_report_elapsed = 0.0
			var animation_position := player.animation_position()
			GodotVueBridge.report_player_state(player.global_position, player.velocity, player.is_on_floor(), player.current_motion_state_name, animation_position, pixel.global_position if is_instance_valid(pixel) else Vector3.ZERO, player.action_animation)

func _on_site_entered(body: Node3D, area: Area3D) -> void:
	if body == player and ProgressStore.unlocked(str(area.get_meta("quest_id"))):
		nearby_site = str(area.get_meta("quest_id"))
		if lesson_artifacts.has(nearby_site):
			lesson_artifacts[nearby_site].nearby = true
		hud.show_hint("Нажми E · " + str(area.get_meta("title")))

func _on_site_exited(body: Node3D, area: Area3D) -> void:
	if body != player:
		return
	var id := str(area.get_meta("quest_id"))
	if lesson_artifacts.has(id):
		lesson_artifacts[id].nearby = false
	if nearby_site == id:
		nearby_site = ""
		hud.show_hint("WASD · движение   Shift · бег   Space · прыжок   ЛКМ + движение · камера   E · исследовать")

func _interact() -> void:
	if ProgressStore.unlocked(nearby_site):
		hud.open_quest(nearby_site)

func _complete_quest(quest_id: String, animate := true) -> void:
	if quest_id == "function-parameters": mechanism_tower.sync(6)
	if quest_id == "functions": spell_hall.sync(5, animate)
	if animate and is_instance_valid(player):
		player.play_character_action("Cast", "Celebrate")
		if is_instance_valid(pixel): pixel.set_emotion_state("celebrate")
	var newly_done := not ProgressStore.done.has(quest_id)
	ProgressStore.mark_complete(quest_id)
	if lesson_artifacts.has(quest_id):
		lesson_artifacts[quest_id].complete(animate)
	if newly_done:
		_refresh_unlocks(animate)

func _refresh_unlocks(animate_new := false) -> void:
	hud.refresh_lessons()
	for id in lesson_artifacts:
		var available := ProgressStore.unlocked(id)
		var was_available: bool = _unlock_state.get(id, available)
		var artifact: Node3D = lesson_artifacts[id]
		var area: Area3D = quest_sites[id]
		if not available and was_available:
			_skip_location_reveal()
		if not available and nearby_site == id:
			_on_site_exited(player,area)
		for part: Node3D in location_parts.get(id, []):
			_set_location_part_available(part, available)
		artifact.visible = available
		artifact.set_process(available)
		area.monitoring = available
		area.monitorable = available
		_unlock_state[id] = available
		if animate_new and available and not was_available:
			_play_location_reveal(id)
	var crystal_available := ProgressStore.unlocked("arrays")
	_set_location_part_available(crystal_garden, crystal_available)
	for seal in spell_hall.seals:
		seal.visible = ProgressStore.unlocked("functions")
	for item in flying_books + library_seals:
		item.visible = ProgressStore.unlocked("magic-library")
	for pet in residents:
		pet.visible = ProgressStore.unlocked("creature-sanctuary")

func _set_location_part_available(part: Node3D, available: bool) -> void:
	if not is_instance_valid(part):
		return
	part.visible = available
	part.process_mode = Node.PROCESS_MODE_INHERIT if available else Node.PROCESS_MODE_DISABLED
	if part is CollisionObject3D:
		if not part.has_meta("unlock_collision_layer"):
			part.set_meta("unlock_collision_layer", part.collision_layer)
			part.set_meta("unlock_collision_mask", part.collision_mask)
		part.collision_layer = int(part.get_meta("unlock_collision_layer")) if available else 0
		part.collision_mask = int(part.get_meta("unlock_collision_mask")) if available else 0
	if part is CollisionShape3D:
		if not part.has_meta("unlock_collision_disabled"):
			part.set_meta("unlock_collision_disabled", part.disabled)
		part.disabled = bool(part.get_meta("unlock_collision_disabled")) if available else true
	for child in part.get_children():
		if child is Node3D:
			_set_location_part_available(child, available)

func _play_location_reveal(id: String) -> void:
	_skip_location_reveal()
	if lesson_artifacts.has(id): lesson_artifacts[id].reveal()
	if is_instance_valid(pixel): pixel.set_emotion_state("celebrate")
	var titles := {"portal":"Площадь портала", "library":"Волшебная библиотека", "robot":"Мастерская механизмов", "forest":"Древние лесные ворота", "loops":"Звёздный мост", "while":"Поляна светлячков", "arrays":"Сад кристаллов", "alchemy":"Алхимическая лаборатория", "functions":"Зал древних заклинаний", "function-parameters":"Башня механизмов", "creature-sanctuary":"Заповедник существ", "magic-library":"Архив знаний"}
	hud.show_location_reveal("Пиксель: Ура, хранитель! Открылась новая часть Академии — %s" % titles.get(id, "новая локация"))
	var meshes: Array[MeshInstance3D] = []
	for part: Node3D in location_parts.get(id, []):
		if part is MeshInstance3D and not meshes.has(part): meshes.append(part)
		for mesh: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
			if not meshes.has(mesh): meshes.append(mesh)
	_reveal_scales.clear()
	_reveal_tween = create_tween()
	_reveal_tween.set_parallel(true)
	for index in meshes.size():
		var mesh := meshes[index]
		if not is_instance_valid(mesh): continue
		var original := mesh.scale
		_reveal_scales[mesh] = original
		mesh.scale = Vector3(original.x, signf(original.y) * maxf(absf(original.y) * 0.015, 0.001), original.z)
		_reveal_tween.tween_property(mesh, "scale", original, 0.48).set_delay(minf(float(index) * 0.055, 1.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_reveal_tween.set_parallel(false)
	_reveal_tween.tween_interval(2.0)
	_reveal_tween.tween_callback(_finish_location_reveal)
	_spawn_location_sparkles(id)

func _spawn_location_sparkles(id: String) -> void:
	if is_instance_valid(_reveal_particles): _reveal_particles.queue_free()
	var center: Vector3 = QUEST_POSITIONS.get(id, QUEST_POSITIONS["portal"])
	var particles := CPUParticles3D.new()
	particles.name = "Location Reveal Sparkles"
	particles.add_to_group("magic_particles")
	particles.position = Vector3(center.x, _terrain_height(center.x, center.z) + 2.0, center.z)
	particles.amount = 28
	particles.lifetime = 2.7
	particles.one_shot = true
	particles.emitting = true
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 2.6
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.gravity = Vector3(0, -0.12, 0)
	particles.initial_velocity_min = 0.22
	particles.initial_velocity_max = 0.72
	particles.scale_amount_min = 0.045
	particles.scale_amount_max = 0.11
	var mote := SphereMesh.new(); mote.radius = 0.08; mote.height = 0.16
	particles.mesh = mote
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ffe7a5")
	material.emission_enabled = true
	material.emission = Color("ffd777")
	material.emission_energy_multiplier = 1.6
	particles.material_override = material
	add_child(particles)
	_reveal_particles = particles
	particles.finished.connect(particles.queue_free)

func _skip_location_reveal() -> void:
	if _reveal_tween and _reveal_tween.is_running(): _reveal_tween.kill()
	for mesh in _reveal_scales:
		if is_instance_valid(mesh): mesh.scale = _reveal_scales[mesh]
	_reveal_scales.clear()
	if is_instance_valid(_reveal_particles): _reveal_particles.queue_free()
	_reveal_particles = null
	if is_instance_valid(hud): hud.hide_location_reveal()

func _finish_location_reveal() -> void:
	for mesh in _reveal_scales:
		if is_instance_valid(mesh): mesh.scale = _reveal_scales[mesh]
	_reveal_scales.clear()
	_reveal_tween = null
	if is_instance_valid(hud): hud.hide_location_reveal()


func _apply_progress(progress: Dictionary) -> void:
	mechanism_tower.sync(ProgressStore.tower_count)
	spell_hall.sync(ProgressStore.spell_count, progress_initialized)
	crystal_garden.set_active_count(ProgressStore.array_count, progress_initialized)
	for id in lesson_artifacts:
		if not ProgressStore.done.has(id):
			lesson_artifacts[id].completed = false
			lesson_artifacts[id].celebration = 0.0
	for quest_id in progress.get("done", []):
		if lesson_artifacts.has(quest_id) and not lesson_artifacts[quest_id].completed:
			_complete_quest(str(quest_id), progress_initialized)
	_refresh_unlocks(progress_initialized)
	progress_initialized = true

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
