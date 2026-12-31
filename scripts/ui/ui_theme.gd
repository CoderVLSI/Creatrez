class_name CreatrezUITheme
extends RefCounted
## Shared Pokemon Sword & Shield-inspired stadium UI design system for Creatrez.
## Provides palette constants, angled StyleBox factories, type chips, and defensive texture loading.

const CreatrezTypes := preload("res://scripts/data/types.gd")
const CreatrezSpecies := preload("res://scripts/data/species.gd")

const THEME_PATH := "res://assets/ui/creatrez_theme.tres"

# --- Stadium Palette ---
const BG_NAVY := Color("#0f172a")
const BG_SLATE := Color("#1e293b")
const BG_CARD := Color(0.08, 0.12, 0.21, 0.92)
const BG_DARK_GLASS := Color(0.04, 0.07, 0.13, 0.82)

const ACCENT_CYAN := Color("#06b6d4")
const ACCENT_CORAL := Color("#f43f5e")
const ACCENT_GOLD := Color("#fbbf24")
const ACCENT_EMERALD := Color("#10b981")
const ACCENT_VIOLET := Color("#a855f7")
const ACCENT_DYNAMAX := Color("#ec4899")

const TEXT_WHITE := Color("#f8fafc")
const TEXT_MUTED := Color("#94a3b8")
const TEXT_DIM := Color("#64748b")
const BORDER_SUBTLE := Color("#334155")

const HP_GREEN := Color("#22c55e")
const HP_YELLOW := Color("#facc15")
const HP_RED := Color("#ef4444")

const STATUS_COLORS: Dictionary = {
	"brn": Color("#f97316"),
	"burn": Color("#f97316"),
	"par": Color("#eab308"),
	"paralyze": Color("#eab308"),
	"psn": Color("#a855f7"),
	"poison": Color("#a855f7"),
	"frz": Color("#38bdf8"),
	"freeze": Color("#38bdf8"),
	"slp": Color("#64748b"),
	"sleep": Color("#64748b"),
}

const STATUS_LABELS: Dictionary = {
	"brn": "BRN",
	"burn": "BRN",
	"par": "PAR",
	"paralyze": "PAR",
	"psn": "PSN",
	"poison": "PSN",
	"frz": "FRZ",
	"freeze": "FRZ",
	"slp": "SLP",
	"sleep": "SLP",
}

const BADGE_ORDER: Array[String] = [
	"verdant_badge",
	"crucible_badge",
	"maelstrom_badge",
	"stormspire_badge",
]

const BADGE_COLORS: Dictionary = {
	"verdant_badge": Color("#4ade80"),
	"crucible_badge": Color("#f97316"),
	"maelstrom_badge": Color("#38bdf8"),
	"stormspire_badge": Color("#facc15"),
}


static func get_base_theme() -> Theme:
	if ResourceLoader.exists(THEME_PATH):
		var res := load(THEME_PATH)
		if res is Theme:
			return res
	return Theme.new()


static func make_panel_style(
	bg: Color = BG_CARD,
	border: Color = ACCENT_CYAN,
	skew_x: float = 0.0,
	left_border: int = 4,
	corner_rad: int = 10,
	shadow_alpha: float = 0.45,
	pad_h: int = 14,
	pad_v: int = 10
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = left_border
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = corner_rad
	sb.corner_radius_bottom_right = 4
	sb.corner_radius_bottom_left = corner_rad
	sb.skew = Vector2(skew_x, 0.0)
	sb.shadow_color = Color(0.0, 0.0, 0.0, shadow_alpha)
	sb.shadow_size = 10
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func make_glow_button_style(
	bg: Color,
	border: Color,
	glow_color: Color = Color.TRANSPARENT,
	skew_x: float = 0.12,
	border_w: int = 2,
	pad_h: int = 16,
	pad_v: int = 10
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w + 2
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w + 1
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_right = 4
	sb.corner_radius_bottom_left = 14
	sb.skew = Vector2(skew_x, 0.0)
	if glow_color.a > 0.01:
		sb.shadow_color = glow_color
		sb.shadow_size = 12
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func style_button(
	btn: Button,
	accent: Color = ACCENT_CYAN,
	bg: Color = BG_NAVY,
	skew_x: float = 0.12,
	font_size: int = 16
) -> void:
	var normal := make_glow_button_style(Color(bg.r, bg.g, bg.b, 0.92), accent, Color.TRANSPARENT, skew_x)
	var hover := make_glow_button_style(bg.lightened(0.14), accent.lightened(0.25), Color(accent.r, accent.g, accent.b, 0.45), skew_x)
	var pressed := make_glow_button_style(accent, TEXT_WHITE, Color(accent.r, accent.g, accent.b, 0.65), skew_x)
	var disabled := make_glow_button_style(Color(bg.r, bg.g, bg.b, 0.38), BORDER_SUBTLE, Color.TRANSPARENT, skew_x, 1)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", TEXT_WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", BG_NAVY)
	btn.add_theme_color_override("font_disabled_color", Color(0.6, 0.65, 0.72, 0.55))
	btn.add_theme_font_size_override("font_size", font_size)


static func get_hp_color(ratio: float) -> Color:
	if ratio > 0.5:
		return HP_GREEN
	if ratio > 0.22:
		return HP_YELLOW
	return HP_RED


static func make_hp_bar_styles(ratio: float) -> Array[StyleBoxFlat]:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.08, 0.14, 0.95)
	bg.border_color = Color(1, 1, 1, 0.25)
	bg.border_width_left = 1
	bg.border_width_top = 1
	bg.border_width_right = 1
	bg.border_width_bottom = 1
	bg.corner_radius_top_left = 3
	bg.corner_radius_top_right = 6
	bg.corner_radius_bottom_right = 3
	bg.corner_radius_bottom_left = 6
	bg.skew = Vector2(0.18, 0.0)

	var fill := StyleBoxFlat.new()
	fill.bg_color = get_hp_color(ratio)
	fill.corner_radius_top_left = 2
	fill.corner_radius_top_right = 5
	fill.corner_radius_bottom_right = 2
	fill.corner_radius_bottom_left = 5
	fill.skew = Vector2(0.18, 0.0)
	return [bg, fill]


static func normalize_type_name(type_name: String) -> String:
	if type_name.is_empty():
		return "Normal"
	return type_name.substr(0, 1).to_upper() + type_name.substr(1).to_lower()


static func get_type_color(type_name: String) -> Color:
	var norm := normalize_type_name(type_name)
	return CreatrezTypes.get_color(norm)


static func make_type_chip(type_name: String, compact: bool = false) -> PanelContainer:
	var norm := normalize_type_name(type_name)
	var c := CreatrezTypes.get_color(norm)
	var chip := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(c.r, c.g, c.b, 0.92)
	sb.border_color = Color(1, 1, 1, 0.45)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_right = 4
	sb.corner_radius_bottom_left = 8
	sb.content_margin_left = 6 if compact else 8
	sb.content_margin_right = 6 if compact else 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	sb.skew = Vector2(0.12, 0.0)
	chip.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = CreatrezTypes.get_short_label(norm) if compact else ("%s %s" % [CreatrezTypes.get_icon(norm), norm.to_upper()])
	lbl.add_theme_font_size_override("font_size", 10 if compact else 11)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.add_child(lbl)
	return chip


static func make_status_pill(status: String) -> PanelContainer:
	var key := status.to_lower().strip_edges()
	var pill := PanelContainer.new()
	if key.is_empty():
		pill.visible = false
		return pill
	var c: Color = STATUS_COLORS.get(key, ACCENT_CORAL)
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_right = 4
	sb.corner_radius_bottom_left = 4
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pill.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = str(STATUS_LABELS.get(key, key.to_upper()))
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	pill.add_child(lbl)
	return pill


static func load_texture_safe(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is Texture2D:
			return res
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


static func load_art(name_no_ext: String) -> Texture2D:
	return load_texture_safe("res://assets/art/%s.png" % name_no_ext)


static func load_type_icon(type_name: String) -> Texture2D:
	if type_name.is_empty():
		return null
	var key := type_name.to_lower().strip_edges()
	return load_texture_safe("res://assets/icons/type_%s.png" % key)


static func load_orb_icon(orb_id: String) -> Texture2D:
	if not orb_id.is_empty():
		var tex := load_texture_safe("res://assets/icons/orb_%s.png" % orb_id.to_lower())
		if tex != null:
			return tex
	return load_art("icon_bag_orb")


static func load_badge_icon(badge_id: String) -> Texture2D:
	if badge_id.is_empty():
		return null
	var short_id := badge_id.to_lower().replace("_badge", "")
	var tex := load_texture_safe("res://assets/icons/badge_%s.png" % short_id)
	if tex != null:
		return tex
	return load_texture_safe("res://assets/icons/%s.png" % badge_id.to_lower())


static func load_item_icon(item_id: String, category: String = "") -> Texture2D:
	var id_low := item_id.to_lower()
	if category == "orb" or id_low.ends_with("_orb") or id_low.ends_with("_ball") or id_low == "master_crown":
		return load_orb_icon(id_low)
	if category == "badge" or id_low.ends_with("_badge"):
		return load_badge_icon(id_low)
	var direct := load_texture_safe("res://assets/icons/item_%s.png" % id_low)
	if direct != null:
		return direct
	match category:
		"mega_stone":
			return load_texture_safe("res://assets/icons/item_mega_stone.png")
		"z_crystal":
			return load_texture_safe("res://assets/icons/item_z_crystal.png")
		"healing":
			return load_texture_safe("res://assets/icons/item_potion.png")
		"key":
			return load_texture_safe("res://assets/icons/item_key.png")
	return null


const ART_PORTRAIT_MAP: Dictionary = {
	"cindercub": "starter_fire",
	"pyrehound": "starter_fire",
	"solarmonarch": "starter_fire",
	"droplett": "starter_water",
	"crestknight": "starter_water",
	"tidewarden": "starter_water",
	"sproutling": "starter_grass",
	"brierknave": "starter_grass",
	"sylvanlord": "starter_grass",
	"eclipsesovereign": "eclipse_sovereign",
	"eclipse_sovereign": "eclipse_sovereign",
	"ironcoloss": "knight_creature_ref",
}


static func load_portrait(model_or_species_id: String) -> Texture2D:
	if model_or_species_id.is_empty():
		return null
	var candidates: Array[String] = [
		"res://assets/portraits/%s.png" % model_or_species_id,
		"res://assets/art/%s.png" % model_or_species_id,
		"res://assets/art/portrait_%s.png" % model_or_species_id,
	]
	if ART_PORTRAIT_MAP.has(model_or_species_id):
		candidates.append("res://assets/art/%s.png" % str(ART_PORTRAIT_MAP[model_or_species_id]))
	for path in candidates:
		var tex := load_texture_safe(path)
		if tex != null:
			return tex
	return null


static func create_portrait_widget(species_id: String, size: Vector2 = Vector2(64, 64)) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = size
	var sp := CreatrezSpecies.get_species(species_id)
	var colors_dict: Dictionary = sp.get("colors", {})
	var primary := Color.from_string(str(colors_dict.get("primary", "#06b6d4")), ACCENT_CYAN)
	var secondary := Color.from_string(str(colors_dict.get("secondary", "#0f172a")), BG_NAVY)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(secondary.r, secondary.g, secondary.b, 0.92)
	sb.border_color = primary
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_right = 8
	sb.corner_radius_bottom_left = 12
	sb.content_margin_left = 2
	sb.content_margin_right = 2
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	frame.add_theme_stylebox_override("panel", sb)

	var model_id := str(sp.get("model_id", species_id))
	var tex := load_portrait(model_id)
	if tex == null and model_id != species_id:
		tex = load_portrait(species_id)

	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame.add_child(tr)
	else:
		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		var types: Array = sp.get("types", ["Normal"])
		var first_type := str(types[0]) if not types.is_empty() else "Normal"
		var glyph := Label.new()
		glyph.text = CreatrezTypes.get_icon(normalize_type_name(first_type))
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.add_theme_font_size_override("font_size", int(max(16, size.y * 0.42)))
		glyph.add_theme_color_override("font_color", primary.lightened(0.25))
		vbox.add_child(glyph)
		var abbr := Label.new()
		var sp_name := str(sp.get("name", species_id))
		abbr.text = sp_name.substr(0, 3).to_upper()
		abbr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		abbr.add_theme_font_size_override("font_size", int(max(8, size.y * 0.16)))
		abbr.add_theme_color_override("font_color", TEXT_WHITE)
		vbox.add_child(abbr)
		frame.add_child(vbox)

	return frame


static func get_creature_display_name(creature: Dictionary) -> String:
	var nick := str(creature.get("nickname", "")).strip_edges()
	if not nick.is_empty():
		return nick
	var sp_id := str(creature.get("species_id", ""))
	if bool(creature.get("is_mega", false)):
		var sp := CreatrezSpecies.get_species(sp_id)
		var mega: Dictionary = sp.get("mega_form", {})
		if not mega.is_empty() and mega.has("name"):
			return str(mega["name"])
	var sp := CreatrezSpecies.get_species(sp_id)
	if not sp.is_empty():
		return str(sp.get("name", sp_id.capitalize()))
	return sp_id.capitalize() if not sp_id.is_empty() else "Creatrez"


static func get_zone_display_name(zone_id: String) -> String:
	var map := {
		"oakhaven_village": "Oakhaven Village",
		"thornwick_town": "Oakhaven Village",
		"wild_area_south": "Wild Area — South Meadow",
		"wild_area_north": "Wild Area — Spire Fields",
		"dynamax_den": "Wild Area — Dynamax Den",
		"verdant_stadium": "Verdant Stadium",
		"crucible_stadium": "Crucible Stadium",
		"maelstrom_stadium": "Maelstrom Stadium",
		"stormspire_stadium": "Stormspire Stadium",
		"crownhold_arena": "Crownhold Arena",
		"eclipse_sanctum": "Eclipse Sanctum",
	}
	if map.has(zone_id):
		return map[zone_id]
	return zone_id.replace("_", " ").capitalize()


static func format_play_time(seconds: float) -> String:
	var total := int(max(0.0, seconds))
	var hrs := total / 3600
	var mins := (total % 3600) / 60
	var secs := total % 60
	if hrs > 0:
		return "%d:%02d:%02d" % [hrs, mins, secs]
	return "%02d:%02d" % [mins, secs]
