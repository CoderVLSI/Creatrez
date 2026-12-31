extends Control
## Sleek 3-card Starter Selection overlay for Sproutling, Cindercub, and Droplett.
## Shows portrait/art (defensive load), type chips, base stat bars, Mega preview, and confirm button.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")
const CreatrezSpecies := preload("res://scripts/data/species.gd")

signal starter_confirmed(species_id: String)
signal cancelled()

const STARTERS: Array[String] = ["sproutling", "cindercub", "droplett"]
const FINAL_FORMS: Dictionary = {
	"sproutling": "Sylvanlord (Mega + G-Max)",
	"cindercub": "Solarmonarch (Mega + G-Max)",
	"droplett": "Tidewarden (Mega + G-Max)",
}

var _selected_id: String = "cindercub"
var _cards: Dictionary = {}
var _confirm_btn: Button


func _ready() -> void:
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	_update_selection()


func open_select() -> void:
	visible = true
	_update_selection()


func close_select() -> void:
	visible = false


func _build_ui() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.11, 0.86)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vb)

	var title := Label.new()
	title.text = "CHOOSE YOUR FIRST PARTNER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	title.add_theme_color_override("font_outline_color", Color("#020617"))
	title.add_theme_constant_override("outline_size", 6)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Every partner can Mega Evolve, unleash a Signature Z-Move, and Gigantamax!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
	vb.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)

	_cards.clear()
	for sid in STARTERS:
		var card := _make_starter_card(sid)
		row.add_child(card)
		_cards[sid] = card

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vb.add_child(btn_row)

	_confirm_btn = Button.new()
	_confirm_btn.text = "  CHOOSE PARTNER  "
	_confirm_btn.custom_minimum_size = Vector2(260, 48)
	CreatrezUITheme.style_button(_confirm_btn, CreatrezUITheme.ACCENT_GOLD, Color("#0f172a"), 0.14, 18)
	_confirm_btn.pressed.connect(func():
		if EventBus != null:
			EventBus.starter_chosen.emit(_selected_id)
		starter_confirmed.emit(_selected_id)
		visible = false
	)
	btn_row.add_child(_confirm_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "BACK"
	cancel_btn.custom_minimum_size = Vector2(120, 48)
	CreatrezUITheme.style_button(cancel_btn, CreatrezUITheme.BORDER_SUBTLE, Color("#0f172a"), 0.14, 15)
	cancel_btn.pressed.connect(func():
		cancelled.emit()
		visible = false
	)
	btn_row.add_child(cancel_btn)


func _make_starter_card(sid: String) -> PanelContainer:
	var sp := CreatrezSpecies.get_species(sid)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(300, 390)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	var portrait_center := CenterContainer.new()
	portrait_center.add_child(CreatrezUITheme.create_portrait_widget(sid, Vector2(128, 128)))
	vb.add_child(portrait_center)

	var name_lbl := Label.new()
	name_lbl.text = str(sp.get("name", sid.capitalize())).to_upper()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(name_lbl)

	var types_row := HBoxContainer.new()
	types_row.alignment = BoxContainer.ALIGNMENT_CENTER
	types_row.add_theme_constant_override("separation", 6)
	for t in sp.get("types", []):
		types_row.add_child(CreatrezUITheme.make_type_chip(str(t), false))
	vb.add_child(types_row)

	var desc := Label.new()
	desc.text = str(sp.get("dex_entry", ""))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
	vb.add_child(desc)

	var stats: Dictionary = sp.get("base_stats", {})
	var stat_grid := VBoxContainer.new()
	stat_grid.add_theme_constant_override("separation", 3)
	for key in [["hp", "HP"], ["atk", "ATK"], ["def", "DEF"], ["spa", "SPA"], ["spd", "SPD"], ["spe", "SPE"]]:
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 6)
		var kl := Label.new()
		kl.text = str(key[1])
		kl.custom_minimum_size = Vector2(36, 0)
		kl.add_theme_font_size_override("font_size", 11)
		kl.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
		srow.add_child(kl)
		var val := int(stats.get(key[0], 50))
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.value = val
		bar.show_percentage = false
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.custom_minimum_size = Vector2(0, 8)
		var bs := CreatrezUITheme.make_hp_bar_styles(float(val) / 80.0)
		bar.add_theme_stylebox_override("background", bs[0])
		bar.add_theme_stylebox_override("fill", bs[1])
		srow.add_child(bar)
		var vl := Label.new()
		vl.text = str(val)
		vl.custom_minimum_size = Vector2(28, 0)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vl.add_theme_font_size_override("font_size", 11)
		srow.add_child(vl)
		stat_grid.add_child(srow)
	vb.add_child(stat_grid)

	var evo_lbl := Label.new()
	evo_lbl.text = "Evolves → %s" % str(FINAL_FORMS.get(sid, ""))
	evo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	evo_lbl.add_theme_font_size_override("font_size", 11)
	evo_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
	vb.add_child(evo_lbl)

	var select_btn := Button.new()
	select_btn.text = "SELECT"
	select_btn.custom_minimum_size = Vector2(0, 36)
	CreatrezUITheme.style_button(select_btn, CreatrezUITheme.ACCENT_CYAN, Color("#0f172a"), 0.10, 13)
	var id_copy := sid
	select_btn.pressed.connect(func():
		_selected_id = id_copy
		_update_selection()
	)
	vb.add_child(select_btn)

	return card


func _update_selection() -> void:
	for sid in _cards.keys():
		var card: PanelContainer = _cards[sid]
		var sp := CreatrezSpecies.get_species(sid)
		var types: Array = sp.get("types", ["Normal"])
		var t_col := CreatrezUITheme.get_type_color(str(types[0]))
		var is_sel: bool = (str(sid) == _selected_id)
		var border := CreatrezUITheme.ACCENT_GOLD if is_sel else Color(t_col.r, t_col.g, t_col.b, 0.45)
		var bg := Color(0.11, 0.16, 0.28, 0.96) if is_sel else Color(0.06, 0.09, 0.16, 0.86)
		card.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(bg, border, 0.0, 5 if is_sel else 3, 14, 0.6 if is_sel else 0.3, 16, 14)
		)
	if _confirm_btn != null:
		var sp := CreatrezSpecies.get_species(_selected_id)
		_confirm_btn.text = "  CHOOSE %s!  " % str(sp.get("name", _selected_id)).to_upper()
