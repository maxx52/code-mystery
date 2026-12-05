extends CharacterBody3D
class_name AcademyPlayer

signal interacted
signal graphics_profile_requested(profile: int)

const SETTINGS_PATH := "user://player_settings.cfg"
const MIN_ZOOM := 3.2
const MAX_ZOOM := 10.5

@export var walk_speed := 4.4
@export var run_speed := 7.3
@export var jump_velocity := 4.8
@export var turn_speed := 9.0
@export_range(0.0007, 0.008, 0.0001) var mouse_sensitivity := 0.0024
@export var camera_follow_smoothing := 13.0

var world_hud: AcademyWorldHUD
var camera_pivot: Node3D
var spring_arm: SpringArm3D
var visual_root: Node3D
var anim_player: AnimationPlayer
var active_animation := ""
var _mouse_captured := false
var _web_canvas: JavaScriptObject
var _web_pointerdown_callback: JavaScriptObject
var _web_mousemove_callback: JavaScriptObject
var _web_wheel_callback: JavaScriptObject
var _web_keydown_callback: JavaScriptObject

func _ready() -> void:
	camera_pivot = $CameraPivot
	spring_arm = $CameraPivot/SpringArm3D
	visual_root = $VisualRoot
	visual_root.rotation.y = PI
	# Keep yaw/pitch independent from the character and smooth only the rig position.
	camera_pivot.top_level = true
	camera_pivot.global_position = global_position + Vector3(0, 1.52, 0)
	anim_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	_load_settings()
	if OS.has_feature("web"):
		_install_web_pointer_lock_bridge()
	if world_hud:
		_connect_hud()
	if not OS.has_feature("web"):
		_capture_mouse()
	_play_animation_containing(["idle", "stand"])

func _connect_hud() -> void:
	world_hud.set_mouse_sensitivity(mouse_sensitivity)
	if not world_hud.mouse_sensitivity_changed.is_connected(set_mouse_sensitivity):
		world_hud.mouse_sensitivity_changed.connect(set_mouse_sensitivity)
	if not world_hud.graphics_profile_changed.is_connected(_on_graphics_profile_changed):
		world_hud.graphics_profile_changed.connect(_on_graphics_profile_changed)

func _process(delta: float) -> void:
	var target := global_position + Vector3(0, 1.52, 0)
	var blend := 1.0 - exp(-camera_follow_smoothing * delta)
	camera_pivot.global_position = camera_pivot.global_position.lerp(target, blend)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_release_mouse()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and not OS.has_feature("web"):
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(spring_arm.spring_length - 0.65)
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(spring_arm.spring_length + 0.65)
			get_viewport().set_input_as_handled()
			return
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_capture_mouse()
	if event is InputEventMouseMotion and not OS.has_feature("web") and _mouse_captured and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative.x, event.relative.y)
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("interact"):
		interacted.emit()
		get_viewport().set_input_as_handled()

func _capture_mouse() -> void:
	if OS.has_feature("web"):
		# Focus the iframe in the same user gesture that requests browser pointer lock.
		JavaScriptBridge.eval("window.focus(); document.querySelector('canvas')?.focus();")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_mouse_captured = true
	GodotVueBridge.report_pointer_state(true)

func _install_web_pointer_lock_bridge() -> void:
	# Request lock synchronously in the trusted browser event, then forward browser
	# mouse events directly to GDScript. This keeps camera input responsive inside Vue's iframe.
	var document_js := JavaScriptBridge.get_interface("document")
	_web_canvas = document_js.querySelector("#canvas")
	if _web_canvas == null:
		return
	_web_pointerdown_callback = JavaScriptBridge.create_callback(_on_web_pointerdown)
	_web_mousemove_callback = JavaScriptBridge.create_callback(_on_web_mousemove)
	_web_wheel_callback = JavaScriptBridge.create_callback(_on_web_wheel)
	_web_keydown_callback = JavaScriptBridge.create_callback(_on_web_keydown)
	_web_canvas.addEventListener("pointerdown", _web_pointerdown_callback, true)
	_web_canvas.addEventListener("wheel", _web_wheel_callback, {"passive":false})
	document_js.addEventListener("mousemove", _web_mousemove_callback, true)
	document_js.addEventListener("keydown", _web_keydown_callback, true)
	JavaScriptBridge.eval("""(()=>{const c=document.querySelector('#canvas');if(!c)return;c.addEventListener('pointerdown',e=>{if(e.button===0||e.button===2){try{const p=c.requestPointerLock();if(p&&p.catch)p.catch(()=>{});}catch(_){}}},true);})();""")

func _on_web_pointerdown(args: Array) -> void:
	if args.is_empty() or not args[0] is JavaScriptObject:
		return
	var event: JavaScriptObject = args[0]
	if int(event.button) in [0, 2]:
		_capture_mouse()

func _on_web_mousemove(args: Array) -> void:
	if not _mouse_captured or args.is_empty() or not args[0] is JavaScriptObject:
		return
	var event: JavaScriptObject = args[0]
	_rotate_camera(float(event.movementX), float(event.movementY))

func _on_web_wheel(args: Array) -> void:
	if args.is_empty() or not args[0] is JavaScriptObject:
		return
	var event: JavaScriptObject = args[0]
	if absf(float(event.deltaY)) < 0.01:
		return
	event.preventDefault()
	_set_zoom(spring_arm.spring_length + (0.65 if float(event.deltaY) > 0.0 else -0.65))

func _on_web_keydown(args: Array) -> void:
	if args.is_empty() or not args[0] is JavaScriptObject:
		return
	var event: JavaScriptObject = args[0]
	if str(event.key) == "Escape" and _mouse_captured:
		_release_mouse()

func _rotate_camera(delta_x: float, delta_y: float) -> void:
	camera_pivot.rotation.y = wrapf(camera_pivot.rotation.y - delta_x * mouse_sensitivity, -PI, PI)
	camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - delta_y * mouse_sensitivity, -1.12, 0.48)
	GodotVueBridge.report_camera_state(camera_pivot.rotation.y, camera_pivot.rotation.x, spring_arm.spring_length)

func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mouse_captured = false
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (document.pointerLockElement) document.exitPointerLock();")
	GodotVueBridge.report_pointer_state(false)

func release_mouse() -> void:
	_release_mouse()

func _set_zoom(value: float) -> void:
	spring_arm.spring_length = clampf(value, MIN_ZOOM, MAX_ZOOM)
	GodotVueBridge.report_camera_state(camera_pivot.rotation.y, camera_pivot.rotation.x, spring_arm.spring_length)

func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, 0.0007, 0.008)
	var config := ConfigFile.new()
	config.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	config.save(SETTINGS_PATH)

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		mouse_sensitivity = clampf(float(config.get_value("controls", "mouse_sensitivity", mouse_sensitivity)), 0.0007, 0.008)

func _on_graphics_profile_changed(profile: int) -> void:
	graphics_profile_requested.emit(profile)
	GodotVueBridge.request_graphics_profile(profile)

func set_world_hud(value: AcademyWorldHUD) -> void:
	world_hud = value
	_connect_hud()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= get_gravity().length() * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
		_play_animation_containing(["jump", "takeoff"])
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := -camera_pivot.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := camera_pivot.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var direction := (right * input.x - forward * input.y).normalized()
	var running := Input.is_action_pressed("run")
	var target_speed := run_speed if running else walk_speed
	if direction.length_squared() > 0.001:
		velocity.x = direction.x * target_speed
		velocity.z = direction.z * target_speed
		var target_rotation := atan2(direction.x, direction.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_rotation, minf(1.0, turn_speed * delta))
	else:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0 * delta)
	move_and_slide()
	_update_animation(direction.length_squared() > 0.001, running)

func _update_animation(moving: bool, running: bool) -> void:
	if not is_on_floor():
		if not _play_animation_containing(["jump", "fall", "air"]):
			_play_animation_containing(["idle"])
	elif moving and running:
		if not _play_animation_containing(["run", "sprint"]):
			_play_animation_containing(["walk", "run"])
	elif moving:
		_play_animation_containing(["walk", "run"])
	else:
		_play_animation_containing(["idle", "stand"])

func _play_animation_containing(terms: Array[String]) -> bool:
	if anim_player == null:
		return false
	for animation_name in anim_player.get_animation_list():
		var normalized := animation_name.to_lower()
		for term in terms:
			if normalized.contains(term):
				if animation_name != active_animation:
					anim_player.play(animation_name)
					active_animation = animation_name
				return true
	return false
