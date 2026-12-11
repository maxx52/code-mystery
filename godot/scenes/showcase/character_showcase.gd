extends Node3D
## Standalone visual and animation review scene; it never replaces live characters.

const MODEL_PATHS := {
	"kira_old": "res://assets/models/hero.glb",
	"kira_new": "res://assets/models/character_candidates/kira_candidate.glb",
	"pixel_old": "res://assets/models/dragon.glb",
	"pixel_new": "res://assets/models/character_candidates/pixel_candidate.glb"
}
const KIRA_CLIPS := ["Idle", "Walk", "Run", "Jump", "Fall", "Land", "Interact", "Cast", "Celebrate"]
const PIXEL_CLIPS := ["Fly", "Hover", "Land", "Idle", "Talk", "Surprise", "Joy", "Think", "Support", "Blink"]

var mode := "kira"
var candidate_animator: AnimationPlayer
var orbit: Node3D
var camera: Camera3D
var info: Label
var anim_label: Label
var _dragging := false
var _neutral_light := false
var _yaw := 0.0
var _pitch := -0.07
var _zoom := 4.2
var _anim_index := 0
var _capture_path := ""
var _candidate_kira: Node3D
var _candidate_pixel: Node3D
var _legacy_kira: Node3D
var _legacy_pixel: Node3D
var _record_frames := 0

func _ready() -> void:
	_build_lighting()
	_build_display()
	_build_models()
	_build_camera()
	_build_hud()
	var args := OS.get_cmdline_user_args()
	for index in args.size():
		if args[index] == "--capture-character-showcase" and index + 1 < args.size():
			_capture_path = args[index + 1]
			_capture_views()
			break
		if args[index] == "--record-character-animations":
			_show_mode("kira")
			_play_clip(KIRA_CLIPS.find("Walk"))
			_record_frames = 360
	_show_mode("kira")
	_play_clip(0)

func _build_lighting() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("343248")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c6c2e6")
	env.ambient_light_energy = 0.48
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.name = "ShowcaseKeyLight"
	key.rotation_degrees = Vector3(-38, -28, 0)
	key.light_color = Color("ffe5c0")
	key.light_energy = 0.92
	key.shadow_enabled = true
	add_child(key)
	var fill := OmniLight3D.new()
	fill.name = "ShowcaseFillLight"
	fill.position = Vector3(2.2, 2.8, 1.4)
	fill.light_color = Color("a9c8ff")
	fill.light_energy = 0.55
	fill.omni_range = 7.0
	add_child(fill)

func _build_display() -> void:
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "ShowcaseFloor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(9.0, 7.0)
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3(0, -0.045, 0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("666276")
	floor_mat.roughness = 0.83
	floor_mesh.material_override = floor_mat
	add_child(floor_mesh)
	for x in [-0.86, 0.86]:
		var plinth := MeshInstance3D.new()
		plinth.name = "CharacterTurntable"
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.62
		cyl.bottom_radius = 0.68
		cyl.height = 0.14
		cyl.radial_segments = 48
		plinth.mesh = cyl
		plinth.position = Vector3(x, 0.025, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("c9a56c") if x < 0 else Color("aa88d7")
		mat.metallic = 0.28
		mat.roughness = 0.38
		plinth.material_override = mat
		add_child(plinth)
		var foot := MeshInstance3D.new()
		var base := CylinderMesh.new()
		base.top_radius = 0.68
		base.bottom_radius = 0.70
		base.height = 0.08
		base.radial_segments = 48
		foot.mesh = base
		foot.position = Vector3(x, -0.075, 0)
		foot.material_override = mat
		add_child(foot)

func _build_models() -> void:
	_legacy_kira = _instance_model("kira_old", Vector3(-0.86, 0.10, 0), 0.95)
	_candidate_kira = _instance_model("kira_new", Vector3(0.86, 0.10, 0), 0.95)
	_legacy_pixel = _instance_model("pixel_old", Vector3(-0.86, 0.20, 0), 0.55)
	_candidate_pixel = _instance_model("pixel_new", Vector3(0.86, 0.20, 0), 0.75)
	candidate_animator = _candidate_kira.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if candidate_animator == null:
		push_error("Kira candidate is missing AnimationPlayer")

func _instance_model(key: String, at: Vector3, scale_value: float) -> Node3D:
	var packed := load(MODEL_PATHS[key]) as PackedScene
	if packed == null:
		push_error("Missing showcase model: " + MODEL_PATHS[key])
		return Node3D.new()
	var holder := Node3D.new()
	holder.name = key
	holder.position = at
	holder.scale = Vector3.ONE * scale_value
	var model := packed.instantiate() as Node3D
	holder.add_child(model)
	add_child(holder)
	return holder

func _build_camera() -> void:
	orbit = Node3D.new()
	orbit.name = "ShowcaseOrbit"
	orbit.position = Vector3(0, 0.94, 0)
	add_child(orbit)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 43.0
	orbit.add_child(camera)
	_update_camera()

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ShowcaseControls"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(410, 88)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	info = Label.new()
	info.text = "Character Showcase  •  H: Кира  /  P: Пиксель"
	box.add_child(info)
	anim_label = Label.new()
	anim_label.text = "1–9: анимация  •  ЛКМ + мышь: поворот  •  колесо: масштаб  •  L: свет"
	box.add_child(anim_label)
	var names := HBoxContainer.new()
	box.add_child(names)
	for spec in [["Кира", "kira"], ["Пиксель", "pixel"], ["Свет", "light"]]:
		var button := Button.new()
		button.text = spec[0]
		button.pressed.connect(_button_action.bind(spec[1]))
		names.add_child(button)

func _button_action(action: String) -> void:
	if action == "light":
		_toggle_light()
	else:
		_show_mode(action)

func _show_mode(next_mode: String) -> void:
	mode = next_mode
	var is_kira := mode == "kira"
	_legacy_kira.visible = is_kira
	_candidate_kira.visible = is_kira
	_legacy_pixel.visible = not is_kira
	_candidate_pixel.visible = not is_kira
	_anim_index = 0
	if is_kira:
		candidate_animator = _candidate_kira.find_child("AnimationPlayer", true, false) as AnimationPlayer
	else:
		candidate_animator = _candidate_pixel.find_child("AnimationPlayer", true, false) as AnimationPlayer
	info.text = "Character Showcase  •  " + ("Кира: временная модель / кандидат" if is_kira else "Пиксель: временная модель / кандидат")
	_play_clip(0)

func _play_clip(index: int) -> void:
	if candidate_animator == null:
		return
	var clips := KIRA_CLIPS if mode == "kira" else PIXEL_CLIPS
	_anim_index = posmod(index, clips.size())
	var selected: String = clips[_anim_index]
	if not candidate_animator.has_animation(selected):
		anim_label.text = "Не импортирована анимация: " + selected
		return
	for animation_name in candidate_animator.get_animation_list():
		var animation := candidate_animator.get_animation(animation_name)
		if animation_name.to_lower() in ["idle", "walk", "run", "fly", "hover"]:
			animation.loop_mode = Animation.LOOP_LINEAR
	candidate_animator.play(selected)
	anim_label.text = "Клип: %s  •  1–9: сменить  •  drag: камера  •  колесо: зум" % selected

func _toggle_light() -> void:
	_neutral_light = not _neutral_light
	var key := get_node("ShowcaseKeyLight") as DirectionalLight3D
	key.light_color = Color("ffffff") if _neutral_light else Color("ffe5c0")
	key.light_energy = 0.76 if _neutral_light else 0.92
	var world := get_node("WorldEnvironment") as WorldEnvironment
	world.environment.ambient_light_color = Color("d4d8e6") if _neutral_light else Color("c6c2e6")
	world.environment.background_color = Color("242936") if _neutral_light else Color("343248")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H: _show_mode("kira")
		elif event.keycode == KEY_P: _show_mode("pixel")
		elif event.keycode == KEY_L: _toggle_light()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9: _play_clip(event.keycode - KEY_1)
		elif event.keycode == KEY_0: _play_clip(9)
		elif event.keycode == KEY_ESCAPE:
			_dragging = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed and get_viewport().gui_get_hovered_control() == null
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom = maxf(2.0, _zoom - 0.35)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom = minf(6.5, _zoom + 0.35)
		_update_camera()
	elif event is InputEventMouseMotion and _dragging and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_yaw -= event.relative.x * 0.006
		_pitch = clampf(_pitch - event.relative.y * 0.004, -0.72, 0.28)
		_update_camera()

func _process(_delta: float) -> void:
	if _record_frames <= 0:
		return
	var frame := 360 - _record_frames
	var segment := frame / 60
	var record_clips := [
		["kira", "Walk"], ["kira", "Run"], ["kira", "Cast"],
		["pixel", "Fly"], ["pixel", "Joy"], ["pixel", "Support"]
	]
	if frame % 60 == 0 and segment < record_clips.size():
		var selected: Array = record_clips[segment]
		if mode != selected[0]:
			_show_mode(selected[0])
		_play_clip((KIRA_CLIPS if mode == "kira" else PIXEL_CLIPS).find(selected[1]))
	_record_frames -= 1
	if _record_frames == 0:
		get_tree().quit()

func _update_camera() -> void:
	if not is_instance_valid(camera): return
	orbit.rotation = Vector3(_pitch, _yaw, 0)
	camera.position = Vector3(0, 0.02, _zoom)
	camera.look_at(orbit.global_position, Vector3.UP)

func _capture_views() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var target := _capture_path
	for character in ["kira", "pixel"]:
		_show_mode(character)
		var candidate := _candidate_kira if character == "kira" else _candidate_pixel
		var legacy := _legacy_kira if character == "kira" else _legacy_pixel
		var original_position := candidate.position
		candidate.position.x = 0.0
		legacy.visible = false
		for view in range(4):
			_yaw = [0.0, PI * 0.5, PI, 0.28][view]
			_update_camera()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var image := get_viewport().get_texture().get_image()
			var suffix: String = ["front", "side", "back", "perspective"][view]
			image.save_png(target.replace("{character}", character).replace("{view}", suffix))
		candidate.position = original_position
		legacy.visible = true
	get_tree().quit()
