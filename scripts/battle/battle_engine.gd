class_name BattleEngine
extends RefCounted

## Pure-logic turn-based battle engine for Creatrez.
## Headless-testable with zero UI or 3D scene dependencies.
## Supports 18-type chart, STAB, speed/priority, accuracy, crit, stat stages (-6..+6),
## weather, terrain, status conditions, Mega Evolution, Z-Moves, Dynamax/Gigantamax (3 turns),
## authentic capture formula, XP/leveling, and evolution checks.

const DataRegistry = preload("res://scripts/data/data_registry.gd")
const CreatrezTypes = preload("res://scripts/data/types.gd")

const STAT_KEYS: Array[String] = ["atk", "def", "spa", "spd", "spe"]
const ALL_STAGE_KEYS: Array[String] = ["atk", "def", "spa", "spd", "spe", "acc", "eva"]
const DYNAMAX_DURATION: int = 3
const WEATHER_DEFAULT_TURNS: int = 5
const TERRAIN_DEFAULT_TURNS: int = 5

const ORB_ALIASES: Dictionary = {
	"pokeball": "aero_ball",
	"great_ball": "great_orb",
	"ultra_ball": "ultra_orb",
	"master_ball": "master_crown",
}

const STATUS_ALIASES: Dictionary = {
	"brn": "burn",
	"par": "paralyze",
	"psn": "poison",
	"slp": "sleep",
	"frz": "freeze",
}

const STATUS_CATCH_BONUS: Dictionary = {
	"sleep": 2.5,
	"freeze": 2.5,
	"paralyze": 1.5,
	"burn": 1.5,
	"poison": 1.5,
}

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var battle_context: Dictionary = {}
var player_party: Array[Dictionary] = []
var enemy_party: Array[Dictionary] = []
var player_active_idx: int = 0
var enemy_active_idx: int = 0

var player_stages: Dictionary = {}
var enemy_stages: Dictionary = {}
var player_volatile: Dictionary = {}
var enemy_volatile: Dictionary = {}

var player_gimmick_used: Dictionary = {"mega": false, "z_move": false, "dynamax": false}
var enemy_gimmick_used: Dictionary = {"mega": false, "z_move": false, "dynamax": false}
var unlocked_gimmicks: Dictionary = {"mega_ring": true, "z_ring": true, "dynamax_band": true}

var weather: String = ""
var weather_turns: int = 0
var terrain: String = ""
var terrain_turns: int = 0

var turn_number: int = 0
var is_over: bool = false
var outcome: String = ""
var xp_awards: Dictionary = {}
var participants: Dictionary = {}
var caught_creature: Dictionary = {}
var pending_evolutions: Array[Dictionary] = []
var pending_move_learns: Array[Dictionary] = []

## If true, emits EventBus signals when running inside a SceneTree with EventBus autoload.
var emit_bus_signals: bool = true
## Set false by BattleScene so timed event playback emits log messages once without duplicates.
var emit_message_to_bus: bool = true

## Internal snapshots so Mega Evolution / Dynamax revert cleanly.
var _mega_backups: Dictionary = {}
var _dynamax_backups: Dictionary = {}


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	_reset_stages("player")
	_reset_stages("enemy")
	_reset_volatile("player")
	_reset_volatile("enemy")


# --- Static Helpers ---

static func normalize_status(raw_status: String) -> String:
	var s := raw_status.strip_edges().to_lower()
	return str(STATUS_ALIASES.get(s, s))


static func get_stage_multiplier(stage: int) -> float:
	var s := clampi(stage, -6, 6)
	if s >= 0:
		return (2.0 + float(s)) / 2.0
	return 2.0 / (2.0 - float(s))


static func get_acc_eva_multiplier(stage: int) -> float:
	var s := clampi(stage, -6, 6)
	if s >= 0:
		return (3.0 + float(s)) / 3.0
	return 3.0 / (3.0 - float(s))


static func get_hp(creature: Dictionary) -> int:
	if creature.has("hp"):
		return int(creature["hp"])
	return int(creature.get("current_hp", 0))


static func set_hp(creature: Dictionary, value: int) -> void:
	var max_hp: int = maxi(1, int(creature.get("max_hp", 1)))
	var clamped := clampi(value, 0, max_hp)
	creature["hp"] = clamped
	creature["current_hp"] = clamped


static func get_move_ids(creature: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var raw_moves: Variant = creature.get("moves", [])
	if raw_moves is Array:
		for m in raw_moves:
			if m is String:
				out.append(m)
			elif m is Dictionary and m.has("id"):
				out.append(str(m["id"]))
	return out


static func get_move_pp(creature: Dictionary, move_id: String) -> int:
	var move_pp: Variant = creature.get("move_pp", {})
	if move_pp is Dictionary and move_pp.has(move_id):
		return int(move_pp[move_id])
	var raw_moves: Variant = creature.get("moves", [])
	if raw_moves is Array:
		for m in raw_moves:
			if m is Dictionary and str(m.get("id", "")) == move_id:
				return int(m.get("pp", 10))
	var m_def := DataRegistry.get_move(move_id)
	return int(m_def.get("pp", m_def.get("max_pp", 10)))


static func set_move_pp(creature: Dictionary, move_id: String, new_pp: int) -> void:
	var clamped: int = max(0, new_pp)
	if not creature.has("move_pp") or not (creature["move_pp"] is Dictionary):
		creature["move_pp"] = {}
	creature["move_pp"][move_id] = clamped
	var raw_moves: Variant = creature.get("moves", [])
	if raw_moves is Array:
		for m in raw_moves:
			if m is Dictionary and str(m.get("id", "")) == move_id:
				m["pp"] = clamped


static func normalize_creature(raw: Dictionary) -> Dictionary:
	var c := raw.duplicate(true)
	var sp_id := str(c.get("species_id", ""))
	var sp := DataRegistry.get_species(sp_id)

	if not c.has("uid") or str(c["uid"]).is_empty():
		c["uid"] = "%s_%d" % [sp_id, randi() % 999999]
	if not c.has("name") or str(c["name"]).is_empty():
		var nick := str(c.get("nickname", ""))
		c["name"] = nick if nick != "" else str(sp.get("name", sp_id.capitalize()))
	if not c.has("level"):
		c["level"] = 5
	if not c.has("types") or not (c["types"] is Array) or c["types"].is_empty():
		c["types"] = sp.get("types", ["Normal"]).duplicate()
	if not c.has("stats") or not (c["stats"] is Dictionary) or c["stats"].is_empty():
		c["stats"] = DataRegistry.calc_stats(sp.get("base_stats", {}), int(c["level"]))
	if not c.has("max_hp"):
		c["max_hp"] = max(1, int(c["stats"].get("hp", 20)))
	var cur_hp := get_hp(c) if (c.has("hp") or c.has("current_hp")) else int(c["max_hp"])
	set_hp(c, cur_hp)

	c["status"] = normalize_status(str(c.get("status", "")))
	if not c.has("is_mega"):
		c["is_mega"] = false
	if not c.has("is_dynamax"):
		c["is_dynamax"] = false
	if not c.has("dynamax_turns"):
		c["dynamax_turns"] = 0
	if not c.has("has_gmax_factor"):
		c["has_gmax_factor"] = not sp.get("gmax_form", {}).is_empty()
	if not c.has("ability"):
		c["ability"] = str(sp.get("ability", ""))
	if not c.has("exp"):
		c["exp"] = int(c.get("xp", DataRegistry.calc_exp_for_level(int(c["level"]))))
	if not c.has("exp_to_next"):
		c["exp_to_next"] = int(c.get("xp_to_next", DataRegistry.calc_exp_for_level(int(c["level"]) + 1)))
	if not c.has("move_pp") or not (c["move_pp"] is Dictionary):
		c["move_pp"] = {}
	for mid in get_move_ids(c):
		if not c["move_pp"].has(mid):
			c["move_pp"][mid] = get_move_pp(c, mid)
	return c


# --- Setup & Lifecycle ---

func start_battle(
	context: Dictionary,
	p_party: Array,
	e_party: Array,
	gimmicks: Dictionary = {}
) -> Dictionary:
	battle_context = context.duplicate(true)
	player_party.clear()
	enemy_party.clear()
	_mega_backups.clear()
	_dynamax_backups.clear()
	xp_awards.clear()
	participants.clear()
	caught_creature.clear()
	pending_evolutions.clear()
	pending_move_learns.clear()

	for c in p_party:
		if c is Dictionary and not c.is_empty():
			player_party.append(normalize_creature(c))
	for c in e_party:
		if c is Dictionary and not c.is_empty():
			enemy_party.append(normalize_creature(c))

	if not gimmicks.is_empty():
		unlocked_gimmicks = gimmicks.duplicate(true)
	else:
		unlocked_gimmicks = {
			"mega_ring": bool(battle_context.get("allow_mega", true)),
			"z_ring": bool(battle_context.get("allow_z_move", true)),
			"dynamax_band": bool(battle_context.get("allow_dynamax", true)),
		}

	player_gimmick_used = {"mega": false, "z_move": false, "dynamax": false}
	enemy_gimmick_used = {"mega": false, "z_move": false, "dynamax": false}

	weather = str(battle_context.get("weather", ""))
	weather_turns = WEATHER_DEFAULT_TURNS if weather != "" else 0
	terrain = str(battle_context.get("terrain", ""))
	terrain_turns = TERRAIN_DEFAULT_TURNS if terrain != "" else 0

	turn_number = 0
	is_over = false
	outcome = ""

	player_active_idx = _find_first_alive(player_party)
	enemy_active_idx = _find_first_alive(enemy_party)

	_reset_stages("player")
	_reset_stages("enemy")
	_reset_volatile("player")
	_reset_volatile("enemy")

	if player_active_idx >= 0:
		participants[str(player_party[player_active_idx].get("uid", ""))] = true

	var init_events: Array[Dictionary] = []
	var enemy_active := get_active("enemy")
	if not enemy_active.is_empty():
		var kind := str(battle_context.get("kind", "wild"))
		if kind == "wild":
			init_events.append(_make_msg("A wild %s appeared!" % str(enemy_active["name"])))
		else:
			var t_name := str(battle_context.get("trainer_name", "Challenger"))
			init_events.append(_make_msg("%s sent out %s!" % [t_name, str(enemy_active["name"])]))

		# Raid / Den Dynamax bosses start already Dynamaxed!
		if bool(enemy_active.get("is_dynamax_raid", false)) and not bool(enemy_active.get("is_dynamax", false)):
			var d_res := activate_dynamax("enemy", bool(enemy_active.get("has_gmax_factor", false)))
			if bool(d_res.get("ok", false)):
				init_events.append_array(d_res.get("events", []))

	_emit_bus("battle_started", [battle_context])
	return {"ok": true, "events": init_events}


func _find_first_alive(party_arr: Array[Dictionary]) -> int:
	for i in range(party_arr.size()):
		if get_hp(party_arr[i]) > 0:
			return i
	return -1


func _reset_stages(side: String) -> void:
	var d := {}
	for k in ALL_STAGE_KEYS:
		d[k] = 0
	if side == "player":
		player_stages = d
	else:
		enemy_stages = d


func _reset_volatile(side: String) -> void:
	var v := {
		"protected": false,
		"flinched": false,
		"sleep_turns": 0,
		"protect_streak": 0,
	}
	if side == "player":
		player_volatile = v
	else:
		enemy_volatile = v


func get_party(side: String) -> Array[Dictionary]:
	return player_party if side == "player" else enemy_party


func get_active_idx(side: String) -> int:
	return player_active_idx if side == "player" else enemy_active_idx


func get_active(side: String) -> Dictionary:
	var p := get_party(side)
	var idx := get_active_idx(side)
	if idx >= 0 and idx < p.size():
		return p[idx]
	return {}


func get_other_side(side: String) -> String:
	return "enemy" if side == "player" else "player"


func get_stages(side: String) -> Dictionary:
	return player_stages if side == "player" else enemy_stages


func get_volatile(side: String) -> Dictionary:
	return player_volatile if side == "player" else enemy_volatile


func get_gimmick_used(side: String) -> Dictionary:
	return player_gimmick_used if side == "player" else enemy_gimmick_used


func has_alive_bench(side: String) -> bool:
	var p := get_party(side)
	var idx := get_active_idx(side)
	for i in range(p.size()):
		if i != idx and get_hp(p[i]) > 0:
			return true
	return false


func count_alive(side: String) -> int:
	var count := 0
	for c in get_party(side):
		if get_hp(c) > 0:
			count += 1
	return count


# --- Gimmick Availability Checks ---

func can_mega_evolve(side: String) -> bool:
	if not bool(battle_context.get("allow_mega", true)):
		return false
	if side == "player" and not bool(unlocked_gimmicks.get("mega_ring", false)):
		return false
	if bool(get_gimmick_used(side).get("mega", false)):
		return false
	var c := get_active(side)
	if c.is_empty() or get_hp(c) <= 0:
		return false
	if bool(c.get("is_mega", false)) or bool(c.get("is_dynamax", false)):
		return false
	var sp := DataRegistry.get_species(str(c.get("species_id", "")))
	var mega_form: Dictionary = sp.get("mega_form", {})
	if mega_form.is_empty():
		return false
	var required_stone := str(mega_form.get("stone_id", ""))
	var held := str(c.get("held_item", ""))
	if required_stone != "" and held != required_stone:
		return false
	return true


func can_use_z_move(side: String) -> Dictionary:
	var empty := {"allowed": false, "move_indices": [], "z_moves": []}
	if not bool(battle_context.get("allow_z_move", true)):
		return empty
	if side == "player" and not bool(unlocked_gimmicks.get("z_ring", false)):
		return empty
	if bool(get_gimmick_used(side).get("z_move", false)):
		return empty
	var c := get_active(side)
	if c.is_empty() or get_hp(c) <= 0:
		return empty
	if bool(c.get("is_dynamax", false)):
		return empty
	var held := str(c.get("held_item", ""))
	if held.is_empty():
		return empty
	var item := DataRegistry.get_item(held)
	if item.is_empty() or str(item.get("category", "")) != "z_crystal":
		return empty

	var req_species := str(item.get("species_id", ""))
	var sp_id := str(c.get("species_id", ""))
	if req_species != "" and req_species != sp_id:
		return empty
	var crystal_element := str(item.get("element", ""))
	var move_ids := get_move_ids(c)
	var valid_indices: Array[int] = []
	var z_list: Array[Dictionary] = []

	for i in range(move_ids.size()):
		var mid := move_ids[i]
		var m_def := DataRegistry.get_move(mid)
		if m_def.is_empty():
			continue
		if crystal_element == "" or str(m_def.get("type", "")) == crystal_element:
			var z_def := DataRegistry.get_z_move(mid, sp_id)
			if not z_def.is_empty():
				valid_indices.append(i)
				z_list.append(z_def)

	return {
		"allowed": not valid_indices.is_empty(),
		"move_indices": valid_indices,
		"z_moves": z_list,
	}


func can_dynamax(side: String) -> bool:
	if not bool(battle_context.get("allow_dynamax", true)):
		return false
	if side == "player" and not bool(unlocked_gimmicks.get("dynamax_band", false)):
		return false
	if bool(get_gimmick_used(side).get("dynamax", false)):
		return false
	var c := get_active(side)
	if c.is_empty() or get_hp(c) <= 0:
		return false
	if bool(c.get("is_dynamax", false)) or bool(c.get("is_mega", false)):
		return false
	if not bool(c.get("can_dynamax", true)):
		return false
	return true


func get_available_moves(side: String, preview_dynamax: bool = false, preview_z: bool = false) -> Array[Dictionary]:
	var c := get_active(side)
	var opp := get_active(get_other_side(side))
	var out: Array[Dictionary] = []
	if c.is_empty():
		return out
	var sp_id := str(c.get("species_id", ""))
	var sp := DataRegistry.get_species(sp_id)
	var is_dmax := bool(c.get("is_dynamax", false)) or preview_dynamax
	var is_gmax: bool = bool(c.get("has_gmax_factor", false)) and not Dictionary(sp.get("gmax_form", {})).is_empty()
	var z_info := can_use_z_move(side) if preview_z else {"allowed": false, "move_indices": []}
	var opp_types: Array = opp.get("types", []) if not opp.is_empty() else []
	var move_ids := get_move_ids(c)

	for i in range(move_ids.size()):
		var mid := move_ids[i]
		var base_move := DataRegistry.get_move(mid)
		if base_move.is_empty():
			continue
		var m_def: Dictionary
		if is_dmax:
			m_def = DataRegistry.get_max_move(mid, sp_id, is_gmax)
		elif preview_z and bool(z_info["allowed"]) and z_info["move_indices"].has(i):
			m_def = DataRegistry.get_z_move(mid, sp_id)
		else:
			m_def = base_move.duplicate(true)

		var eff: float = 1.0
		if not opp_types.is_empty() and str(m_def.get("category", "")) != "status":
			eff = DataRegistry.get_type_mult(str(m_def.get("type", "Normal")), opp_types)

		m_def["move_index"] = i
		m_def["base_id"] = mid
		m_def["pp"] = get_move_pp(c, mid)
		m_def["max_pp"] = int(base_move.get("pp", 15))
		m_def["effectiveness"] = eff
		out.append(m_def)
	return out


# --- Gimmick Activation ---

func perform_mega_evolution(side: String) -> Dictionary:
	if not can_mega_evolve(side):
		return {"ok": false, "events": []}
	var c := get_active(side)
	var sp_id := str(c.get("species_id", ""))
	var sp := DataRegistry.get_species(sp_id)
	var mega_form: Dictionary = sp.get("mega_form", {})
	var uid := str(c.get("uid", ""))

	_mega_backups[uid] = {
		"name": c.get("name", ""),
		"types": c.get("types", []).duplicate(),
		"ability": c.get("ability", ""),
		"stats": c.get("stats", {}).duplicate(true),
	}

	var lv := int(c.get("level", 50))
	var ivs: Dictionary = c.get("ivs", {})
	var evs: Dictionary = c.get("evs", {})
	var old_hp := get_hp(c)
	var old_max_hp := int(c.get("max_hp", 1))
	var new_stats := DataRegistry.calc_stats(mega_form.get("base_stats", sp.get("base_stats", {})), lv, ivs, evs)
	new_stats["hp"] = old_max_hp

	c["name"] = str(mega_form.get("name", "Mega " + str(c.get("name", ""))))
	c["types"] = mega_form.get("types", c["types"]).duplicate()
	c["ability"] = str(mega_form.get("ability", c.get("ability", "")))
	c["stats"] = new_stats
	c["is_mega"] = true
	set_hp(c, old_hp)

	var used := get_gimmick_used(side)
	used["mega"] = true

	var form_id := str(mega_form.get("id", "mega_" + sp_id))
	var accent := str(mega_form.get("color_accent", "#FDE047"))
	var events: Array[Dictionary] = [
		{
			"kind": "mega",
			"side": side,
			"creature": c.duplicate(true),
			"form_id": form_id,
			"form_name": str(c["name"]),
			"accent_color": accent,
			"scale": float(mega_form.get("scale", 1.18)),
		},
		_make_msg("%s's %s reacted to the Mega Ring! It Mega Evolved into %s!" % [
			"Your" if side == "player" else "Enemy",
			str(sp.get("name", sp_id)),
			str(c["name"]),
		]),
	]
	_emit_bus("gimmick_triggered", ["mega", side, c])
	_emit_bus("mega_evolved", [side, c, form_id])
	return {"ok": true, "events": events, "form_id": form_id}


func activate_dynamax(side: String, force_gmax: bool = false) -> Dictionary:
	if not bool(battle_context.get("allow_dynamax", true)):
		return {"ok": false, "events": []}
	var c := get_active(side)
	if c.is_empty() or get_hp(c) <= 0:
		return {"ok": false, "events": []}
	if bool(c.get("is_dynamax", false)):
		return {"ok": false, "events": []}
	if bool(get_gimmick_used(side).get("dynamax", false)) and not bool(c.get("is_dynamax_raid", false)):
		return {"ok": false, "events": []}

	var sp_id := str(c.get("species_id", ""))
	var sp := DataRegistry.get_species(sp_id)
	var gmax_form: Dictionary = sp.get("gmax_form", {})
	var is_gmax := (force_gmax or bool(c.get("has_gmax_factor", false))) and not gmax_form.is_empty()
	var uid := str(c.get("uid", ""))

	var old_max_hp: int = maxi(1, int(c.get("max_hp", 1)))
	var old_hp: int = maxi(1, get_hp(c))

	_dynamax_backups[uid] = {
		"name": c.get("name", ""),
		"max_hp": old_max_hp,
	}

	var new_max_hp: int = old_max_hp * 2
	var new_hp := clampi(int(ceil(float(old_hp) * float(new_max_hp) / float(old_max_hp))), 1, new_max_hp)

	c["max_hp"] = new_max_hp
	if c.has("stats") and c["stats"] is Dictionary:
		c["stats"]["hp"] = new_max_hp
	set_hp(c, new_hp)
	c["is_dynamax"] = true
	c["is_gmax"] = is_gmax
	c["dynamax_turns"] = DYNAMAX_DURATION

	var used := get_gimmick_used(side)
	used["dynamax"] = true

	var dmax_name := str(gmax_form.get("name", "Dynamax " + str(c.get("name", "")))) if is_gmax else ("Dynamax " + str(c.get("name", "")))
	var tint := str(gmax_form.get("color_tint", "#EC4899")) if is_gmax else "#EC4899"
	var scale_val := float(gmax_form.get("scale", 2.8)) if is_gmax else 2.8

	var events: Array[Dictionary] = [
		{
			"kind": "dynamax",
			"side": side,
			"creature": c.duplicate(true),
			"is_gmax": is_gmax,
			"display_name": dmax_name,
			"duration_turns": DYNAMAX_DURATION,
			"scale": scale_val,
			"tint_color": tint,
		},
		_make_msg("%s %s! Max HP doubled to %d!" % [
			("GIGANTAMAX! " + dmax_name + " towered over the arena") if is_gmax else (str(c["name"]) + " Dynamaxed"),
			"with crimson-violet storm energy" if is_gmax else "into a towering titan",
			new_max_hp,
		]),
	]
	_emit_bus("gimmick_triggered", ["gigantamax" if is_gmax else "dynamax", side, c])
	_emit_bus("dynamaxed", [side, c, DYNAMAX_DURATION])
	_emit_bus("battle_hp_changed", [side, uid, new_hp, new_max_hp])
	return {"ok": true, "events": events, "is_gmax": is_gmax}


func revert_dynamax(side: String, emit_signal_flag: bool = true) -> Dictionary:
	var c := get_active(side)
	if c.is_empty() or not bool(c.get("is_dynamax", false)):
		return {"ok": false, "events": []}
	var uid := str(c.get("uid", ""))
	var old_max: int = maxi(1, int(c.get("max_hp", 1)))
	var old_hp := get_hp(c)

	var base_max := int(ceil(float(old_max) / 2.0))
	if _dynamax_backups.has(uid):
		base_max = max(1, int(_dynamax_backups[uid].get("max_hp", base_max)))
		c["name"] = str(_dynamax_backups[uid].get("name", c.get("name", "")))
		_dynamax_backups.erase(uid)

	var restored_hp := 0
	if old_hp > 0:
		restored_hp = clampi(int(ceil(float(old_hp) * float(base_max) / float(old_max))), 1, base_max)

	c["max_hp"] = base_max
	if c.has("stats") and c["stats"] is Dictionary:
		c["stats"]["hp"] = base_max
	set_hp(c, restored_hp)
	c["is_dynamax"] = false
	c["is_gmax"] = false
	c["dynamax_turns"] = 0

	var events: Array[Dictionary] = [
		{
			"kind": "dynamax_end",
			"side": side,
			"creature": c.duplicate(true),
		},
		_make_msg("%s's Dynamax energy faded, returning to normal size." % str(c.get("name", "Creature"))),
	]
	if emit_signal_flag:
		_emit_bus("dynamax_ended", [side, c])
		_emit_bus("battle_hp_changed", [side, uid, restored_hp, base_max])
	return {"ok": true, "events": events}


func _revert_all_transient_states() -> void:
	for p_side in ["player", "enemy"]:
		var party_arr := get_party(p_side)
		for c in party_arr:
			var uid := str(c.get("uid", ""))
			if bool(c.get("is_dynamax", false)):
				var old_max: int = maxi(1, int(c.get("max_hp", 1)))
				var old_hp := get_hp(c)
				var base_max := int(_dynamax_backups.get(uid, {}).get("max_hp", int(ceil(float(old_max) / 2.0))))
				var new_hp := 0 if old_hp <= 0 else clampi(int(ceil(float(old_hp) * float(base_max) / float(old_max))), 1, base_max)
				c["max_hp"] = base_max
				if c.has("stats") and c["stats"] is Dictionary:
					c["stats"]["hp"] = base_max
				set_hp(c, new_hp)
				c["is_dynamax"] = false
				c["is_gmax"] = false
				c["dynamax_turns"] = 0
			if bool(c.get("is_mega", false)) and _mega_backups.has(uid):
				var bk: Dictionary = _mega_backups[uid]
				c["name"] = bk["name"]
				c["types"] = bk["types"].duplicate()
				c["ability"] = bk["ability"]
				c["stats"] = bk["stats"].duplicate(true)
				c["is_mega"] = false
	_mega_backups.clear()
	_dynamax_backups.clear()


# --- Damage Calculation ---

func calculate_damage(
	attacker: Dictionary,
	defender: Dictionary,
	move: Dictionary,
	atk_stages: Dictionary,
	def_stages: Dictionary,
	is_crit: bool = false,
	force_random: float = -1.0
) -> Dictionary:
	var power := int(move.get("power", 0))
	var category := str(move.get("category", "physical"))
	var move_type := str(move.get("type", "Normal"))
	if power <= 0 or category == "status":
		return {"damage": 0, "effectiveness": 1.0, "stab": false, "is_crit": false}

	var def_types: Array = defender.get("types", ["Normal"])
	var effectiveness := DataRegistry.get_type_mult(move_type, def_types)
	if effectiveness == 0.0:
		return {"damage": 0, "effectiveness": 0.0, "stab": false, "is_crit": false}

	var lv := float(attacker.get("level", 1))
	var atk_key := "atk" if category == "physical" else "spa"
	var def_key := "def" if category == "physical" else "spd"

	var atk_stage := int(atk_stages.get(atk_key, 0))
	var def_stage := int(def_stages.get(def_key, 0))
	if is_crit:
		atk_stage = max(0, atk_stage)
		def_stage = min(0, def_stage)

	var atk_stat := float(attacker.get("stats", {}).get(atk_key, 10)) * get_stage_multiplier(atk_stage)
	var def_stat: float = maxf(1.0, float(defender.get("stats", {}).get(def_key, 10)) * get_stage_multiplier(def_stage))

	# Burn halves physical Attack
	if category == "physical" and normalize_status(str(attacker.get("status", ""))) == "burn":
		atk_stat *= 0.5

	var base_dmg: float = (((2.0 * lv / 5.0 + 2.0) * float(power) * (atk_stat / def_stat)) / 50.0) + 2.0

	var stab: bool = move_type in attacker.get("types", [])
	var modifier := 1.0
	if stab:
		modifier *= 1.5
	modifier *= effectiveness
	if is_crit:
		modifier *= 1.5

	# Weather modifiers
	if weather == "sun":
		if move_type == "Fire":
			modifier *= 1.5
		elif move_type == "Water":
			modifier *= 0.5
	elif weather == "rain":
		if move_type == "Water":
			modifier *= 1.5
		elif move_type == "Fire":
			modifier *= 0.5

	# Terrain modifiers
	if terrain == "electric" and move_type == "Electric":
		modifier *= 1.3
	elif terrain == "grassy" and move_type == "Grass":
		modifier *= 1.3
	elif terrain == "psychic" and move_type == "Psychic":
		modifier *= 1.3
	elif terrain == "misty" and move_type == "Dragon":
		modifier *= 0.5

	var rand_factor := force_random if force_random >= 0.0 else rng.randf_range(0.85, 1.0)
	modifier *= rand_factor

	var total: int = maxi(1, int(floor(base_dmg * modifier)))
	return {
		"damage": total,
		"effectiveness": effectiveness,
		"stab": stab,
		"is_crit": is_crit,
		"rand_factor": rand_factor,
	}


# --- Capture System ---

func attempt_capture(ball_id: String) -> Dictionary:
	var events: Array[Dictionary] = []
	var can_catch := bool(battle_context.get("can_catch", battle_context.get("kind", "wild") == "wild"))
	if not can_catch:
		events.append(_make_msg("You can't capture a trainer's creature!"))
		return {"ok": false, "success": false, "shakes": 0, "events": events}

	var resolved_id := str(ORB_ALIASES.get(ball_id, ball_id))
	var ball := DataRegistry.get_item(resolved_id)
	if ball.is_empty():
		ball = {"id": resolved_id, "name": resolved_id.capitalize(), "catch_mult": 1.0, "color": "#E5484D"}

	var target := get_active("enemy")
	if target.is_empty() or get_hp(target) <= 0:
		return {"ok": false, "success": false, "shakes": 0, "events": events}

	var sp := DataRegistry.get_species(str(target.get("species_id", "")))
	var catch_rate := float(sp.get("catch_rate", 45))
	var ball_mult := float(ball.get("catch_mult", 1.0))

	# Conditional ball multipliers (Dusk Orb, Den Orb)
	var cond := str(ball.get("condition", ""))
	if cond == "dynamax" and (bool(target.get("is_dynamax", false)) or bool(target.get("is_dynamax_raid", false))):
		ball_mult = 3.5
	elif cond == "dark_or_den":
		var zone := str(battle_context.get("zone_id", ""))
		if zone.contains("den") or zone.contains("eclipse") or zone.contains("dark"):
			ball_mult = 3.0

	var max_hp := float(max(1, int(target.get("max_hp", 1))))
	var cur_hp := float(max(1, get_hp(target)))
	var status_str := normalize_status(str(target.get("status", "")))
	var status_bonus := float(STATUS_CATCH_BONUS.get(status_str, 1.0))

	events.append(_make_msg("You threw a %s!" % str(ball.get("name", "Capture Orb"))))
	_emit_bus("capture_attempted", [resolved_id, target])

	var success := false
	var shakes := 0
	var a := ((3.0 * max_hp - 2.0 * cur_hp) * catch_rate * ball_mult) / (3.0 * max_hp) * status_bonus
	var b := 65536.0

	if resolved_id == "master_crown" or ball_mult >= 255.0 or a >= 255.0:
		success = true
		shakes = 3
	else:
		a = max(1.0, a)
		b = floor(65536.0 / pow(255.0 / a, 0.1875))
		success = true
		for i in range(3):
			var roll := rng.randi_range(0, 65535)
			if float(roll) < b:
				shakes += 1
			else:
				success = false
				break

	events.append({
		"kind": "capture_attempt",
		"ball_id": resolved_id,
		"ball_name": str(ball.get("name", "Capture Orb")),
		"ball_color": str(ball.get("color", "#E5484D")),
		"shakes": shakes,
		"caught": success,
		"target_name": str(target.get("name", "Creature")),
	})

	if success:
		_revert_all_transient_states()
		caught_creature = target.duplicate(true)
		caught_creature["is_dynamax"] = false
		caught_creature["is_dynamax_raid"] = false
		caught_creature["dynamax_turns"] = 0
		caught_creature["is_mega"] = false
		is_over = true
		outcome = "caught"
		events.append(_make_msg("Gotcha! %s was caught!" % str(caught_creature.get("name", "Creature"))))
		events.append({"kind": "capture_success", "creature": caught_creature.duplicate(true)})
		_emit_bus("capture_succeeded", [resolved_id, caught_creature])
		_emit_bus("creature_caught", [caught_creature])
	else:
		var break_msgs := [
			"Oh no! The creature broke free right away!",
			"Aww! It appeared to be caught!",
			"Aargh! Almost had it!",
			"Gah! It was so close, too!",
		]
		events.append(_make_msg(break_msgs[clampi(shakes, 0, 3)]))
		events.append({"kind": "capture_fail", "shakes": shakes})
		_emit_bus("capture_failed", [resolved_id, target, shakes])

	return {
		"ok": true,
		"success": success,
		"shakes": shakes,
		"a_value": a,
		"b_value": b,
		"caught_creature": caught_creature,
		"events": events,
	}


# --- Turn Resolution ---

func execute_turn(player_action: Dictionary, enemy_action: Dictionary) -> Dictionary:
	if is_over:
		return {"turn": turn_number, "events": [], "is_over": true, "outcome": outcome, "result": build_result()}

	turn_number += 1
	player_volatile["protected"] = false
	player_volatile["flinched"] = false
	enemy_volatile["protected"] = false
	enemy_volatile["flinched"] = false

	var events: Array[Dictionary] = []
	_emit_bus("battle_turn_started", [turn_number])

	# Handle player Run immediately
	if str(player_action.get("type", "")) == "run":
		var can_run := bool(battle_context.get("can_run", battle_context.get("kind", "wild") == "wild"))
		if can_run:
			_revert_all_transient_states()
			is_over = true
			outcome = "ran"
			events.append(_make_msg("Got away safely!"))
			events.append({"kind": "run", "success": true})
			var res := build_result()
			_emit_bus("battle_ended", [res])
			return {"turn": turn_number, "events": events, "is_over": true, "outcome": outcome, "result": res}
		events.append(_make_msg("You can't flee from a trainer battle!"))

	# Pre-turn gimmick triggers (Mega Evolution / Dynamax happen before moves)
	var pre_order: Array[Dictionary] = [
		{"side": "player", "action": player_action},
		{"side": "enemy", "action": enemy_action},
	]
	for entry in pre_order:
		var side: String = entry["side"]
		var act: Dictionary = entry["action"]
		if str(act.get("type", "move")) == "move":
			if bool(act.get("use_mega", false)):
				var m_res := perform_mega_evolution(side)
				if bool(m_res.get("ok", false)):
					events.append_array(m_res["events"])
			elif bool(act.get("use_dynamax", false)):
				var d_res := activate_dynamax(side)
				if bool(d_res.get("ok", false)):
					events.append_array(d_res["events"])

	# Player Capture Orb consumes turn before enemy attacks
	if str(player_action.get("type", "")) == "ball":
		var cap_res := attempt_capture(str(player_action.get("ball_id", "aero_ball")))
		events.append_array(cap_res.get("events", []))
		if bool(cap_res.get("success", false)):
			var res := build_result()
			events.append({"kind": "battle_end", "result": res})
			_emit_bus("battle_ended", [res])
			return {"turn": turn_number, "events": events, "is_over": true, "outcome": outcome, "result": res}
		# Enemy still gets its turn if capture failed
		_execute_single_action("enemy", enemy_action, events)
	else:
		# Sort action order by action category, move priority, then effective speed
		var ordered := _determine_turn_order(player_action, enemy_action)
		for entry in ordered:
			if is_over:
				break
			var side: String = entry["side"]
			var act: Dictionary = entry["action"]
			if get_hp(get_active(side)) <= 0 and str(act.get("type", "")) != "switch":
				continue
			_execute_single_action(side, act, events)
			if _check_battle_end(events):
				break

	# End-of-turn effects (weather chip, burn/poison, grassy heal, Dynamax timer)
	if not is_over:
		_process_end_of_turn(events)
		_check_battle_end(events)

	var final_result := build_result() if is_over else {}
	if is_over:
		_revert_all_transient_states()
		events.append({"kind": "battle_end", "result": final_result})
		_emit_bus("battle_ended", [final_result])

	return {
		"turn": turn_number,
		"events": events,
		"is_over": is_over,
		"outcome": outcome,
		"result": final_result,
	}


func _determine_turn_order(player_action: Dictionary, enemy_action: Dictionary) -> Array[Dictionary]:
	var p_key := _action_sort_key("player", player_action)
	var e_key := _action_sort_key("enemy", enemy_action)
	var player_first := true
	if p_key["rank"] != e_key["rank"]:
		player_first = p_key["rank"] > e_key["rank"]
	elif p_key["priority"] != e_key["priority"]:
		player_first = p_key["priority"] > e_key["priority"]
	elif p_key["speed"] != e_key["speed"]:
		player_first = p_key["speed"] > e_key["speed"]
	else:
		player_first = rng.randf() < 0.5

	if player_first:
		return [{"side": "player", "action": player_action}, {"side": "enemy", "action": enemy_action}]
	return [{"side": "enemy", "action": enemy_action}, {"side": "player", "action": player_action}]


func _action_sort_key(side: String, action: Dictionary) -> Dictionary:
	var a_type := str(action.get("type", "move"))
	if a_type == "switch":
		return {"rank": 3, "priority": 10, "speed": 9999.0}
	if a_type == "item" or a_type == "ball":
		return {"rank": 2, "priority": 9, "speed": 9999.0}

	var c := get_active(side)
	var stages := get_stages(side)
	var speed := float(c.get("stats", {}).get("spe", 10)) * get_stage_multiplier(int(stages.get("spe", 0)))
	if normalize_status(str(c.get("status", ""))) == "paralyze":
		speed *= 0.5

	var move_ids := get_move_ids(c)
	var m_idx := clampi(int(action.get("move_index", 0)), 0, max(0, move_ids.size() - 1))
	var priority := 0
	if not move_ids.is_empty():
		var m_def := DataRegistry.get_move(move_ids[m_idx])
		priority = int(m_def.get("priority", 0))
	return {"rank": 1, "priority": priority, "speed": speed}


func _execute_single_action(side: String, action: Dictionary, events: Array[Dictionary]) -> void:
	var a_type := str(action.get("type", "move"))
	if a_type == "switch":
		_do_switch(side, int(action.get("party_index", 0)), events)
		return
	if a_type == "item":
		_do_use_item(side, str(action.get("item_id", "")), int(action.get("target_index", get_active_idx(side))), events)
		return
	_do_move(side, action, events)


func _do_switch(side: String, new_idx: int, events: Array[Dictionary]) -> void:
	var p := get_party(side)
	if new_idx < 0 or new_idx >= p.size():
		return
	if get_hp(p[new_idx]) <= 0:
		return
	var cur := get_active(side)
	if not cur.is_empty() and bool(cur.get("is_dynamax", false)):
		var d_rev := revert_dynamax(side, true)
		events.append_array(d_rev.get("events", []))
	if side == "player":
		player_active_idx = new_idx
	else:
		enemy_active_idx = new_idx
	_reset_stages(side)
	_reset_volatile(side)
	var incoming := get_active(side)
	if side == "player":
		participants[str(incoming.get("uid", ""))] = true
	events.append({"kind": "switch", "side": side, "party_index": new_idx, "creature": incoming.duplicate(true)})
	events.append(_make_msg("%s sent out %s!" % ["You" if side == "player" else "Enemy", str(incoming.get("name", ""))]))


func _do_use_item(side: String, item_id: String, target_idx: int, events: Array[Dictionary]) -> void:
	var item := DataRegistry.get_item(item_id)
	if item.is_empty():
		return
	var p := get_party(side)
	var idx := clampi(target_idx, 0, max(0, p.size() - 1))
	if p.is_empty():
		return
	var target: Dictionary = p[idx]
	var t_name := str(target.get("name", "Creature"))
	var uid := str(target.get("uid", ""))
	var max_hp := int(target.get("max_hp", 1))
	var cur_hp := get_hp(target)

	if bool(item.get("revive", false)) and cur_hp <= 0:
		var pct := float(item.get("heal_percent", 0.5))
		var heal_to := clampi(int(round(float(max_hp) * pct)), 1, max_hp)
		set_hp(target, heal_to)
		target["status"] = ""
		events.append(_make_msg("Used %s! %s recovered from fainting!" % [str(item["name"]), t_name]))
		events.append({"kind": "heal", "side": side, "amount": heal_to, "hp": heal_to, "max_hp": max_hp})
		_emit_bus("battle_hp_changed", [side, uid, heal_to, max_hp])
	elif item.has("heal_amount") and cur_hp > 0:
		var amt := int(item["heal_amount"])
		var new_hp: int = mini(max_hp, cur_hp + amt)
		var gained: int = new_hp - cur_hp
		set_hp(target, new_hp)
		events.append(_make_msg("Used %s! %s restored %d HP." % [str(item["name"]), t_name, gained]))
		events.append({"kind": "heal", "side": side, "amount": gained, "hp": new_hp, "max_hp": max_hp})
		_emit_bus("battle_hp_changed", [side, uid, new_hp, max_hp])
	elif item.has("heal_percent") and cur_hp > 0:
		var pct := float(item["heal_percent"])
		var new_hp: int = mini(max_hp, cur_hp + int(round(float(max_hp) * pct)))
		var gained: int = new_hp - cur_hp
		set_hp(target, new_hp)
		events.append(_make_msg("Used %s! %s restored %d HP." % [str(item["name"]), t_name, gained]))
		events.append({"kind": "heal", "side": side, "amount": gained, "hp": new_hp, "max_hp": max_hp})
		_emit_bus("battle_hp_changed", [side, uid, new_hp, max_hp])
	elif bool(item.get("cure_status", false)):
		target["status"] = ""
		events.append(_make_msg("Used %s! %s was cured of status conditions." % [str(item["name"]), t_name]))
	elif str(item.get("boost_stat", "")) == "all":
		var stages := get_stages(side)
		var delta := int(item.get("boost_stages", 1))
		for k in STAT_KEYS:
			stages[k] = clampi(int(stages[k]) + delta, -6, 6)
		events.append(_make_msg("Used %s! %s's stats rose!" % [str(item["name"]), t_name]))


func _do_move(side: String, action: Dictionary, events: Array[Dictionary]) -> void:
	var attacker := get_active(side)
	var def_side := get_other_side(side)
	var defender := get_active(def_side)
	if attacker.is_empty() or defender.is_empty():
		return

	var atk_name := str(attacker.get("name", "Creature"))
	var def_name := str(defender.get("name", "Target"))
	var atk_vol := get_volatile(side)
	var def_vol := get_volatile(def_side)

	# Flinch check
	if bool(atk_vol.get("flinched", false)):
		events.append(_make_msg("%s flinched and couldn't move!" % atk_name))
		return

	# Status gates (Sleep, Freeze, Paralyze)
	var status := normalize_status(str(attacker.get("status", "")))
	if status == "sleep":
		var turns := int(atk_vol.get("sleep_turns", 0))
		if turns <= 0:
			turns = rng.randi_range(1, 3)
			atk_vol["sleep_turns"] = turns
		if turns > 1:
			atk_vol["sleep_turns"] = turns - 1
			events.append(_make_msg("%s is fast asleep." % atk_name))
			return
		attacker["status"] = ""
		atk_vol["sleep_turns"] = 0
		events.append(_make_msg("%s woke up!" % atk_name))
	elif status == "freeze":
		if rng.randf() < 0.20:
			attacker["status"] = ""
			events.append(_make_msg("%s thawed out!" % atk_name))
		else:
			events.append(_make_msg("%s is frozen solid!" % atk_name))
			return
	elif status == "paralyze":
		if rng.randf() < 0.25:
			events.append(_make_msg("%s is paralyzed! It can't move!" % atk_name))
			return

	var move_ids := get_move_ids(attacker)
	if move_ids.is_empty():
		return
	var m_idx := clampi(int(action.get("move_index", 0)), 0, move_ids.size() - 1)
	var base_id := move_ids[m_idx]
	var base_move := DataRegistry.get_move(base_id)
	if base_move.is_empty():
		return

	var sp_id := str(attacker.get("species_id", ""))
	var sp := DataRegistry.get_species(sp_id)
	var is_z := false
	var is_max := false
	var move: Dictionary = base_move.duplicate(true)

	# Z-Move conversion
	if bool(action.get("use_z_move", false)):
		var z_check := can_use_z_move(side)
		if bool(z_check.get("allowed", false)) and z_check["move_indices"].has(m_idx):
			move = DataRegistry.get_z_move(base_id, sp_id)
			is_z = true
			get_gimmick_used(side)["z_move"] = true
			events.append({
				"kind": "z_move",
				"side": side,
				"move_id": str(move.get("id", "")),
				"move_name": str(move.get("name", "Z-Move")),
				"move_type": str(move.get("type", "Normal")),
				"creature": attacker.duplicate(true),
			})
			events.append(_make_msg("%s unleashes its Z-Power: %s!" % [atk_name, str(move["name"])]))
			_emit_bus("gimmick_triggered", ["z_move", side, attacker])
			_emit_bus("z_move_used", [side, attacker, str(move.get("id", ""))])
	# Dynamax Max / G-Max Move conversion
	elif bool(attacker.get("is_dynamax", false)):
		var is_gmax: bool = bool(attacker.get("is_gmax", false)) and not Dictionary(sp.get("gmax_form", {})).is_empty()
		move = DataRegistry.get_max_move(base_id, sp_id, is_gmax)
		is_max = true

	# Decrement PP on base move
	var cur_pp := get_move_pp(attacker, base_id)
	set_move_pp(attacker, base_id, cur_pp - 1)

	var move_name := str(move.get("name", base_id))
	var move_type := str(move.get("type", "Normal"))
	var category := str(move.get("category", "physical"))
	var effect: Dictionary = move.get("effect", {})

	events.append({
		"kind": "attack",
		"side": side,
		"def_side": def_side,
		"move_id": str(move.get("id", base_id)),
		"move_name": move_name,
		"move_type": move_type,
		"category": category,
		"is_z_move": is_z,
		"is_max_move": is_max,
	})
	events.append(_make_msg("%s used %s!" % [atk_name, move_name]))

	# Self-target / Protect / Status moves
	if bool(effect.get("protect", false)):
		var streak := int(atk_vol.get("protect_streak", 0))
		var fail_chance := 1.0 - (1.0 / pow(2.0, float(streak)))
		if streak > 0 and rng.randf() < fail_chance:
			atk_vol["protect_streak"] = 0
			events.append(_make_msg("But it failed!"))
		else:
			atk_vol["protected"] = true
			atk_vol["protect_streak"] = streak + 1
			events.append(_make_msg("%s braced itself behind a barrier!" % atk_name))
		return
	atk_vol["protect_streak"] = 0

	if str(move.get("target", "enemy")) == "self" or category == "status":
		_apply_move_effects(side, def_side, move, 0, events)
		return

	# Protect check (Z-Moves and Max Moves break through Protect for 25% damage!)
	var protect_mult := 1.0
	if bool(def_vol.get("protected", false)):
		if is_z or is_max:
			protect_mult = 0.25
			events.append(_make_msg("%s couldn't fully protect itself from the overwhelming force!" % def_name))
		else:
			events.append(_make_msg("%s protected itself!" % def_name))
			return

	# Accuracy check (0 accuracy = always hit, Z-Moves & Max Moves cannot miss)
	var accuracy := int(move.get("accuracy", 100))
	if accuracy > 0 and not is_z and not is_max:
		var acc_stage := int(get_stages(side).get("acc", 0)) - int(get_stages(def_side).get("eva", 0))
		var hit_chance := clampf(float(accuracy) * get_acc_eva_multiplier(acc_stage), 5.0, 100.0)
		if rng.randf() * 100.0 > hit_chance:
			events.append({"kind": "miss", "side": side, "move_name": move_name})
			events.append(_make_msg("%s's attack missed!" % atk_name))
			return

	# Crit roll
	var crit_stage := int(move.get("crit_stage", 0))
	var crit_prob := 1.0 / 24.0
	if crit_stage == 1:
		crit_prob = 1.0 / 8.0
	elif crit_stage == 2:
		crit_prob = 0.5
	elif crit_stage >= 3:
		crit_prob = 1.0
	var is_crit := rng.randf() < crit_prob

	var dmg_info := calculate_damage(attacker, defender, move, get_stages(side), get_stages(def_side), is_crit)
	var eff := float(dmg_info["effectiveness"])
	var damage := int(max(0, round(float(dmg_info["damage"]) * protect_mult)))
	if eff == 0.0:
		events.append(_make_msg("It doesn't affect %s..." % def_name))
		return

	var old_hp := get_hp(defender)
	var new_hp: int = maxi(0, old_hp - damage)
	var max_hp := int(defender.get("max_hp", 1))
	set_hp(defender, new_hp)

	events.append({
		"kind": "damage",
		"side": def_side,
		"attacker_side": side,
		"amount": damage,
		"hp": new_hp,
		"max_hp": max_hp,
		"effectiveness": eff,
		"is_crit": is_crit,
		"move_type": move_type,
	})
	_emit_bus("battle_hp_changed", [def_side, str(defender.get("uid", "")), new_hp, max_hp])

	if is_crit:
		events.append(_make_msg("A critical hit!"))
	var eff_label := CreatrezTypes.get_effectiveness_label(eff)
	if eff_label != "":
		events.append(_make_msg(eff_label))

	# Fire move thaws frozen target
	if move_type == "Fire" and normalize_status(str(defender.get("status", ""))) == "freeze":
		defender["status"] = ""
		events.append(_make_msg("%s's ice melted!" % def_name))

	# Secondary effects
	_apply_move_effects(side, def_side, move, damage, events)

	# Faint check
	if get_hp(defender) <= 0:
		_handle_faint(def_side, events)


func _apply_move_effects(side: String, def_side: String, move: Dictionary, damage: int, events: Array[Dictionary]) -> void:
	var effect: Dictionary = move.get("effect", {})
	if effect.is_empty():
		return
	var attacker := get_active(side)
	var defender := get_active(def_side)

	# Healing / Drain / Recoil
	if effect.has("heal_ratio"):
		var ratio := float(effect["heal_ratio"])
		var max_hp := int(attacker.get("max_hp", 1))
		var cur_hp := get_hp(attacker)
		var amt := int(round(float(max_hp) * ratio))
		var new_hp: int = mini(max_hp, cur_hp + amt)
		set_hp(attacker, new_hp)
		events.append({"kind": "heal", "side": side, "amount": new_hp - cur_hp, "hp": new_hp, "max_hp": max_hp})
		events.append(_make_msg("%s recovered HP!" % str(attacker.get("name", ""))))
		_emit_bus("battle_hp_changed", [side, str(attacker.get("uid", "")), new_hp, max_hp])

	if effect.has("drain_ratio") and damage > 0:
		var ratio := float(effect["drain_ratio"])
		var max_hp := int(attacker.get("max_hp", 1))
		var cur_hp := get_hp(attacker)
		var amt: int = maxi(1, int(round(float(damage) * ratio)))
		var new_hp: int = mini(max_hp, cur_hp + amt)
		set_hp(attacker, new_hp)
		events.append({"kind": "heal", "side": side, "amount": new_hp - cur_hp, "hp": new_hp, "max_hp": max_hp})
		events.append(_make_msg("%s drained vitality!" % str(attacker.get("name", ""))))
		_emit_bus("battle_hp_changed", [side, str(attacker.get("uid", "")), new_hp, max_hp])

	if effect.has("recoil_ratio") and damage > 0:
		var ratio := float(effect["recoil_ratio"])
		var recoil: int = maxi(1, int(round(float(damage) * ratio)))
		var max_hp := int(attacker.get("max_hp", 1))
		var new_hp: int = maxi(0, get_hp(attacker) - recoil)
		set_hp(attacker, new_hp)
		events.append({"kind": "damage", "side": side, "amount": recoil, "hp": new_hp, "max_hp": max_hp, "effectiveness": 1.0, "is_crit": false, "move_type": "Normal"})
		events.append(_make_msg("%s took recoil damage!" % str(attacker.get("name", ""))))
		_emit_bus("battle_hp_changed", [side, str(attacker.get("uid", "")), new_hp, max_hp])

	# Weather / Terrain
	if effect.has("weather"):
		weather = str(effect["weather"])
		weather_turns = WEATHER_DEFAULT_TURNS
		events.append({"kind": "weather", "weather": weather})
		events.append(_make_msg("The weather changed to %s!" % weather.capitalize()))

	if effect.has("terrain"):
		terrain = str(effect["terrain"])
		terrain_turns = TERRAIN_DEFAULT_TURNS
		events.append({"kind": "terrain", "terrain": terrain})
		events.append(_make_msg("The battlefield became %s terrain!" % terrain.capitalize()))

	# Stat stage changes
	if effect.has("stat_changes"):
		var stat_chance := float(effect.get("stat_chance", 1.0))
		if rng.randf() <= stat_chance:
			var target_is_self := str(effect.get("stat_target", "self")) == "self"
			var target_side := side if target_is_self else def_side
			var target_c := get_active(target_side)
			var stages := get_stages(target_side)
			var changes: Dictionary = effect["stat_changes"]
			for k in changes.keys():
				var delta := int(changes[k])
				var old_val := int(stages.get(k, 0))
				var new_val := clampi(old_val + delta, -6, 6)
				stages[k] = new_val
				if new_val != old_val:
					var dir_word := "rose" if delta > 0 else "fell"
					events.append({"kind": "stat_change", "side": target_side, "stat": str(k), "delta": delta})
					events.append(_make_msg("%s's %s %s!" % [str(target_c.get("name", "")), str(k).to_upper(), dir_word]))

	# Status affliction
	if effect.has("status") and not defender.is_empty() and get_hp(defender) > 0:
		var chance := float(effect.get("status_chance", 1.0))
		var new_status := normalize_status(str(effect["status"]))
		if new_status != "" and str(defender.get("status", "")) == "" and rng.randf() <= chance:
			var immune := false
			var d_types: Array = defender.get("types", [])
			if new_status == "burn" and "Fire" in d_types:
				immune = true
			elif new_status == "paralyze" and "Electric" in d_types:
				immune = true
			elif new_status == "poison" and ("Poison" in d_types or "Steel" in d_types):
				immune = true
			elif new_status == "freeze" and "Ice" in d_types:
				immune = true
			if not immune:
				defender["status"] = new_status
				if new_status == "sleep":
					get_volatile(def_side)["sleep_turns"] = rng.randi_range(1, 3)
				events.append({"kind": "status", "side": def_side, "status": new_status})
				events.append(_make_msg("%s was afflicted with %s!" % [str(defender.get("name", "")), new_status.capitalize()]))

	# Flinch
	if effect.has("flinch_chance") and not defender.is_empty() and get_hp(defender) > 0:
		if rng.randf() < float(effect["flinch_chance"]):
			get_volatile(def_side)["flinched"] = true


func _handle_faint(side: String, events: Array[Dictionary]) -> void:
	var c := get_active(side)
	if c.is_empty():
		return
	if bool(c.get("is_dynamax", false)):
		var rev := revert_dynamax(side, true)
		events.append_array(rev.get("events", []))
	events.append({"kind": "faint", "side": side, "creature": c.duplicate(true)})
	events.append(_make_msg("%s fainted!" % str(c.get("name", "Creature"))))
	_emit_bus("battle_fainted", [side, c])

	if side == "enemy":
		var xp_events := award_xp(c)
		events.append_array(xp_events)

	# Auto-send next alive creature if any
	var next_idx := _find_first_alive(get_party(side))
	if next_idx >= 0:
		if side == "player":
			player_active_idx = next_idx
		else:
			enemy_active_idx = next_idx
		_reset_stages(side)
		_reset_volatile(side)
		var next_c := get_active(side)
		if side == "player":
			participants[str(next_c.get("uid", ""))] = true
		events.append({"kind": "switch", "side": side, "party_index": next_idx, "creature": next_c.duplicate(true)})
		events.append(_make_msg("%s sent out %s!" % ["You" if side == "player" else "Enemy", str(next_c.get("name", ""))]))


func _process_end_of_turn(events: Array[Dictionary]) -> void:
	for side in ["player", "enemy"]:
		var c := get_active(side)
		if c.is_empty() or get_hp(c) <= 0:
			continue
		var uid := str(c.get("uid", ""))
		var max_hp: int = maxi(1, int(c.get("max_hp", 1)))
		var status := normalize_status(str(c.get("status", "")))

		# Burn / Poison chip
		if status == "burn" or status == "poison":
			var frac := 1.0 / 16.0 if status == "burn" else 1.0 / 8.0
			var dmg: int = maxi(1, int(floor(float(max_hp) * frac)))
			var new_hp: int = maxi(0, get_hp(c) - dmg)
			set_hp(c, new_hp)
			events.append(_make_msg("%s was hurt by its %s!" % [str(c["name"]), status]))
			events.append({"kind": "damage", "side": side, "amount": dmg, "hp": new_hp, "max_hp": max_hp, "effectiveness": 1.0, "is_crit": false, "move_type": "Normal"})
			_emit_bus("battle_hp_changed", [side, uid, new_hp, max_hp])

		# Weather chip
		if get_hp(c) > 0 and (weather == "sand" or weather == "hail"):
			var types: Array = c.get("types", [])
			var immune := false
			if weather == "sand":
				immune = ("Rock" in types or "Ground" in types or "Steel" in types)
			elif weather == "hail":
				immune = ("Ice" in types)
			if not immune:
				var dmg: int = maxi(1, int(floor(float(max_hp) / 16.0)))
				var new_hp: int = maxi(0, get_hp(c) - dmg)
				set_hp(c, new_hp)
				events.append(_make_msg("%s was buffeted by the %s!" % [str(c["name"]), weather]))
				events.append({"kind": "damage", "side": side, "amount": dmg, "hp": new_hp, "max_hp": max_hp, "effectiveness": 1.0, "is_crit": false, "move_type": "Normal"})
				_emit_bus("battle_hp_changed", [side, uid, new_hp, max_hp])

		# Grassy Terrain heal
		if get_hp(c) > 0 and get_hp(c) < max_hp and terrain == "grassy":
			var heal: int = maxi(1, int(floor(float(max_hp) / 16.0)))
			var new_hp: int = mini(max_hp, get_hp(c) + heal)
			set_hp(c, new_hp)
			events.append({"kind": "heal", "side": side, "amount": heal, "hp": new_hp, "max_hp": max_hp})
			_emit_bus("battle_hp_changed", [side, uid, new_hp, max_hp])

		# Dynamax countdown (3 turns!)
		if get_hp(c) > 0 and bool(c.get("is_dynamax", false)):
			var remaining := int(c.get("dynamax_turns", 1)) - 1
			c["dynamax_turns"] = remaining
			if remaining <= 0:
				var rev := revert_dynamax(side, true)
				events.append_array(rev.get("events", []))

		if get_hp(c) <= 0:
			_handle_faint(side, events)

	if weather != "":
		weather_turns -= 1
		if weather_turns <= 0:
			events.append(_make_msg("The %s subsided." % weather))
			weather = ""

	if terrain != "":
		terrain_turns -= 1
		if terrain_turns <= 0:
			events.append(_make_msg("The %s terrain faded." % terrain))
			terrain = ""


func _check_battle_end(_events: Array[Dictionary]) -> bool:
	if is_over:
		return true
	if count_alive("enemy") <= 0:
		is_over = true
		outcome = "win"
		return true
	if count_alive("player") <= 0:
		is_over = true
		outcome = "loss"
		return true
	return false


# --- XP, Leveling & Evolution ---

func award_xp(defeated: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var sp := DataRegistry.get_species(str(defeated.get("species_id", "")))
	var base_exp := float(sp.get("base_exp", 64))
	var enemy_lv := float(defeated.get("level", 5))
	var is_trainer := str(battle_context.get("kind", "wild")) != "wild"
	var trainer_mult := 1.5 if is_trainer else 1.0
	var total_xp: int = maxi(10, int(floor((base_exp * enemy_lv / 7.0) * trainer_mult)))

	for p_idx in range(player_party.size()):
		var c: Dictionary = player_party[p_idx]
		if get_hp(c) <= 0:
			continue
		var uid := str(c.get("uid", ""))
		var share: int = total_xp if participants.has(uid) else maxi(5, int(floor(float(total_xp) * 0.5)))
		xp_awards[uid] = int(xp_awards.get(uid, 0)) + share
		c["exp"] = int(c.get("exp", c.get("xp", 0))) + share
		c["xp"] = c["exp"]
		events.append({"kind": "xp", "creature_uid": uid, "amount": share})
		events.append(_make_msg("%s gained %d EXP!" % [str(c.get("name", "")), share]))
		_emit_bus("battle_xp_gained", [uid, share])

		while int(c.get("level", 1)) < 100 and int(c.get("exp", 0)) >= int(c.get("exp_to_next", 999999)):
			var new_lv := int(c["level"]) + 1
			c["level"] = new_lv
			c["exp_to_next"] = DataRegistry.calc_exp_for_level(new_lv + 1)
			c["xp_to_next"] = c["exp_to_next"]
			var c_sp := DataRegistry.get_species(str(c.get("species_id", "")))
			var old_max := int(c.get("max_hp", 1))
			var new_stats := DataRegistry.calc_stats(c_sp.get("base_stats", {}), new_lv, c.get("ivs", {}), c.get("evs", {}))
			var hp_gain: int = maxi(0, int(new_stats["hp"]) - old_max)
			c["stats"] = new_stats
			c["max_hp"] = int(new_stats["hp"])
			set_hp(c, get_hp(c) + hp_gain)
			events.append({"kind": "level_up", "creature_uid": uid, "new_level": new_lv})
			events.append(_make_msg("%s grew to Lv. %d!" % [str(c.get("name", "")), new_lv]))
			_emit_bus("battle_level_up", [uid, new_lv])

			# Learn moves at new level
			for l_entry in c_sp.get("learnset", []):
				if int(l_entry.get("level", 0)) == new_lv:
					var m_id := str(l_entry.get("move_id", ""))
					var m_def := DataRegistry.get_move(m_id)
					var cur_ids := get_move_ids(c)
					if not m_def.is_empty() and not cur_ids.has(m_id):
						if cur_ids.size() < 4:
							if c["moves"] is Array:
								if c["moves"].is_empty() or c["moves"][0] is String:
									c["moves"].append(m_id)
								else:
									c["moves"].append({"id": m_id, "pp": int(m_def.get("pp", 15)), "max_pp": int(m_def.get("pp", 15))})
							set_move_pp(c, m_id, int(m_def.get("pp", 15)))
							events.append(_make_msg("%s learned %s!" % [str(c.get("name", "")), str(m_def["name"])]))
							_emit_bus("battle_move_learned", [uid, m_id])
						else:
							pending_move_learns.append({
								"party_index": p_idx,
								"species_name": str(c.get("name", "")),
								"move_id": m_id,
								"move_name": str(m_def.get("name", m_id)),
								"current_moves": cur_ids.duplicate(),
							})
							events.append(_make_msg("%s wants to learn %s!" % [str(c.get("name", "")), str(m_def.get("name", m_id))]))

			# Evolution check
			var evo := check_evolution(c)
			if bool(evo.get("evolved", false)):
				pending_evolutions.append({
					"species_id": str(evo["from"]),
					"evolved_id": str(evo["to"]),
					"party_index": p_idx,
					"name": str(evo["from_name"]),
					"evolved_name": str(evo["to_name"]),
				})
				events.append({"kind": "evolve", "creature_uid": uid, "from": evo["from"], "to": evo["to"]})
				events.append(_make_msg("What? %s evolved into %s!" % [str(evo["from_name"]), str(evo["to_name"])]))

	return events


func check_evolution(creature: Dictionary) -> Dictionary:
	var sp_id := str(creature.get("species_id", ""))
	var sp := DataRegistry.get_species(sp_id)
	var evo_lv := int(sp.get("evo_level", 0))
	var evo_to := str(sp.get("evo_to", ""))
	if evo_lv <= 0 or evo_to.is_empty():
		return {"evolved": false}
	if int(creature.get("level", 1)) < evo_lv:
		return {"evolved": false}

	var next_sp := DataRegistry.get_species(evo_to)
	if next_sp.is_empty():
		return {"evolved": false}
	var old_name := str(creature.get("name", sp.get("name", sp_id)))
	var old_max := int(creature.get("max_hp", 1))
	creature["species_id"] = evo_to
	if str(creature.get("nickname", "")).is_empty():
		creature["name"] = str(next_sp["name"])
	creature["types"] = next_sp["types"].duplicate()
	creature["ability"] = str(next_sp.get("ability", ""))
	creature["model_id"] = str(next_sp.get("model_id", evo_to))
	var new_stats := DataRegistry.calc_stats(next_sp["base_stats"], int(creature["level"]), creature.get("ivs", {}), creature.get("evs", {}))
	creature["stats"] = new_stats
	creature["max_hp"] = int(new_stats["hp"])
	set_hp(creature, get_hp(creature) + max(0, int(new_stats["hp"]) - old_max))
	return {
		"evolved": true,
		"from": sp_id,
		"to": evo_to,
		"from_name": old_name,
		"to_name": str(next_sp["name"]),
	}


# --- Results & Snapshots ---

func build_result() -> Dictionary:
	var money_earned := int(battle_context.get("money_reward", 0)) if outcome == "win" else 0
	return {
		"outcome": outcome,
		"context": battle_context.duplicate(true),
		"xp_awards": xp_awards.duplicate(true),
		"money_earned": money_earned,
		"caught_creature": caught_creature.duplicate(true),
		"player_party": player_party.duplicate(true),
		"pending_evolutions": pending_evolutions.duplicate(true),
		"pending_move_learns": pending_move_learns.duplicate(true),
	}


func get_snapshot(preview_dynamax: bool = false, preview_z: bool = false) -> Dictionary:
	return {
		"turn": turn_number,
		"is_over": is_over,
		"outcome": outcome,
		"kind": str(battle_context.get("kind", "wild")),
		"trainer_name": str(battle_context.get("trainer_name", "")),
		"weather": weather,
		"weather_turns": weather_turns,
		"terrain": terrain,
		"terrain_turns": terrain_turns,
		"can_run": bool(battle_context.get("can_run", battle_context.get("kind", "wild") == "wild")),
		"can_catch": bool(battle_context.get("can_catch", battle_context.get("kind", "wild") == "wild")),
		"player_active": get_active("player").duplicate(true),
		"enemy_active": get_active("enemy").duplicate(true),
		"player_party": player_party.duplicate(true),
		"enemy_party_count": enemy_party.size(),
		"enemy_alive_count": count_alive("enemy"),
		"player_active_idx": player_active_idx,
		"player_stages": player_stages.duplicate(true),
		"enemy_stages": enemy_stages.duplicate(true),
		"moves": get_available_moves("player", preview_dynamax, preview_z),
		"can_mega": can_mega_evolve("player"),
		"can_z_move": can_use_z_move("player"),
		"can_dynamax": can_dynamax("player"),
		"gimmick_used": player_gimmick_used.duplicate(true),
	}


func _make_msg(text: String) -> Dictionary:
	if emit_message_to_bus:
		_emit_bus("battle_message", [text])
	return {"kind": "message", "text": text}


func _emit_bus(signal_name: String, args: Array) -> void:
	if not emit_bus_signals:
		return
	var loop := Engine.get_main_loop()
	if loop is SceneTree and loop.root != null and loop.root.has_node("EventBus"):
		var bus: Node = loop.root.get_node("EventBus")
		if bus.has_signal(signal_name):
			bus.callv("emit_signal", [signal_name] + args)
