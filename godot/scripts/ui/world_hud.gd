extends CanvasLayer
class_name AcademyWorldHUD

signal evening_changed(enabled: bool)
signal mouse_sensitivity_changed(value: float)
signal graphics_profile_changed(profile: int)
signal cursor_release_requested
signal character_style_changed(use_beta: bool)
signal reveal_skip_requested

const QUESTS := [
	["portal", "Пробуждение портала", 50],
	["library", "Тайна книги", 75],
	["robot", "Оживший робот", 100],
	["forest", "Ворота леса", 125],
	["loops", "Звёздный мост", 150],
	["while", "Тайна светлячков", 150],
	["arrays", "Тайна зачарованных кристаллов", 150],
	["alchemy", "Тайна алхимической лаборатории", 150],
	["functions", "Тайна древних заклинаний", 175],
	["function-parameters", "Башня магических механизмов", 200],
	["creature-sanctuary", "Хранилище волшебных существ", 225],
	["magic-library", "Магическая книга знаний", 250]
]

var lesson_buttons := {}
var hint_label: Label
var quest_panel: PanelContainer
var settings_panel: PanelContainer
var progress_label: Label
var level_label: Label
var fps_label: Label
var sensitivity_slider: HSlider
var character_style_button: OptionButton
var reveal_panel: PanelContainer
var reveal_label: Label

func _ready() -> void:
	_build_overlay()
	show_hint("WASD — движение · Shift — бег · Space — прыжок · ЛКМ + движение — камера · E — исследовать")
	_update_progress()

func _process(_delta: float) -> void:
	if fps_label:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	_update_progress()

func _build_overlay() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var top := PanelContainer.new()
	top.position = Vector2(26, 22)
	top.custom_minimum_size = Vector2(420, 66)
	top.add_theme_stylebox_override("panel", _glass(Color(0.055, 0.075, 0.13, 0.82), Color("ddc38d")))
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 20)
	top.add_child(top_row)
	var title := Label.new()
	title.text = "CODE MYSTERY"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color("fff0ce"))
	top_row.add_child(title)
	progress_label = Label.new()
	progress_label.add_theme_color_override("font_color", Color("f4e4cc"))
	top_row.add_child(progress_label)
	level_label = Label.new()
	level_label.add_theme_color_override("font_color", Color("f0d28b"))
	top_row.add_child(level_label)
	var actions := HBoxContainer.new()
	actions.anchor_left = 1.0
	actions.anchor_right = 1.0
	actions.offset_left = -378
	actions.offset_top = 25
	actions.offset_right = -24
	actions.offset_bottom = 84
	actions.add_theme_constant_override("separation", 8)
	root.add_child(actions)
	var book := _button("КНИГА")
	book.pressed.connect(_toggle_quest_panel)
	actions.add_child(book)
	var settings := _button("НАСТРОЙКИ")
	settings.pressed.connect(_toggle_settings)
	actions.add_child(settings)
	var evening := _button("ВЕЧЕР")
	evening.name = "Evening"
	evening.toggle_mode = true
	evening.toggled.connect(func(enabled: bool):
		evening.text = "ДЕНЬ" if enabled else "ВЕЧЕР"
		evening_changed.emit(enabled))
	actions.add_child(evening)
	fps_label = Label.new()
	fps_label.anchor_left = 1.0
	fps_label.anchor_right = 1.0
	fps_label.offset_left = -100
	fps_label.offset_top = 94
	fps_label.offset_right = -28
	fps_label.offset_bottom = 116
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 13)
	fps_label.add_theme_color_override("font_color", Color("fff2dc"))
	root.add_child(fps_label)
	hint_label = Label.new()
	hint_label.anchor_left = 0.5
	hint_label.anchor_right = 0.5
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.offset_left = -420
	hint_label.offset_top = -76
	hint_label.offset_right = 420
	hint_label.offset_bottom = -27
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 15)
	hint_label.add_theme_color_override("font_color", Color("fff6e8"))
	hint_label.add_theme_stylebox_override("normal", _glass(Color(0.055, 0.075, 0.13, 0.76), Color("ddc38d")))
	root.add_child(hint_label)
	_build_reveal_panel(root)
	_build_quest_panel(root)
	_build_settings_panel(root)

func _build_reveal_panel(root: Control) -> void:
	reveal_panel = PanelContainer.new()
	reveal_panel.name = "Location Reveal Toast"
	reveal_panel.anchor_left = 0.5
	reveal_panel.anchor_right = 0.5
	reveal_panel.offset_left = -235
	reveal_panel.offset_top = 112
	reveal_panel.offset_right = 235
	reveal_panel.offset_bottom = 184
	reveal_panel.add_theme_stylebox_override("panel", _glass(Color(0.09, 0.08, 0.18, 0.94), Color("e9cf91")))
	reveal_panel.visible = false
	root.add_child(reveal_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	reveal_panel.add_child(row)
	reveal_label = Label.new()
	reveal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reveal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reveal_label.add_theme_color_override("font_color", Color("fff1d5"))
	row.add_child(reveal_label)
	var skip := _button("ПРОПУСТИТЬ")
	skip.pressed.connect(func(): reveal_skip_requested.emit())
	row.add_child(skip)

func show_location_reveal(message: String) -> void:
	if reveal_label: reveal_label.text = message
	if reveal_panel: reveal_panel.visible = true

func hide_location_reveal() -> void:
	if reveal_panel: reveal_panel.visible = false

func _build_quest_panel(root: Control) -> void:
	quest_panel = _make_panel(root, Vector2(1.0, 0.0), Vector2(-395, 102), Vector2(-24, 650))
	quest_panel.visible = false
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	var scroll := ScrollContainer.new()
	quest_panel.anchor_bottom = 1.0
	quest_panel.offset_bottom = -68
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	quest_panel.add_child(scroll)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	var title := Label.new()
	title.text = "Книга приключений"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color("ffe1a0"))
	stack.add_child(title)
	for quest in QUESTS:
		var quest_id: String = quest[0]
		var quest_button := _button(str(quest[1]))
		quest_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		quest_button.pressed.connect(func(): _request_quest(quest_id))
		lesson_buttons[quest_id] = quest_button
		stack.add_child(quest_button)
	refresh_lessons()

func refresh_lessons() -> void:
	for id in lesson_buttons:
		lesson_buttons[id].visible = ProgressStore.unlocked(id)

func _build_settings_panel(root: Control) -> void:
	settings_panel = _make_panel(root, Vector2(1.0, 0.0), Vector2(-390, 102), Vector2(-24, 486))
	settings_panel.visible = false
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 9)
	settings_panel.add_child(stack)
	var title := Label.new()
	title.text = "Управление и графика"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("ffe1a0"))
	stack.add_child(title)
	var help := Label.new()
	help.text = "WASD — движение · Shift — бег · Space — прыжок\nЗажми ЛКМ и веди мышью — вращение камеры\nОтпусти ЛКМ, чтобы остановить камеру · колесо — дистанция\nE — открыть урок у сияющего кристалла"
	help.add_theme_color_override("font_color", Color("f4e9dc"))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(help)
	var sensitivity_label := Label.new()
	sensitivity_label.text = "Чувствительность мыши"
	sensitivity_label.add_theme_color_override("font_color", Color("ffe1a0"))
	stack.add_child(sensitivity_label)
	sensitivity_slider = HSlider.new()
	sensitivity_slider.min_value = 0.0007
	sensitivity_slider.max_value = 0.008
	sensitivity_slider.step = 0.0001
	sensitivity_slider.value = 0.0024
	sensitivity_slider.value_changed.connect(func(value: float): mouse_sensitivity_changed.emit(value))
	stack.add_child(sensitivity_slider)
	var profile_label := Label.new()
	profile_label.text = "Качество графики"
	profile_label.add_theme_color_override("font_color", Color("ffe1a0"))
	stack.add_child(profile_label)
	var profiles := OptionButton.new()
	profiles.add_item("Низкий — FPS", 0)
	profiles.add_item("Средний — баланс", 1)
	profiles.add_item("Высокий — качество", 2)
	profiles.select(1)
	profiles.item_selected.connect(func(index: int): graphics_profile_changed.emit(index))
	stack.add_child(profiles)
	var character_label := Label.new()
	character_label.text = "Персонажи"
	character_label.add_theme_color_override("font_color", Color("ffe1a0"))
	stack.add_child(character_label)
	character_style_button = OptionButton.new()
	character_style_button.add_item("Классические")
	character_style_button.add_item("Новые (Beta)")
	character_style_button.select(0)
	character_style_button.item_selected.connect(func(index: int): character_style_changed.emit(index == 1))
	stack.add_child(character_style_button)

func set_character_style(use_beta: bool) -> void:
	if character_style_button:
		character_style_button.select(1 if use_beta else 0)

func _button(text_value: String) -> Button:
	var button := Button.new()
	button.text = text_value
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color("fff5e3"))
	button.add_theme_stylebox_override("normal", _glass(Color(0.16, 0.17, 0.26, 0.92), Color("766b8d")))
	button.add_theme_stylebox_override("hover", _glass(Color("554879"), Color("ead39b")))
	button.add_theme_stylebox_override("pressed", _glass(Color("332e48"), Color("ead39b")))
	return button

func _glass(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _make_panel(parent: Control, anchor: Vector2, top_left: Vector2, bottom_right: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = anchor.x
	panel.anchor_right = anchor.x
	panel.offset_left = top_left.x
	panel.offset_top = top_left.y
	panel.offset_right = bottom_right.x
	panel.offset_bottom = bottom_right.y
	panel.add_theme_stylebox_override("panel", _glass(Color(0.07, 0.075, 0.14, 0.96), Color("ddc38d")))
	parent.add_child(panel)
	return panel

func _toggle_quest_panel() -> void:
	quest_panel.visible = not quest_panel.visible
	settings_panel.visible = false
	if quest_panel.visible:
		cursor_release_requested.emit()
	GodotVueBridge.report_ui_panel("book", quest_panel.visible)
	GodotVueBridge.report_ui_panel("settings", false)

func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible
	quest_panel.visible = false
	if settings_panel.visible:
		cursor_release_requested.emit()
	GodotVueBridge.report_ui_panel("settings", settings_panel.visible)
	GodotVueBridge.report_ui_panel("book", false)

func _request_quest(quest_id: String) -> void:
	if not ProgressStore.unlocked(quest_id): return
	quest_panel.hide()
	GodotVueBridge.report_ui_panel("book", false)
	GodotVueBridge.request_quest(quest_id)

func _update_progress() -> void:
	if not progress_label: return
	progress_label.text = "%d XP" % ProgressStore.xp
	level_label.text = "Уровень %d · %d/%d" % [floori(float(ProgressStore.xp) / 150.0) + 1, ProgressStore.done.size(), QUESTS.size()]

func set_mouse_sensitivity(value: float) -> void:
	if sensitivity_slider:
		sensitivity_slider.set_value_no_signal(value)

func show_hint(message: String) -> void:
	if hint_label: hint_label.text = message

func open_quest(quest_id: String) -> void:
	if not ProgressStore.unlocked(quest_id): return
	GodotVueBridge.request_quest(quest_id)
	show_hint("Урок открыт в CODE MYSTERY · Пиксель поможет разобраться без готового ответа")
