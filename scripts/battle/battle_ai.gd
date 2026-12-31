class_name BattleAI
extends RefCounted

## Strategic AI decision maker for Wild, Trainer, Rival, Gym Leader,
## Eclipse Syndicate, Chairman Malakor, and Champion Aurelia battles.
## Uses Mega Evolution, Z-Moves, and Dynamax/Gigantamax intelligently.

const BattleEngine = preload("res://scripts/battle/battle_engine.gd")
const DataRegistry = preload("res://scripts/data/data_registry.gd")

var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()


func choose_action(engine: BattleEngine, side: String = "enemy") -> Dictionary:
	var kind := str(engine.battle_context.get("kind", "wild"))
	var role := str(engine.battle_context.get("trainer_role", kind))
	var trainer_id := str(engine.battle_context.get("trainer_id", ""))
	if trainer_id != "":
		var t_def := DataRegistry.get_trainer(trainer_id)
		if not t_def.is_empty():
			role = str(t_def.get("role", role))

	var active := engine.get_active(side)
	var opp_side := engine.get_other_side(side)
	var opp := engine.get_active(opp_side)
	if active.is_empty() or opp.is_empty():
		return {"type": "move", "move_index": 0}

	var smart_tier := _get_smart_tier(role)
	var moves := engine.get_available_moves(side)
	if moves.is_empty():
		return {"type": "move", "move_index": 0}

	# Wild creatures pick mostly random attacking moves with slight bias against 0x immunity
	if smart_tier == 0:
		return _choose_wild_move(moves)

	# High-tier trainers consider switching out of terrible matchups (4x weakness)
	if smart_tier >= 2 and engine.has_alive_bench(side) and not bool(active.get("is_dynamax", false)):
		var best_switch := _find_switch_candidate(engine, side, opp)
		if best_switch >= 0 and rng.randf() < 0.25:
			return {"type": "switch", "party_index": best_switch}

	# Evaluate gimmicks
	var use_mega := false
	var use_dynamax := false
	var use_z_move := false
	var hp_ratio := float(BattleEngine.get_hp(active)) / float(max(1, int(active.get("max_hp", 1))))

	if engine.can_mega_evolve(side) and hp_ratio > 0.20:
		use_mega = true

	var dmax_allowed := engine.can_dynamax(side)
	var is_ace := (engine.count_alive(side) == 1) or bool(active.get("has_gmax_factor", false))
	if not use_mega and dmax_allowed and hp_ratio > 0.30:
		if smart_tier >= 3 and (is_ace or engine.turn_number >= 2):
			use_dynamax = true
		elif smart_tier == 2 and is_ace:
			use_dynamax = true

	var z_info := engine.can_use_z_move(side)
	var z_indices: Array = z_info.get("move_indices", [])
	var z_ready := (not use_mega and not use_dynamax and bool(z_info.get("allowed", false)) and not z_indices.is_empty())

	# Score every move
	var best_idx := 0
	var best_score := -9999.0
	var chosen_z := false
	var atk_stages := engine.get_stages(side)
	var def_stages := engine.get_stages(opp_side)

	for m in moves:
		var m_idx := int(m.get("move_index", 0))
		var pp := int(m.get("pp", 1))
		if pp <= 0:
			continue
		var score := _score_move(engine, active, opp, m, atk_stages, def_stages, hp_ratio, smart_tier)
		var this_z := false
		if z_ready and z_indices.has(m_idx) and str(m.get("category", "")) != "status":
			var z_preview := DataRegistry.get_z_move(str(m.get("base_id", m.get("id", ""))), str(active.get("species_id", "")))
			var z_score := _score_move(engine, active, opp, z_preview, atk_stages, def_stages, hp_ratio, smart_tier)
			if z_score > score * 1.35 and (hp_ratio < 0.70 or is_ace or smart_tier >= 3):
				score = z_score + 20.0
				this_z = true

		# Add small personality jitter for lower tiers
		var jitter := (0.18 if smart_tier == 1 else (0.06 if smart_tier == 2 else 0.02))
		score *= rng.randf_range(1.0 - jitter, 1.0 + jitter)
		if score > best_score:
			best_score = score
			best_idx = m_idx
			chosen_z = this_z

	if chosen_z:
		use_z_move = true

	return {
		"type": "move",
		"move_index": best_idx,
		"use_mega": use_mega,
		"use_z_move": use_z_move,
		"use_dynamax": use_dynamax,
	}


func _get_smart_tier(role: String) -> int:
	match role.to_lower():
		"wild":
			return 0
		"trainer", "villain":
			return 1
		"rival", "gym_leader", "gym":
			return 2
		"villain_boss", "champion", "boss":
			return 3
		_:
			return 1


func _choose_wild_move(moves: Array[Dictionary]) -> Dictionary:
	var usable: Array[int] = []
	for m in moves:
		if int(m.get("pp", 1)) > 0 and float(m.get("effectiveness", 1.0)) > 0.0:
			usable.append(int(m.get("move_index", 0)))
	if usable.is_empty():
		return {"type": "move", "move_index": int(moves[0].get("move_index", 0))}
	return {"type": "move", "move_index": usable[rng.randi_range(0, usable.size() - 1)]}


func _score_move(
	engine: BattleEngine,
	attacker: Dictionary,
	defender: Dictionary,
	move: Dictionary,
	atk_stages: Dictionary,
	def_stages: Dictionary,
	hp_ratio: float,
	smart_tier: int
) -> float:
	var category := str(move.get("category", "physical"))
	var eff := float(DataRegistry.get_type_mult(str(move.get("type", "Normal")), defender.get("types", ["Normal"])))
	var effect: Dictionary = move.get("effect", {})

	if category == "status":
		if bool(effect.get("protect", false)):
			return 25.0 if (hp_ratio < 0.35 and smart_tier >= 2) else 5.0
		if effect.has("heal_ratio"):
			return 75.0 if hp_ratio < 0.45 else 8.0
		if effect.has("stat_changes"):
			var target_self := str(effect.get("stat_target", "self")) == "self"
			if target_self and hp_ratio > 0.65:
				return 48.0 if smart_tier >= 2 else 28.0
			return 15.0
		if effect.has("status") and str(defender.get("status", "")) == "":
			return 38.0
		return 10.0

	if eff == 0.0:
		return 0.5

	var dmg_info := engine.calculate_damage(attacker, defender, move, atk_stages, def_stages, false, 0.92)
	var est_dmg := float(dmg_info["damage"])
	var def_hp := float(max(1, BattleEngine.get_hp(defender)))
	var score := (est_dmg / def_hp) * 100.0

	# Bonus for guaranteed KO
	if est_dmg >= def_hp:
		score += 80.0
	# Factor in accuracy
	var acc := int(move.get("accuracy", 100))
	if acc > 0:
		score *= clampf(float(acc) / 100.0, 0.5, 1.0)
	# Priority bonus if it can KO a low-HP foe
	if int(move.get("priority", 0)) > 0 and est_dmg >= def_hp * 0.7:
		score += 25.0
	# G-Max / Max secondary effect bonus
	if bool(move.get("is_gmax_move", false)):
		score += 35.0
	elif bool(move.get("is_max_move", false)):
		score += 18.0
	return score


func _find_switch_candidate(engine: BattleEngine, side: String, opp: Dictionary) -> int:
	var party := engine.get_party(side)
	var cur_idx := engine.get_active_idx(side)
	var opp_types: Array = opp.get("types", ["Normal"])
	var cur_types: Array = party[cur_idx].get("types", ["Normal"])

	var cur_danger := 1.0
	for ot in opp_types:
		cur_danger = max(cur_danger, DataRegistry.get_type_mult(str(ot), cur_types))
	if cur_danger < 4.0:
		return -1

	var best_idx := -1
	var best_score := 0.0
	for i in range(party.size()):
		if i == cur_idx or BattleEngine.get_hp(party[i]) <= 0:
			continue
		var c_types: Array = party[i].get("types", ["Normal"])
		var danger := 0.5
		for ot in opp_types:
			danger = max(danger, DataRegistry.get_type_mult(str(ot), c_types))
		var offense := 1.0
		for ct in c_types:
			offense = max(offense, DataRegistry.get_type_mult(str(ct), opp_types))
		var score: float = offense / maxf(0.5, danger)
		if score > best_score and danger <= 1.0:
			best_score = score
			best_idx = i
	return best_idx
