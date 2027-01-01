extends CharacterBody3D
class_name AcademyPlayer

signal interacted
signal graphics_profile_requested(profile: int)

const SETTINGS_PATH := "user://player_settings.cfg"
const CHARACTER_SETTINGS_PATH := "user://character_settings.cfg"
const WEB_STYLE_KEY := "code-mystery-character-style-v1"
const BETA_MODEL := "res://assets/models/character_candidates/kira_candidate.glb"
const MIN_ZOOM := 3.2
const MAX_ZOOM := 10.5

enum MotionState { IDLE, WALK, RUN, JUMP, FALL, LAND }

@export var walk_speed := 4.4
@export var run_speed := 7.3
@export var jump_velocity := 4.8
@export var turn_speed := 9.0
@export_range(0.0007, 0.008, 0.0001) var mouse_sensitivity := 0.0024
@export var camera_follow_smoothing := 13.0

var contact_shadow: MeshInstance3D
var world_hud: AcademyWorldHUD
var camera_pivot: Node3D
var spring_arm: SpringArm3D
var visual_root: Node3D
var anim_player: AnimationPlayer
var state_anim_player: AnimationPlayer
var motion_pose: Node3D
var active_animation := ""
var action_animation := ""
var queued_action_animation := ""
var _fall_timer := 0.0
var _is_falling := false
var _jump_requested := false
var _idle_timer := 0.0
var _idle_cooldown := 0.0
var _next_idle_time := 10.0
var _idle_animations := ["IdleLookAround", "IdleAdjustHair", "IdleMagic"]
var _last_idle_animation := ""
var current_motion_state := MotionState.IDLE
var current_motion_state_name := "Idle"
var _camera_dragging := false
var _web_canvas: JavaScriptObject
var _web_pointer_down_callback: JavaScriptObject
var _web_pointer_move_callback: JavaScriptObject
var _web_pointer_up_callback: JavaScriptObject
var _web_wheel_callback: JavaScriptObject
var _web_blur_callback: JavaScriptObject

func _ready() -> void:
	camera_pivot = $CameraPivot
	spring_arm = $CameraPivot/SpringArm3D
	# The smoothed pivot can trail the body when backing up. Ignore only our own capsule.
	spring_arm.add_excluded_object(get_rid())
	visual_root = $VisualRoot
	visual_root.rotation.y = PI
	var hero_model := visual_root.get_child(0)
	visual_root.remove_child(hero_model)
	motion_pose = Node3D.new()
	motion_pose.name = "MotionPose"
	visual_root.add_child(motion_pose)
	motion_pose.add_child(hero_model)
	_apply_saved_character_style()
	if not _using_beta_character():
		_light_classic(hero_model)
	# Keep yaw/pitch independent from the character and smooth only the rig position.
	camera_pivot.top_level = true
	camera_pivot.global_position = global_position + Vector3(0, 1.52, 0)
	anim_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	_setup_magic_attachment()
	_connect_animation_finished()
	_configure_imported_animation_loops()
	_create_motion_state_animations()
	_load_settings()
	if not GodotVueBridge.camera_cancel_requested.is_connected(release_mouse):
		GodotVueBridge.camera_cancel_requested.connect(release_mouse)
	if OS.has_feature("web"):
		_install_web_mouse_bridge()
	if world_hud:
		_connect_hud()
	_set_locomotion_animation("Idle", 1.0)

func _connect_hud() -> void:
	world_hud.set_mouse_sensitivity(mouse_sensitivity)
	if not world_hud.mouse_sensitivity_changed.is_connected(set_mouse_sensitivity):
		world_hud.mouse_sensitivity_changed.connect(set_mouse_sensitivity)
	if not world_hud.graphics_profile_changed.is_connected(_on_graphics_profile_changed):
		world_hud.graphics_profile_changed.connect(_on_graphics_profile_changed)
	if not world_hud.character_style_changed.is_connected(set_beta_character):
		world_hud.character_style_changed.connect(set_beta_character)
	world_hud.set_character_style(_using_beta_character())
	world_hud.character_style_changed.emit(_using_beta_character())
	GodotVueBridge.report_character_style(_using_beta_character())

func _using_beta_character() -> bool:
	if motion_pose == null or motion_pose.get_child_count() == 0:
		return false
	return motion_pose.get_child(0).name == "KiraBeta"

func _current_character_model() -> Node3D:
	if motion_pose == null or motion_pose.get_child_count() == 0:
		return null
	return motion_pose.get_child(0) as Node3D

func _apply_saved_character_style() -> void:
	if OS.has_feature("web"):
		var saved := str(JavaScriptBridge.eval("localStorage.getItem('%s')" % WEB_STYLE_KEY, true))
		if saved == "beta":
			set_beta_character(true, false)
			return
		if saved == "classic":
			return
	var config := ConfigFile.new()
	if config.load(CHARACTER_SETTINGS_PATH) == OK and bool(config.get_value("characters", "beta", false)):
		set_beta_character(true, false)

func _persist_character_style(use_beta: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("localStorage.setItem('%s', '%s')" % [WEB_STYLE_KEY, "beta" if use_beta else "classic"], true)
	var config := ConfigFile.new()
	config.set_value("characters", "beta", use_beta)
	config.save(CHARACTER_SETTINGS_PATH)

func _light_classic(model: Node) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var base := part.mesh.surface_get_material(0) as StandardMaterial3D
		if base and base.albedo_texture:
			var fabric := ShaderMaterial.new()
			fabric.shader = preload("res://shaders/kira_star.gdshader")
			fabric.set_shader_parameter("portrait",base.albedo_texture)
			part.material_override = fabric

func _setup_magic_attachment() -> void:
	var skeleton := find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	# Find the right hand bone
	var bone_idx := skeleton.find_bone("RightHand")
	if bone_idx < 0:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "MagicAttachment"
	attachment.bone_name = "RightHand"
	skeleton.add_child(attachment)
	# Add a small star mesh
	var star_mesh := MeshInstance3D.new()
	star_mesh.name = "MagicStar"
	var sphere := SphereMesh.new()
	sphere.radius = 0.05
	sphere.height = 0.1
	star_mesh.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.3, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.85, 0.3)
	mat.emission_energy_multiplier = 2.0
	star_mesh.material_override = mat
	star_mesh.visible = false
	attachment.add_child(star_mesh)

func _update_contact_shadow() -> void:
	if not contact_shadow:
		contact_shadow = MeshInstance3D.new()
		contact_shadow.name = "SoftContact"
		contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var plane := PlaneMesh.new()
		plane.size = Vector2(1.44, 0.98)
		var gradient := GradientTexture2D.new()
		gradient.width = 64
		gradient.height = 64
		gradient.fill = GradientTexture2D.FILL_RADIAL
		gradient.fill_from = Vector2(0.5, 0.5)
		gradient.fill_to = Vector2(1, 0.5)
		gradient.gradient = Gradient.new()
		gradient.gradient.colors = PackedColorArray([Color(0.10,0.055,0.12,0.65), Color(0.10,0.055,0.12,0)])
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_texture = gradient
		plane.material = material
		contact_shadow.mesh = plane
		add_child(contact_shadow)
	contact_shadow.visible = is_on_floor()
	if contact_shadow.visible:
		# Paths sit 6 cm above the terrain and plazas 13 cm. Keep the
		# shadow close to solid decks and raised platforms elsewhere.
		var lift := 0.027
		for i in get_slide_collision_count():
			var hit := get_slide_collision(i)
			if hit.get_normal().y > 0.7 and hit.get_collider().name == "Meadow Heightmap Collision":
				lift = 0.15
				break
		contact_shadow.position = Vector3.UP * lift
		contact_shadow.basis = Basis(Quaternion(Vector3.UP, get_floor_normal()))

func set_beta_character(use_beta: bool, persist := true) -> void:
	if motion_pose == null:
		return
	var old_model := _current_character_model()
	if old_model != null and (old_model.name == "KiraBeta") == use_beta:
		return
	var model_path := BETA_MODEL if use_beta else "res://assets/models/kira_star.glb"
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("Could not load character model: " + model_path)
		return
	var replacement := packed.instantiate()
	replacement.name = "KiraBeta" if use_beta else "Hero"
	if old_model != null:
		motion_pose.remove_child(old_model)
		old_model.queue_free()
	motion_pose.add_child(replacement)
	if not use_beta:
		_light_classic(replacement)
	MaterialHarmonizer.harmonize_tree(replacement)
	_update_contact_shadow()
	anim_player = replacement.find_child("AnimationPlayer", true, false) as AnimationPlayer
	action_animation = ""
	queued_action_animation = ""
	active_animation = ""
	_configure_imported_animation_loops()
	if anim_player != null:
		_connect_animation_finished()
		_set_locomotion_animation("Idle", 1.0)
	if persist:
		_persist_character_style(use_beta)
	GodotVueBridge.report_character_style(use_beta)

func _process(delta: float) -> void:
	var target := global_position + Vector3(0, 1.52, 0)
	var blend := 1.0 - exp(-camera_follow_smoothing * delta)
	camera_pivot.global_position = camera_pivot.global_position.lerp(target, blend)

func _unhandled_input(event: InputEvent) -> void:
	# In Web exports the DOM bridge owns world drag and wheel camera input.
	# Godot's GUI still receives mouse events first so HUD buttons remain clickable.
	if OS.has_feature("web") and (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	if event.is_action_pressed("ui_cancel"):
		_stop_camera_drag()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(spring_arm.spring_length - 0.65)
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(spring_arm.spring_length + 0.65)
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_camera_dragging = true
				GodotVueBridge.report_camera_drag_state(true)
				get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion and _camera_dragging and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_rotate_camera(event.relative.x, event.relative.y)
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("interact"):
		play_character_action("Interact")
		interacted.emit()
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	# Always clear drag state even when the release happens over a HUD Control.
	if not OS.has_feature("web") and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_stop_camera_drag()

func _install_web_mouse_bridge() -> void:
	var document_js := JavaScriptBridge.get_interface("document")
	_web_canvas = document_js.querySelector("#canvas")
	if _web_canvas == null:
		return
	_web_pointer_down_callback = JavaScriptBridge.create_callback(_on_web_pointer_down)
	_web_pointer_move_callback = JavaScriptBridge.create_callback(_on_web_pointer_move)
	_web_pointer_up_callback = JavaScriptBridge.create_callback(_on_web_pointer_up)
	_web_wheel_callback = JavaScriptBridge.create_callback(_on_web_wheel)
	_web_blur_callback = JavaScriptBridge.create_callback(_on_web_blur)
	# Use one browser drag path in Web builds; no Pointer Lock is requested.
	_web_canvas.addEventListener("pointerdown", _web_pointer_down_callback)
	var window_js := JavaScriptBridge.get_interface("window")
	window_js.addEventListener("pointermove", _web_pointer_move_callback)
	window_js.addEventListener("pointerup", _web_pointer_up_callback)
	window_js.addEventListener("pointercancel", _web_pointer_up_callback)
	_web_canvas.addEventListener("wheel", _web_wheel_callback, {"passive":false})
	window_js.addEventListener("blur", _web_blur_callback)
	document_js.addEventListener("visibilitychange", _web_blur_callback)

func _on_web_pointer_down(args: Array) -> void:
	if args.is_empty() or not args[0] is JavaScriptObject:
		return
	var event: JavaScriptObject = args[0]
	var hovered_ui := _is_hud_control_hovered()
	# DOM PointerEvent.button uses 0 for the left button (Godot uses 1).
	if int(event.button) != 0 or hovered_ui:
		return
	_camera_dragging = true
	GodotVueBridge.report_camera_drag_state(true)

func _on_web_pointer_move(args: Array) -> void:
	if not _camera_dragging or args.is_empty() or not args[0] is JavaScriptObject:
		return
	var event: JavaScriptObject = args[0]
	if (int(event.buttons) & 1) == 0:
		_stop_camera_drag()
		return
	_rotate_camera(float(event.movementX), float(event.movementY))

func _on_web_pointer_up(args: Array) -> void:
	if args.is_empty() or not args[0] is JavaScriptObject:
		_stop_camera_drag()
		return
	var event: JavaScriptObject = args[0]
	if int(event.button) == 0 or str(event.type) == "pointercancel":
		_stop_camera_drag()

func _on_web_wheel(args: Array) -> void:
	if args.is_empty() or not args[0] is JavaScriptObject or _is_hud_control_hovered():
		return
	var event: JavaScriptObject = args[0]
	if absf(float(event.deltaY)) < 0.01:
		return
	event.preventDefault()
	_set_zoom(spring_arm.spring_length + (0.65 if float(event.deltaY) > 0.0 else -0.65))

func _on_web_blur(_args: Array) -> void:
	_stop_camera_drag()

func _is_hud_control_hovered() -> bool:
	var control := get_viewport().gui_get_hovered_control()
	return control != null and control.is_visible_in_tree()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_stop_camera_drag()

func _rotate_camera(delta_x: float, delta_y: float) -> void:
	camera_pivot.rotation.y = wrapf(camera_pivot.rotation.y - delta_x * mouse_sensitivity, -PI, PI)
	camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - delta_y * mouse_sensitivity, -1.12, 0.48)
	GodotVueBridge.report_camera_state(camera_pivot.rotation.y, camera_pivot.rotation.x, spring_arm.spring_length, _camera_dragging)

func _stop_camera_drag() -> void:
	if not _camera_dragging:
		return
	_camera_dragging = false
	GodotVueBridge.report_camera_drag_state(false)

func release_mouse() -> void:
	_stop_camera_drag()

func _update_idle_animations(delta: float, moving: bool) -> void:
	if moving or not is_on_floor():
		_idle_timer = 0.0
		_idle_cooldown = 0.0
		_next_idle_time = randf_range(8.0, 20.0)
		return
	if not action_animation.is_empty():
		return
	_idle_timer += delta
	if _idle_timer >= _next_idle_time and _idle_cooldown <= 0.0:
		# Pick a random idle animation different from last
		var candidates := []
		for anim in _idle_animations:
			if anim != _last_idle_animation:
				candidates.append(anim)
		if candidates.is_empty():
			candidates = _idle_animations
		var chosen: String = candidates[randi() % candidates.size()]
		var clip := _find_animation_name(chosen)
		if not clip.is_empty():
			play_character_action(clip)
			_last_idle_animation = chosen
			_idle_cooldown = 2.0
		_idle_timer = 0.0
		_next_idle_time = randf_range(8.0, 20.0)
	_idle_cooldown = maxf(0.0, _idle_cooldown - delta)


func _update_fall_detection(delta: float, grounded_before_move: bool, running: bool) -> void:
	var grounded := is_on_floor()
	if grounded:
		if _is_falling:
			_is_falling = false
			_fall_timer = 0.0
			if _fall_timer > 0.2:
				play_character_action("Land")
		return
	if not _is_falling:
		if velocity.y < -1.0:
			_fall_timer += delta
			if _fall_timer > 0.15:
				_is_falling = true
				var clip := _find_animation_name("Fall")
				if not clip.is_empty():
					_set_locomotion_animation("Fall", 1.0)
		return
	_fall_timer += delta
	if _fall_timer > 0.15 and action_animation.find("Fall") == -1:
		var clip := _find_animation_name("Fall")
		if not clip.is_empty():
			_set_locomotion_animation("Fall", 1.0)


func _set_zoom(value: float) -> void:
	spring_arm.spring_length = clampf(value, MIN_ZOOM, MAX_ZOOM)
	GodotVueBridge.report_camera_state(camera_pivot.rotation.y, camera_pivot.rotation.x, spring_arm.spring_length, _camera_dragging)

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
	var grounded_before_move := is_on_floor()
	if not is_on_floor():
		velocity.y -= get_gravity().length() * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := -camera_pivot.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := camera_pivot.global_basis.x
	right.y = 0.0
	right = right.normalized()
	# Input.get_vector returns a negative Y value for W; negate it against the camera-forward vector.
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
	_update_contact_shadow()
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	var moving := planar_speed > 0.18
	_update_motion_state(grounded_before_move, running)
	_update_idle_animations(delta, moving)
	_update_fall_detection(delta, grounded_before_move, running)

func _configure_imported_animation_loops() -> void:
	if anim_player == null:
		push_warning("The imported heroine scene has no AnimationPlayer.")
		return
	for animation_name in anim_player.get_animation_list():
		var animation: Animation = anim_player.get_animation(animation_name)
		var normalized := animation_name.to_lower()
		if normalized.contains("idle") or normalized.contains("walk") or normalized.contains("run") or normalized.contains("fly"):
			animation.loop_mode = Animation.LOOP_LINEAR

func _create_motion_state_animations() -> void:
	state_anim_player = AnimationPlayer.new()
	state_anim_player.name = "MotionStatePlayer"
	state_anim_player.root_node = NodePath("..")
	state_anim_player.callback_mode_process = AnimationPlayer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	add_child(state_anim_player)
	var library := AnimationLibrary.new()
	library.add_animation("Jump", _make_pose_animation(0.34, [
		[0.0, Vector3(0, 0.02, 0), Vector3(1, 1, 1)],
		[0.13, Vector3(0, 0.16, 0), Vector3(1.02, 1.04, 1.02)],
		[0.34, Vector3(0, 0.02, 0), Vector3(1, 1, 1)]
	]))
	library.add_animation("Fall", _make_pose_animation(0.62, [
		[0.0, Vector3(0, 0.03, 0), Vector3(1, 1, 1)],
		[0.31, Vector3(0, 0.09, 0), Vector3(1.015, 0.99, 1.015)],
		[0.62, Vector3(0, 0.03, 0), Vector3(1, 1, 1)]
	], true))
	library.add_animation("Land", _make_pose_animation(0.28, [
		[0.0, Vector3(0, 0.02, 0), Vector3(1, 1, 1)],
		[0.07, Vector3(0, -0.035, 0), Vector3(1.04, 0.90, 1.04)],
		[0.28, Vector3(0, 0.02, 0), Vector3(1, 1, 1)]
	]))
	state_anim_player.add_animation_library("", library)
	state_anim_player.animation_finished.connect(_on_motion_pose_finished)

func _make_pose_animation(duration: float, keys: Array, loops := false) -> Animation:
	var animation := Animation.new()
	animation.length = duration
	animation.loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
	var position_track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(position_track, NodePath("VisualRoot/MotionPose:position"))
	var scale_track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(scale_track, NodePath("VisualRoot/MotionPose:scale"))
	for key in keys:
		animation.track_insert_key(position_track, float(key[0]), key[1])
		animation.track_insert_key(scale_track, float(key[0]), key[2])
	return animation

func _update_motion_state(grounded_before_move: bool, running: bool) -> void:
	var grounded := is_on_floor()
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	if not grounded:
		if velocity.y > 0.0:
			_set_pose_state(MotionState.JUMP, "Jump")
		else:
			_set_pose_state(MotionState.FALL, "Fall")
		_set_locomotion_animation(current_motion_state_name if _using_beta_character() else "Idle", 1.0)
		return
	if not grounded_before_move and current_motion_state != MotionState.LAND:
		_set_pose_state(MotionState.LAND, "Land")
		_set_locomotion_animation(current_motion_state_name if _using_beta_character() else "Idle", 1.0)
		return
	if current_motion_state == MotionState.LAND and state_anim_player.is_playing():
		_set_locomotion_animation(current_motion_state_name if _using_beta_character() else "Idle", 1.0)
		return
	var moving := planar_speed > 0.18
	if moving and running:
		_set_pose_state(MotionState.RUN, "Run")
		_set_locomotion_animation("Run", planar_speed / run_speed)
	elif moving:
		_set_pose_state(MotionState.WALK, "Walk")
		_set_locomotion_animation("Walk", planar_speed / walk_speed)
	else:
		_set_pose_state(MotionState.IDLE, "Idle")
		_set_locomotion_animation("Idle", 1.0)

func _set_pose_state(state: int, state_name: String) -> void:
	if current_motion_state == state:
		return
	current_motion_state = state
	current_motion_state_name = state_name
	if state in [MotionState.JUMP, MotionState.FALL, MotionState.LAND]:
		state_anim_player.play(state_name)
	else:
		state_anim_player.stop(true)
		motion_pose.position = Vector3.ZERO
		motion_pose.scale = Vector3.ONE

func _set_locomotion_animation(animation_name: String, rate: float) -> void:
	if anim_player == null or not action_animation.is_empty():
		return
	var clip_name := _find_animation_name(animation_name)
	if clip_name.is_empty():
		return
	if clip_name != active_animation:
		anim_player.play(clip_name, 0.12)
		active_animation = clip_name
	anim_player.speed_scale = 1.0 if animation_name == "Idle" else clampf(rate, 0.12, 1.3)

func play_character_action(animation_name: String, next_animation := "") -> void:
	if anim_player == null:
		return
	var clip := _find_animation_name(animation_name)
	if clip.is_empty():
		return
	action_animation = clip
	queued_action_animation = next_animation
	active_animation = clip
	anim_player.speed_scale = 1.0
	anim_player.play(clip, 0.14)

func _connect_animation_finished() -> void:
	if anim_player and not anim_player.animation_finished.is_connected(_on_character_animation_finished):
		anim_player.animation_finished.connect(_on_character_animation_finished)

func _on_character_animation_finished(animation_name: StringName) -> void:
	if str(animation_name) != action_animation:
		return
	action_animation = ""
	active_animation = ""
	if not queued_action_animation.is_empty():
		var next := queued_action_animation
		queued_action_animation = ""
		play_character_action(next)

func _find_animation_name(needle: String) -> String:
	if anim_player == null:
		return ""
	for animation_name in anim_player.get_animation_list():
		if animation_name.to_lower() == needle.to_lower():
			return animation_name
	return ""

func _on_motion_pose_finished(animation_name: StringName) -> void:
	if animation_name == "Land" and current_motion_state == MotionState.LAND:
		current_motion_state = MotionState.IDLE
		current_motion_state_name = "Idle"
