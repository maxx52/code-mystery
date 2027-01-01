extends Node
## Protocol between embedded Godot Web and the existing Vue learning system.

const BUILD_ID := "KIRA-11.3-b6e67ce-color-preserve"

signal quest_requested(quest_id: String)
signal progress_received(progress: Dictionary)
signal quest_completed(quest_id: String)
signal graphics_profile_requested(profile: int)
signal modal_changed(opened: bool)
signal camera_cancel_requested
signal pixel_state_requested(state: String)
signal character_style_requested(use_beta: bool)

var _window: JavaScriptObject
var _message_callback: JavaScriptObject
var _progress_received := false
var _ready_timer: Timer

func _ready() -> void:
	if not OS.has_feature("web"):
		return
	_window = JavaScriptBridge.get_interface("window")
	_message_callback = JavaScriptBridge.create_callback(_on_window_message)
	_window.addEventListener("message", _message_callback)
	# Keep announcing readiness until Vue answers with progress. The first post can
	# land before the embedding page has registered its message listener.
	_ready_timer = Timer.new()
	_ready_timer.name = "BridgeReadyRetry"
	_ready_timer.wait_time = 0.5
	_ready_timer.autostart = true
	_ready_timer.timeout.connect(_post_ready)
	add_child(_ready_timer)
	_post_ready()

func _post_ready() -> void:
	if _progress_received:
		return
	post_message({"type":"godot_ready", "version":"4.7.2", "build_id":BUILD_ID, "progress":_progress_payload()})

func request_quest(quest_id: String) -> void:
	if not ProgressStore.unlocked(quest_id): return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	quest_requested.emit(quest_id)
	post_message({"type":"quest_request", "questId":quest_id})

func report_camera_state(yaw: float, pitch: float, zoom: float, dragging := false) -> void:
	post_message({"type":"camera_state", "yaw":yaw, "pitch":pitch, "zoom":zoom, "dragging":dragging})

func report_camera_drag_state(dragging: bool) -> void:
	post_message({"type":"camera_drag_state", "dragging":dragging})

func report_ui_panel(panel: String, opened: bool) -> void:
	post_message({"type":"ui_panel", "panel":panel, "opened":opened})

func report_performance(fps: int, profile: int, p99_frame_ms := 0.0, draw_calls := 0, primitives := 0, memory_bytes := 0) -> void:
	post_message({"type":"performance_state", "fps":fps, "profile":profile, "p99_frame_ms":p99_frame_ms, "draw_calls":draw_calls, "primitives":primitives, "memory_bytes":memory_bytes})

func report_character_style(use_beta: bool) -> void:
	post_message({"type":"character_style_state", "style":"beta" if use_beta else "classic"})

func report_player_state(position: Vector3, velocity: Vector3, grounded: bool, animation_state := "", animation_position := 0.0, pixel_position := Vector3.ZERO, action_animation := "") -> void:
	post_message({"type":"player_state", "position":{"x":position.x, "y":position.y, "z":position.z}, "velocity":{"x":velocity.x, "y":velocity.y, "z":velocity.z}, "grounded":grounded, "animation":animation_state, "action_animation":action_animation, "animation_position":animation_position, "pixelPosition":{"x":pixel_position.x, "y":pixel_position.y, "z":pixel_position.z}})

func request_graphics_profile(profile: int) -> void:
	post_message({"type":"graphics_profile", "profile":profile})

func sync_progress() -> void:
	post_message({"type":"progress_update", "progress":_progress_payload()})

func post_message(payload: Dictionary) -> void:
	if not OS.has_feature("web"):
		return
	var json := JSON.stringify({"source":"code-mystery-godot", "payload":payload})
	JavaScriptBridge.eval("window.parent.postMessage(" + json + ", '*');")

func _on_window_message(args: Array) -> void:
	if args.is_empty() or not args[0] is JavaScriptObject:
		return
	var event: JavaScriptObject = args[0]
	if str(event.origin) != JavaScriptBridge.get_interface("window").location.origin:
		return
	var raw: Variant = event.data
	var parsed: Variant = raw
	if raw is JavaScriptObject:
		parsed = JSON.parse_string(JavaScriptBridge.get_interface("JSON").stringify(raw))
	if not parsed is Dictionary or str(parsed.get("source", "")) != "code-mystery-vue":
		return
	var message: Dictionary = parsed.get("payload", {})
	match str(message.get("type", "")):
		"ui_modal":
			modal_changed.emit(bool(message.get("opened", false)))
			if bool(message.get("opened", false)):
				camera_cancel_requested.emit()
		"graphics_profile":
			graphics_profile_requested.emit(int(message.get("profile", 1)))
		"progress_sync":
			var progress: Dictionary = message.get("progress", {})
			_progress_received = true
			if _ready_timer != null:
				_ready_timer.stop()
			ProgressStore.apply_external(progress)
			progress_received.emit(progress)
		"quest_completed":
			var quest_id := str(message.get("questId", ""))
			if ProgressStore.unlocked(quest_id):
				quest_completed.emit(quest_id)
		"pixel_state":
			var state := str(message.get("state", "idle"))
			if state in ["idle", "explain", "speaking", "thinking", "hint", "error", "success", "celebrate"]:
				pixel_state_requested.emit(state)
		"character_style":
			character_style_requested.emit(bool(message.get("useBeta", false)))
		"bridge_hello":
			# Vue asks again after a reload or if the first ready post was missed.
			post_message({"type":"godot_ready", "version":"4.7.2", "build_id":BUILD_ID, "progress":_progress_payload()})

func _progress_payload() -> Dictionary:
	return {"done":ProgressStore.done, "mastered":ProgressStore.mastered, "xp":ProgressStore.xp, "arrayCount":ProgressStore.array_count, "alchemyCount":ProgressStore.alchemy_count, "spellCount":ProgressStore.spell_count, "libraryCount":ProgressStore.library_count, "sanctuaryCount":ProgressStore.sanctuary_count, "towerCount":ProgressStore.tower_count}
