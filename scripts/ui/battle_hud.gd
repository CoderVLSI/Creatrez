extends Control
## Iconic Pokemon Sword & Shield-inspired Battle HUD.
## Includes angled enemy/player HP plates, status pills, Dynamax turn pips,
## Mega indicator, 2x2 tactical move grid with effectiveness hints,
## glowing MEGA / Z-MOVE / DYNAMAX toggles, Bag & Party drawers,
## floating damage popups, cinematic gimmick banner, and battle log.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")
const CreatrezTypes := preload("res://scripts/data/types.gd")
const CreatrezMoves := preload("res://scripts/data/moves.gd")
const CreatrezItems := preload("res://scripts/data/items.gd")

signal move_selected(move_index: int, move_id: String, use_mega: bool, use_z_move: bool, use_dynamax: bool)
signal item_selected(item_id: String)
signal switch_selected(party_index: int)
signal run_selected()

var _enemy_plate: PanelContainer
var _enemy_name: Label
var _enemy_level: Label
var _enemy_types_row: HBoxContainer
var _enemy_status_holder: HBoxContainer
var _enemy_hp_bar: ProgressBar
var _enemy_gimmick_row: HBoxContainer
var _enemy_hp_tween: Tween

var _player_plate: PanelContainer
var _player_name: Label
var _player_level: Label
var _player_types_row: HBoxContainer
var _player_status_holder: HBoxContainer
var _player_hp_bar: ProgressBar
var _player_hp_text: Label
var _player_gimmick_row: HBoxContainer
var _player_hp_tween: Tween

var _turn_label: Label
var _log_label: RichTextLabel
var _move_buttons: Array[Button] = []
var _move_meta: Array[Dictionary] = []

var _btn_mega: Button
var _btn_zmove: Button
var _btn_dynamax: Button
var _btn_quick_orb: Button
var _btn_bag: Button
var _btn_party: Button
var _btn_run: Button
var _quick_orb_id: String = ""

var _drawer_overlay: PanelContainer
var _drawer_title: Label
var _drawer_list: VBoxContainer
var _gimmick_banner: Control
var _gimmick_banner_bg: PanelContainer
var _gimmick_banner_icon: TextureRect
var _gimmick_banner_title: Label
var _gimmick_banner_sub: Label
var _banner_tween: Tween
var _popup_layer: Control
var _enemy_portrait_holder: Control
var _player_portrait_holder: Control

var _enemy_creature: Dictionary = {}
var _player_creature: Dictionary = {}
var _enemy_types: Array = []
var _party_list: Array = []
var _bag_items: Dictionary = {}
var _log_lines: Array[String] = []

var _can_mega: bool = false
var _can_z_move: bool = false
var _can_dynamax: bool = false
var _can_run: bool = true
var _can_catch: bool = true
var _use_mega: bool = false
var _use_z_move: bool = false
var _use_dynamax: bool = false
var _actions_enabled: bool = true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	_connect_signals()


func _connect_signals() -> void:
	if EventBus == null:
		return
	if not EventBus.battle_message.is_connected(log_message):
		EventBus.battle_message.connect(log_message)
	if not EventBus.battle_hp_changed.is_connected(_on_hp_changed):
		EventBus.battle_hp_changed.connect(_on_hp_changed)
	if not EventBus.battle_turn_started.is_connected(_on_turn_started):
		EventBus.battle_turn_started.connect(_on_turn_started)
	if not EventBus.gimmick_triggered.is_connected(_on_gimmick_triggered):
		EventBus.gimmick_triggered.connect(_on_gimmick_triggered)


# --- Public API ---

func set_enemy_creature(creature: Dictionary) -> void:
	_enemy_creature = creature.duplicate(true)
	_enemy_types = _enemy_creature.get("types", []).duplicate()
	_refresh_plate(true, _enemy_creature)


func set_player_creature(creature: Dictionary) -> void:
	_player_creature = creature.duplicate(true)
	_refresh_plate(false, _player_creature)
	var moves: Array = _player_creature.get("moves", [])
	set_moves(
		moves,
		_enemy_types,
		_use_z_move,
		_use_dynamax or bool(_player_creature.get("is_dynamax", false))
	)


func set_battle_options(options: Dictionary) -> void:
	_can_mega = bool(options.get("can_mega", false))
	_can_z_move = bool(options.get("can_z_move", false))
	_can_dynamax = bool(options.get("can_dynamax", false))
	_can_run = bool(options.get("can_run", true))
	_can_catch = bool(options.get("can_catch", true))
	if options.has("party") and options["party"] is Array:
		_party_list = options["party"]
	if options.has("items") and options["items"] is Dictionary:
		_bag_items = options["items"]
	if options.has("turn"):
		_turn_label.text = "TURN %d" % int(options["turn"])
	if not _can_mega:
		_use_mega = false
	if not _can_z_move:
		_use_z_move = false
	if not _can_dynamax:
		_use_dynamax = false
	_refresh_gimmick_buttons()
	_refresh_quick_orb_button()
	_btn_run.disabled = not _can_run or not _actions_enabled


func set_moves(moves: Array, enemy_types: Array = [], z_active: bool = false, dmax_active: bool = false) -> void:
	if not enemy_types.is_empty():
		_enemy_types = enemy_types.duplicate()
	_move_meta.clear()
	var sp_id := str(_player_creature.get("species_id", ""))
	var is_gmax := bool(_player_creature.get("is_gmax", false))

	for i in range(4):
		var btn := _move_buttons[i]
		if i >= moves.size():
			btn.text = "—"
			btn.disabled = true
			btn.tooltip_text = ""
			CreatrezUITheme.style_button(btn, CreatrezUITheme.BORDER_SUBTLE, Color("#0f172a"), 0.08, 13)
			_move_meta.append({})
			continue

		var m_entry: Dictionary = moves[i] if moves[i] is Dictionary else {"id": str(moves[i]), "pp": 10, "max_pp": 10}
		var m_id := str(m_entry.get("id", ""))
		var m_def := CreatrezMoves.get_move(m_id)
		var pp := int(m_entry.get("pp", m_def.get("pp", 10)))
		var max_pp := int(m_entry.get("max_pp", m_def.get("pp", 10)))
		var m_type := CreatrezUITheme.normalize_type_name(str(m_def.get("type", "Normal")))
		var display_name := str(m_def.get("name", m_id.replace("_", " ").capitalize()))
		var power := int(m_def.get("power", 0))
		var category := str(m_def.get("category", "physical")).to_upper()

		if z_active and power > 0:
			var zm := CreatrezMoves.get_z_move(m_id, sp_id)
			if not zm.is_empty():
				display_name = "Z- %s" % str(zm.get("name", display_name))
				power = int(zm.get("power", power))
		elif dmax_active:
			var mm := CreatrezMoves.get_max_move(m_id, sp_id, is_gmax)
			if not mm.is_empty():
				display_name = str(mm.get("name", display_name))
				power = int(mm.get("power", power))

		var eff := 1.0
		var eff_tag := ""
		if power > 0 and not _enemy_types.is_empty():
			var norm_def: Array = []
			for et in _enemy_types:
				norm_def.append(CreatrezUITheme.normalize_type_name(str(et)))
			eff = CreatrezTypes.get_multiplier(m_type, norm_def)
			if eff >= 4.0:
				eff_tag = "  [SUPER 4x]"
			elif eff >= 2.0:
				eff_tag = "  [SUPER 2x]"
			elif eff == 0.0:
				eff_tag = "  [0x]"
			elif eff < 1.0:
				eff_tag = "  [0.5x]"

		var type_col := CreatrezTypes.get_color(m_type)
		var line2 := "%s • PP %d/%d%s" % [m_type.to_upper(), pp, max_pp, eff_tag]
		btn.text = "%s\n%s" % [display_name, line2]
		var t_icon := CreatrezUITheme.load_type_icon(m_type)
		if t_icon != null:
			btn.icon = t_icon
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 22)
		else:
			btn.icon = null
		btn.disabled = (not _actions_enabled) or (pp <= 0)
		btn.tooltip_text = "%s | %s | Pow: %s\n%s" % [
			m_type,
			category,
			str(power) if power > 0 else "—",
			str(m_def.get("description", "")),
		]
		_style_move_button(btn, type_col)
		_move_meta.append({"id": m_id, "index": i, "pp": pp})


func set_actions_enabled(enabled: bool) -> void:
	_actions_enabled = enabled
	for i in range(_move_buttons.size()):
		var has_move := i < _move_meta.size() and not _move_meta[i].is_empty()
		var pp := int(_move_meta[i].get("pp", 0)) if has_move else 0
		_move_buttons[i].disabled = (not enabled) or (not has_move) or (pp <= 0)
	_btn_bag.disabled = not enabled
	_btn_party.disabled = not enabled
	_btn_run.disabled = (not enabled) or (not _can_run)
	_refresh_gimmick_buttons()
	if not enabled:
		_close_drawer()


func reset_gimmick_toggles() -> void:
	_use_mega = false
	_use_z_move = false
	_use_dynamax = false
	_refresh_gimmick_buttons()


func log_message(text: String) -> void:
	if text.is_empty():
		return
	_log_lines.append(text)
	if _log_lines.size() > 5:
		_log_lines.remove_at(0)
	if _log_label != null:
		_log_label.text = "\n".join(_log_lines)


func update_hp(side: String, current_hp: int, max_hp: int) -> void:
	var clamped_max := int(max(1, max_hp))
	var clamped_cur := int(clamp(current_hp, 0, clamped_max))
	var ratio := float(clamped_cur) / float(clamped_max)
	var styles := CreatrezUITheme.make_hp_bar_styles(ratio)

	if side == "enemy":
		_enemy_hp_bar.max_value = clamped_max
		_enemy_hp_bar.add_theme_stylebox_override("background", styles[0])
		_enemy_hp_bar.add_theme_stylebox_override("fill", styles[1])
		if _enemy_hp_tween != null and _enemy_hp_tween.is_valid():
			_enemy_hp_tween.kill()
		_enemy_hp_tween = create_tween()
		_enemy_hp_tween.tween_property(_enemy_hp_bar, "value", float(clamped_cur), 0.35).set_trans(Tween.TRANS_CUBIC)
	else:
		_player_hp_bar.max_value = clamped_max
		_player_hp_bar.add_theme_stylebox_override("background", styles[0])
		_player_hp_bar.add_theme_stylebox_override("fill", styles[1])
		if _player_hp_tween != null and _player_hp_tween.is_valid():
			_player_hp_tween.kill()
		_player_hp_tween = create_tween()
		_player_hp_tween.tween_property(_player_hp_bar, "value", float(clamped_cur), 0.35).set_trans(Tween.TRANS_CUBIC)
		_player_hp_text.text = "%d / %d HP" % [clamped_cur, clamped_max]


func show_damage_popup(side: String, amount: int, effectiveness: float = 1.0, is_crit: bool = false) -> void:
	if _popup_layer == null:
		return
	var lbl := Label.new()
	var parts: Array[String] = ["-%d" % amount if amount > 0 else "MISS"]
	var color := Color.WHITE
	if effectiveness >= 2.0:
		parts.append("SUPER!")
		color = CreatrezUITheme.ACCENT_GOLD
	elif effectiveness == 0.0:
		parts = ["NO EFFECT"]
		color = CreatrezUITheme.TEXT_MUTED
	elif effectiveness < 1.0:
		parts.append("RESIST")
		color = Color("#93c5fd")
	if is_crit:
		parts.append("CRIT!")
		color = CreatrezUITheme.ACCENT_CORAL

	lbl.text = " ".join(parts)
	lbl.add_theme_font_size_override("font_size", 28 if (is_crit or effectiveness >= 2.0) else 22)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#020617"))
	lbl.add_theme_constant_override("outline_size", 6)

	var vp := get_viewport_rect().size
	var start_pos := Vector2(vp.x * 0.64, vp.y * 0.24) if side == "enemy" else Vector2(vp.x * 0.26, vp.y * 0.44)
	lbl.position = start_pos
	_popup_layer.add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", start_pos.y - 56.0, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.95).set_delay(0.25)
	tw.chain().tween_callback(lbl.queue_free)


func show_gimmick_banner(gimmick_id: String, title_text: String = "", subtitle_text: String = "") -> void:
	if _gimmick_banner == null:
		return
	var key := gimmick_id.to_lower()
	var accent := CreatrezUITheme.ACCENT_CYAN
	var default_title := "POWER UNLEASHED!"
	var default_sub := ""
	var icon_name := ""
	match key:
		"mega", "mega_evolution":
			accent = CreatrezUITheme.ACCENT_CYAN
			default_title = "MEGA EVOLUTION!"
			default_sub = "BOND RESONANCE MAXIMUM"
			icon_name = "icon_mega_watch"
		"z_move", "zpower":
			accent = CreatrezUITheme.ACCENT_GOLD
			default_title = "Z-POWER UNLEASHED!"
			default_sub = "FULL-FORCE STRIKE"
			icon_name = "icon_z_ring"
		"dynamax":
			accent = CreatrezUITheme.ACCENT_DYNAMAX
			default_title = "DYNAMAX!"
			default_sub = "3 TURNS OF COLOSSAL POWER"
			icon_name = "icon_dynamax_band"
		"gigantamax", "gmax":
			accent = CreatrezUITheme.ACCENT_CORAL
			default_title = "GIGANTAMAX!"
			default_sub = "APEX STADIUM PHENOMENON"
			icon_name = "icon_dynamax_band"

	if _gimmick_banner_icon != null:
		var itex := CreatrezUITheme.load_art(icon_name) if not icon_name.is_empty() else null
		_gimmick_banner_icon.texture = itex
		_gimmick_banner_icon.visible = (itex != null)

	_gimmick_banner_bg.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.07, 0.14, 0.95), accent, 0.12, 8, 6, 0.65, 36, 16)
	)
	_gimmick_banner_title.text = title_text if not title_text.is_empty() else default_title
	_gimmick_banner_title.add_theme_color_override("font_color", accent.lightened(0.25))
	_gimmick_banner_sub.text = subtitle_text if not subtitle_text.is_empty() else default_sub

	_gimmick_banner.visible = true
	_gimmick_banner.modulate.a = 0.0
	_gimmick_banner.scale = Vector2(0.92, 0.92)
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(_gimmick_banner, "modulate:a", 1.0, 0.2)
	_banner_tween.tween_property(_gimmick_banner, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK)
	_banner_tween.chain().tween_interval(1.25)
	_banner_tween.tween_property(_gimmick_banner, "modulate:a", 0.0, 0.35)
	_banner_tween.tween_callback(func(): _gimmick_banner.visible = false)


# --- Signal Handlers ---

func _on_hp_changed(side: String, _uid: String, cur_hp: int, max_hp: int) -> void:
	update_hp(side, cur_hp, max_hp)


func _on_turn_started(turn_number: int) -> void:
	if _turn_label != null:
		_turn_label.text = "TURN %d" % turn_number


func _on_gimmick_triggered(gimmick_id: String, _side: String, creature: Dictionary) -> void:
	show_gimmick_banner(gimmick_id, "", CreatrezUITheme.get_creature_display_name(creature).to_upper())


# --- UI Construction ---

func _build_ui() -> void:
	for child in get_children():
		child.queue_free()

	# ENEMY PLATE (top-left)
	_enemy_plate = _build_hp_plate(true)
	_enemy_plate.position = Vector2(28, 22)
	add_child(_enemy_plate)

	# TURN PILL (top-right)
	var turn_pill := PanelContainer.new()
	turn_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	turn_pill.offset_right = -28
	turn_pill.offset_left = -150
	turn_pill.offset_top = 22
	turn_pill.offset_bottom = 56
	turn_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	turn_pill.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.16, 0.9), CreatrezUITheme.ACCENT_GOLD, -0.14, 4, 8, 0.35, 14, 5)
	)
	_turn_label = Label.new()
	_turn_label.text = "TURN 1"
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_label.add_theme_font_size_override("font_size", 13)
	_turn_label.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	turn_pill.add_child(_turn_label)
	add_child(turn_pill)

	# PLAYER PLATE (mid-right above bottom command dock)
	_player_plate = _build_hp_plate(false)
	_player_plate.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_player_plate.offset_right = -28
	_player_plate.offset_left = -388
	_player_plate.offset_bottom = -208
	_player_plate.offset_top = -306
	add_child(_player_plate)

	# BOTTOM COMMAND DOCK (compact height for clear stadium pitch view, zero row clipping)
	var dock := PanelContainer.new()
	dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_left = 18
	dock.offset_right = -18
	dock.offset_top = -198
	dock.offset_bottom = -10
	dock.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.04, 0.07, 0.14, 0.92), CreatrezUITheme.ACCENT_CYAN, 0.0, 4, 14, 0.55, 12, 8)
	)
	add_child(dock)

	var dock_hb := HBoxContainer.new()
	dock_hb.add_theme_constant_override("separation", 14)
	dock.add_child(dock_hb)

	# Left: Battle Log
	var log_panel := PanelContainer.new()
	log_panel.custom_minimum_size = Vector2(310, 0)
	log_panel.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.06, 0.10, 0.19, 0.9), CreatrezUITheme.BORDER_SUBTLE, 0.0, 3, 10, 0.25, 12, 8)
	)
	var log_vb := VBoxContainer.new()
	var log_hdr := Label.new()
	log_hdr.text = "BATTLE LOG"
	log_hdr.add_theme_font_size_override("font_size", 10)
	log_hdr.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
	log_vb.add_child(log_hdr)
	_log_label = RichTextLabel.new()
	_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_label.scroll_active = false
	_log_label.add_theme_font_size_override("normal_font_size", 13)
	_log_label.add_theme_color_override("default_color", CreatrezUITheme.TEXT_WHITE)
	log_vb.add_child(_log_label)
	log_panel.add_child(log_vb)
	dock_hb.add_child(log_panel)

	# Center: Gimmick Toggles + 2x2 Move Grid
	var center_vb := VBoxContainer.new()
	center_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vb.add_theme_constant_override("separation", 8)
	dock_hb.add_child(center_vb)

	var gimmick_row := HBoxContainer.new()
	gimmick_row.add_theme_constant_override("separation", 10)
	center_vb.add_child(gimmick_row)

	_btn_mega = Button.new()
	_btn_mega.text = "MEGA"
	_btn_mega.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mega.custom_minimum_size = Vector2(0, 38)
	_btn_mega.expand_icon = true
	_btn_mega.add_theme_constant_override("icon_max_width", 26)
	_btn_mega.pressed.connect(func(): _toggle_gimmick("mega"))
	gimmick_row.add_child(_btn_mega)

	_btn_zmove = Button.new()
	_btn_zmove.text = "Z-MOVE"
	_btn_zmove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_zmove.custom_minimum_size = Vector2(0, 38)
	_btn_zmove.expand_icon = true
	_btn_zmove.add_theme_constant_override("icon_max_width", 26)
	_btn_zmove.pressed.connect(func(): _toggle_gimmick("z_move"))
	gimmick_row.add_child(_btn_zmove)

	_btn_dynamax = Button.new()
	_btn_dynamax.text = "DYNAMAX"
	_btn_dynamax.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_dynamax.custom_minimum_size = Vector2(0, 38)
	_btn_dynamax.expand_icon = true
	_btn_dynamax.add_theme_constant_override("icon_max_width", 26)
	_btn_dynamax.pressed.connect(func(): _toggle_gimmick("dynamax"))
	gimmick_row.add_child(_btn_dynamax)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	center_vb.add_child(grid)

	_move_buttons.clear()
	for i in range(4):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.text = "—"
		btn.disabled = true
		var idx := i
		btn.pressed.connect(func(): _on_move_pressed(idx))
		CreatrezUITheme.style_button(btn, CreatrezUITheme.BORDER_SUBTLE, Color("#0f172a"), 0.08, 13)
		grid.add_child(btn)
		_move_buttons.append(btn)

	# Right: QUICK ORB / BAG / PARTY / RUN
	var act_vb := VBoxContainer.new()
	act_vb.custom_minimum_size = Vector2(154, 0)
	act_vb.add_theme_constant_override("separation", 6)
	dock_hb.add_child(act_vb)

	_btn_quick_orb = Button.new()
	_btn_quick_orb.text = "ORB"
	_btn_quick_orb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_btn_quick_orb.expand_icon = true
	_btn_quick_orb.add_theme_constant_override("icon_max_width", 22)
	CreatrezUITheme.style_button(_btn_quick_orb, CreatrezUITheme.ACCENT_CYAN, Color("#0f172a"), 0.10, 12)
	_btn_quick_orb.pressed.connect(func():
		if not _actions_enabled or not _can_catch or _quick_orb_id.is_empty():
			return
		_close_drawer()
		item_selected.emit(_quick_orb_id)
	)
	act_vb.add_child(_btn_quick_orb)

	_btn_bag = Button.new()
	_btn_bag.text = "BAG"
	var bag_icon := CreatrezUITheme.load_art("icon_bag_orb")
	if bag_icon != null:
		_btn_bag.icon = bag_icon
		_btn_bag.expand_icon = true
		_btn_bag.add_theme_constant_override("icon_max_width", 22)
	_btn_bag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	CreatrezUITheme.style_button(_btn_bag, CreatrezUITheme.ACCENT_GOLD, Color("#0f172a"), 0.10, 13)
	_btn_bag.pressed.connect(_open_bag_drawer)
	act_vb.add_child(_btn_bag)

	_btn_party = Button.new()
	_btn_party.text = "PARTY"
	_btn_party.size_flags_vertical = Control.SIZE_EXPAND_FILL
	CreatrezUITheme.style_button(_btn_party, CreatrezUITheme.ACCENT_EMERALD, Color("#0f172a"), 0.10, 13)
	_btn_party.pressed.connect(_open_party_drawer)
	act_vb.add_child(_btn_party)

	_btn_run = Button.new()
	_btn_run.text = "RUN"
	_btn_run.size_flags_vertical = Control.SIZE_EXPAND_FILL
	CreatrezUITheme.style_button(_btn_run, CreatrezUITheme.ACCENT_CORAL, Color("#0f172a"), 0.10, 13)
	_btn_run.pressed.connect(func():
		_close_drawer()
		run_selected.emit()
	)
	act_vb.add_child(_btn_run)

	_refresh_gimmick_buttons()
	_refresh_quick_orb_button()

	# Drawer Overlay (Bag / Party)
	_drawer_overlay = PanelContainer.new()
	_drawer_overlay.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_drawer_overlay.offset_right = -24
	_drawer_overlay.offset_left = -384
	_drawer_overlay.offset_bottom = -208
	_drawer_overlay.offset_top = -518
	_drawer_overlay.visible = false
	_drawer_overlay.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.17, 0.96), CreatrezUITheme.ACCENT_GOLD, 0.0, 5, 14, 0.6, 14, 12)
	)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 8)
	var dhdr := HBoxContainer.new()
	_drawer_title = Label.new()
	_drawer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_title.add_theme_font_size_override("font_size", 15)
	_drawer_title.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	dhdr.add_child(_drawer_title)
	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(34, 28)
	CreatrezUITheme.style_button(close_btn, CreatrezUITheme.ACCENT_CORAL, Color("#0f172a"), 0.0, 12)
	close_btn.pressed.connect(_close_drawer)
	dhdr.add_child(close_btn)
	dvb.add_child(dhdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_drawer_list = VBoxContainer.new()
	_drawer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_drawer_list)
	dvb.add_child(scroll)
	_drawer_overlay.add_child(dvb)
	add_child(_drawer_overlay)

	# Floating damage popup layer
	_popup_layer = Control.new()
	_popup_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_popup_layer)

	# Cinematic Gimmick Banner Overlay
	_gimmick_banner = CenterContainer.new()
	_gimmick_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gimmick_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gimmick_banner.visible = false
	_gimmick_banner_bg = PanelContainer.new()
	_gimmick_banner_bg.custom_minimum_size = Vector2(680, 102)
	var bhb := HBoxContainer.new()
	bhb.alignment = BoxContainer.ALIGNMENT_CENTER
	bhb.add_theme_constant_override("separation", 20)
	_gimmick_banner_icon = TextureRect.new()
	_gimmick_banner_icon.custom_minimum_size = Vector2(68, 68)
	_gimmick_banner_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gimmick_banner_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gimmick_banner_icon.visible = false
	bhb.add_child(_gimmick_banner_icon)
	var bvb := VBoxContainer.new()
	bvb.alignment = BoxContainer.ALIGNMENT_CENTER
	_gimmick_banner_title = Label.new()
	_gimmick_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gimmick_banner_title.add_theme_font_size_override("font_size", 36)
	_gimmick_banner_title.add_theme_color_override("font_outline_color", Color("#020617"))
	_gimmick_banner_title.add_theme_constant_override("outline_size", 8)
	bvb.add_child(_gimmick_banner_title)
	_gimmick_banner_sub = Label.new()
	_gimmick_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gimmick_banner_sub.add_theme_font_size_override("font_size", 14)
	_gimmick_banner_sub.add_theme_color_override("font_color", Color.WHITE)
	bvb.add_child(_gimmick_banner_sub)
	bhb.add_child(bvb)
	_gimmick_banner_bg.add_child(bhb)
	_gimmick_banner.add_child(_gimmick_banner_bg)
	add_child(_gimmick_banner)


func _build_hp_plate(is_enemy: bool) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.custom_minimum_size = Vector2(368, 94)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var accent := CreatrezUITheme.ACCENT_CORAL if is_enemy else CreatrezUITheme.ACCENT_CYAN
	var skew := 0.10 if is_enemy else -0.10
	plate.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.16, 0.90), accent, skew, 5, 12, 0.45, 12, 8)
	)
	var outer_hb := HBoxContainer.new()
	outer_hb.add_theme_constant_override("separation", 10)
	outer_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_child(outer_hb)

	var portrait_holder := HBoxContainer.new()
	portrait_holder.custom_minimum_size = Vector2(54, 54)
	portrait_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_hb.add_child(portrait_holder)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 5)
	outer_hb.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var name_lbl := Label.new()
	name_lbl.text = "—"
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	top.add_child(name_lbl)

	var status_holder := HBoxContainer.new()
	top.add_child(status_holder)

	var lv_lbl := Label.new()
	lv_lbl.text = "Lv.1"
	lv_lbl.add_theme_font_size_override("font_size", 14)
	lv_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	top.add_child(lv_lbl)
	vb.add_child(top)

	var bar := ProgressBar.new()
	bar.max_value = 100
	bar.value = 100
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	var styles := CreatrezUITheme.make_hp_bar_styles(1.0)
	bar.add_theme_stylebox_override("background", styles[0])
	bar.add_theme_stylebox_override("fill", styles[1])
	vb.add_child(bar)

	var bot := HBoxContainer.new()
	bot.add_theme_constant_override("separation", 6)
	var types_row := HBoxContainer.new()
	types_row.add_theme_constant_override("separation", 4)
	types_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot.add_child(types_row)

	var gimmick_row := HBoxContainer.new()
	gimmick_row.add_theme_constant_override("separation", 4)
	bot.add_child(gimmick_row)

	var hp_txt: Label = null
	if not is_enemy:
		hp_txt = Label.new()
		hp_txt.text = "100 / 100 HP"
		hp_txt.add_theme_font_size_override("font_size", 12)
		hp_txt.add_theme_color_override("font_color", CreatrezUITheme.TEXT_WHITE)
		bot.add_child(hp_txt)
	vb.add_child(bot)

	if is_enemy:
		_enemy_portrait_holder = portrait_holder
		_enemy_name = name_lbl
		_enemy_level = lv_lbl
		_enemy_types_row = types_row
		_enemy_status_holder = status_holder
		_enemy_hp_bar = bar
		_enemy_gimmick_row = gimmick_row
	else:
		_player_portrait_holder = portrait_holder
		_player_name = name_lbl
		_player_level = lv_lbl
		_player_types_row = types_row
		_player_status_holder = status_holder
		_player_hp_bar = bar
		_player_hp_text = hp_txt
		_player_gimmick_row = gimmick_row

	return plate


func _refresh_plate(is_enemy: bool, creature: Dictionary) -> void:
	var portrait_holder := _enemy_portrait_holder if is_enemy else _player_portrait_holder
	var name_lbl := _enemy_name if is_enemy else _player_name
	var lv_lbl := _enemy_level if is_enemy else _player_level
	var types_row := _enemy_types_row if is_enemy else _player_types_row
	var status_holder := _enemy_status_holder if is_enemy else _player_status_holder
	var gimmick_row := _enemy_gimmick_row if is_enemy else _player_gimmick_row

	if portrait_holder != null:
		for c in portrait_holder.get_children():
			c.queue_free()
		var sp_id := str(creature.get("species_id", ""))
		if not sp_id.is_empty():
			portrait_holder.add_child(CreatrezUITheme.create_portrait_widget(sp_id, Vector2(54, 54)))

	name_lbl.text = CreatrezUITheme.get_creature_display_name(creature)
	lv_lbl.text = "Lv.%d" % int(creature.get("level", 1))

	for c in types_row.get_children():
		c.queue_free()
	var types: Array = creature.get("types", [])
	for t in types:
		types_row.add_child(CreatrezUITheme.make_type_chip(str(t), true))

	for c in status_holder.get_children():
		c.queue_free()
	var status := str(creature.get("status", ""))
	if not status.is_empty():
		status_holder.add_child(CreatrezUITheme.make_status_pill(status))

	for c in gimmick_row.get_children():
		c.queue_free()
	if bool(creature.get("is_mega", false)):
		var m := Label.new()
		m.text = "◈MEGA"
		m.add_theme_font_size_override("font_size", 10)
		m.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
		gimmick_row.add_child(m)
	if bool(creature.get("is_dynamax", false)):
		var turns := int(creature.get("dynamax_turns", 3))
		var pips := ""
		for i in range(3):
			pips += "●" if i < turns else "○"
		var d := Label.new()
		d.text = "★%s" % pips
		d.add_theme_font_size_override("font_size", 11)
		d.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_DYNAMAX)
		gimmick_row.add_child(d)

	update_hp(
		"enemy" if is_enemy else "player",
		int(creature.get("current_hp", 0)),
		int(creature.get("max_hp", 1))
	)


func _toggle_gimmick(kind: String) -> void:
	if not _actions_enabled:
		return
	match kind:
		"mega":
			if not _can_mega:
				return
			_use_mega = not _use_mega
			if _use_mega:
				_use_z_move = false
				_use_dynamax = false
		"z_move":
			if not _can_z_move:
				return
			_use_z_move = not _use_z_move
			if _use_z_move:
				_use_mega = false
				_use_dynamax = false
		"dynamax":
			if not _can_dynamax:
				return
			_use_dynamax = not _use_dynamax
			if _use_dynamax:
				_use_mega = false
				_use_z_move = false
	_refresh_gimmick_buttons()
	set_moves(
		_player_creature.get("moves", []),
		_enemy_types,
		_use_z_move,
		_use_dynamax or bool(_player_creature.get("is_dynamax", false))
	)


func _refresh_gimmick_buttons() -> void:
	_style_gimmick_btn(_btn_mega, _can_mega, _use_mega, CreatrezUITheme.ACCENT_CYAN, "MEGA", "icon_mega_watch")
	_style_gimmick_btn(_btn_zmove, _can_z_move, _use_z_move, CreatrezUITheme.ACCENT_GOLD, "Z-MOVE", "icon_z_ring")
	_style_gimmick_btn(_btn_dynamax, _can_dynamax, _use_dynamax, CreatrezUITheme.ACCENT_DYNAMAX, "DYNAMAX", "icon_dynamax_band")


func _refresh_quick_orb_button() -> void:
	if _btn_quick_orb == null:
		return
	if not _can_catch:
		_btn_quick_orb.visible = false
		_quick_orb_id = ""
		return
	var items: Dictionary = _bag_items if not _bag_items.is_empty() else GameState.inventory
	var aliases := {"pokeball": "aero_ball", "great_ball": "great_orb", "ultra_ball": "ultra_orb"}
	var counts: Dictionary = {}
	for raw_id in items.keys():
		var q := int(items[raw_id])
		if q <= 0:
			continue
		var norm := str(aliases.get(str(raw_id), str(raw_id)))
		counts[norm] = int(counts.get(norm, 0)) + q
	var preferred: Array[String] = ["aero_ball", "great_orb", "ultra_orb", "den_orb", "dusk_orb", "master_crown"]
	var chosen := ""
	var chosen_qty := 0
	for oid in preferred:
		var c := int(counts.get(oid, 0))
		if c > 0:
			chosen = oid
			chosen_qty = c
			break
	if chosen.is_empty():
		_btn_quick_orb.visible = false
		_quick_orb_id = ""
		return
	_quick_orb_id = chosen
	_btn_quick_orb.visible = true
	_btn_quick_orb.disabled = not _actions_enabled
	var def := CreatrezItems.get_item(chosen)
	var short_name := str(def.get("name", "ORB")).replace(" Ball", "").replace(" Orb", "").to_upper()
	_btn_quick_orb.text = "%s ×%d" % [short_name, chosen_qty]
	_btn_quick_orb.tooltip_text = "Quick-throw %s (1 click)" % str(def.get("name", chosen))
	var icon_tex := CreatrezUITheme.load_orb_icon(chosen)
	if icon_tex != null:
		_btn_quick_orb.icon = icon_tex
	var col := Color.from_string(str(def.get("color", "#06b6d4")), CreatrezUITheme.ACCENT_CYAN)
	CreatrezUITheme.style_button(_btn_quick_orb, col, Color("#0f172a"), 0.10, 12)


func _style_move_button(btn: Button, type_col: Color) -> void:
	var base_bg := type_col.darkened(0.45)
	base_bg.a = 0.96
	var border_col := type_col.lightened(0.18)
	CreatrezUITheme.style_button(btn, border_col, base_bg, 0.08, 13)
	# Ensure crisp high-contrast white text with dark outline on every type color
	btn.add_theme_color_override("font_color", Color("#F8FAFC"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", Color("#0F172A"))
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.80, 0.88, 0.65))
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.92))
	btn.add_theme_constant_override("outline_size", 3)


func _style_gimmick_btn(btn: Button, available: bool, active: bool, accent: Color, base_label: String, icon_name: String = "") -> void:
	btn.disabled = (not available) or (not _actions_enabled)
	var itex := CreatrezUITheme.load_art(icon_name) if not icon_name.is_empty() else null
	if itex != null:
		btn.icon = itex
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 26)
	if not available:
		btn.text = base_label
		btn.tooltip_text = "LOCKED — progress further in the story to unlock %s." % base_label
		var locked_bg := Color("#1E293B")
		var locked_border := Color("#334155")
		CreatrezUITheme.style_button(btn, locked_border, locked_bg, 0.12, 12)
		btn.add_theme_color_override("font_color", Color("#64748B"))
		btn.add_theme_color_override("font_disabled_color", Color("#64748B"))
		btn.add_theme_color_override("icon_disabled_color", Color(0.32, 0.37, 0.45, 0.45))
		btn.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.6))
		btn.add_theme_constant_override("outline_size", 2)
		return

	btn.text = ("%s [ON]" % base_label) if active else base_label
	btn.tooltip_text = "Click to toggle %s for this turn!" % base_label
	var bg := accent if active else Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.22, 0.95)
	var border := Color.WHITE if active else accent.lightened(0.15)
	CreatrezUITheme.style_button(btn, border, bg, 0.12, 12)
	btn.add_theme_color_override("icon_normal_color", Color.WHITE)
	btn.add_theme_color_override("icon_hover_color", Color.WHITE)
	btn.add_theme_color_override("icon_pressed_color", Color.WHITE)
	btn.add_theme_color_override("icon_disabled_color", Color(0.85, 0.88, 0.92, 0.7))
	if active:
		btn.add_theme_color_override("font_color", Color("#0F172A"))
		btn.add_theme_color_override("font_outline_color", Color(1.0, 1.0, 1.0, 0.3))
		btn.add_theme_constant_override("outline_size", 1)
	else:
		btn.add_theme_color_override("font_color", Color("#F8FAFC"))
		btn.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.9))
		btn.add_theme_constant_override("outline_size", 2)


func _on_move_pressed(idx: int) -> void:
	if not _actions_enabled or idx >= _move_meta.size():
		return
	var meta: Dictionary = _move_meta[idx]
	if meta.is_empty():
		return
	_close_drawer()
	var m_id := str(meta.get("id", ""))
	move_selected.emit(idx, m_id, _use_mega, _use_z_move, _use_dynamax)


func _open_bag_drawer() -> void:
	if not _actions_enabled:
		return
	_drawer_title.text = "BAG — ORBS & ITEMS"
	for c in _drawer_list.get_children():
		c.queue_free()
	var items: Dictionary = _bag_items if not _bag_items.is_empty() else GameState.inventory
	var orb_aliases := {
		"pokeball": "aero_ball",
		"great_ball": "great_orb",
		"ultra_ball": "ultra_orb",
	}
	var normalized: Dictionary = {}
	for raw_id in items.keys():
		var qty := int(items[raw_id])
		if qty <= 0:
			continue
		var key_str := str(raw_id)
		var norm_id := str(orb_aliases.get(key_str, key_str))
		normalized[norm_id] = int(normalized.get(norm_id, 0)) + qty

	var shown := 0
	for item_id in normalized.keys():
		var qty := int(normalized[item_id])
		if qty <= 0:
			continue
		var def := CreatrezItems.get_item(str(item_id))
		var cat := str(def.get("category", ""))
		if cat != "orb" and cat != "healing" and cat != "battle":
			continue
		var b := Button.new()
		var blocked_orb: bool = (cat == "orb" and not _can_catch)
		b.text = "%s  ×%d" % [str(def.get("name", item_id)), qty]
		if blocked_orb:
			b.disabled = true
			b.tooltip_text = "Cannot catch another Trainer's creature!"
		else:
			b.tooltip_text = str(def.get("description", ""))
		var i_tex := CreatrezUITheme.load_item_icon(str(item_id), cat)
		if i_tex != null:
			b.icon = i_tex
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 24)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 38)
		var col := Color.from_string(str(def.get("color", "#06b6d4")), CreatrezUITheme.ACCENT_CYAN)
		CreatrezUITheme.style_button(b, CreatrezUITheme.BORDER_SUBTLE if blocked_orb else col, Color("#0f172a"), 0.06, 13)
		var id_str := str(item_id)
		b.pressed.connect(func():
			_close_drawer()
			item_selected.emit(id_str)
		)
		_drawer_list.add_child(b)
		shown += 1

	if shown == 0:
		var empty := Label.new()
		empty.text = "No usable battle items."
		empty.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
		_drawer_list.add_child(empty)

	_drawer_overlay.visible = true


func _open_party_drawer() -> void:
	if not _actions_enabled:
		return
	_drawer_title.text = "SWITCH CREATURE"
	for c in _drawer_list.get_children():
		c.queue_free()
	var plist: Array = _party_list if not _party_list.is_empty() else GameState.party
	var active_uid := str(_player_creature.get("uid", ""))

	for i in range(plist.size()):
		var cr: Dictionary = plist[i]
		var hp := int(cr.get("current_hp", 0))
		var max_hp := int(max(1, int(cr.get("max_hp", 1))))
		var is_active := (not active_uid.is_empty()) and str(cr.get("uid", "")) == active_uid
		var b := Button.new()
		b.text = "%s Lv.%d  —  %d/%d HP%s" % [
			CreatrezUITheme.get_creature_display_name(cr),
			int(cr.get("level", 1)),
			hp,
			max_hp,
			"  (ACTIVE)" if is_active else ("  (FAINTED)" if hp <= 0 else ""),
		]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 42)
		b.disabled = is_active or hp <= 0
		var accent := CreatrezUITheme.ACCENT_GOLD if is_active else CreatrezUITheme.ACCENT_EMERALD
		CreatrezUITheme.style_button(b, accent, Color("#0f172a"), 0.06, 13)
		var idx := i
		b.pressed.connect(func():
			_close_drawer()
			switch_selected.emit(idx)
		)
		_drawer_list.add_child(b)

	_drawer_overlay.visible = true


func _close_drawer() -> void:
	if _drawer_overlay != null:
		_drawer_overlay.visible = false
