extends Control
## Sleek glowing evolution reveal overlay.
## Displays queued evolutions one by one with before -> after portraits and type chips.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")
const CreatrezSpecies := preload("res://scripts/data/species.gd")

signal finished()

var _queue: Array = []
var _index: int = 0
var _card: PanelContainer
var _title_lbl: Label
var _sub_lbl: Label
var _from_holder: Control
var _to_holder: Control
var _types_row: HBoxContainer
var _next_btn: Button
var _pulse_tween: Tween


func _ready() -> void:
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	visible = false


func show_evolutions(evos: Array) -> void:
	_queue = evos.duplicate(true)
	_index = 0
	if _queue.is_empty():
		visible = false
		finished.emit()
		return
	visible = true
	_display_current()


func _display_current() -> void:
	if _index >= _queue.size():
		visible = false
		finished.emit()
		return
	var evo: Dictionary = _queue[_index]
	var from_id := str(evo.get("species_id", ""))
	var to_id := str(evo.get("evolved_id", ""))
	var from_sp := CreatrezSpecies.get_species(from_id)
	var to_sp := CreatrezSpecies.get_species(to_id)
	var from_name := str(evo.get("name", from_sp.get("name", from_id.capitalize())))
	var to_name := str(evo.get("evolved_name", to_sp.get("name", to_id.capitalize())))

	_title_lbl.text = "EVOLUTION!"
	_sub_lbl.text = "%s evolved into %s!" % [from_name.to_upper(), to_name.to_upper()]

	for c in _from_holder.get_children():
		c.queue_free()
	_from_holder.add_child(CreatrezUITheme.create_portrait_widget(from_id, Vector2(128, 128)))

	for c in _to_holder.get_children():
		c.queue_free()
	_to_holder.add_child(CreatrezUITheme.create_portrait_widget(to_id, Vector2(156, 156)))

	for c in _types_row.get_children():
		c.queue_free()
	for t in to_sp.get("types", []):
		_types_row.add_child(CreatrezUITheme.make_type_chip(str(t), false))

	_next_btn.text = "  CONTINUE  " if _index + 1 >= _queue.size() else "  NEXT EVOLUTION  "

	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_to_holder.scale = Vector2(0.7, 0.7)
	_to_holder.modulate = Color(1.6, 1.5, 1.0, 1.0)
	_pulse_tween = create_tween()
	_pulse_tween.set_parallel(true)
	_pulse_tween.tween_property(_to_holder, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(_to_holder, "modulate", Color.WHITE, 0.65)


func _build_ui() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.10, 0.88)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(640, 400)
	_card.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.06, 0.09, 0.19, 0.96), CreatrezUITheme.ACCENT_GOLD, 0.0, 6, 18, 0.7, 32, 26)
	)
	center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	_card.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.text = "EVOLUTION!"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 36)
	_title_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	_title_lbl.add_theme_color_override("font_outline_color", Color("#020617"))
	_title_lbl.add_theme_constant_override("outline_size", 8)
	vb.add_child(_title_lbl)

	var stage := HBoxContainer.new()
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_theme_constant_override("separation", 28)
	vb.add_child(stage)

	_from_holder = CenterContainer.new()
	_from_holder.custom_minimum_size = Vector2(140, 140)
	stage.add_child(_from_holder)

	var arrow := Label.new()
	arrow.text = "▶"
	arrow.add_theme_font_size_override("font_size", 36)
	arrow.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
	stage.add_child(arrow)

	_to_holder = CenterContainer.new()
	_to_holder.custom_minimum_size = Vector2(168, 168)
	_to_holder.pivot_offset = Vector2(84, 84)
	stage.add_child(_to_holder)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 20)
	_sub_lbl.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(_sub_lbl)

	_types_row = HBoxContainer.new()
	_types_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_types_row.add_theme_constant_override("separation", 8)
	vb.add_child(_types_row)

	_next_btn = Button.new()
	_next_btn.text = "  CONTINUE  "
	_next_btn.custom_minimum_size = Vector2(220, 46)
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	CreatrezUITheme.style_button(_next_btn, CreatrezUITheme.ACCENT_GOLD, Color("#0f172a"), 0.12, 16)
	_next_btn.pressed.connect(func():
		_index += 1
		_display_current()
	)
	vb.add_child(_next_btn)
