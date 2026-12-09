extends Node3D
class_name PixelFollower

@export var follow_target: Node3D
@export var follow_offset := Vector3(-1.25, 1.9, -1.75)
@export var follow_speed := 3.2
var phase := 0.0
var animator: AnimationPlayer
var _last_position := Vector3.ZERO
var _has_position_sample := false
var _flight_velocity := Vector3.ZERO

func _ready() -> void:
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

func _process(delta: float) -> void:
	phase += delta
	if not is_instance_valid(follow_target):
		return
	var facing_root := follow_target.get_node_or_null("VisualRoot") as Node3D
	var facing_basis := facing_root.global_basis if facing_root else follow_target.global_basis
	var target := follow_target.global_position + facing_basis * follow_offset
	target.y += sin(phase * 2.4) * 0.15
	global_position = global_position.lerp(target, minf(1.0, follow_speed * delta))
	_flight_velocity = (global_position - _last_position) / maxf(delta, 0.0001) if _has_position_sample else Vector3.ZERO
	_last_position = global_position
	_has_position_sample = true
	var heading := Vector2(_flight_velocity.x, _flight_velocity.z)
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
