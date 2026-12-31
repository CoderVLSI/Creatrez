class_name CreatrezTypes
extends RefCounted

## Complete 18-type elemental chart, display colors, short labels, and glyphs.

const ALL_TYPES: Array = [
	"Normal", "Fire", "Water", "Electric", "Grass", "Ice",
	"Fighting", "Poison", "Ground", "Flying", "Psychic", "Bug",
	"Rock", "Ghost", "Dragon", "Dark", "Steel", "Fairy"
]

const COLORS: Dictionary = {
	"Normal": "#A8A77A",
	"Fire": "#EE8130",
	"Water": "#6390F0",
	"Electric": "#F7D02C",
	"Grass": "#7AC74C",
	"Ice": "#96D9D6",
	"Fighting": "#C22E28",
	"Poison": "#A33EA1",
	"Ground": "#E2BF65",
	"Flying": "#A98FF3",
	"Psychic": "#F95587",
	"Bug": "#A6B91A",
	"Rock": "#B6A136",
	"Ghost": "#735797",
	"Dragon": "#6F35FC",
	"Dark": "#705746",
	"Steel": "#B7B7CE",
	"Fairy": "#D685AD"
}

const SHORT_LABELS: Dictionary = {
	"Normal": "NRM",
	"Fire": "FIR",
	"Water": "WTR",
	"Electric": "ELC",
	"Grass": "GRS",
	"Ice": "ICE",
	"Fighting": "FGT",
	"Poison": "PSN",
	"Ground": "GRD",
	"Flying": "FLY",
	"Psychic": "PSY",
	"Bug": "BUG",
	"Rock": "RCK",
	"Ghost": "GHO",
	"Dragon": "DRG",
	"Dark": "DRK",
	"Steel": "STL",
	"Fairy": "FRY"
}

const ICONS: Dictionary = {
	"Normal": "◆",
	"Fire": "▲",
	"Water": "●",
	"Electric": "⚡",
	"Grass": "✦",
	"Ice": "❄",
	"Fighting": "■",
	"Poison": "☠",
	"Ground": "▬",
	"Flying": "➤",
	"Psychic": "◎",
	"Bug": "❖",
	"Rock": "⬢",
	"Ghost": "◈",
	"Dragon": "♛",
	"Dark": "☾",
	"Steel": "⬡",
	"Fairy": "★"
}

## Attacking type -> { defending_type: multiplier } (only non-1.0 entries listed)
const CHART: Dictionary = {
	"Normal": {
		"Rock": 0.5, "Ghost": 0.0, "Steel": 0.5
	},
	"Fire": {
		"Fire": 0.5, "Water": 0.5, "Grass": 2.0, "Ice": 2.0,
		"Bug": 2.0, "Rock": 0.5, "Dragon": 0.5, "Steel": 2.0
	},
	"Water": {
		"Fire": 2.0, "Water": 0.5, "Grass": 0.5, "Ground": 2.0,
		"Rock": 2.0, "Dragon": 0.5
	},
	"Electric": {
		"Water": 2.0, "Electric": 0.5, "Grass": 0.5, "Ground": 0.0,
		"Flying": 2.0, "Dragon": 0.5
	},
	"Grass": {
		"Fire": 0.5, "Water": 2.0, "Grass": 0.5, "Poison": 0.5,
		"Ground": 2.0, "Flying": 0.5, "Bug": 0.5, "Rock": 2.0,
		"Dragon": 0.5, "Steel": 0.5
	},
	"Ice": {
		"Fire": 0.5, "Water": 0.5, "Grass": 2.0, "Ice": 0.5,
		"Ground": 2.0, "Flying": 2.0, "Dragon": 2.0, "Steel": 0.5
	},
	"Fighting": {
		"Normal": 2.0, "Ice": 2.0, "Poison": 0.5, "Flying": 0.5,
		"Psychic": 0.5, "Bug": 0.5, "Rock": 2.0, "Ghost": 0.0,
		"Dark": 2.0, "Steel": 2.0, "Fairy": 0.5
	},
	"Poison": {
		"Grass": 2.0, "Poison": 0.5, "Ground": 0.5, "Rock": 0.5,
		"Ghost": 0.5, "Steel": 0.0, "Fairy": 2.0
	},
	"Ground": {
		"Fire": 2.0, "Electric": 2.0, "Grass": 0.5, "Poison": 2.0,
		"Flying": 0.0, "Bug": 0.5, "Rock": 2.0, "Steel": 2.0
	},
	"Flying": {
		"Electric": 0.5, "Grass": 2.0, "Fighting": 2.0, "Bug": 2.0,
		"Rock": 0.5, "Steel": 0.5
	},
	"Psychic": {
		"Fighting": 2.0, "Poison": 2.0, "Psychic": 0.5, "Dark": 0.0,
		"Steel": 0.5
	},
	"Bug": {
		"Fire": 0.5, "Grass": 2.0, "Fighting": 0.5, "Poison": 0.5,
		"Flying": 0.5, "Psychic": 2.0, "Ghost": 0.5, "Dark": 2.0,
		"Steel": 0.5, "Fairy": 0.5
	},
	"Rock": {
		"Fire": 2.0, "Ice": 2.0, "Fighting": 0.5, "Ground": 0.5,
		"Flying": 2.0, "Bug": 2.0, "Steel": 0.5
	},
	"Ghost": {
		"Normal": 0.0, "Psychic": 2.0, "Ghost": 2.0, "Dark": 0.5
	},
	"Dragon": {
		"Dragon": 2.0, "Steel": 0.5, "Fairy": 0.0
	},
	"Dark": {
		"Fighting": 0.5, "Psychic": 2.0, "Ghost": 2.0, "Dark": 0.5,
		"Fairy": 0.5
	},
	"Steel": {
		"Fire": 0.5, "Water": 0.5, "Electric": 0.5, "Ice": 2.0,
		"Rock": 2.0, "Steel": 0.5, "Fairy": 2.0
	},
	"Fairy": {
		"Fire": 0.5, "Fighting": 2.0, "Poison": 0.5, "Dragon": 2.0,
		"Dark": 2.0, "Steel": 0.5
	}
}


static func get_all_types() -> Array:
	return ALL_TYPES.duplicate()


static func is_valid_type(type_name: String) -> bool:
	return CHART.has(type_name)


static func get_multiplier(attack_type: String, defender_types: Array) -> float:
	if not CHART.has(attack_type):
		return 1.0
	var row: Dictionary = CHART[attack_type]
	var mult: float = 1.0
	for def_type in defender_types:
		if row.has(def_type):
			mult *= float(row[def_type])
	return mult


static func get_color_hex(type_name: String) -> String:
	return str(COLORS.get(type_name, "#A8A77A"))


static func get_color(type_name: String) -> Color:
	return Color.from_string(get_color_hex(type_name), Color(0.66, 0.65, 0.48))


static func get_short_label(type_name: String) -> String:
	return str(SHORT_LABELS.get(type_name, "???"))


static func get_icon(type_name: String) -> String:
	return str(ICONS.get(type_name, "◆"))


static func get_effectiveness_label(mult: float) -> String:
	if mult == 0.0:
		return "It had no effect!"
	if mult >= 4.0:
		return "It's doubly super effective!"
	if mult > 1.0:
		return "It's super effective!"
	if mult < 1.0:
		return "It's not very effective..."
	return ""
