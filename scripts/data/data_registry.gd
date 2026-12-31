class_name DataRegistry
extends Node

## Central static & autoload-compatible registry for Creatrez game data.
## Exposes species, moves (including Z/Max/G-Max), items, type chart, trainers,
## story nodes, encounters, and creature instance creation.

const _Types = preload("res://scripts/data/types.gd")
const _Moves = preload("res://scripts/data/moves.gd")
const _Species = preload("res://scripts/data/species.gd")
const _Items = preload("res://scripts/data/items.gd")
const _Trainers = preload("res://scripts/data/trainers.gd")
const _Story = preload("res://scripts/data/story_data.gd")


static func get_species(species_id: String) -> Dictionary:
	return _Species.get_species(species_id)


static func get_all_species() -> Array:
	return _Species.get_all_species()


static func get_species_by_type(type_name: String) -> Array:
	return _Species.get_species_by_type(type_name)


static func get_starter_ids() -> Array:
	return _Species.get_starter_ids()


static func get_move(move_id: String) -> Dictionary:
	return _Moves.get_move(move_id)


static func get_all_moves() -> Array:
	return _Moves.get_all_moves()


static func get_z_move(base_move_id: String, species_id: String = "") -> Dictionary:
	return _Moves.get_z_move(base_move_id, species_id)


static func get_max_move(base_move_id: String, species_id: String = "", is_gmax: bool = false) -> Dictionary:
	return _Moves.get_max_move(base_move_id, species_id, is_gmax)


const _ITEM_ALIASES: Dictionary = {
	"pokeball": "aero_ball",
	"great_ball": "great_orb",
	"ultra_ball": "ultra_orb"
}


static func get_item(item_id: String) -> Dictionary:
	var canonical_id: String = str(_ITEM_ALIASES.get(item_id, item_id))
	return _Items.get_item(canonical_id)


static func get_all_items() -> Array:
	return _Items.get_all_items()


static func get_items_by_category(category: String) -> Array:
	return _Items.get_items_by_category(category)


static func get_type_mult(attack_type: String, defender_types: Array) -> float:
	return _Types.get_multiplier(attack_type, defender_types)


static func get_type_color(type_name: String) -> Color:
	return _Types.get_color(type_name)


static func get_type_short_label(type_name: String) -> String:
	return _Types.get_short_label(type_name)


static func get_type_icon(type_name: String) -> String:
	return _Types.get_icon(type_name)


static func get_all_types() -> Array:
	return _Types.get_all_types()


static func get_trainer(trainer_id: String) -> Dictionary:
	return _Trainers.get_trainer(trainer_id)


static func get_all_trainers() -> Array:
	return _Trainers.get_all_trainers()


static func get_gym_leaders() -> Array:
	return _Trainers.get_gym_leaders()


static func get_elite_four() -> Array:
	return _Trainers.get_elite_four()


static func get_story_node(node_id: String) -> Dictionary:
	return _Story.get_story_node(node_id)


static func get_quests() -> Array:
	return _Story.get_quests()


static func get_quests_for_act(act_number: int) -> Array:
	return _Story.get_quests_for_act(act_number)


static func get_encounters(zone_id: String) -> Array:
	return _Trainers.get_encounters(zone_id)


static func roll_wild_encounter(zone_id: String) -> Dictionary:
	var table: Array = get_encounters(zone_id)
	if table.is_empty():
		return {}
	var total_weight: int = 0
	for entry in table:
		total_weight += int(entry.get("weight", 1))
	if total_weight <= 0:
		return {}
	var roll: int = randi() % total_weight
	var running: int = 0
	for entry in table:
		running += int(entry.get("weight", 1))
		if roll < running:
			var min_lv: int = int(entry.get("min_level", 5))
			var max_lv: int = int(entry.get("max_level", min_lv))
			var lv: int = randi_range(min_lv, max(min_lv, max_lv))
			var overrides: Dictionary = {}
			if entry.get("is_dynamax", false):
				overrides["is_dynamax_raid"] = true
			if entry.get("is_gmax", false):
				overrides["has_gmax_factor"] = true
			return create_creature_instance(str(entry["species_id"]), lv, "", (randi() % 256 == 0), "", overrides)
	return {}


static func calc_stats(base_stats: Dictionary, level: int, ivs: Dictionary = {}, evs: Dictionary = {}) -> Dictionary:
	var lv: int = clampi(level, 1, 100)
	var keys: Array = ["hp", "atk", "def", "spa", "spd", "spe"]
	var stats: Dictionary = {}
	for k in keys:
		var base_val: int = int(base_stats.get(k, 50))
		var iv_val: int = int(ivs.get(k, 15))
		var ev_val: int = int(evs.get(k, 0))
		if k == "hp":
			stats[k] = int(floor(((2 * base_val + iv_val + floor(ev_val / 4.0)) * lv) / 100.0)) + lv + 10
		else:
			stats[k] = int(floor(((2 * base_val + iv_val + floor(ev_val / 4.0)) * lv) / 100.0)) + 5
	return stats


static func calc_exp_for_level(level: int) -> int:
	var lv: int = max(1, level)
	return lv * lv * lv


static func create_creature_instance(
	species_id: String,
	level: int,
	nickname: String = "",
	is_shiny: bool = false,
	held_item: String = "",
	overrides: Dictionary = {}
) -> Dictionary:
	var sp: Dictionary = get_species(species_id)
	if sp.is_empty():
		push_warning("DataRegistry.create_creature_instance: unknown species '%s'" % species_id)
		return {}
	var lv: int = clampi(level, 1, 100)
	var ivs: Dictionary = overrides.get("ivs", {
		"hp": randi_range(8, 31),
		"atk": randi_range(8, 31),
		"def": randi_range(8, 31),
		"spa": randi_range(8, 31),
		"spd": randi_range(8, 31),
		"spe": randi_range(8, 31)
	})
	var evs: Dictionary = overrides.get("evs", {
		"hp": 0, "atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0
	})
	var stats: Dictionary = calc_stats(sp["base_stats"], lv, ivs, evs)
	var move_ids: Array = []
	if overrides.has("moves") and overrides["moves"] is Array and not overrides["moves"].is_empty():
		for mid in overrides["moves"]:
			if not get_move(str(mid)).is_empty():
				move_ids.append(str(mid))
	else:
		var learnset: Array = sp.get("learnset", [])
		for entry in learnset:
			if int(entry.get("level", 1)) <= lv:
				var m_id: String = str(entry.get("move_id", ""))
				if m_id != "" and not move_ids.has(m_id) and not get_move(m_id).is_empty():
					move_ids.append(m_id)
		while move_ids.size() > 4:
			move_ids.pop_front()
	if move_ids.is_empty():
		move_ids.append("tackle")

	var move_pp: Dictionary = {}
	var move_entries: Array = []
	for mid in move_ids:
		var m_def: Dictionary = get_move(str(mid))
		var m_pp: int = int(m_def.get("pp", 15))
		move_pp[mid] = m_pp
		move_entries.append({
			"id": str(mid),
			"pp": m_pp,
			"max_pp": m_pp
		})

	var gmax_def: Dictionary = sp.get("gmax_form", {})
	var has_gmax: bool = bool(overrides.get("has_gmax_factor", not gmax_def.is_empty()))
	var exp_cur: int = calc_exp_for_level(lv)
	var exp_next: int = calc_exp_for_level(lv + 1)
	var max_hp_val: int = int(stats["hp"])

	return {
		"uid": "%s_%d_%d" % [species_id, Time.get_ticks_usec(), randi() % 99999],
		"species_id": species_id,
		"name": nickname if nickname != "" else str(sp["name"]),
		"nickname": nickname,
		"level": lv,
		"xp": exp_cur,
		"xp_to_next": exp_next,
		"exp": exp_cur,
		"exp_to_next": exp_next,
		"types": sp["types"].duplicate(),
		"ability": str(sp.get("ability", "")),
		"ivs": ivs,
		"evs": evs,
		"max_hp": max_hp_val,
		"current_hp": max_hp_val,
		"hp": max_hp_val,
		"stats": stats,
		"moves": move_entries,
		"move_pp": move_pp,
		"status": "",
		"is_shiny": is_shiny,
		"held_item": held_item,
		"is_mega": false,
		"is_dynamax": false,
		"dynamax_turns": 0,
		"has_gmax_factor": has_gmax,
		"can_mega": bool(overrides.get("can_mega", not sp.get("mega_form", {}).is_empty())),
		"can_z_move": bool(overrides.get("can_z_move", true)),
		"can_dynamax": bool(overrides.get("can_dynamax", true)),
		"is_dynamax_raid": bool(overrides.get("is_dynamax_raid", false)),
		"colors": sp.get("colors", {}).duplicate(true),
		"model_id": str(sp.get("model_id", species_id))
	}


static func build_trainer_party(trainer_id: String) -> Array:
	var trainer: Dictionary = get_trainer(trainer_id)
	var party: Array = []
	if trainer.is_empty():
		return party
	for member in trainer.get("party", []):
		var overrides: Dictionary = {}
		if member.has("moves"):
			overrides["moves"] = member["moves"]
		if member.has("can_mega"):
			overrides["can_mega"] = member["can_mega"]
		if member.has("can_z_move"):
			overrides["can_z_move"] = member["can_z_move"]
		if member.has("can_dynamax"):
			overrides["can_dynamax"] = member["can_dynamax"]
		if member.has("can_gmax"):
			overrides["has_gmax_factor"] = member["can_gmax"]
		var inst: Dictionary = create_creature_instance(
			str(member["species_id"]),
			int(member.get("level", 10)),
			"",
			false,
			str(member.get("held_item", "")),
			overrides
		)
		if not inst.is_empty():
			party.append(inst)
	return party
