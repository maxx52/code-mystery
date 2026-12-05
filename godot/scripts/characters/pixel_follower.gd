extends Node3D
class_name PixelFollower

@export var follow_target: Node3D
@export var follow_offset := Vector3(-1.6, 1.9, 1.15)
@export var follow_speed := 3.2
var phase := 0.0
var animator: AnimationPlayer

func _ready() -> void:
	animator = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animator:
		for animation_name in animator.get_animation_list():
			if animation_name.to_lower().contains("fly"):
				animator.play(animation_name)
				break

func _process(delta: float) -> void:
	phase += delta
	if not is_instance_valid(follow_target):
		return
	var target := follow_target.global_position + follow_offset
	target.y += sin(phase * 2.4) * 0.15
	global_position = global_position.lerp(target, minf(1.0, follow_speed * delta))
	var look := follow_target.global_position - global_position
	if look.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), minf(1.0, delta * 4.0))
	rotation.z = sin(phase * 4.0) * 0.025
