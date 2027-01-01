extends Control
## Compact, stylish Sword & Shield-inspired Overworld HUD.
## Shows Zone banner toast, active quest objective, Gym Badge progress,
## unlocked gimmick chips, mini party strip with HP bars, and quick control hints.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")
const CreatrezItems := preload("res://scripts/data/items.gd")
const CreatrezStory := preload("res://scripts/data/story_data.gd")
const MinimapRadarScript := preload("res://scripts/ui/minimap_radar.gd")

signal menu_requested()

var _zone_label: Label
var _money_label: Label
var _badges_row: HBoxContainer
var _gimmicks_row: HBoxContainer
var _quest_title: Label
var _quest_desc: Label
var _party_strip: VBoxContainer
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _radar: Control
var _radar_timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	_connect_signals()
	refresh_all()


func _connect_signals() -> void:
	if EventBus == null:
		return
	if not EventBus.zone_changed.is_connected(_on_zone_changed):
		EventBus.zone_changed.connect(_on_zone_changed)
	if not EventBus.party_changed.is_connected(_on_party_changed):
		EventBus.party_changed.connect(_on_party_changed)
	if not EventBus.quest_step_changed.is_connected(_on_quest_step_changed):
		EventBus.quest_step_changed.connect(_on_quest_step_changed)
	if not EventBus.gym_badge_earned.is_connected(_on_badge_earned):
		EventBus.gym_badge_earned.connect(_on_badge_earned)
	if not EventBus.money_changed.is_connected(_on_money_changed):
		EventBus.money_changed.connect(_on_money_changed)
	if not EventBus.gimmick_unlocked.is_connected(_on_gimmick_unlocked):
		EventBus.gimmick_unlocked.connect(_on_gimmick_unlocked)
	if not EventBus.hud_message.is_connected(_on_hud_message):
		EventBus.hud_message.connect(_on_hud_message)
	if not EventBus.hud_update_requested.is_connected(refresh_all):
		EventBus.hud_update_requested.connect(refresh_all)
	if EventBus.has_signal("save_completed") and not EventBus.save_completed.is_connected(_on_save_completed):
		EventBus.save_completed.connect(_on_save_completed)


func _process(delta: float) -> void:
	if _radar == null or not visible:
		return
	_radar_timer -= delta
	if _radar_timer > 0.0:
		return
	_radar_timer = 0.125 # 8 Hz throttled radar refresh
	_poll_world_radar()


func set_radar_data(player_pos: Vector3, player_yaw: float, markers: Array) -> void:
	if _radar != null and _radar.has_method("update_radar"):
		_radar.update_radar(player_pos, player_yaw, markers)


func _poll_world_radar() -> void:
	var p_pos := GameState.player_position
	var p_yaw := GameState.player_facing_yaw
	var markers: Array = []

	var tree := get_tree()
	if tree == null:
		return
	var root := tree.current_scene
	if root == null:
		return
	var wm: Node = root.get("world_manager") if "world_manager" in root else null
	if wm == null:
		wm = root.find_child("WorldManager", true, false)
	if wm != null and is_instance_valid(wm):
		var player: Node3D = wm.get("player") as Node3D if "player" in wm else null
		if player != null and is_instance_valid(player):
			p_pos = player.global_position
			var vr: Node3D = player.get("visual_root") as Node3D if "visual_root" in player else null
			p_yaw = vr.global_rotation.y if (vr != null and is_instance_valid(vr)) else player.global_rotation.y
		var zone: Node = wm.get("current_zone") if "current_zone" in wm else null
		if zone != null and is_instance_valid(zone):
			_collect_markers(zone, "portal", "portals", markers)
			_collect_markers(zone, "npc", "npc_nodes", markers)
			_collect_markers(zone, "heal", "heal_stations", markers)
			_collect_markers(zone, "roamer", "roamers", markers)
	set_radar_data(p_pos, p_yaw, markers)


func _collect_markers(zone: Node, kind: String, prop_name: String, out: Array) -> void:
	if not (prop_name in zone):
		return
	var arr: Variant = zone.get(prop_name)
	if not (arr is Array):
		return
	for item in arr:
		if item is Node3D and is_instance_valid(item):
			out.append({"pos": item.global_position, "kind": kind})
		elif item is Dictionary and item.has("node"):
			var n: Variant = item["node"]
			if n is Node3D and is_instance_valid(n):
				out.append({"pos": n.global_position, "kind": kind})


func refresh_all() -> void:
	if _zone_label == null:
		return
	_zone_label.text = CreatrezUITheme.get_zone_display_name(GameState.active_zone).to_upper()
	_money_label.text = "₽ %s" % _format_number(GameState.money)
	_refresh_badges()
	_refresh_gimmicks()
	_refresh_quest()
	_refresh_party()


func show_zone_banner(zone_name: String) -> void:
	show_toast("◆  %s" % zone_name.to_upper(), 2.8)


func set_objective(title: String, detail: String = "") -> void:
	if _quest_title != null:
		_quest_title.text = title
	if _quest_desc != null:
		_quest_desc.text = detail
		_quest_desc.visible = not detail.is_empty()


func show_toast(text: String, duration: float = 2.6) -> void:
	if _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = text
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.22)
	_toast_tween.tween_interval(max(0.8, duration))
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(func(): _toast_panel.visible = false)


func _on_zone_changed(zone_id: String, _spawn_pos: Vector3) -> void:
	var zname := CreatrezUITheme.get_zone_display_name(zone_id)
	if _zone_label != null:
		_zone_label.text = zname.to_upper()
	show_zone_banner(zname)
	_refresh_quest()


func _on_party_changed() -> void:
	_refresh_party()


func _on_quest_step_changed(_step: String) -> void:
	_refresh_quest()


func _on_badge_earned(badge_id: String) -> void:
	_refresh_badges()
	var item := CreatrezItems.get_item(badge_id)
	var bname := str(item.get("name", badge_id.replace("_", " ").capitalize()))
	show_toast("★  %s EARNED!" % bname.to_upper(), 3.2)


func _on_money_changed(new_amount: int) -> void:
	if _money_label != null:
		_money_label.text = "₽ %s" % _format_number(new_amount)


func _on_gimmick_unlocked(gimmick_id: String) -> void:
	_refresh_gimmicks()
	show_toast("⚡  UNLOCKED: %s" % gimmick_id.replace("_", " ").to_upper(), 3.0)


func _on_hud_message(text: String, duration_sec: float) -> void:
	show_toast(text, duration_sec)


func _on_save_completed(arg1: Variant = null, arg2: Variant = null) -> void:
	if arg2 is bool:
		var is_auto_or_ok: bool = bool(arg2)
		if arg1 is int:
			show_toast("✓  AUTO-SAVED (SLOT %d)" % int(arg1) if is_auto_or_ok else "✓  SAVED (SLOT %d)" % int(arg1), 2.0)
		elif is_auto_or_ok:
			show_toast("✓  GAME SAVED", 2.0)


func _build_ui() -> void:
	for child in get_children():
		child.queue_free()

	# --- TOP-LEFT: Zone + Badges + Money + Gimmicks ---
	var top_left := VBoxContainer.new()
	top_left.position = Vector2(20, 18)
	top_left.add_theme_constant_override("separation", 6)
	top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_left)

	var zone_pill := PanelContainer.new()
	zone_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone_pill.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.16, 0.88), CreatrezUITheme.ACCENT_CYAN, 0.14, 5, 10, 0.35, 14, 6)
	)
	var zrow := HBoxContainer.new()
	zrow.add_theme_constant_override("separation", 14)
	_zone_label = Label.new()
	_zone_label.text = "OAKHAVEN VILLAGE"
	_zone_label.add_theme_font_size_override("font_size", 14)
	_zone_label.add_theme_color_override("font_color", Color.WHITE)
	zrow.add_child(_zone_label)

	_money_label = Label.new()
	_money_label.text = "₽ 3,000"
	_money_label.add_theme_font_size_override("font_size", 13)
	_money_label.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	zrow.add_child(_money_label)
	zone_pill.add_child(zrow)
	top_left.add_child(zone_pill)

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 10)
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left.add_child(status_row)

	var badges_panel := PanelContainer.new()
	badges_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badges_panel.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.16, 0.82), CreatrezUITheme.BORDER_SUBTLE, 0.12, 3, 8, 0.25, 10, 4)
	)
	_badges_row = HBoxContainer.new()
	_badges_row.add_theme_constant_override("separation", 6)
	badges_panel.add_child(_badges_row)
	status_row.add_child(badges_panel)

	_gimmicks_row = HBoxContainer.new()
	_gimmicks_row.add_theme_constant_override("separation", 4)
	status_row.add_child(_gimmicks_row)

	# --- TOP-RIGHT: Active Quest Objective Pill ---
	var quest_pill := PanelContainer.new()
	quest_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quest_pill.offset_right = -20
	quest_pill.offset_left = -350
	quest_pill.offset_top = 18
	quest_pill.offset_bottom = 90
	quest_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_pill.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.16, 0.88), CreatrezUITheme.ACCENT_GOLD, -0.08, 4, 10, 0.38, 14, 8)
	)
	var qvb := VBoxContainer.new()
	qvb.add_theme_constant_override("separation", 2)
	var qtag := Label.new()
	qtag.text = "ACTIVE OBJECTIVE"
	qtag.add_theme_font_size_override("font_size", 10)
	qtag.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	qvb.add_child(qtag)
	_quest_title = Label.new()
	_quest_title.text = "A Challenger's First Partner"
	_quest_title.add_theme_font_size_override("font_size", 14)
	_quest_title.add_theme_color_override("font_color", Color.WHITE)
	qvb.add_child(_quest_title)
	_quest_desc = Label.new()
	_quest_desc.text = "Meet Professor Alder in Oakhaven Village."
	_quest_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_desc.add_theme_font_size_override("font_size", 11)
	_quest_desc.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
	qvb.add_child(_quest_desc)
	quest_pill.add_child(qvb)
	add_child(quest_pill)

	# --- TOP-CENTER: Zone Banner / Toast ---
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_panel.offset_left = 400
	_toast_panel.offset_right = -400
	_toast_panel.offset_top = 86
	_toast_panel.offset_bottom = 132
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.06, 0.10, 0.20, 0.94), CreatrezUITheme.ACCENT_CORAL, 0.14, 5, 10, 0.5, 22, 8)
	)
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 17)
	_toast_label.add_theme_color_override("font_color", Color.WHITE)
	_toast_panel.add_child(_toast_label)
	add_child(_toast_panel)

	# --- BOTTOM-LEFT: Mini Party Strip ---
	_party_strip = VBoxContainer.new()
	_party_strip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_party_strip.offset_left = 20
	_party_strip.offset_bottom = -20
	_party_strip.offset_top = -320
	_party_strip.offset_right = 240
	_party_strip.alignment = BoxContainer.ALIGNMENT_END
	_party_strip.add_theme_constant_override("separation", 5)
	_party_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_party_strip)

	# --- BOTTOM-RIGHT: Minimap Radar (above control hints) ---
	_radar = MinimapRadarScript.new()
	_radar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_radar.offset_right = -20
	_radar.offset_left = -144
	_radar.offset_bottom = -64
	_radar.offset_top = -188
	add_child(_radar)

	# --- BOTTOM-RIGHT: Quick Control Hints + Menu Trigger ---
	var hints_row := HBoxContainer.new()
	hints_row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hints_row.offset_right = -20
	hints_row.offset_left = -460
	hints_row.offset_bottom = -18
	hints_row.offset_top = -54
	hints_row.alignment = BoxContainer.ALIGNMENT_END
	hints_row.add_theme_constant_override("separation", 10)
	add_child(hints_row)

	var hints_panel := PanelContainer.new()
	hints_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hints_panel.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.16, 0.78), CreatrezUITheme.BORDER_SUBTLE, 0.10, 3, 8, 0.25, 12, 6)
	)
	var hints_lbl := Label.new()
	hints_lbl.text = "[WASD] Move  •  [Shift] Sprint  •  [E] Interact  •  [Esc/M] Menu"
	hints_lbl.add_theme_font_size_override("font_size", 11)
	hints_lbl.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
	hints_panel.add_child(hints_lbl)
	hints_row.add_child(hints_panel)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.custom_minimum_size = Vector2(76, 32)
	CreatrezUITheme.style_button(menu_btn, CreatrezUITheme.ACCENT_CYAN, Color("#0f172a"), 0.14, 12)
	menu_btn.pressed.connect(func(): menu_requested.emit())
	hints_row.add_child(menu_btn)


func _refresh_badges() -> void:
	for c in _badges_row.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "BADGES"
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
	_badges_row.add_child(title)

	for bid in CreatrezUITheme.BADGE_ORDER:
		var earned := GameState.has_badge(bid)
		var btex := CreatrezUITheme.load_badge_icon(bid)
		if btex != null:
			var bicon := TextureRect.new()
			bicon.texture = btex
			bicon.custom_minimum_size = Vector2(20, 20)
			bicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bicon.modulate = Color.WHITE if earned else Color(0.28, 0.33, 0.42, 0.42)
			_badges_row.add_child(bicon)
		else:
			var dot := Label.new()
			dot.text = "◆" if earned else "◇"
			dot.add_theme_font_size_override("font_size", 14)
			var col: Color = CreatrezUITheme.BADGE_COLORS.get(bid, CreatrezUITheme.ACCENT_GOLD)
			dot.add_theme_color_override("font_color", col if earned else Color(0.35, 0.4, 0.48, 0.6))
			_badges_row.add_child(dot)


func _refresh_gimmicks() -> void:
	for c in _gimmicks_row.get_children():
		c.queue_free()
	var defs := [
		["mega_ring", "icon_mega_watch", "Mega Watch — Unlocks after Gym 1", CreatrezUITheme.ACCENT_CYAN],
		["z_ring", "icon_z_ring", "Z-Power Ring — Unlocks after Gym 3", CreatrezUITheme.ACCENT_GOLD],
		["dynamax_band", "icon_dynamax_band", "Dynamax Band — Unlocks at Dynamax Den", CreatrezUITheme.ACCENT_DYNAMAX],
	]
	for d in defs:
		var gid := str(d[0])
		var unlocked := GameState.has_gimmick(gid)
		var col: Color = d[3]
		var chip := PanelContainer.new()
		chip.tooltip_text = ("%s (Unlocked!)" % str(d[2]).split("—")[0].strip_edges()) if unlocked else str(d[2])
		chip.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(
				Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.9) if unlocked else Color(0.08, 0.11, 0.18, 0.72),
				col if unlocked else Color(0.25, 0.30, 0.38, 0.65),
				0.10, 2, 8, 0.25, 4, 3
			)
		)
		var tex := CreatrezUITheme.load_art(str(d[1]))
		if tex != null:
			var icon := TextureRect.new()
			icon.texture = tex
			icon.custom_minimum_size = Vector2(24, 24)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.modulate = Color.WHITE if unlocked else Color(0.25, 0.30, 0.38, 0.45)
			chip.add_child(icon)
		else:
			var lbl := Label.new()
			lbl.text = gid.substr(0, 1).to_upper()
			lbl.add_theme_font_size_override("font_size", 10)
			lbl.add_theme_color_override("font_color", col.lightened(0.25) if unlocked else CreatrezUITheme.TEXT_DIM)
			chip.add_child(lbl)
		_gimmicks_row.add_child(chip)


func _refresh_quest() -> void:
	var quests := CreatrezStory.get_quests()
	var chosen: Dictionary = {}
	for q in quests:
		var req := str(q.get("required_flag", ""))
		var done := str(q.get("completed_flag", ""))
		var req_ok := req.is_empty() or GameState.has_flag(req)
		var is_done := (not done.is_empty()) and GameState.has_flag(done)
		if req_ok and not is_done:
			chosen = q
			break
	if chosen.is_empty():
		if GameState.has_flag("is_champion"):
			set_objective("Crownhold Champion!", "Explore the Wild Area, complete your Dex, and challenge Dens.")
		elif not GameState.current_quest_step.is_empty():
			set_objective(GameState.current_quest_step.replace("_", " ").capitalize(), "")
		return
	set_objective(str(chosen.get("title", "")), str(chosen.get("objective", "")))


func _refresh_party() -> void:
	for c in _party_strip.get_children():
		c.queue_free()
	for creature in GameState.party:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(204, 42)
		var cur_hp := int(creature.get("current_hp", 0))
		var max_hp := int(max(1, int(creature.get("max_hp", 1))))
		var ratio := clampf(float(cur_hp) / float(max_hp), 0.0, 1.0)
		var border_col := CreatrezUITheme.HP_RED if cur_hp <= 0 else CreatrezUITheme.ACCENT_CYAN
		card.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.16, 0.85), border_col, 0.08, 3, 8, 0.25, 8, 4)
		)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		var portrait := CreatrezUITheme.create_portrait_widget(str(creature.get("species_id", "")), Vector2(30, 30))
		hb.add_child(portrait)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)

		var top_row := HBoxContainer.new()
		var name_lbl := Label.new()
		name_lbl.text = CreatrezUITheme.get_creature_display_name(creature)
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(name_lbl)
		var lv_lbl := Label.new()
		lv_lbl.text = "Lv%d" % int(creature.get("level", 1))
		lv_lbl.add_theme_font_size_override("font_size", 10)
		lv_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
		top_row.add_child(lv_lbl)
		vb.add_child(top_row)

		var bar := ProgressBar.new()
		bar.max_value = max_hp
		bar.value = cur_hp
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 7)
		var styles := CreatrezUITheme.make_hp_bar_styles(ratio)
		bar.add_theme_stylebox_override("background", styles[0])
		bar.add_theme_stylebox_override("fill", styles[1])
		vb.add_child(bar)

		hb.add_child(vb)
		card.add_child(hb)
		_party_strip.add_child(card)


func _format_number(n: int) -> String:
	var s := str(n)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return out
