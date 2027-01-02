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
var _animation_names := {}
var queued_action_animation := ""
const Gestures = preload("res://scripts/characters/kira_gestures.gd")
const Feet = preload("res://scripts/characters/kira_feet.gd")
var feet: Feet
var contact_view: Node3D
var foot_camera := false
var saved_zoom := 0.0
var saved_angles := Vector3.ZERO
var profile_feet := false
var no_feet := false
var no_solver := false
var no_shadow := false
var magic_star: MeshInstance3D
var gait: AnimationTree
var _air_time := 0.0
var _modal_open := false
var _idle_timer := 0.0
var _next_idle_time := 10.0
var _idle_animations := ["IdleLookAround", "IdleAdjustHair", "IdleMagic"]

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
	if not anim_player:
		_bind_character(_current_character_model())
	GodotVueBridge.modal_changed.connect(_on_modal_changed)
	GodotVueBridge.quest_requested.connect(func(_id: String): _cancel_idle())
	_create_motion_state_animations()
	_load_settings()
	if not GodotVueBridge.camera_cancel_requested.is_connected(release_mouse):
		GodotVueBridge.camera_cancel_requested.connect(release_mouse)
	if OS.has_feature("web"):
		_install_web_mouse_bridge()
		profile_feet = bool(JavaScriptBridge.eval("window.__profileKiraFeet === true",true))
		no_feet = bool(JavaScriptBridge.eval("window.__kira116?.noFeet === true",true))
		no_solver = bool(JavaScriptBridge.eval("window.__kira116?.noSolver === true",true))
		no_shadow = bool(JavaScriptBridge.eval("window.__kira116?.noShadow === true",true))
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
			preload("res://scripts/characters/kira_fit.gd").prepare(part)
			var fabric := ShaderMaterial.new()
			fabric.shader = preload("res://shaders/kira_star.gdshader")
			fabric.set_shader_parameter("portrait",base.albedo_texture)
			part.material_override = fabric

func _bind_character(model: Node) -> void:
	feet = null
	_animation_names = {}
	anim_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not anim_player:
		return
	if not _using_beta_character() and not no_feet:
		feet = Feet.new(self,model)
		anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		Gestures.install(anim_player)
		var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
		if skeleton and skeleton.find_bone("RightHand") >= 0:
			magic_star = Gestures.make_star(skeleton)
	_connect_animation_finished()
	_configure_imported_animation_loops()
	var space := AnimationNodeBlendSpace1D.new()
	space.min_space = 0.0
	space.max_space = run_speed
	space.sync = true
	for label in ["Idle", "Walk", "Run"]:
		var node := AnimationNodeAnimation.new()
		node.resource_name = label
		node.animation = _find_animation_name(label)
		if node.animation == &"":
			return
		if label != "Idle":
			# Shared normalized stride, advanced in metres by the controller.
			node.use_custom_timeline = true
			node.timeline_length = 1.0
			node.stretch_time_scale = true
			node.loop_mode = Animation.LOOP_LINEAR
		space.add_blend_point(node, float({"Idle":0.0, "Walk":walk_speed, "Run":run_speed}[label]), -1, label)
	gait = AnimationTree.new()
	model.add_child(gait)
	gait.active = false
	gait.anim_player = gait.get_path_to(anim_player)
	gait.tree_root = space
	gait.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func _stop_gait() -> void:
	if gait and gait.active:
		gait.active = false
		active_animation = ""

func _advance_gait(speed: float, delta: float) -> void:
	if not gait:
		_set_locomotion_animation(current_motion_state_name, 1.0)
		return
	if not gait.active:
		anim_player.stop(true)
		gait.active = true
		if feet: feet.phase = 0.0
	if feet and active_animation == "Idle" and speed > 0.18:
		# Restart both ground cycles together after the independent idle clock.
		gait.active = false
		gait.active = true
		feet.phase = 0.0
	active_animation = current_motion_state_name
	gait.set("parameters/blend_position", clampf(speed, 0, run_speed))
	if feet:
		gait.advance(feet.advance(speed,walk_speed,run_speed,delta))
	else:
		gait.advance(delta / anim_player.get_animation(active_animation).length)

func animation_position() -> float:
	if gait and gait.active:
		return float(gait.get("parameters/%s/current_position" % active_animation))
	return anim_player.current_animation_position if anim_player and anim_player.is_playing() else 0.0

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
	if no_shadow:
		contact_shadow.visible = false
		return
	var ground := {}
	if feet:
		ground = feet.ground
	else:
		var query := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.34,global_position-Vector3.UP*6,1|Feet.SURFACE,[get_rid()])
		ground = get_world_3d().direct_space_state.intersect_ray(query)
	contact_shadow.visible = not ground.is_empty()
	if ground:
		var normal: Vector3 = ground.normal
		if normal.y < 0: normal = -normal
		var fade := smoothstep(0,2.4,global_position.y-ground.position.y)
		contact_shadow.global_position = ground.position + normal*0.008
		contact_shadow.global_basis = Basis(Quaternion(Vector3.UP,normal)).scaled(Vector3.ONE*lerpf(0.83,0.54,fade))
		contact_shadow.mesh.material.albedo_color.a = lerpf(1.0,0.18,fade)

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
	gait = null
	magic_star = null
	action_animation = ""
	queued_action_animation = ""
	active_animation = ""
	_idle_timer = 0
	_bind_character(replacement)
	_set_locomotion_animation("Idle", 1.0)
	if persist:
		_persist_character_style(use_beta)
	GodotVueBridge.report_character_style(use_beta)

func _process(delta: float) -> void:
	if foot_camera:
		camera_pivot.global_position = global_position + Vector3.UP*0.50
		return
	var target := global_position + Vector3(0, 1.52, 0)
	var blend := 1.0 - exp(-camera_follow_smoothing * delta)
	camera_pivot.global_position = camera_pivot.global_position.lerp(target, blend)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not _modal_open:
		match event.physical_keycode:
			KEY_G:
				if contact_view:
					contact_view.queue_free()
					contact_view = null
				else:
					contact_view = preload("res://scripts/characters/kira_contact_view.gd").new()
					add_child(contact_view)
			KEY_F:
				foot_camera = not foot_camera
				if foot_camera:
					saved_zoom = spring_arm.spring_length
					saved_angles = camera_pivot.rotation
					camera_pivot.rotation = Vector3(-0.09,0,0)
					spring_arm.spring_length = 1.94
				else:
					camera_pivot.rotation = saved_angles
					spring_arm.spring_length = saved_zoom
				GodotVueBridge.report_camera_state(camera_pivot.rotation.y,camera_pivot.rotation.x,spring_arm.spring_length)
			KEY_T:
				if profile_feet:
					Engine.time_scale = 0.14 if Engine.time_scale == 1.0 else 1.0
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
		_cancel_idle()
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

func _on_modal_changed(opened: bool) -> void:
	_modal_open = opened
	if opened:
		_cancel_idle()

func _cancel_idle() -> void:
	_idle_timer = 0.0
	if action_animation in _idle_animations:
		action_animation = ""
		queued_action_animation = ""
		_set_locomotion_animation("Idle", 1.0)
	if magic_star:
		magic_star.hide()

func _update_idle_animations(delta: float, moving: bool) -> void:
	if moving or current_motion_state != MotionState.IDLE or _modal_open or Input.is_action_pressed("run") or Input.is_action_pressed("interact"):
		_cancel_idle()
		return
	if not action_animation.is_empty():
		return
	_idle_timer += delta
	if _idle_timer >= _next_idle_time:
		var roll := randf()
		play_character_action("IdleLookAround" if roll < 0.45 else ("IdleAdjustHair" if roll < 0.8 else "IdleMagic"))
		_idle_timer = 0.0
		_next_idle_time = randf_range(8.0, 20.0)

func _update_star() -> void:
	if not magic_star:
		return
	magic_star.visible = action_animation == "IdleMagic" and anim_player.is_playing()
	if not magic_star.visible:
		return
	var t := anim_player.current_animation_position / maxf(0.01, anim_player.current_animation_length)
	magic_star.scale = Vector3.ONE * maxf(0.001, smoothstep(0.05, 0.15, t) * (1.0 - smoothstep(0.78, 0.92, t)))
	magic_star.rotation = Vector3(0, TAU * t, PI * t)
	for i in magic_star.get_child_count():
		var a := TAU * (i / 6.0 + t)
		magic_star.get_child(i).position = Vector3(cos(a), sin(a), sin(2 * a)) * 0.14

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
		var planar := Vector2(velocity.x, velocity.z).move_toward(Vector2(direction.x, direction.z) * target_speed, 46.0 * delta)
		velocity.x = planar.x
		velocity.z = planar.y
		var target_rotation := atan2(direction.x, direction.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_rotation, minf(1.0, turn_speed * delta))
	else:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0 * delta)
	move_and_slide()
	var actual := get_real_velocity()
	var speed := Vector2(actual.x, actual.z).length()
	if not is_on_floor() or input.length_squared() > 0.0:
		_cancel_idle()
	_update_motion_state(grounded_before_move, speed, delta)
	_update_idle_animations(delta, speed > 0.18)
	# Manual mixers run first; there is exactly one final leg writer per tick.
	if feet and not no_solver:
		if not gait.active:
			anim_player.advance(delta)
			if is_on_floor():
				feet.advance(speed,walk_speed,run_speed,delta)
		var landing := 0.0
		if current_motion_state == MotionState.LAND and state_anim_player.is_playing():
			landing = sin(PI*state_anim_player.current_animation_position/state_anim_player.current_animation_length)
		feet.solve(self,delta,_air_time,landing)
	_update_contact_shadow()
	if contact_view:
		contact_view.update_view(self,feet,active_animation)
	if profile_feet and feet:
		GodotVueBridge.post_message({"type":"foot_sample","phase":feet.phase,"clip":active_animation,
			"ik":feet.elapsed_us,"skeleton":feet.skeleton_us,"rays":feet.queries,
			"left":feet.contacts[0].gap,"right":feet.contacts[1].gap,
			"x":global_position.x,"z":global_position.z,"y":global_position.y,"vy":velocity.y})
	_update_star()

func _configure_imported_animation_loops() -> void:
	if anim_player == null:
		push_warning("The imported heroine scene has no AnimationPlayer.")
		return
	for animation_name in anim_player.get_animation_list():
		var animation: Animation = anim_player.get_animation(animation_name)
		var normalized := animation_name.to_lower()
		animation.loop_mode = Animation.LOOP_LINEAR if normalized in ["idle", "walk", "run", "fly", "jumploop", "fall"] else Animation.LOOP_NONE

func _create_motion_state_animations() -> void:
	state_anim_player = AnimationPlayer.new()
	state_anim_player.name = "MotionStatePlayer"
	state_anim_player.root_node = NodePath("..")
	state_anim_player.callback_mode_process = AnimationPlayer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	add_child(state_anim_player)
	var library := AnimationLibrary.new()
	# State clocks only. The capsule supplies the entire ballistic trajectory.
	for label in ["Jump","Fall","Land"]:
		var clock := Animation.new()
		clock.length = {"Jump":0.34,"Fall":0.62,"Land":0.28}[label]
		if label == "Fall": clock.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(label,clock)
	state_anim_player.add_animation_library("", library)
	state_anim_player.animation_finished.connect(_on_motion_pose_finished)

func _update_motion_state(grounded_before_move: bool, speed: float, delta: float) -> void:
	if not is_on_floor():
		_air_time += delta
		var rising := velocity.y > 0.0
		if rising:
			_set_pose_state(MotionState.JUMP, "Jump")
		else:
			_set_pose_state(MotionState.FALL, "Fall")
		var clip := "Fall"
		if rising:
			clip = "Jump"
			if anim_player and anim_player.has_animation("JumpStart"):
				clip = "JumpStart" if _air_time < anim_player.get_animation("JumpStart").length else "JumpLoop"
		if _find_animation_name(clip).is_empty():
			clip = "Jump" if rising else "JumpLoop"
		_set_locomotion_animation(clip, 1.0)
		return
	var landed := not grounded_before_move and _air_time > 0.15
	_air_time = 0.0
	if landed:
		_set_pose_state(MotionState.LAND, "Land")
		_set_locomotion_animation("Land", 1.0)
		return
	if current_motion_state == MotionState.LAND and state_anim_player.is_playing():
		return
	if speed > walk_speed + 0.1:
		_set_pose_state(MotionState.RUN, "Run")
	elif speed > 0.18:
		_set_pose_state(MotionState.WALK, "Walk")
	else:
		_set_pose_state(MotionState.IDLE, "Idle")
	if action_animation.is_empty():
		_advance_gait(speed, delta)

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
	_stop_gait()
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
	_stop_gait()
	action_animation = clip
	queued_action_animation = next_animation
	active_animation = clip
	var gesture_duration := anim_player.get_animation(clip).length
	anim_player.speed_scale = maxf(1.0, gesture_duration / 2.8) if animation_name in _idle_animations else 1.0
	anim_player.play(clip, 0.14)

func _connect_animation_finished() -> void:
	if anim_player and not anim_player.animation_finished.is_connected(_on_character_animation_finished):
		anim_player.animation_finished.connect(_on_character_animation_finished)

func _on_character_animation_finished(animation_name: StringName) -> void:
	if str(animation_name) != action_animation:
		return
	action_animation = ""
	active_animation = ""
	if magic_star:
		magic_star.hide()
	if not queued_action_animation.is_empty():
		var next := queued_action_animation
		queued_action_animation = ""
		play_character_action(next)

func _find_animation_name(needle: String) -> String:
	if anim_player == null:
		return ""
	var key := needle.to_lower()
	if _animation_names.has(key):
		return _animation_names[key]
	for animation_name in anim_player.get_animation_list():
		if animation_name.to_lower() == key:
			_animation_names[key] = animation_name
			return animation_name
	_animation_names[key] = ""
	return ""

func _on_motion_pose_finished(animation_name: StringName) -> void:
	if animation_name == "Land" and current_motion_state == MotionState.LAND:
		current_motion_state = MotionState.IDLE
		current_motion_state_name = "Idle"
