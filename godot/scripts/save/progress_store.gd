extends Node
## Desktop fallback storage. Web exports synchronize the canonical Vue localStorage state via JSBridge.

const SAVE_PATH := "user://code-mystery-progress.cfg"
var done: Array[String] = []
var mastered: Array[String] = []
var xp := 0
var array_count := 0

func _ready() -> void:
	load_local()

func apply_external(data: Dictionary) -> void:
	done = _clean_ids(data.get("done", []))
	mastered = _clean_ids(data.get("mastered", []))
	xp = int(data.get("xp", 0))
	array_count = 5 if done.has("arrays") else clampi(int(data.get("arrayCount", 0)), 0, 4)
	save_local()

func mark_complete(quest_id: String) -> void:
	if not done.has(quest_id):
		done.append(quest_id)
		save_local()

func load_local() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	done = _clean_ids(config.get_value("progress", "done", []))
	mastered = _clean_ids(config.get_value("progress", "mastered", []))
	xp = int(config.get_value("progress", "xp", 0))
	array_count = 5 if done.has("arrays") else clampi(int(config.get_value("progress", "array_count", 0)), 0, 4)

func save_local() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "done", done)
	config.set_value("progress", "mastered", mastered)
	config.set_value("progress", "xp", xp)
	config.set_value("progress", "array_count", array_count)
	config.save(SAVE_PATH)

func _clean_ids(values: Variant) -> Array[String]:
	var result: Array[String] = []
	if values is Array:
		for value in values:
			var id := str(value)
			if id in ["portal", "library", "robot", "forest", "loops", "while", "arrays"] and not result.has(id):
				result.append(id)
	return result
