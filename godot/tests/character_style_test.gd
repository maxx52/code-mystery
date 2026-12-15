extends Node

func run(player: AcademyPlayer, pixel: PixelFollower) -> void:
	var failures: Array[String] = []
	player.set_physics_process(false)
	player.set_beta_character(false, false)
	pixel.set_beta_character(false, false)
	player.global_position = Vector3(12.0, 0.4, -7.0)
	var preserved_position := player.global_position
	player.set_beta_character(true, false)
	pixel.set_beta_character(true, false)
	var position_after_beta_switch := player.global_position
	if not position_after_beta_switch.is_equal_approx(preserved_position): failures.append("Kira switch changed player position")
	await get_tree().process_frame
	var pose := player.get_node("VisualRoot/MotionPose") as Node3D
	if pose == null: failures.append("Kira MotionPose wrapper disappeared")
	elif pose.get_child(0).name != "KiraBeta": failures.append("Kira Beta did not replace the visual model")
	if player.get_node("VisualRoot").get_child_count() != 1: failures.append("Kira switch left duplicate visual roots")
	if player.anim_player == null or not player.anim_player.has_animation("Walk") or not player.anim_player.has_animation("Run"):
		failures.append("Kira Beta locomotion clips are unavailable")
	player.play_character_action("Interact")
	if player.action_animation.is_empty(): failures.append("Kira Beta interaction clip did not start")
	# Repeated switching must not accumulate models, handlers or pose wrappers.
	for _round in 4:
		player.set_beta_character(false, false)
		player.set_beta_character(true, false)
	await get_tree().process_frame
	if player.get_node("VisualRoot").get_child_count() != 1: failures.append("Repeated switching duplicated visual roots")
	if pose.get_child_count() != 1: failures.append("Repeated switching duplicated character models")
	if player.anim_player.animation_finished.get_connections().size() != 1:
		failures.append("Repeated switching duplicated animation-finished handlers")
	# The motion pose must still be valid after switching, otherwise jump/land tweening errors.
	player._set_pose_state(1, "Walk")
	player._set_pose_state(0, "Idle")
	if not is_instance_valid(player.motion_pose): failures.append("MotionPose reference became invalid after switching")
	player.set_beta_character(false, false)
	pixel.set_beta_character(false, false)
	var position_after_classic_restore := player.global_position
	if not position_after_classic_restore.is_equal_approx(preserved_position): failures.append("Restoring classic heroine changed player position")
	await get_tree().process_frame
	if pose.get_child(0).name != "Hero": failures.append("Classic heroine was not restored")
	if pixel.get_child(0).name != "PixelModel": failures.append("Classic Pixel was not restored")
	pixel.set_beta_character(true, false)
	await get_tree().process_frame
	if pixel.get_child(0).name != "PixelBeta": failures.append("Pixel Beta did not replace the visual model")
	if pixel.get_child_count() != 1: failures.append("Pixel switching left duplicate models")
	if pixel.animator == null or not pixel.animator.has_animation("Fly"):
		failures.append("Pixel Beta flight clip is unavailable")
	for state in ["explain", "speaking", "thinking", "hint", "error", "success", "celebrate", "idle"]:
		pixel.set_emotion_state(state)
		if pixel.emotion_state != state: failures.append("Pixel rejected emotion state: " + state)
	# Rapid transitions must settle on the newest state, not a previous clip.
	for state in ["speaking", "hint", "error", "success", "thinking", "idle"]:
		pixel.set_emotion_state(state)
	if pixel.emotion_state != "idle": failures.append("Pixel stayed stuck in a previous emotion state")
	pixel.set_beta_character(false, false)
	if not failures.is_empty():
		for failure in failures: push_error("CHARACTER_STYLE_FAIL " + failure)
		get_tree().quit(1)
		return
	print("PASS CHARACTER_STYLE classic_default_and_restore=true beta_switch_preserves_position=true kira_locomotion=Walk,Run pixel_emotions=8 switching_leaks=none")
	get_tree().quit(0)
