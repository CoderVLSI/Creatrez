extends Control
## Stadium-styled Title Screen for Creatrez: Crown of Dynas.
## Loads res://assets/art/title_key_art.png defensively with a procedural gradient fallback.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")

signal new_game_requested()
signal continue_requested()
signal quit_requested()

var _btn_new: Button
var _btn_continue: Button
var _btn_controls: Button
var _btn_quit: Button
var _controls_overlay: Control
var _title_card: Control
var _badge_strip: Control
var _glow_stripe: ColorRect
var _anim_t: float = 0.0
var _base_title_y: float = 0.0


func _ready() -> void:
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	refresh_save_state()


func _process(delta: float) -> void:
	_anim_t += delta
	if _title_card != null:
		_title_card.position.y = _base_title_y + sin(_anim_t * 1.4) * 4.0
	if _glow_stripe != null:
		_glow_stripe.modulate.a = 0.65 + sin(_anim_t * 2.3) * 0.25


func refresh_save_state() -> void:
	if _btn_continue == null:
		return
	var has_saved := false
	if SaveSystem != null and SaveSystem.has_method("has_save"):
		has_saved = SaveSystem.has_save()
	_btn_continue.disabled = not has_saved
	if has_saved:
		_btn_continue.tooltip_text = "Resume your saved Crownhold journey"
	else:
		_btn_continue.tooltip_text = "No save file found yet"


func show_controls_overlay(show: bool) -> void:
	if _controls_overlay != null:
		_controls_overlay.visible = show


func _build_ui() -> void:
	for child in get_children():
		child.queue_free()

	# Full-bleed backdrop
	var bg_tex := CreatrezUITheme.load_art("title_key_art")
	if bg_tex != null:
		var art := TextureRect.new()
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.texture = bg_tex
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(art)
		# Dark vignette scrim for crisp typography contrast
		var scrim := ColorRect.new()
		scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
		scrim.color = Color(0.03, 0.05, 0.11, 0.42)
		add_child(scrim)
	else:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([
			Color("#060b18"),
			Color("#0f172a"),
			Color("#16233d"),
			Color("#1e1b4b"),
		])
		grad.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.fill_from = Vector2(0.0, 0.0)
		gtex.fill_to = Vector2(1.0, 1.0)
		var bg := TextureRect.new()
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.texture = gtex
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		add_child(bg)

		# Stylized stadium spotlight beams
		var beam_cyan := ColorRect.new()
		beam_cyan.color = Color(0.024, 0.714, 0.831, 0.14)
		beam_cyan.size = Vector2(360, 1100)
		beam_cyan.position = Vector2(180, -160)
		beam_cyan.rotation_degrees = -18.0
		add_child(beam_cyan)

		var beam_coral := ColorRect.new()
		beam_coral.color = Color(0.957, 0.247, 0.369, 0.12)
		beam_coral.size = Vector2(320, 1100)
		beam_coral.position = Vector2(780, -140)
		beam_coral.rotation_degrees = 16.0
		add_child(beam_coral)

	# Left angled dark navy hero panel for readable menu
	var side_grad := Gradient.new()
	side_grad.colors = PackedColorArray([
		Color(0.04, 0.06, 0.12, 0.90),
		Color(0.04, 0.06, 0.12, 0.60),
		Color(0.04, 0.06, 0.12, 0.0),
	])
	side_grad.offsets = PackedFloat32Array([0.0, 0.48, 0.85])
	var side_tex := GradientTexture2D.new()
	side_tex.gradient = side_grad
	side_tex.fill_from = Vector2(0.0, 0.5)
	side_tex.fill_to = Vector2(1.0, 0.5)
	var side_scrim := TextureRect.new()
	side_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	side_scrim.texture = side_tex
	side_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side_scrim)

	# Top cyan stadium accent bar
	var top_bar := ColorRect.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 5
	top_bar.color = CreatrezUITheme.ACCENT_CYAN
	add_child(top_bar)

	_glow_stripe = ColorRect.new()
	_glow_stripe.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_glow_stripe.offset_top = 5
	_glow_stripe.offset_bottom = 9
	_glow_stripe.color = CreatrezUITheme.ACCENT_GOLD
	add_child(_glow_stripe)

	# Title card (left-aligned hero block)
	_title_card = Control.new()
	_title_card.position = Vector2(72, 112)
	_title_card.size = Vector2(620, 220)
	_base_title_y = _title_card.position.y
	add_child(_title_card)

	var subtitle_chip := PanelContainer.new()
	subtitle_chip.position = Vector2(6, 0)
	subtitle_chip.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.957, 0.247, 0.369, 0.92), CreatrezUITheme.ACCENT_GOLD, 0.16, 4, 8, 0.35, 14, 4)
	)
	var season_lbl := Label.new()
	season_lbl.text = "CROWNHOLD STADIUM LEAGUE"
	season_lbl.add_theme_font_size_override("font_size", 13)
	season_lbl.add_theme_color_override("font_color", Color.WHITE)
	subtitle_chip.add_child(season_lbl)
	_title_card.add_child(subtitle_chip)

	var main_title := Label.new()
	main_title.text = "CREATREZ"
	main_title.position = Vector2(0, 32)
	main_title.add_theme_font_size_override("font_size", 84)
	main_title.add_theme_color_override("font_color", Color.WHITE)
	main_title.add_theme_color_override("font_outline_color", Color("#020617"))
	main_title.add_theme_constant_override("outline_size", 12)
	main_title.add_theme_color_override("font_shadow_color", Color(0.024, 0.714, 0.831, 0.55))
	main_title.add_theme_constant_override("shadow_offset_x", 5)
	main_title.add_theme_constant_override("shadow_offset_y", 5)
	_title_card.add_child(main_title)

	var crown_title := Label.new()
	crown_title.text = "CROWN OF DYNAS"
	crown_title.position = Vector2(6, 128)
	crown_title.add_theme_font_size_override("font_size", 28)
	crown_title.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	crown_title.add_theme_color_override("font_outline_color", Color("#020617"))
	crown_title.add_theme_constant_override("outline_size", 6)
	_title_card.add_child(crown_title)

	# Menu buttons stack
	var menu_box := VBoxContainer.new()
	menu_box.position = Vector2(78, 340)
	menu_box.custom_minimum_size = Vector2(310, 230)
	menu_box.add_theme_constant_override("separation", 14)
	add_child(menu_box)

	_btn_new = Button.new()
	_btn_new.text = "  NEW GAME"
	_btn_new.custom_minimum_size = Vector2(300, 50)
	_btn_new.alignment = HORIZONTAL_ALIGNMENT_LEFT
	CreatrezUITheme.style_button(_btn_new, CreatrezUITheme.ACCENT_GOLD, Color("#0f172a"), 0.14, 20)
	_btn_new.pressed.connect(func(): new_game_requested.emit())
	menu_box.add_child(_btn_new)

	_btn_continue = Button.new()
	_btn_continue.text = "  CONTINUE"
	_btn_continue.custom_minimum_size = Vector2(300, 48)
	_btn_continue.alignment = HORIZONTAL_ALIGNMENT_LEFT
	CreatrezUITheme.style_button(_btn_continue, CreatrezUITheme.ACCENT_CYAN, Color("#0f172a"), 0.14, 18)
	_btn_continue.pressed.connect(func(): continue_requested.emit())
	menu_box.add_child(_btn_continue)

	_btn_controls = Button.new()
	_btn_controls.text = "  CONTROLS"
	_btn_controls.custom_minimum_size = Vector2(300, 44)
	_btn_controls.alignment = HORIZONTAL_ALIGNMENT_LEFT
	CreatrezUITheme.style_button(_btn_controls, CreatrezUITheme.ACCENT_EMERALD, Color("#0f172a"), 0.14, 16)
	_btn_controls.pressed.connect(func(): show_controls_overlay(true))
	menu_box.add_child(_btn_controls)

	var btn_settings := Button.new()
	btn_settings.text = "  SETTINGS"
	btn_settings.custom_minimum_size = Vector2(300, 42)
	btn_settings.alignment = HORIZONTAL_ALIGNMENT_LEFT
	CreatrezUITheme.style_button(btn_settings, CreatrezUITheme.ACCENT_VIOLET, Color("#0f172a"), 0.14, 16)
	btn_settings.pressed.connect(func():
		if EventBus != null and EventBus.has_signal("settings_requested"):
			EventBus.emit_signal("settings_requested")
	)
	menu_box.add_child(btn_settings)

	_btn_quit = Button.new()
	_btn_quit.text = "  QUIT"
	_btn_quit.custom_minimum_size = Vector2(300, 42)
	_btn_quit.alignment = HORIZONTAL_ALIGNMENT_LEFT
	CreatrezUITheme.style_button(_btn_quit, CreatrezUITheme.ACCENT_CORAL, Color("#0f172a"), 0.14, 16)
	_btn_quit.pressed.connect(func(): quit_requested.emit())
	menu_box.add_child(_btn_quit)

	# Bottom feature badge strip: MEGA • Z-MOVE • DYNAMAX
	_badge_strip = HBoxContainer.new()
	_badge_strip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_badge_strip.offset_left = 72
	_badge_strip.offset_bottom = -28
	_badge_strip.offset_top = -72
	_badge_strip.add_theme_constant_override("separation", 12)
	add_child(_badge_strip)

	_badge_strip.add_child(_make_feature_badge("icon_mega_watch", "MEGA", CreatrezUITheme.ACCENT_CYAN))
	_badge_strip.add_child(_make_feature_badge("icon_z_ring", "Z-MOVE", CreatrezUITheme.ACCENT_GOLD))
	_badge_strip.add_child(_make_feature_badge("icon_dynamax_band", "DYNAMAX", CreatrezUITheme.ACCENT_DYNAMAX))

	# Bottom-right version tag
	var ver_lbl := Label.new()
	ver_lbl.text = "v0.2.2 • GODOT 4"
	ver_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver_lbl.offset_right = -28
	ver_lbl.offset_left = -200
	ver_lbl.offset_bottom = -24
	ver_lbl.offset_top = -48
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver_lbl.add_theme_font_size_override("font_size", 12)
	ver_lbl.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
	add_child(ver_lbl)

	# Optional Controls modal overlay
	_build_controls_overlay()


func _make_feature_badge(icon_name: String, label_text: String, accent: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.06, 0.09, 0.16, 0.88), accent, 0.14, 4, 10, 0.4, 12, 5)
	)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	var tex := CreatrezUITheme.load_art(icon_name)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.custom_minimum_size = Vector2(30, 30)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(icon)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", accent.lightened(0.25))
	hb.add_child(lbl)
	panel.add_child(hb)
	return panel


func _build_controls_overlay() -> void:
	_controls_overlay = ColorRect.new()
	_controls_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_overlay.color = Color(0.02, 0.04, 0.09, 0.78)
	_controls_overlay.visible = false
	add_child(_controls_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 340)
	card.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.07, 0.10, 0.18, 0.98), CreatrezUITheme.ACCENT_CYAN, 0.0, 5, 16, 0.65, 28, 22)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var header := Label.new()
	header.text = "CONTROLS & BATTLE GUIDE"
	header.add_theme_font_size_override("font_size", 22)
	header.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	vb.add_child(header)

	var lines := [
		["WASD / Arrow Keys", "Move across Crownhold"],
		["Shift", "Sprint"],
		["E / Space / Enter", "Interact, Talk & Advance Dialogue"],
		["Esc / M / Tab", "Open Party, Bag, PC Box, Dex & Save Menu"],
		["Mouse Click / Enter", "Select Moves, Gimmicks & Orbs in Battle"],
		["MEGA / Z-MOVE / DYNAMAX", "Activate once-per-battle stadium powers!"],
	]
	for pair in lines:
		var row := HBoxContainer.new()
		var k := Label.new()
		k.text = str(pair[0])
		k.custom_minimum_size = Vector2(210, 0)
		k.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_CYAN)
		k.add_theme_font_size_override("font_size", 14)
		row.add_child(k)
		var d := Label.new()
		d.text = str(pair[1])
		d.add_theme_color_override("font_color", CreatrezUITheme.TEXT_WHITE)
		d.add_theme_font_size_override("font_size", 14)
		row.add_child(d)
		vb.add_child(row)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(140, 40)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	CreatrezUITheme.style_button(close_btn, CreatrezUITheme.ACCENT_GOLD, Color("#0f172a"), 0.12, 15)
	close_btn.pressed.connect(func(): show_controls_overlay(false))
	vb.add_child(close_btn)
