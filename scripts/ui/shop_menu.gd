extends Control
## Poké Mart / Shop Menu selling Capture Orbs and Healing items with icons, prices, and stock owned.

const CreatrezUITheme := preload("res://scripts/ui/ui_theme.gd")
const CreatrezItems := preload("res://scripts/data/items.gd")

signal closed()

const DEFAULT_STOCK: Array[String] = [
	"aero_ball", "great_orb", "ultra_orb", "dusk_orb", "den_orb",
	"potion", "super_potion", "hyper_potion", "max_potion", "revive", "full_heal",
]

var _money_lbl: Label
var _status_lbl: Label
var _list_box: VBoxContainer
var _current_shop_id: String = "default_mart"


func _ready() -> void:
	theme = CreatrezUITheme.get_base_theme()
	_build_ui()
	visible = false


func open_shop(shop_id: String = "default_mart") -> void:
	_current_shop_id = shop_id
	_status_lbl.text = ""
	visible = true
	_refresh()


func close_shop() -> void:
	visible = false
	closed.emit()


func _refresh() -> void:
	_money_lbl.text = "₽ %d" % GameState.money
	for c in _list_box.get_children():
		c.queue_free()

	for item_id in DEFAULT_STOCK:
		var def := CreatrezItems.get_item(item_id)
		if def.is_empty():
			continue
		var price := int(def.get("price", 0))
		if price <= 0:
			continue
		var cat := str(def.get("category", ""))
		var owned := GameState.get_item_count(item_id)
		var col := Color.from_string(str(def.get("color", "#06b6d4")), CreatrezUITheme.ACCENT_CYAN)

		var row := PanelContainer.new()
		row.add_theme_stylebox_override(
			"panel",
			CreatrezUITheme.make_panel_style(Color(0.06, 0.09, 0.17, 0.94), col, 0.0, 4, 8, 0.25, 12, 8)
		)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)

		var itex := CreatrezUITheme.load_item_icon(item_id, cat)
		if itex != null:
			var icon := TextureRect.new()
			icon.texture = itex
			icon.custom_minimum_size = Vector2(34, 34)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hb.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := Label.new()
		nm.text = str(def.get("name", item_id))
		nm.add_theme_font_size_override("font_size", 15)
		nm.add_theme_color_override("font_color", Color.WHITE)
		info.add_child(nm)
		var desc := Label.new()
		desc.text = str(def.get("description", ""))
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
		info.add_child(desc)
		hb.add_child(info)

		var own_lbl := Label.new()
		own_lbl.text = "OWNED: %d" % owned
		own_lbl.custom_minimum_size = Vector2(90, 0)
		own_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		own_lbl.add_theme_font_size_override("font_size", 11)
		own_lbl.add_theme_color_override("font_color", CreatrezUITheme.TEXT_MUTED)
		hb.add_child(own_lbl)

		var buy_btn := Button.new()
		buy_btn.text = "BUY  ₽%d" % price
		buy_btn.custom_minimum_size = Vector2(126, 36)
		buy_btn.disabled = (GameState.money < price)
		CreatrezUITheme.style_button(buy_btn, CreatrezUITheme.ACCENT_GOLD if GameState.money >= price else CreatrezUITheme.BORDER_SUBTLE, Color("#0f172a"), 0.10, 12)
		var iid := item_id
		var iname := str(def.get("name", item_id))
		buy_btn.pressed.connect(func():
			if GameState.spend_money(price):
				GameState.add_item(iid, 1)
				_status_lbl.text = "Bought %s!" % iname
				_status_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_EMERALD)
				_refresh()
		)
		hb.add_child(buy_btn)

		row.add_child(hb)
		_list_box.add_child(row)


func _build_ui() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.09, 0.78)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 96)
	margin.add_theme_constant_override("margin_right", 96)
	margin.add_theme_constant_override("margin_top", 44)
	margin.add_theme_constant_override("margin_bottom", 44)
	add_child(margin)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(
		"panel",
		CreatrezUITheme.make_panel_style(Color(0.05, 0.08, 0.16, 0.97), CreatrezUITheme.ACCENT_GOLD, 0.0, 5, 16, 0.65, 22, 18)
	)
	margin.add_child(frame)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	frame.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	var title := Label.new()
	title.text = "POKÉ MART"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_GOLD)
	hdr.add_child(title)

	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 13)
	hdr.add_child(_status_lbl)

	_money_lbl = Label.new()
	_money_lbl.text = "₽ 0"
	_money_lbl.add_theme_font_size_override("font_size", 18)
	_money_lbl.add_theme_color_override("font_color", CreatrezUITheme.ACCENT_EMERALD)
	hdr.add_child(_money_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(100, 36)
	CreatrezUITheme.style_button(close_btn, CreatrezUITheme.ACCENT_CORAL, Color("#0f172a"), 0.10, 13)
	close_btn.pressed.connect(close_shop)
	hdr.add_child(close_btn)
	vb.add_child(hdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)
	vb.add_child(scroll)
