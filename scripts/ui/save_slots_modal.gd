extends Control
## 3-Slot Save/Load Card Picker for Creatrez.
## Shows zone, starter portrait, badges, party count, dex caught, and play time.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")

signal slot_selected(slot: int, mode: String)
signal closed()

var _mode: String = "load"
var _title_lbl: Label
var _cards_row: HBoxContainer


func _ready() -> void:
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	visible = false


func open_modal(mode: String = "load") -> void:
	_mode = mode
	_title_lbl.text = "SELECT SAVE SLOT" if mode == "save" else "CONTINUE JOURNEY"
	_refresh_slots()
	visible = true


func close_modal() -> void:
	visible = false
	closed.emit()


func _refresh_slots() -> void:
	for c in _cards_row.get_children():
		c.queue_free()

	for slot in [1, 2, 3]:
		var info := _get_slot_info(slot)
		var exists := bool(info.get("exists", false))
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(260, 290)
		var border := CreatrezUITheme.ACCENT_GOLD if exists else CreatrezUITheme.BORDER_SUBTLE
		card.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(Color(0.06, 0.10, 0.19, 0.96), border, 0.0, 4, 14, 0.4, 16, 14)
		)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		card.add_child(vb)

		var hdr := Label.new()
		hdr.text = "SLOT %d" % slot
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_font_size_override("font_size", 18)
		hdr.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN if exists else CreatrezUITheme.TEXT_MUTED)
		vb.add_child(hdr)

		if exists:
			var starter_id := str(info.get("starter_id", ""))
			var pcenter := CenterContainer.new()
			if not starter_id.is_empty():
				pcenter.add_child(CreatrezUITheme.create_portrait_widget(starter_id, Vector2(72, 72)))
			else:
				var empty_p := Label.new()
				empty_p.text = "◆"
				empty_p.add_theme_font_size_override("font_size", 42)
				empty_p.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
				pcenter.add_child(empty_p)
			vb.add_child(pcenter)

			var details := Label.new()
			details.text = "%s\n%s\nBadges: %d/4 • Party: %d/6\nDex: %d • Time: %s" % [
				str(info.get("player_name", "Trainer")),
				CreatrezUITheme.get_zone_display_name(str(info.get("zone", "player_house"))),
				int(info.get("badges_count", 0)),
				int(info.get("party_count", 0)),
				int(info.get("pokedex_caught", 0)),
				CreatrezUITheme.format_play_time(float(info.get("play_time_seconds", 0.0))),
			]
			details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			details.add_theme_font_size_override("font_size", 12)
			details.add_theme_color_override("font_color", CreatrezUITheme.TEXT_WHITE)
			vb.add_child(details)
		else:
			var sp := Control.new()
			sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
			vb.add_child(sp)
			var emp := Label.new()
			emp.text = "— EMPTY SLOT —"
			emp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			emp.add_theme_font_size_override("font_size", 14)
			emp.add_theme_color_override("font_color", CreatrezUITheme.TEXT_DIM)
			vb.add_child(emp)
			var sp2 := Control.new()
			sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
			vb.add_child(sp2)

		var action_btn := Button.new()
		if _mode == "save":
			action_btn.text = "OVERWRITE" if exists else "SAVE HERE"
			action_btn.disabled = false
			CreatrezUITheme.style_button(action_btn, CreatrezUITheme.ACCENT_EMERALD, Color("#0f172a"), 0.10, 14)
		else:
			action_btn.text = "LOAD GAME" if exists else "NO SAVE"
			action_btn.disabled = not exists
			CreatrezUITheme.style_button(action_btn, CreatrezUITheme.ACCENT_GOLD if exists else CreatrezUITheme.BORDER_SUBTLE, Color("#0f172a"), 0.10, 14)
		var slot_num: int = int(slot)
		action_btn.pressed.connect(func():
			visible = false
			slot_selected.emit(slot_num, _mode)
		)
		vb.add_child(action_btn)

		if exists and SaveSystem != null and SaveSystem.has_method("delete_slot"):
			var del_btn := Button.new()
			del_btn.text = "DELETE"
			CreatrezUITheme.style_button(del_btn, CreatrezUITheme.ACCENT_CORAL, Color("#0f172a"), 0.08, 11)
			del_btn.pressed.connect(func():
				SaveSystem.delete_slot(slot_num)
				_refresh_slots()
			)
			vb.add_child(del_btn)

		_cards_row.add_child(card)


func _get_slot_info(slot: int) -> Dictionary:
	if SaveSystem != null and SaveSystem.has_method("get_slot_summary"):
		var s: Variant = SaveSystem.get_slot_summary(slot)
		if s is Dictionary:
			return s
	# Fallback for legacy single-file SaveSystem
	if slot == 1 and SaveSystem != null and SaveSystem.has_method("has_save") and SaveSystem.has_save():
		return {
			"exists": true,
			"player_name": GameState.player_name,
			"zone": GameState.active_zone,
			"badges_count": GameState.badges.size(),
			"party_count": GameState.party.size(),
			"starter_id": GameState.starter_id,
			"pokedex_caught": GameState.pokedex_caught.size(),
			"play_time_seconds": GameState.play_time_seconds,
		}
	return {"exists": false}


func _build_ui() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.09, 0.84)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	center.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.text = "SELECT SAVE SLOT"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 28)
	_title_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	vb.add_child(_title_lbl)

	_cards_row = HBoxContainer.new()
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_row.add_theme_constant_override("separation", 18)
	vb.add_child(_cards_row)

	var close_btn := Button.new()
	close_btn.text = "CANCEL"
	close_btn.custom_minimum_size = Vector2(150, 40)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	CreatrezUITheme.style_button(close_btn, CreatrezUITheme.ACCENT_CORAL, Color("#0f172a"), 0.12, 14)
	close_btn.pressed.connect(close_modal)
	vb.add_child(close_btn)
