extends Node
## Desktop fallback storage. Web exports synchronize the canonical Vue localStorage state via JSBridge.

const SAVE_PATH := "user://code-mystery-progress.cfg"
const LESSON_ORDER := ["portal", "library", "robot", "forest", "loops", "while", "arrays", "alchemy", "functions", "function-parameters", "creature-sanctuary", "magic-library"]
var done: Array[String] = []
var mastered: Array[String] = []
var xp := 0
var array_count := 0
var alchemy_count := 0
var spell_count := 0
var tower_count := 0
var sanctuary_count := 0
var library_count := 0

func _ready() -> void:
	# The Vue snapshot is authoritative on Web, including resets made during loading.
	if not OS.has_feature("web"):
		load_local()

func unlocked(id: String) -> bool:
	for lesson in LESSON_ORDER:
		if lesson == id:
			return true
		if not done.has(lesson):
			break
	return false

func apply_external(data: Dictionary) -> void:
	done = _clean_ids(data.get("done", []))
	mastered = _clean_ids(data.get("mastered", []))
	xp = int(data.get("xp", 0))
	array_count = 5 if done.has("arrays") else clampi(int(data.get("arrayCount", 0)), 0, 4)
	alchemy_count = 5 if done.has("alchemy") else clampi(int(data.get("alchemyCount", 0)), 0, 4)
	spell_count = 5 if done.has("functions") else clampi(int(data.get("spellCount", 0)), 0, 4)
	tower_count = 6 if done.has("function-parameters") else clampi(int(data.get("towerCount", 0)), 0, 5)
	sanctuary_count = 6 if done.has("creature-sanctuary") else clampi(int(data.get("sanctuaryCount", 0)), 0, 5)
	library_count = 6 if done.has("magic-library") else clampi(int(data.get("libraryCount", 0)), 0, 5)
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
	alchemy_count = 5 if done.has("alchemy") else clampi(int(config.get_value("progress", "alchemy_count", 0)), 0, 4)
	spell_count = 5 if done.has("functions") else clampi(int(config.get_value("progress", "spell_count", 0)), 0, 4)
	tower_count = 6 if done.has("function-parameters") else clampi(int(config.get_value("progress", "tower_count", 0)), 0, 5)
	sanctuary_count = 6 if done.has("creature-sanctuary") else clampi(int(config.get_value("progress", "sanctuary_count", 0)), 0, 5)
	library_count = 6 if done.has("magic-library") else clampi(int(config.get_value("progress", "library_count", 0)), 0, 5)
	array_count = 5 if done.has("arrays") else clampi(int(config.get_value("progress", "array_count", 0)), 0, 4)

func save_local() -> void:
	if OS.has_feature("web"):
		return
	var config := ConfigFile.new()
	config.set_value("progress", "done", done)
	config.set_value("progress", "mastered", mastered)
	config.set_value("progress", "xp", xp)
	config.set_value("progress", "array_count", array_count)
	config.set_value("progress", "alchemy_count", alchemy_count)
	config.set_value("progress", "spell_count", spell_count)
	config.set_value("progress", "tower_count", tower_count)
	config.set_value("progress", "sanctuary_count", sanctuary_count)
	config.set_value("progress", "library_count", library_count)
	config.save(SAVE_PATH)

func _clean_ids(values: Variant) -> Array[String]:
	var result: Array[String] = []
	if values is Array:
		for value in values:
			var id := str(value)
			if id in LESSON_ORDER and not result.has(id):
				result.append(id)
	return result
