extends Control
## Clean 4-move swap modal shown when a creature wants to learn a new move.
## Emits decision_made(party_index, forget_index, learn_move_id) where forget_index = -1 skips.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")
const CreatrezMoves := preload("res://scripts/data/moves.gd")

signal decision_made(party_index: int, forget_index: int, learn_move_id: String)

var _header_lbl: Label
var _new_move_card: PanelContainer
var _moves_grid: GridContainer
var _skip_btn: Button

var _party_index: int = -1
var _learn_move_id: String = ""


func _ready() -> void:
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	visible = false


func show_request(req: Dictionary) -> void:
	_party_index = int(req.get("party_index", -1))
	_learn_move_id = str(req.get("move_id", ""))
	var sp_name := str(req.get("species_name", "Your creature"))
	var m_def := CreatrezMoves.get_move(_learn_move_id)
	var m_name := str(req.get("move_name", m_def.get("name", _learn_move_id.replace("_", " ").capitalize())))
	var m_type := CreatrezUITheme.normalize_type_name(str(m_def.get("type", "Normal")))
	var m_cat := str(m_def.get("category", "physical")).to_upper()
	var m_pow := int(m_def.get("power", 0))
	var m_acc := int(m_def.get("accuracy", 100))

	_header_lbl.text = "%s wants to learn %s!" % [sp_name.to_upper(), m_name.to_upper()]

	for c in _new_move_card.get_children():
		c.queue_free()
	var tcol := CreatrezUITheme.get_type_color(m_type)
	_new_move_card.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(tcol.r * 0.25, tcol.g * 0.25, tcol.b * 0.25, 0.95), tcol.lightened(0.15), 0.06, 5, 10, 0.3, 14, 10)
	)
	var nvb := VBoxContainer.new()
	nvb.add_theme_constant_override("separation", 4)
	var nhb := HBoxContainer.new()
	nhb.add_theme_constant_override("separation", 8)
	var nl := Label.new()
	nl.text = "NEW MOVE: %s" % m_name.to_upper()
	nl.add_theme_font_size_override("font_size", 16)
	nl.add_theme_color_override("font_color", Color.WHITE)
	nhb.add_child(nl)
	nhb.add_child(CreatrezUITheme.make_type_chip(m_type, false))
	var stats_l := Label.new()
	stats_l.text = "%s • Pow %s • Acc %s" % [m_cat, str(m_pow) if m_pow > 0 else "—", str(m_acc) if m_acc > 0 else "∞"]
	stats_l.add_theme_font_size_override("font_size", 12)
	stats_l.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	nhb.add_child(stats_l)
	nvb.add_child(nhb)
	var desc_l := Label.new()
	desc_l.text = str(m_def.get("description", ""))
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_l.add_theme_font_size_override("font_size", 12)
	desc_l.add_theme_color_override("font_color", CreatrezUITheme.TEXT_WHITE)
	nvb.add_child(desc_l)
	_new_move_card.add_child(nvb)

	for c in _moves_grid.get_children():
		c.queue_free()
	var current_moves: Array = req.get("current_moves", [])
	for i in range(current_moves.size()):
		var entry: Variant = current_moves[i]
		var mid := str(entry.get("id", "")) if entry is Dictionary else str(entry)
		var def := CreatrezMoves.get_move(mid)
		var mt := CreatrezUITheme.normalize_type_name(str(def.get("type", "Normal")))
		var mc := CreatrezUITheme.get_type_color(mt)
		var btn := Button.new()
		btn.text = "Forget %s\n%s • Pow %s" % [
			str(def.get("name", mid)),
			mt.to_upper(),
			str(int(def.get("power", 0))) if int(def.get("power", 0)) > 0 else "—",
		]
		var ttex := CreatrezUITheme.load_type_icon(mt)
		if ttex != null:
			btn.icon = ttex
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 22)
		btn.custom_minimum_size = Vector2(260, 62)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg := mc.darkened(0.45)
		bg.a = 0.96
		CreatrezUITheme.style_button(btn, mc.lightened(0.18), bg, 0.08, 13)
		btn.add_theme_color_override("font_color", Color("#F8FAFC"))
		btn.add_theme_color_override("font_outline_color", Color("#020617"))
		btn.add_theme_constant_override("outline_size", 3)
		var idx := i
		btn.pressed.connect(func(): _choose(idx))
		_moves_grid.add_child(btn)

	visible = true


func _choose(forget_index: int) -> void:
	visible = false
	decision_made.emit(_party_index, forget_index, _learn_move_id)


func _build_ui() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.10, 0.84)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 390)
	panel.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.06, 0.09, 0.18, 0.97), CreatrezUITheme.ACCENT_CYAN, 0.0, 5, 16, 0.65, 26, 22)
	)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	_header_lbl = Label.new()
	_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_lbl.add_theme_font_size_override("font_size", 20)
	_header_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	vb.add_child(_header_lbl)

	_new_move_card = PanelContainer.new()
	vb.add_child(_new_move_card)

	var prompt := Label.new()
	prompt.text = "Select a move to forget, or skip learning:"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 13)
	prompt.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
	vb.add_child(prompt)

	_moves_grid = GridContainer.new()
	_moves_grid.columns = 2
	_moves_grid.add_theme_constant_override("h_separation", 12)
	_moves_grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(_moves_grid)

	_skip_btn = Button.new()
	_skip_btn.text = "SKIP (DON'T LEARN)"
	_skip_btn.custom_minimum_size = Vector2(220, 40)
	_skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	CreatrezUITheme.style_button(_skip_btn, CreatrezUITheme.ACCENT_CORAL, Color("#0f172a"), 0.10, 13)
	_skip_btn.pressed.connect(func(): _choose(-1))
	vb.add_child(_skip_btn)
