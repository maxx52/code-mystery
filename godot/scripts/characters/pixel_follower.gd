extends Node3D
class_name PixelFollower

const CHARACTER_SETTINGS_PATH := "user://character_settings.cfg"
const WEB_STYLE_KEY := "code-mystery-character-style-v1"
const BETA_MODEL := "res://assets/models/character_candidates/pixel_candidate.glb"

@export var follow_target: Node3D
@export var follow_offset := Vector3(-0.95, 1.55, -0.55)
@export var follow_speed := 3.2
var phase := 0.0
var animator: AnimationPlayer
var _last_position := Vector3.ZERO
var _has_position_sample := false
var _flight_velocity := Vector3.ZERO
var emotion_state := "idle"

func _ready() -> void:
	_apply_saved_character_style()
	if not _using_beta_character():
		_tint_classic(get_child(0))
	animator = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animator:
		for animation_name in animator.get_animation_list():
			var animation: Animation = animator.get_animation(animation_name)
			var normalized := animation_name.to_lower()
			if normalized.contains("fly") or normalized.contains("idle"):
				animation.loop_mode = Animation.LOOP_LINEAR
		var flight_clip := _find_animation("Fly")
		if not flight_clip.is_empty():
			animator.play(flight_clip)
			animator.speed_scale = 1.0

func _using_beta_character() -> bool:
	return get_child_count() > 0 and get_child(0).name == "PixelBeta"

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

func set_beta_character(use_beta: bool, persist := true) -> void:
	if get_child_count() == 0 or _using_beta_character() == use_beta:
		return
	var old_model := get_child(0)
	var model_path := BETA_MODEL if use_beta else "res://assets/models/dragon.glb"
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("Could not load companion model: " + model_path)
		return
	var replacement := packed.instantiate()
	replacement.name = "PixelBeta" if use_beta else "PixelModel"
	replacement.scale = Vector3.ONE * 0.3
	if not use_beta:
		_tint_classic(replacement)
	MaterialHarmonizer.harmonize_tree(replacement)
	remove_child(old_model)
	add_child(replacement)
	old_model.queue_free()
	animator = replacement.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animator != null:
		for clip in animator.get_animation_list():
			if clip.to_lower() in ["fly","hover","idle","talk"]:
				animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		set_emotion_state(emotion_state)
	if persist:
		_persist_character_style(use_beta)

func _process(delta: float) -> void:
	phase += delta
	if not is_instance_valid(follow_target):
		return
	var facing_root := follow_target.get_node_or_null("VisualRoot") as Node3D
	var facing_basis := facing_root.global_basis if facing_root else follow_target.global_basis
	var target := follow_target.global_position + facing_basis * follow_offset
	target.y += sin(phase * 2.4) * 0.15
	var target_velocity := (follow_target as CharacterBody3D).get_real_velocity() if follow_target is CharacterBody3D else Vector3.ZERO
	var distance := global_position.distance_to(target)
	var lead_time := clampf(distance * 0.055, 0.0, 0.22)
	var predicted_target := target + target_velocity * lead_time
	var catchup_speed := minf(10.0, follow_speed + maxf(0.0, distance - 1.9) * 2.7)
	var next := global_position.move_toward(predicted_target, catchup_speed * delta)
	if _using_beta_character() and follow_target is CollisionObject3D:
		# Keep a wing span clear of walls even during a tight turn.
		var origin := follow_target.global_position + Vector3.UP * 1.35
		var direction := origin.direction_to(next)
		var ray := PhysicsRayQueryParameters3D.create(origin, next + direction * 0.32, 1, [follow_target.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			next = origin + direction * maxf(0.0, origin.distance_to(hit.position) - 0.32)
	global_position = next
	_flight_velocity = (global_position - _last_position) / maxf(delta, 0.0001) if _has_position_sample else Vector3.ZERO
	_last_position = global_position
	_has_position_sample = true
	var heading := Vector2(_flight_velocity.x, _flight_velocity.z)
	if emotion_state in ["explain", "speaking", "thinking", "hint", "error", "success", "celebrate"]:
		var to_student := follow_target.global_position - global_position
		heading = Vector2(to_student.x, to_student.z)
	if heading.length_squared() > 0.04:
		rotation.y = lerp_angle(rotation.y, atan2(heading.x, heading.y), minf(1.0, delta * 3.4))
	rotation.z = sin(phase * 4.2) * 0.035
	rotation.x = cos(phase * 2.1) * 0.025
	if animator and not animator.is_playing():
		var flight_clip := _find_animation("Fly")
		if not flight_clip.is_empty():
			animator.play(flight_clip)

func _find_animation(needle: String) -> String:
	if animator == null:
		return ""
	for animation_name in animator.get_animation_list():
		if animation_name.to_lower() == needle.to_lower():
			return animation_name
	return ""

func set_emotion_state(state: String) -> void:
	var normalized := state.to_lower()
	var aliases := {"explain":"Talk", "speaking":"Talk", "thinking":"Think", "hint":"Support", "error":"Support", "success":"Joy", "celebrate":"Joy", "idle":"Fly"}
	emotion_state = normalized
	var clip := _find_animation(str(aliases.get(normalized, "Fly")))
	if clip.is_empty():
		clip = _find_animation("Fly")
	if animator and not clip.is_empty() and (animator.current_animation != clip or not animator.is_playing()):
		animator.play(clip, 0.22)

# Only override the classic dragon's skin and wing membranes, leaving facial features intact.
func _tint_classic(model: Node) -> void:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/hero_fill.gdshader")
	skin.set_shader_parameter("detail",3)
	skin.set_shader_parameter("dye",Color("29d7c6"))
	var wing := skin.duplicate() as ShaderMaterial
	wing.set_shader_parameter("detail",4)
	wing.set_shader_parameter("dye",Color("b378ec"))
	for part in model.find_children("*","MeshInstance3D",true,false):
		var label := str(part.name)
		if label.contains("membrane"):
			part.material_override = wing
		elif label in ["body","head"] or label.begins_with("leg") or label.begins_with("tail"):
			part.material_override = skin
