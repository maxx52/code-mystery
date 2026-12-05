extends Node3D
## Composition root for the modular Academy demonstration world.

const AcademyBuilder = preload("res://scripts/world/academy_builder.gd")
const PlayerScene = preload("res://scenes/characters/player.tscn")
const DragonScene = preload("res://scenes/characters/pixel.tscn")
const HUDScene = preload("res://scenes/ui/world_hud.tscn")

var player: AcademyPlayer
var pixel: Node3D
var quest_sites: Array[Area3D] = []
var lesson_crystals: Dictionary = {}
var reward_portals: Dictionary = {}
var world_builder: RefCounted

func _ready() -> void:
	_build_lighting()
	world_builder = AcademyBuilder.new()
	quest_sites = world_builder.build(self)
	lesson_crystals = world_builder.quest_nodes
	reward_portals = world_builder.effect_nodes
	player = PlayerScene.instantiate()
	player.position = Vector3(0, 0.2, 14)
	add_child(player)
	pixel = DragonScene.instantiate()
	pixel.position = Vector3(1.7, 2.4, 12.5)
	add_child(pixel)
	pixel.set("follow_target", player)
	var hud := HUDScene.instantiate()
	add_child(hud)
	player.set("world_hud", hud)
	player.interacted.connect(_on_player_interacted)
	for site in quest_sites:
		site.body_entered.connect(_on_site_entered.bind(site))
		site.body_exited.connect(_on_site_exited.bind(site))
	GodotVueBridge.quest_completed.connect(_on_quest_completed)
	GodotVueBridge.progress_received.connect(_apply_saved_progress)
	for quest_id in ProgressStore.done: _complete_world_effect(quest_id)
	GodotVueBridge.sync_progress()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-image="):
			_capture_initial_frame(argument.trim_prefix("--capture-image="))
			break
		if argument.begins_with("--benchmark-seconds="):
			var seconds := maxi(1, int(argument.trim_prefix("--benchmark-seconds=")))
			_run_fps_benchmark(seconds)
			break

func _capture_initial_frame(output_path: String) -> void:
	await get_tree().create_timer(3.0).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var result := image.save_png(output_path)
	print("Screenshot saved: %s (%s)" % [output_path, error_string(result)])
	get_tree().quit(0 if result == OK else 1)

func _run_fps_benchmark(seconds: int) -> void:
	await get_tree().create_timer(2.0).timeout
	var samples: Array[int] = []
	for _second in seconds:
		await get_tree().create_timer(1.0).timeout
		samples.append(Engine.get_frames_per_second())
	var total := 0
	var minimum := 10000
	for fps in samples:
		total += fps
		minimum = mini(minimum, fps)
	print("FPS_BENCHMARK resolution=1280x720 seconds=%d average=%d min=%d samples=%s" % [seconds, roundi(float(total)/samples.size()), minimum, str(samples)])
	get_tree().quit(0)

func _build_lighting() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("314b75")
	sky_material.sky_horizon_color = Color("e0ad9c")
	sky_material.ground_bottom_color = Color("31454e")
	sky_material.ground_horizon_color = Color("b5a19b")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 0.58
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.95
	environment.fog_enabled = true
	environment.fog_light_color = Color("b5c8d1")
	environment.fog_density = 0.0016
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.name = "GoldenHourSun"
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("ffe2b1")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)

func _on_site_entered(body: Node3D, site: Area3D) -> void:
	if body == player:
		player.set("nearby_site", site.get_meta("quest_id", ""))
		if player.world_hud:
			player.world_hud.show_hint("Нажми E, чтобы исследовать: " + site.get_meta("title", "артефакт"))

func _on_player_interacted() -> void:
	if player.nearby_site.is_empty():
		if player.world_hud:
			player.world_hud.show_hint("Подойди к сияющему учебному артефакту.")
		return
	if player.world_hud:
		player.world_hud.open_quest(player.nearby_site)

func _on_site_exited(body: Node3D, site: Area3D) -> void:
	if body == player and player.nearby_site == site.get_meta("quest_id", ""):
		player.nearby_site = ""

func _on_quest_completed(quest_id: String) -> void:
	ProgressStore.mark_complete(quest_id)
	_complete_world_effect(quest_id)
	GodotVueBridge.sync_progress()

func _apply_saved_progress(progress: Dictionary) -> void:
	for quest_id in progress.get("done", []): _complete_world_effect(str(quest_id))

func _complete_world_effect(quest_id: String) -> void:
	if lesson_crystals.has(quest_id):
		var crystal: MeshInstance3D = lesson_crystals[quest_id]
		if is_instance_valid(crystal):
			var material := StandardMaterial3D.new()
			material.albedo_color = Color("fff0a5");material.emission_enabled = true;material.emission = Color("ffc85e");material.emission_energy_multiplier = 1.7
			material.metallic = 0.12;material.roughness = 0.24;crystal.material_override = material
	if reward_portals.has(quest_id):
		var portal: MeshInstance3D = reward_portals[quest_id]
		if is_instance_valid(portal) and portal.material_override is StandardMaterial3D:
			portal.material_override.emission_energy_multiplier = 2.4

