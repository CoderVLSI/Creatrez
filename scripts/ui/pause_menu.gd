extends Control
## Tabbed Stadium Pause Menu for Creatrez.
## Tabs: Party (stats, held Mega Stone/Z-Crystal, heal/swap/PC), PC Box, Bag,
## CreaturedEx (Dex with seen/caught counts & portraits), Badges & Story, Save & Title.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")
const CreatrezSpecies := preload("res://scripts/data/species.gd")
const CreatrezMoves := preload("res://scripts/data/moves.gd")
const CreatrezItems := preload("res://scripts/data/items.gd")
const CreatrezStory := preload("res://scripts/data/story_data.gd")

signal closed()
signal return_to_title_requested()

var _tab_buttons: Dictionary = {}
var _content_container: Control
var _status_toast: Label
var _current_tab: String = "party"
var _selected_party_idx: int = 0
var _dex_filter: String = "all"
var _is_open: bool = false


func _ready() -> void:
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	visible = false


func open_menu(initial_tab: String = "party") -> void:
	_is_open = true
	visible = true
	_switch_tab(initial_tab)
	if EventBus != null:
		EventBus.menu_opened.emit("pause_menu")


func close_menu() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	closed.emit()
	if EventBus != null:
		EventBus.menu_closed.emit("pause_menu")


func is_open() -> bool:
	return _is_open


func refresh_current_tab() -> void:
	if _is_open:
		_switch_tab(_current_tab)


func _show_status(msg: String, color: Color = CreatrezUITheme.ACCENT_EMERALD) -> void:
	if _status_toast == null:
		return
	_status_toast.text = msg
	_status_toast.add_theme_color_override("font_color", color)


func _build_ui() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.09, 0.78)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.16, 0.96), CreatrezUITheme.ACCENT_CYAN, 0.0, 5, 16, 0.65, 22, 18)
	)
	margin.add_child(frame)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 14)
	frame.add_child(root_vb)

	# Header Row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "STADIUM MENU"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	hdr.add_child(title)

	_status_toast = Label.new()
	_status_toast.text = ""
	_status_toast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_toast.add_theme_font_size_override("font_size", 13)
	hdr.add_child(_status_toast)

	var close_btn := Button.new()
	close_btn.text = "CLOSE (ESC)"
	close_btn.custom_minimum_size = Vector2(130, 36)
	CreatrezUITheme.style_button(close_btn, CreatrezUITheme.ACCENT_CORAL, Color("#0f172a"), 0.12, 13)
	close_btn.pressed.connect(close_menu)
	hdr.add_child(close_btn)
	root_vb.add_child(hdr)

	# Tab Bar
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 8)
	root_vb.add_child(tab_bar)

	_tab_buttons.clear()
	var tabs := [
		["party", "PARTY"],
		["pc", "PC BOX"],
		["bag", "BAG"],
		["dex", "CREATUREDEX"],
		["trainer", "TRAINER CARD"],
		["badges", "BADGES & STORY"],
		["system", "SAVE & TITLE"],
	]
	for t in tabs:
		var tid := str(t[0])
		var btn := Button.new()
		btn.text = str(t[1])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 38)
		btn.pressed.connect(func(): _switch_tab(tid))
		tab_bar.add_child(btn)
		_tab_buttons[tid] = btn

	# Main Content Area
	_content_container = PanelContainer.new()
	_content_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_container.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.07, 0.11, 0.20, 0.85), CreatrezUITheme.BORDER_SUBTLE, 0.0, 2, 12, 0.25, 16, 14)
	)
	root_vb.add_child(_content_container)


func _switch_tab(tab_id: String) -> void:
	_current_tab = tab_id
	for tid in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tid]
		var active: bool = (str(tid) == tab_id)
		var accent := CreatrezUITheme.ACCENT_GOLD if active else CreatrezUITheme.ACCENT_CYAN
		var bg := Color(0.14, 0.21, 0.34, 0.98) if active else Color("#0f172a")
		CreatrezUITheme.style_button(btn, accent, bg, 0.10, 11)

	for c in _content_container.get_children():
		c.queue_free()

	match tab_id:
		"party":
			_render_party_tab()
		"pc":
			_render_pc_tab()
		"bag":
			_render_bag_tab()
		"dex":
			_render_dex_tab()
		"trainer":
			_render_trainer_card_tab()
		"badges":
			_render_badges_tab()
		"system":
			_render_system_tab()


# --- TAB: PARTY ---

func _render_party_tab() -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	_content_container.add_child(hb)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(360, 0)
	left.add_theme_constant_override("separation", 8)
	hb.add_child(left)

	if GameState.party.is_empty():
		var empty := Label.new()
		empty.text = "No creatures in your party yet.\nMeet Professor Alder to choose your partner!"
		empty.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
		left.add_child(empty)
		return

	_selected_party_idx = clamp(_selected_party_idx, 0, GameState.party.size() - 1)
	for i in range(GameState.party.size()):
		var cr: Dictionary = GameState.party[i]
		var is_sel := (i == _selected_party_idx)
		var btn := Button.new()
		var hp := int(cr.get("current_hp", 0))
		var max_hp := int(max(1, int(cr.get("max_hp", 1))))
		btn.text = "%d. %s  Lv.%d   [%d/%d HP]" % [
			i + 1,
			CreatrezUITheme.get_creature_display_name(cr),
			int(cr.get("level", 1)),
			hp,
			max_hp,
		]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 52)
		var accent := CreatrezUITheme.ACCENT_GOLD if is_sel else (CreatrezUITheme.HP_RED if hp <= 0 else CreatrezUITheme.ACCENT_CYAN)
		CreatrezUITheme.style_button(btn, accent, Color(0.11, 0.16, 0.28) if is_sel else Color("#0f172a"), 0.08, 14)
		var idx := i
		btn.pressed.connect(func():
			_selected_party_idx = idx
			_render_party_tab() if false else _switch_tab("party")
		)
		left.add_child(btn)

	# Right: Selected creature inspector
	var sel: Dictionary = GameState.party[_selected_party_idx]
	var sp_id := str(sel.get("species_id", ""))
	var sp := CreatrezSpecies.get_species(sp_id)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	hb.add_child(right)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 16)
	top_hb.add_child(CreatrezUITheme.create_portrait_widget(sp_id, Vector2(96, 96)))

	var info_vb := VBoxContainer.new()
	info_vb.add_theme_constant_override("separation", 4)
	var name_lbl := Label.new()
	name_lbl.text = "%s  (Lv.%d)" % [CreatrezUITheme.get_creature_display_name(sel).to_upper(), int(sel.get("level", 1))]
	name_lbl.add_theme_font_size_override("font_size", 22)
	info_vb.add_child(name_lbl)

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 6)
	for t in sel.get("types", []):
		t_row.add_child(CreatrezUITheme.make_type_chip(str(t), false))
	var st := str(sel.get("status", ""))
	if not st.is_empty():
		t_row.add_child(CreatrezUITheme.make_status_pill(st))
	info_vb.add_child(t_row)

	var held_id := str(sel.get("held_item", ""))
	var held_lbl := Label.new()
	if not held_id.is_empty():
		var hdef := CreatrezItems.get_item(held_id)
		var tag := ""
		match str(hdef.get("category", "")):
			"mega_stone": tag = " [MEGA STONE]"
			"z_crystal": tag = " [Z-CRYSTAL]"
		held_lbl.text = "Held Item: %s%s" % [str(hdef.get("name", held_id)), tag]
		held_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	else:
		held_lbl.text = "Held Item: None"
		held_lbl.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
	held_lbl.add_theme_font_size_override("font_size", 13)
	info_vb.add_child(held_lbl)

	var abil_lbl := Label.new()
	abil_lbl.text = "Ability: %s" % str(sp.get("ability", "Unknown"))
	abil_lbl.add_theme_font_size_override("font_size", 12)
	abil_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
	info_vb.add_child(abil_lbl)
	top_hb.add_child(info_vb)
	right.add_child(top_hb)

	# Stats readout
	var stats: Dictionary = sel.get("stats", {})
	var sgrid := GridContainer.new()
	sgrid.columns = 3
	sgrid.add_theme_constant_override("h_separation", 18)
	sgrid.add_theme_constant_override("v_separation", 6)
	for pair in [["hp", "HP"], ["atk", "ATK"], ["def", "DEF"], ["spa", "SPA"], ["spd", "SPD"], ["spe", "SPE"]]:
		var sl := Label.new()
		sl.text = "%s: %d" % [str(pair[1]), int(stats.get(pair[0], 0))]
		sl.add_theme_font_size_override("font_size", 14)
		sgrid.add_child(sl)
	right.add_child(sgrid)

	# Moves
	var m_hdr := Label.new()
	m_hdr.text = "MOVES"
	m_hdr.add_theme_font_size_override("font_size", 12)
	m_hdr.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	right.add_child(m_hdr)

	var m_grid := GridContainer.new()
	m_grid.columns = 2
	m_grid.add_theme_constant_override("h_separation", 10)
	m_grid.add_theme_constant_override("v_separation", 6)
	for m in sel.get("moves", []):
		var m_id := str(m.get("id", "")) if m is Dictionary else str(m)
		var m_def := CreatrezMoves.get_move(m_id)
		var pp := int(m.get("pp", 0)) if m is Dictionary else 0
		var mpp := int(m.get("max_pp", 0)) if m is Dictionary else 0
		var mc := PanelContainer.new()
		var tcol := CreatrezUITheme.get_type_color(str(m_def.get("type", "Normal")))
		mc.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(Color(tcol.r * 0.2, tcol.g * 0.2, tcol.b * 0.2, 0.9), tcol, 0.08, 4, 8, 0.2, 10, 6)
		)
		var ml := Label.new()
		ml.text = "%s  (%d/%d PP)" % [str(m_def.get("name", m_id)), pp, mpp]
		ml.add_theme_font_size_override("font_size", 12)
		mc.add_child(ml)
		m_grid.add_child(mc)
	right.add_child(m_grid)

	# Quick actions (Heal with item, Swap, Send to PC)
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	if GameState.party.size() > 1:
		var up_btn := Button.new()
		up_btn.text = "MOVE UP"
		up_btn.disabled = (_selected_party_idx == 0)
		CreatrezUITheme.style_button(up_btn, CreatrezUITheme.ACCENT_CYAN, Color("#0f172a"), 0.08, 12)
		up_btn.pressed.connect(func():
			GameState.swap_party_slots(_selected_party_idx, _selected_party_idx - 1)
			_selected_party_idx -= 1
			_switch_tab("party")
		)
		act_row.add_child(up_btn)

		var pc_btn := Button.new()
		pc_btn.text = "SEND TO PC"
		CreatrezUITheme.style_button(pc_btn, CreatrezUITheme.ACCENT_VIOLET, Color("#0f172a"), 0.08, 12)
		pc_btn.pressed.connect(func():
			if GameState.move_party_to_pc(_selected_party_idx):
				_show_status("Moved creature to PC Box.")
				_selected_party_idx = max(0, _selected_party_idx - 1)
				_switch_tab("party")
		)
		act_row.add_child(pc_btn)

	for heal_id in ["potion", "super_potion", "hyper_potion", "max_potion", "revive", "full_heal"]:
		if GameState.has_item(heal_id):
			var hdef := CreatrezItems.get_item(heal_id)
			var hbtn := Button.new()
			hbtn.text = "USE %s (%d)" % [str(hdef.get("name", heal_id)).to_upper(), GameState.get_item_count(heal_id)]
			CreatrezUITheme.style_button(hbtn, CreatrezUITheme.ACCENT_EMERALD, Color("#0f172a"), 0.08, 11)
			var hid: String = str(heal_id)
			hbtn.pressed.connect(func(): _use_healing_item_on_selected(hid))
			act_row.add_child(hbtn)
			break
	right.add_child(act_row)


func _use_healing_item_on_selected(item_id: String) -> void:
	if _selected_party_idx < 0 or _selected_party_idx >= GameState.party.size():
		return
	var cr: Dictionary = GameState.party[_selected_party_idx]
	var def := CreatrezItems.get_item(item_id)
	var cur := int(cr.get("current_hp", 0))
	var max_hp := int(max(1, int(cr.get("max_hp", 1))))
	var changed := false

	if bool(def.get("revive", false)) and cur <= 0:
		var pct := float(def.get("heal_percent", 0.5))
		cr["current_hp"] = int(max(1, round(max_hp * pct)))
		cr["status"] = ""
		changed = true
	elif bool(def.get("cure_status", false)) and not str(cr.get("status", "")).is_empty():
		cr["status"] = ""
		changed = true
	elif cur > 0 and cur < max_hp:
		if def.has("heal_percent"):
			cr["current_hp"] = max_hp
		else:
			cr["current_hp"] = min(max_hp, cur + int(def.get("heal_amount", 40)))
		changed = true

	if changed:
		GameState.remove_item(item_id, 1)
		EventBus.party_changed.emit()
		_show_status("Used %s on %s!" % [str(def.get("name", item_id)), CreatrezUITheme.get_creature_display_name(cr)])
		_switch_tab("party")
	else:
		_show_status("It wouldn't have any effect.", CreatrezUITheme.ACCENT_GOLD)


# --- TAB: PC BOX ---

func _render_pc_tab() -> void:
	var scroll := ScrollContainer.new()
	_content_container.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)

	var hdr := Label.new()
	hdr.text = "PC BOX STORAGE — %d CREATURES STORED  (PARTY: %d/6)" % [GameState.pc_box.size(), GameState.party.size()]
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
	vb.add_child(hdr)

	if GameState.pc_box.is_empty():
		var empty := Label.new()
		empty.text = "Your PC Box is currently empty. Caught creatures beyond 6 go here automatically."
		empty.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
		vb.add_child(empty)
		return

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(grid)

	for i in range(GameState.pc_box.size()):
		var cr: Dictionary = GameState.pc_box[i]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(280, 96)
		card.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(Color(0.06, 0.09, 0.17, 0.94), CreatrezUITheme.ACCENT_VIOLET, 0.0, 3, 10, 0.25, 10, 8)
		)
		var chb := HBoxContainer.new()
		chb.add_theme_constant_override("separation", 10)
		chb.add_child(CreatrezUITheme.create_portrait_widget(str(cr.get("species_id", "")), Vector2(60, 60)))
		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := Label.new()
		nm.text = "%s Lv.%d" % [CreatrezUITheme.get_creature_display_name(cr), int(cr.get("level", 1))]
		nm.add_theme_font_size_override("font_size", 14)
		cvb.add_child(nm)
		var btn := Button.new()
		btn.text = "WITHDRAW"
		btn.disabled = (GameState.party.size() >= GameState.MAX_PARTY_SIZE)
		CreatrezUITheme.style_button(btn, CreatrezUITheme.ACCENT_EMERALD, Color("#0f172a"), 0.08, 11)
		var idx := i
		btn.pressed.connect(func():
			if GameState.move_pc_to_party(idx):
				_show_status("Moved creature to your party!")
				_switch_tab("pc")
		)
		cvb.add_child(btn)
		chb.add_child(cvb)
		card.add_child(chb)
		grid.add_child(card)


# --- TAB: BAG ---

func _render_bag_tab() -> void:
	var scroll := ScrollContainer.new()
	_content_container.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	scroll.add_child(vb)

	if GameState.inventory.is_empty():
		var e := Label.new()
		e.text = "Your bag is empty."
		e.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
		vb.add_child(e)
		return

	var keys := GameState.inventory.keys()
	keys.sort()
	for item_id in keys:
		var qty := int(GameState.inventory[item_id])
		if qty <= 0:
			continue
		var def := CreatrezItems.get_item(str(item_id))
		var col := Color.from_string(str(def.get("color", "#06b6d4")), CreatrezUITheme.ACCENT_CYAN)
		var row := PanelContainer.new()
		row.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(Color(0.06, 0.09, 0.17, 0.9), col, 0.0, 4, 8, 0.2, 14, 8)
		)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		var itex := CreatrezUITheme.load_item_icon(str(item_id), str(def.get("category", "")))
		if itex != null:
			var icon := TextureRect.new()
			icon.texture = itex
			icon.custom_minimum_size = Vector2(28, 28)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hb.add_child(icon)
		var name_l := Label.new()
		name_l.text = str(def.get("name", item_id))
		name_l.custom_minimum_size = Vector2(180, 0)
		name_l.add_theme_font_size_override("font_size", 15)
		name_l.add_theme_color_override("font_color", Color.WHITE)
		hb.add_child(name_l)

		var cat_l := Label.new()
		cat_l.text = str(def.get("category", "item")).replace("_", " ").to_upper()
		cat_l.custom_minimum_size = Vector2(110, 0)
		cat_l.add_theme_font_size_override("font_size", 11)
		cat_l.add_theme_color_override("font_color", col)
		hb.add_child(cat_l)

		var desc_l := Label.new()
		desc_l.text = str(def.get("description", ""))
		desc_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_l.add_theme_font_size_override("font_size", 12)
		desc_l.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
		hb.add_child(desc_l)

		var qty_l := Label.new()
		qty_l.text = "×%d" % qty
		qty_l.add_theme_font_size_override("font_size", 15)
		qty_l.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
		hb.add_child(qty_l)

		row.add_child(hb)
		vb.add_child(row)


# --- TAB: CREATUREDEX ---

func _render_dex_tab() -> void:
	var scroll := ScrollContainer.new()
	_content_container.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	scroll.add_child(vb)

	var all_sp := CreatrezSpecies.get_all_species()
	var base_list: Array = []
	for sp in all_sp:
		if not str(sp.get("id", "")).begins_with("mega_"):
			base_list.append(sp)
	base_list.sort_custom(func(a, b): return int(a.get("dex_number", 999)) < int(b.get("dex_number", 999)))

	var summary := Label.new()
	summary.text = "CROWNHOLD CREATUREDEX  —  SEEN: %d  •  CAUGHT: %d / %d" % [
		GameState.pokedex_seen.size(),
		GameState.pokedex_caught.size(),
		base_list.size(),
	]
	summary.add_theme_font_size_override("font_size", 14)
	summary.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	vb.add_child(summary)

	# Filter Chips Bar
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	for fpair in [
		["all", "ALL"],
		["caught", "CAUGHT"],
		["seen", "SEEN"],
		["mega", "MEGA"],
		["gmax", "G-MAX"],
	]:
		var fid: String = str(fpair[0])
		var active: bool = (_dex_filter == fid)
		var fbtn := Button.new()
		fbtn.text = str(fpair[1])
		fbtn.custom_minimum_size = Vector2(88, 30)
		CreatrezUITheme.style_button(
			fbtn,
			CreatrezUITheme.ACCENT_GOLD if active else CreatrezUITheme.ACCENT_CYAN,
			Color(0.14, 0.21, 0.34, 0.98) if active else Color("#0f172a"),
			0.10,
			11
		)
		fbtn.pressed.connect(func():
			_dex_filter = fid
			_switch_tab("dex")
		)
		filter_row.add_child(fbtn)
	vb.add_child(filter_row)

	var filtered_list: Array = []
	for sp in base_list:
		var sid := str(sp.get("id", ""))
		var seen := GameState.pokedex_seen.has(sid)
		var caught := GameState.pokedex_caught.has(sid)
		var mega_dict: Variant = sp.get("mega_form", {})
		var gmax_dict: Variant = sp.get("gmax_form", {})
		var has_mega: bool = (mega_dict is Dictionary and not mega_dict.is_empty())
		var has_gmax: bool = (gmax_dict is Dictionary and not gmax_dict.is_empty())
		match _dex_filter:
			"caught":
				if not caught: continue
			"seen":
				if not seen: continue
			"mega":
				if not has_mega: continue
			"gmax":
				if not has_gmax: continue
		filtered_list.append(sp)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)

	if filtered_list.is_empty():
		var empty_l := Label.new()
		empty_l.text = "No creatures match this filter yet."
		empty_l.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
		vb.add_child(empty_l)

	for sp in filtered_list:
		var sid := str(sp.get("id", ""))
		var seen := GameState.pokedex_seen.has(sid)
		var caught := GameState.pokedex_caught.has(sid)
		var border := CreatrezUITheme.ACCENT_GOLD if caught else (CreatrezUITheme.ACCENT_CYAN if seen else CreatrezUITheme.BORDER_SUBTLE)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(310, 74)
		card.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(Color(0.06, 0.09, 0.17, 0.92), border, 0.0, 3, 10, 0.2, 10, 8)
		)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		if seen or caught:
			hb.add_child(CreatrezUITheme.create_portrait_widget(sid, Vector2(52, 52)))
		else:
			var blank := PanelContainer.new()
			blank.custom_minimum_size = Vector2(52, 52)
			var ql := Label.new()
			ql.text = "?"
			ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ql.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			ql.add_theme_font_size_override("font_size", 22)
			ql.add_theme_color_override("font_color", CreatrezUITheme.TEXT_DIM)
			blank.add_child(ql)
			hb.add_child(blank)

		var ivb := VBoxContainer.new()
		ivb.add_theme_constant_override("separation", 3)
		var dnum := Label.new()
		var status_tag := "  ★ CAUGHT" if caught else ("  • SEEN" if seen else "")
		dnum.text = "#%03d  %s%s" % [int(sp.get("dex_number", 0)), str(sp.get("name", "???")) if seen else "?????", status_tag]
		dnum.add_theme_font_size_override("font_size", 13)
		dnum.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD if caught else Color.WHITE)
		ivb.add_child(dnum)
		if seen:
			var trow := HBoxContainer.new()
			trow.add_theme_constant_override("separation", 4)
			for t in sp.get("types", []):
				trow.add_child(CreatrezUITheme.make_type_chip(str(t), true))
			ivb.add_child(trow)
		hb.add_child(ivb)
		card.add_child(hb)
		grid.add_child(card)


# --- TAB: BADGES & STORY ---

func _render_badges_tab() -> void:
	var scroll := ScrollContainer.new()
	_content_container.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 14)
	scroll.add_child(vb)

	var stats_lbl := Label.new()
	stats_lbl.text = "TRAINER: %s  •  MONEY: ₽ %d  •  PLAY TIME: %s  •  BADGES: %d / 4" % [
		GameState.player_name.to_upper(),
		GameState.money,
		CreatrezUITheme.format_play_time(GameState.play_time_seconds),
		GameState.badges.size(),
	]
	stats_lbl.add_theme_font_size_override("font_size", 14)
	stats_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	vb.add_child(stats_lbl)

	var bgrid := HBoxContainer.new()
	bgrid.add_theme_constant_override("separation", 12)
	for bid in CreatrezUITheme.BADGE_ORDER:
		var earned := GameState.has_badge(bid)
		var def := CreatrezItems.get_item(bid)
		var col: Color = CreatrezUITheme.BADGE_COLORS.get(bid, CreatrezUITheme.ACCENT_GOLD)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(Color(0.06, 0.09, 0.17, 0.92), col if earned else CreatrezUITheme.BORDER_SUBTLE, 0.08, 4, 10, 0.3, 12, 10)
		)
		var cvb := VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		var btex := CreatrezUITheme.load_badge_icon(bid)
		if btex != null:
			var bcenter := CenterContainer.new()
			var bicon := TextureRect.new()
			bicon.texture = btex
			bicon.custom_minimum_size = Vector2(46, 46)
			bicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bicon.modulate = Color.WHITE if earned else Color(0.28, 0.33, 0.42, 0.42)
			bcenter.add_child(bicon)
			cvb.add_child(bcenter)
		else:
			var glyph := Label.new()
			glyph.text = "◆" if earned else "◇"
			glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			glyph.add_theme_font_size_override("font_size", 28)
			glyph.add_theme_color_override("font_color", col if earned else CreatrezUITheme.TEXT_DIM)
			cvb.add_child(glyph)
		var nm := Label.new()
		nm.text = str(def.get("name", bid))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_font_size_override("font_size", 13)
		cvb.add_child(nm)
		card.add_child(cvb)
		bgrid.add_child(card)
	vb.add_child(bgrid)

	# Gimmick Gear Icons (Mega Watch, Z-Power Ring, Dynamax Band)
	var ghdr := Label.new()
	ghdr.text = "STADIUM GEAR"
	ghdr.add_theme_font_size_override("font_size", 13)
	ghdr.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
	vb.add_child(ghdr)

	var ggrid := HBoxContainer.new()
	ggrid.add_theme_constant_override("separation", 12)
	var gdefs := [
		["mega_ring", "icon_mega_watch", "Mega Watch", "Gym 1 (Verdant)", CreatrezUITheme.ACCENT_CYAN],
		["z_ring", "icon_z_ring", "Z-Power Ring", "Gym 3 (Maelstrom)", CreatrezUITheme.ACCENT_GOLD],
		["dynamax_band", "icon_dynamax_band", "Dynamax Band", "Dynamax Den", CreatrezUITheme.ACCENT_DYNAMAX],
	]
	for gd in gdefs:
		var unlocked: bool = GameState.has_gimmick(str(gd[0]))
		var gcol: Color = gd[4]
		var gcard := PanelContainer.new()
		gcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gcard.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(
				Color(gcol.r * 0.16, gcol.g * 0.16, gcol.b * 0.16, 0.92) if unlocked else Color(0.06, 0.09, 0.17, 0.78),
				gcol if unlocked else CreatrezUITheme.BORDER_SUBTLE,
				0.08, 4, 10, 0.3, 12, 8
			)
		)
		var ghb := HBoxContainer.new()
		ghb.add_theme_constant_override("separation", 12)
		ghb.alignment = BoxContainer.ALIGNMENT_CENTER
		var gtex := CreatrezUITheme.load_art(str(gd[1]))
		if gtex != null:
			var gicon := TextureRect.new()
			gicon.texture = gtex
			gicon.custom_minimum_size = Vector2(46, 46)
			gicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			gicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			gicon.modulate = Color.WHITE if unlocked else Color(0.28, 0.33, 0.42, 0.48)
			ghb.add_child(gicon)
		var gvb := VBoxContainer.new()
		gvb.alignment = BoxContainer.ALIGNMENT_CENTER
		var gname := Label.new()
		gname.text = str(gd[2])
		gname.add_theme_font_size_override("font_size", 14)
		gname.add_theme_color_override("font_color", gcol.lightened(0.25) if unlocked else CreatrezUITheme.TEXT_MUTED)
		gvb.add_child(gname)
		var gstat := Label.new()
		gstat.text = "UNLOCKED" if unlocked else ("Locked • %s" % str(gd[3]))
		gstat.add_theme_font_size_override("font_size", 11)
		gstat.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_EMERALD if unlocked else CreatrezUITheme.TEXT_DIM)
		gvb.add_child(gstat)
		ghb.add_child(gvb)
		gcard.add_child(ghb)
		ggrid.add_child(gcard)
	vb.add_child(ggrid)

	var qhdr := Label.new()
	qhdr.text = "CAMPAIGN PROGRESS"
	qhdr.add_theme_font_size_override("font_size", 13)
	qhdr.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
	vb.add_child(qhdr)

	for q in CreatrezStory.get_quests():
		var done_flag := str(q.get("completed_flag", ""))
		var is_done := (not done_flag.is_empty()) and GameState.has_flag(done_flag)
		var row := Label.new()
		row.text = "%s  Act %d — %s: %s" % [
			"✓" if is_done else "○",
			int(q.get("act", 1)),
			str(q.get("title", "")),
			str(q.get("objective", "")),
		]
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_theme_font_size_override("font_size", 13)
		row.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_EMERALD if is_done else CreatrezUITheme.TEXT_WHITE)
		vb.add_child(row)


# --- TAB: TRAINER CARD ---

func _render_trainer_card_tab() -> void:
	var center := CenterContainer.new()
	_content_container.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 410)
	card.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.09, 0.19, 0.96), CreatrezUITheme.ACCENT_GOLD, 0.0, 6, 18, 0.55, 28, 22)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	if not GameState.starter_id.is_empty():
		top.add_child(CreatrezUITheme.create_portrait_widget(GameState.starter_id, Vector2(96, 96)))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	var nm := Label.new()
	nm.text = "LEAGUE CARD — %s" % GameState.player_name.to_upper()
	nm.add_theme_font_size_override("font_size", 24)
	nm.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	info.add_child(nm)
	var meta := Label.new()
	meta.text = "Zone: %s  •  Money: ₽ %d  •  Play Time: %s" % [
		CreatrezUITheme.get_zone_display_name(GameState.active_zone),
		GameState.money,
		CreatrezUITheme.format_play_time(GameState.play_time_seconds),
	]
	meta.add_theme_font_size_override("font_size", 14)
	meta.add_theme_color_override("font_color", CreatrezUITheme.TEXT_WHITE)
	info.add_child(meta)
	var dex_lbl := Label.new()
	dex_lbl.text = "CREATUREDEX PROGRESS: %d / 50 CAUGHT (%d SEEN)" % [GameState.pokedex_caught.size(), GameState.pokedex_seen.size()]
	dex_lbl.add_theme_font_size_override("font_size", 12)
	dex_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
	info.add_child(dex_lbl)
	var dex_bar := ProgressBar.new()
	dex_bar.max_value = 50
	dex_bar.value = GameState.pokedex_caught.size()
	dex_bar.show_percentage = false
	dex_bar.custom_minimum_size = Vector2(0, 12)
	var dstyles := CreatrezUITheme.make_hp_bar_styles(float(GameState.pokedex_caught.size()) / 50.0)
	dex_bar.add_theme_stylebox_override("background", dstyles[0])
	dex_bar.add_theme_stylebox_override("fill", dstyles[1])
	info.add_child(dex_bar)
	top.add_child(info)
	vb.add_child(top)

	# 4 Gym Badges row
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 22)
	for bid in CreatrezUITheme.BADGE_ORDER:
		var earned := GameState.has_badge(bid)
		var btex := CreatrezUITheme.load_badge_icon(bid)
		var bvb := VBoxContainer.new()
		bvb.alignment = BoxContainer.ALIGNMENT_CENTER
		if btex != null:
			var bicon := TextureRect.new()
			bicon.texture = btex
			bicon.custom_minimum_size = Vector2(56, 56)
			bicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bicon.modulate = Color.WHITE if earned else Color(0.25, 0.30, 0.38, 0.38)
			bvb.add_child(bicon)
		var bl := Label.new()
		var def := CreatrezItems.get_item(bid)
		bl.text = str(def.get("name", bid))
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.add_theme_font_size_override("font_size", 11)
		bl.add_theme_color_override("font_color", Color.WHITE if earned else CreatrezUITheme.TEXT_DIM)
		bvb.add_child(bl)
		brow.add_child(bvb)
	vb.add_child(brow)

	# 3 Gimmick Gear icons row
	var grow := HBoxContainer.new()
	grow.alignment = BoxContainer.ALIGNMENT_CENTER
	grow.add_theme_constant_override("separation", 24)
	for gd in [
		["mega_ring", "icon_mega_watch", "Mega Watch"],
		["z_ring", "icon_z_ring", "Z-Power Ring"],
		["dynamax_band", "icon_dynamax_band", "Dynamax Band"],
	]:
		var unlocked := GameState.has_gimmick(str(gd[0]))
		var gvb := VBoxContainer.new()
		gvb.alignment = BoxContainer.ALIGNMENT_CENTER
		var gtex := CreatrezUITheme.load_art(str(gd[1]))
		if gtex != null:
			var gicon := TextureRect.new()
			gicon.texture = gtex
			gicon.custom_minimum_size = Vector2(52, 52)
			gicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			gicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			gicon.modulate = Color.WHITE if unlocked else Color(0.25, 0.30, 0.38, 0.38)
			gvb.add_child(gicon)
		var gl := Label.new()
		gl.text = str(gd[2])
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gl.add_theme_font_size_override("font_size", 11)
		gl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD if unlocked else CreatrezUITheme.TEXT_DIM)
		gvb.add_child(gl)
		grow.add_child(gvb)
	vb.add_child(grow)


# --- TAB: SAVE & TITLE ---

func _render_system_tab() -> void:
	var center := CenterContainer.new()
	_content_container.add_child(center)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(360, 0)
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	var info := Label.new()
	info.text = "Zone: %s\nPlay Time: %s" % [
		CreatrezUITheme.get_zone_display_name(GameState.active_zone),
		CreatrezUITheme.format_play_time(GameState.play_time_seconds),
	]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 14)
	info.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
	vb.add_child(info)

	var save_btn := Button.new()
	save_btn.text = "  SAVE GAME  "
	save_btn.custom_minimum_size = Vector2(340, 48)
	CreatrezUITheme.style_button(save_btn, CreatrezUITheme.ACCENT_EMERALD, Color("#0f172a"), 0.12, 17)
	save_btn.pressed.connect(func():
		var ok := false
		if SaveSystem != null and SaveSystem.has_method("save_game"):
			ok = SaveSystem.save_game()
		if ok:
			_show_status("✓  Game saved successfully!", CreatrezUITheme.ACCENT_EMERALD)
		else:
			_show_status("✕  Failed to save game.", CreatrezUITheme.ACCENT_CORAL)
	)
	vb.add_child(save_btn)

	var settings_btn := Button.new()
	settings_btn.text = "  SETTINGS  "
	settings_btn.custom_minimum_size = Vector2(340, 44)
	CreatrezUITheme.style_button(settings_btn, CreatrezUITheme.ACCENT_VIOLET, Color("#0f172a"), 0.12, 15)
	settings_btn.pressed.connect(func():
		if EventBus != null and EventBus.has_signal("settings_requested"):
			EventBus.emit_signal("settings_requested")
	)
	vb.add_child(settings_btn)

	var title_btn := Button.new()
	title_btn.text = "  RETURN TO TITLE  "
	title_btn.custom_minimum_size = Vector2(340, 46)
	CreatrezUITheme.style_button(title_btn, CreatrezUITheme.ACCENT_CORAL, Color("#0f172a"), 0.12, 16)
	title_btn.pressed.connect(func():
		close_menu()
		return_to_title_requested.emit()
	)
	vb.add_child(title_btn)
