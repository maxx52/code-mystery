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
	if player.get_node("VisualRoot").get_child(0).name != "KiraBeta": failures.append("Kira Beta did not replace the visual model")
	if player.anim_player == null or not player.anim_player.has_animation("Walk") or not player.anim_player.has_animation("Run"):
		failures.append("Kira Beta locomotion clips are unavailable")
	player.play_character_action("Interact")
	if player.action_animation.is_empty(): failures.append("Kira Beta interaction clip did not start")
	player.set_beta_character(false, false)
	pixel.set_beta_character(false, false)
	var position_after_classic_restore := player.global_position
	if not position_after_classic_restore.is_equal_approx(preserved_position): failures.append("Restoring classic heroine changed player position")
	await get_tree().process_frame
	if player.get_node("VisualRoot").get_child(0).name != "Hero": failures.append("Classic heroine was not restored")
	if pixel.get_child(0).name != "PixelModel": failures.append("Classic Pixel was not restored")
	pixel.set_beta_character(true, false)
	await get_tree().process_frame
	if pixel.get_child(0).name != "PixelBeta": failures.append("Pixel Beta did not replace the visual model")
	if pixel.animator == null or not pixel.animator.has_animation("Fly"):
		failures.append("Pixel Beta flight clip is unavailable")
	for state in ["speaking", "thinking", "hint", "error", "success", "idle"]:
		pixel.set_emotion_state(state)
		if pixel.emotion_state != state: failures.append("Pixel rejected emotion state: " + state)
	pixel.set_beta_character(false, false)
	if not failures.is_empty():
		for failure in failures: push_error("CHARACTER_STYLE_FAIL " + failure)
		get_tree().quit(1)
		return
	print("PASS CHARACTER_STYLE classic_default_and_restore=true beta_switch_preserves_position=true kira_locomotion=Walk,Run pixel_emotions=6")
	get_tree().quit(0)
