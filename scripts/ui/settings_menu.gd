extends Control
## Stadium Settings Menu: Master / BGM / SFX volumes, Mute toggle, Window Mode, and FPS Cap.
## Persists cleanly via SaveSystem (when available) or user://settings.json.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")

signal closed()

const SETTINGS_PATH := "user://settings.json"
const FPS_OPTIONS: Array[int] = [30, 60, 120, 0]

var _master_slider: HSlider
var _bgm_slider: HSlider
var _sfx_slider: HSlider
var _mute_check: CheckButton
var _fullscreen_check: CheckButton
var _fps_option: OptionButton
var _master_val: Label
var _bgm_val: Label
var _sfx_val: Label


func _ready() -> void:
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	visible = false


func open_settings() -> void:
	var cfg := _load_settings_dict()
	_master_slider.value = clampf(float(cfg.get("master_volume", 0.85)) * 100.0, 0.0, 100.0)
	_bgm_slider.value = clampf(float(cfg.get("bgm_volume", 0.65)) * 100.0, 0.0, 100.0)
	_sfx_slider.value = clampf(float(cfg.get("sfx_volume", 0.85)) * 100.0, 0.0, 100.0)
	_mute_check.button_pressed = bool(cfg.get("muted", false))
	_fullscreen_check.button_pressed = bool(cfg.get("fullscreen", false))
	var target_fps := int(cfg.get("fps_cap", 60))
	var sel_idx := 1
	for i in range(FPS_OPTIONS.size()):
		if FPS_OPTIONS[i] == target_fps:
			sel_idx = i
			break
	_fps_option.select(sel_idx)
	_update_value_labels()
	visible = true


func close_settings() -> void:
	visible = false
	closed.emit()


func _apply_and_save() -> void:
	var fps_idx: int = clampi(_fps_option.selected, 0, FPS_OPTIONS.size() - 1)
	var cfg := {
		"master_volume": _master_slider.value / 100.0,
		"bgm_volume": _bgm_slider.value / 100.0,
		"sfx_volume": _sfx_slider.value / 100.0,
		"muted": _mute_check.button_pressed,
		"fullscreen": _fullscreen_check.button_pressed,
		"fps_cap": FPS_OPTIONS[fps_idx],
	}
	if SaveSystem != null and SaveSystem.has_method("save_settings"):
		SaveSystem.save_settings(cfg)
	else:
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(cfg, "\t"))
			f.close()
	_apply_runtime(cfg)
	close_settings()


func _load_settings_dict() -> Dictionary:
	if SaveSystem != null and SaveSystem.has_method("load_settings"):
		var d: Variant = SaveSystem.load_settings()
		if d is Dictionary:
			return d
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				return parsed
	return {"master_volume": 0.85, "bgm_volume": 0.65, "sfx_volume": 0.85, "muted": false, "fullscreen": false, "fps_cap": 60}


func _apply_runtime(cfg: Dictionary) -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		var muted := bool(cfg.get("muted", false))
		var vol := maxf(0.0001, float(cfg.get("master_volume", 0.85)))
		AudioServer.set_bus_mute(master_bus, muted)
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(vol))
	Engine.max_fps = int(cfg.get("fps_cap", 60))
	if DisplayServer.get_name() != "headless":
		var want_fs := bool(cfg.get("fullscreen", false))
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if want_fs else DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(mode)


func _update_value_labels() -> void:
	if _master_val != null:
		_master_val.text = "%d%%" % int(_master_slider.value)
	if _bgm_val != null:
		_bgm_val.text = "%d%%" % int(_bgm_slider.value)
	if _sfx_val != null:
		_sfx_val.text = "%d%%" % int(_sfx_slider.value)


func _build_ui() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.09, 0.80)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 420)
	card.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.06, 0.09, 0.18, 0.97), CreatrezUITheme.ACCENT_CYAN, 0.0, 5, 16, 0.65, 28, 22)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	vb.add_child(title)

	var m_row := _make_slider_row("Master Volume")
	_master_slider = m_row[1]
	_master_val = m_row[2]
	vb.add_child(m_row[0])

	var b_row := _make_slider_row("Music (BGM)")
	_bgm_slider = b_row[1]
	_bgm_val = b_row[2]
	vb.add_child(b_row[0])

	var s_row := _make_slider_row("Sound Effects")
	_sfx_slider = s_row[1]
	_sfx_val = s_row[2]
	vb.add_child(s_row[0])

	_mute_check = CheckButton.new()
	_mute_check.text = "Mute All Audio"
	vb.add_child(_mute_check)

	_fullscreen_check = CheckButton.new()
	_fullscreen_check.text = "Fullscreen Window"
	vb.add_child(_fullscreen_check)

	var fps_row := HBoxContainer.new()
	var fps_lbl := Label.new()
	fps_lbl.text = "Frame Rate Cap"
	fps_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fps_row.add_child(fps_lbl)
	_fps_option = OptionButton.new()
	_fps_option.add_item("30 FPS")
	_fps_option.add_item("60 FPS")
	_fps_option.add_item("120 FPS")
	_fps_option.add_item("Uncapped")
	_fps_option.custom_minimum_size = Vector2(140, 32)
	fps_row.add_child(_fps_option)
	vb.add_child(fps_row)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vb.add_child(btn_row)

	var apply_btn := Button.new()
	apply_btn.text = "APPLY & SAVE"
	apply_btn.custom_minimum_size = Vector2(180, 42)
	CreatrezUITheme.style_button(apply_btn, CreatrezUITheme.ACCENT_EMERALD, Color("#0f172a"), 0.12, 14)
	apply_btn.pressed.connect(_apply_and_save)
	btn_row.add_child(apply_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "CANCEL"
	cancel_btn.custom_minimum_size = Vector2(130, 42)
	CreatrezUITheme.style_button(cancel_btn, CreatrezUITheme.ACCENT_CORAL, Color("#0f172a"), 0.12, 14)
	cancel_btn.pressed.connect(close_settings)
	btn_row.add_child(cancel_btn)


func _make_slider_row(label_text: String) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(140, 0)
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(_v): _update_value_labels())
	row.add_child(slider)
	var val_lbl := Label.new()
	val_lbl.text = "80%"
	val_lbl.custom_minimum_size = Vector2(46, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
	row.add_child(val_lbl)
	return [row, slider, val_lbl]
