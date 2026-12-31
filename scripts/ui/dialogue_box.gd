extends Control
## Stylized Sword & Shield Dialogue Box with speaker nameplate, portrait display,
## typewriter text reveal, branching choice buttons, and animated continue prompt.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")

signal dialogue_finished(metadata: Dictionary)
signal choice_picked(choice_index: int, choice_data: Dictionary)

const CHARS_PER_SEC: float = 52.0

var _panel_root: Control
var _speaker_panel: PanelContainer
var _speaker_label: Label
var _portrait_holder: Control
var _text_label: RichTextLabel
var _choices_box: VBoxContainer
var _continue_indicator: Label

var _lines: Array = []
var _line_index: int = 0
var _speaker: String = ""
var _metadata: Dictionary = {}
var _choices: Array = []
var _full_text: String = ""
var _visible_chars_f: float = 0.0
var _is_typing: bool = false
var _active: bool = false
var _anim_t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	visible = false
	if EventBus != null and not EventBus.dialogue_requested.is_connected(_on_dialogue_requested):
		EventBus.dialogue_requested.connect(_on_dialogue_requested)


func _process(delta: float) -> void:
	if not _active:
		return
	_anim_t += delta
	if _is_typing:
		_visible_chars_f += CHARS_PER_SEC * delta
		var target := int(_visible_chars_f)
		if target >= _full_text.length():
			_text_label.visible_characters = -1
			_is_typing = false
			_show_choices_if_last()
		else:
			_text_label.visible_characters = target
	else:
		if _continue_indicator != null and _choices.is_empty():
			_continue_indicator.visible = true
			_continue_indicator.modulate.a = 0.45 + abs(sin(_anim_t * 4.0)) * 0.55


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if _choices.is_empty() or _is_typing:
			get_viewport().set_input_as_handled()
			advance()


func is_active() -> bool:
	return _active


func start_dialogue(lines: Array, speaker: String = "", metadata: Dictionary = {}) -> void:
	if lines.is_empty():
		return
	_lines = lines.duplicate()
	_line_index = 0
	_speaker = speaker
	_metadata = metadata.duplicate(true)
	var raw_choices: Variant = _metadata.get("choices", [])
	_choices = raw_choices.duplicate(true) if raw_choices is Array else []
	_active = true
	visible = true
	_clear_choices()
	_update_speaker_and_portrait()
	_show_current_line()
	if EventBus != null:
		EventBus.dialogue_started.emit(_speaker)


func show_node(speaker: String, text: String, choices: Array = [], metadata: Dictionary = {}) -> void:
	var meta := metadata.duplicate(true)
	meta["choices"] = choices.duplicate(true)
	start_dialogue([text], speaker, meta)


func advance() -> void:
	if not _active:
		return
	if _is_typing:
		skip_typewriter()
		return
	if _line_index + 1 < _lines.size():
		_line_index += 1
		_show_current_line()
		return
	if not _choices.is_empty():
		return
	close_dialogue()


func skip_typewriter() -> void:
	_is_typing = false
	_text_label.visible_characters = -1
	_show_choices_if_last()


func close_dialogue() -> void:
	if not _active:
		return
	_active = false
	_is_typing = false
	visible = false
	_clear_choices()
	var finished_meta := _metadata.duplicate(true)
	dialogue_finished.emit(finished_meta)
	if EventBus != null:
		EventBus.dialogue_ended.emit(finished_meta)


func _on_dialogue_requested(lines: Array, speaker: String, metadata: Dictionary) -> void:
	start_dialogue(lines, speaker, metadata)


func _show_current_line() -> void:
	var entry: Variant = _lines[_line_index]
	if entry is Dictionary:
		if entry.has("speaker"):
			_speaker = str(entry["speaker"])
			_update_speaker_and_portrait()
		_full_text = str(entry.get("text", ""))
	else:
		_full_text = str(entry)
	_text_label.text = _full_text
	_text_label.visible_characters = 0
	_visible_chars_f = 0.0
	_is_typing = true
	_continue_indicator.visible = false
	_clear_choices()


func _show_choices_if_last() -> void:
	if _line_index + 1 < _lines.size():
		return
	if _choices.is_empty():
		return
	_clear_choices()
	_continue_indicator.visible = false
	for i in range(_choices.size()):
		var ch: Variant = _choices[i]
		var label_text := ""
		var choice_dict := {}
		if ch is Dictionary:
			choice_dict = ch
			label_text = str(ch.get("label", ch.get("text", "Choice %d" % (i + 1))))
		else:
			label_text = str(ch)
			choice_dict = {"label": label_text}
		var btn := Button.new()
		btn.text = "  %s" % label_text
		btn.custom_minimum_size = Vector2(360, 42)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		CreatrezUITheme.style_button(btn, CreatrezUITheme.ACCENT_GOLD if i == 0 else CreatrezUITheme.ACCENT_CYAN, Color("#0f172a"), 0.12, 15)
		var idx := i
		var data := choice_dict
		btn.pressed.connect(func(): _select_choice(idx, data))
		_choices_box.add_child(btn)


func _select_choice(idx: int, data: Dictionary) -> void:
	var choice_id := str(_metadata.get("choice_id", data.get("action", data.get("id", str(idx)))))
	_choices.clear()
	_clear_choices()
	choice_picked.emit(idx, data)
	if EventBus != null:
		EventBus.choice_selected.emit(choice_id, idx)
	close_dialogue()


func _clear_choices() -> void:
	if _choices_box == null:
		return
	for c in _choices_box.get_children():
		c.queue_free()


func _update_speaker_and_portrait() -> void:
	_speaker_label.text = _speaker.to_upper() if not _speaker.is_empty() else ""
	_speaker_panel.visible = not _speaker.is_empty()

	var role := str(_metadata.get("speaker_role", "")).to_lower()
	var accent := CreatrezUITheme.ACCENT_CYAN
	match role:
		"rival":
			accent = CreatrezUITheme.ACCENT_GOLD
		"gym_leader":
			accent = CreatrezUITheme.ACCENT_EMERALD
		"villain", "villain_boss":
			accent = CreatrezUITheme.ACCENT_CORAL
		"champion":
			accent = CreatrezUITheme.ACCENT_GOLD
	_speaker_panel.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(accent, Color.WHITE, 0.14, 3, 10, 0.4, 18, 5)
	)

	for c in _portrait_holder.get_children():
		c.queue_free()
	var portrait_id := str(_metadata.get("portrait", _metadata.get("species_id", "")))
	if portrait_id.is_empty():
		portrait_id = _speaker.to_lower().replace(" ", "_")
	var tex := CreatrezUITheme.load_portrait(portrait_id)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(92, 92)
		_portrait_holder.add_child(tr)
		_portrait_holder.visible = true
	else:
		_portrait_holder.visible = false


func _build_ui() -> void:
	for child in get_children():
		child.queue_free()

	# Choice stack floating above bottom-right of dialogue box
	_choices_box = VBoxContainer.new()
	_choices_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_choices_box.offset_right = -78
	_choices_box.offset_left = -480
	_choices_box.offset_bottom = -200
	_choices_box.offset_top = -430
	_choices_box.alignment = BoxContainer.ALIGNMENT_END
	_choices_box.add_theme_constant_override("separation", 8)
	add_child(_choices_box)

	# Main anchored bottom box
	_panel_root = Control.new()
	_panel_root.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel_root.offset_left = 72
	_panel_root.offset_right = -72
	_panel_root.offset_top = -186
	_panel_root.offset_bottom = -26
	add_child(_panel_root)

	var main_box := PanelContainer.new()
	main_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_box.offset_top = 18
	main_box.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.16, 0.94), CreatrezUITheme.ACCENT_CYAN, 0.06, 6, 16, 0.55, 24, 18)
	)
	_panel_root.add_child(main_box)

	# Click anywhere on box to advance
	var click_area := Button.new()
	click_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	click_area.flat = true
	click_area.focus_mode = Control.FOCUS_NONE
	click_area.pressed.connect(advance)
	main_box.add_child(click_area)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_box.add_child(hb)

	_portrait_holder = PanelContainer.new()
	_portrait_holder.custom_minimum_size = Vector2(96, 96)
	_portrait_holder.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.09, 0.14, 0.25, 0.9), CreatrezUITheme.ACCENT_GOLD, 0.0, 2, 12, 0.3, 4, 4)
	)
	_portrait_holder.visible = false
	_portrait_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_portrait_holder)

	_text_label = RichTextLabel.new()
	_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.bbcode_enabled = false
	_text_label.scroll_active = false
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_label.add_theme_font_size_override("normal_font_size", 19)
	_text_label.add_theme_color_override("default_color", CreatrezUITheme.TEXT_WHITE)
	hb.add_child(_text_label)

	# Speaker nameplate perched top-left
	_speaker_panel = PanelContainer.new()
	_speaker_panel.position = Vector2(22, -2)
	_speaker_panel.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(CreatrezUITheme.ACCENT_CYAN, Color.WHITE, 0.14, 3, 10, 0.4, 18, 5)
	)
	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 14)
	_speaker_label.add_theme_color_override("font_color", Color("#0f172a"))
	_speaker_panel.add_child(_speaker_label)
	_panel_root.add_child(_speaker_panel)

	# Animated continue prompt bottom-right
	_continue_indicator = Label.new()
	_continue_indicator.text = "▼  NEXT"
	_continue_indicator.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_continue_indicator.offset_right = -26
	_continue_indicator.offset_left = -120
	_continue_indicator.offset_bottom = -12
	_continue_indicator.offset_top = -34
	_continue_indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_continue_indicator.add_theme_font_size_override("font_size", 12)
	_continue_indicator.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	_continue_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_root.add_child(_continue_indicator)
