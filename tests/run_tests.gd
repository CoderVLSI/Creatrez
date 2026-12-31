extends SceneTree
## Headless QA test runner for Creatrez.
## Run via:
##   godot4 --headless --path /home/antigravity/CoderVLSI/Creatrez -s res://tests/run_tests.gd

const _DataRegistry = preload("res://scripts/data/data_registry.gd")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _current_section: String = ""


func _init() -> void:
	# Defer one frame so autoload singletons (EventBus, GameState, SaveSystem) are ready.
	call_deferred("_run_all")


func _section(title: String) -> void:
	_current_section = title
	print("\n[%s]" % title)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		var full := "%s :: %s" % [_current_section, msg]
		_failures.append(full)
		print("  FAIL: %s" % msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failed += 1
		var full := "%s :: %s (got=%s, expected=%s)" % [_current_section, msg, str(actual), str(expected)]
		_failures.append(full)
		print("  FAIL: %s (got=%s, expected=%s)" % [msg, str(actual), str(expected)])


func _assert_approx(actual: float, expected: float, tol: float, msg: String) -> void:
	if abs(actual - expected) <= tol:
		_passed += 1
	else:
		_failed += 1
		var full := "%s :: %s (got=%.4f, expected=%.4f, tol=%.4f)" % [_current_section, msg, actual, expected, tol]
		_failures.append(full)
		print("  FAIL: %s (got=%.4f, expected=%.4f)" % [msg, actual, expected])


func _run_all() -> void:
	print("=== Creatrez Headless QA Verification Suite ===")
	var game_state: Node = root.get_node_or_null("GameState")
	var save_system: Node = root.get_node_or_null("SaveSystem")
	var event_bus: Node = root.get_node_or_null("EventBus")

	_section("Autoloads")
	_assert(event_bus != null, "EventBus autoload present")
	_assert(game_state != null, "GameState autoload present")
	_assert(save_system != null, "SaveSystem autoload present")

	_test_data_registry()
	if game_state != null and save_system != null:
		_test_save_system(game_state, save_system)
		_test_story_progression(game_state)
	_test_battle_engine_if_present()

	print("\n=== Test Summary ===")
	print("PASSED: %d | FAILED: %d" % [_passed, _failed])
	if not _failures.is_empty():
		print("Failures:")
		for f in _failures:
			print("  - %s" % f)
		quit(1)
		return
	quit(0)


func _test_data_registry() -> void:
	_section("DataRegistry: Types")
	var all_types: Array = _DataRegistry.get_all_types()
	_assert_eq(all_types.size(), 18, "Should have exactly 18 elemental types")
	_assert_approx(_DataRegistry.get_type_mult("Fire", ["Grass"]), 2.0, 0.001, "Fire vs Grass = 2.0")
	_assert_approx(_DataRegistry.get_type_mult("Fire", ["Water"]), 0.5, 0.001, "Fire vs Water = 0.5")
	_assert_approx(_DataRegistry.get_type_mult("Normal", ["Ghost"]), 0.0, 0.001, "Normal vs Ghost = 0.0")
	_assert_approx(_DataRegistry.get_type_mult("Fire", ["Grass", "Steel"]), 4.0, 0.001, "Fire vs Grass/Steel = 4.0")
	_assert_approx(_DataRegistry.get_type_mult("Electric", ["Ground"]), 0.0, 0.001, "Electric vs Ground = 0.0")
	_assert_approx(_DataRegistry.get_type_mult("Dragon", ["Fairy"]), 0.0, 0.001, "Dragon vs Fairy = 0.0")
	for t in all_types:
		var lbl := _DataRegistry.get_type_short_label(str(t))
		_assert(lbl != "", "Type %s has short label" % str(t))

	_section("DataRegistry: Species & Starters")
	var all_species: Array = _DataRegistry.get_all_species()
	_assert_eq(all_species.size(), 50, "Expected exactly 50 species (got %d)" % all_species.size())
	var starters: Array = _DataRegistry.get_starter_ids()
	_assert_eq(starters.size(), 3, "Expected 3 starter IDs")
	var mega_count: int = 0
	var gmax_count: int = 0
	var roster_types: Dictionary = {}
	for sp in all_species:
		var sid := str(sp.get("id", ""))
		_assert(sid != "", "Species has non-empty id")
		var sp_types: Array = sp.get("types", [])
		_assert(sp_types.size() >= 1, "Species %s has >= 1 type" % sid)
		for st in sp_types:
			roster_types[str(st)] = true
		_assert(sp.get("base_stats", {}).has("hp"), "Species %s has hp base stat" % sid)
		_assert(int(sp.get("catch_rate", 0)) >= 1, "Species %s has valid catch_rate" % sid)
		_assert(not sp.get("learnset", []).is_empty(), "Species %s has non-empty learnset" % sid)
		if not sp.get("mega_form", {}).is_empty():
			mega_count += 1
		if not sp.get("gmax_form", {}).is_empty():
			gmax_count += 1
		# Validate learnset move references exist
		for entry in sp.get("learnset", []):
			var mid := str(entry.get("move_id", ""))
			_assert(not _DataRegistry.get_move(mid).is_empty(), "Species %s learnset move '%s' exists" % [sid, mid])
	_assert_eq(roster_types.size(), 18, "All 18 types covered across species roster (got %d)" % roster_types.size())
	_assert(mega_count >= 11, "At least 11 species have a Mega form (got %d)" % mega_count)
	_assert(gmax_count >= 9, "At least 9 species have a G-Max form (got %d)" % gmax_count)

	for st_id in starters:
		var st: Dictionary = _DataRegistry.get_species(str(st_id))
		_assert(not st.is_empty(), "Starter %s exists in species registry" % str(st_id))
		var inst: Dictionary = _DataRegistry.create_creature_instance(str(st_id), 5)
		_assert(not inst.is_empty(), "create_creature_instance succeeds for starter %s" % str(st_id))
		_assert(int(inst.get("max_hp", 0)) > 0, "Starter %s max_hp > 0" % str(st_id))
		_assert(not inst.get("moves", []).is_empty(), "Starter %s has >= 1 move" % str(st_id))

	_section("DataRegistry: Moves, Z-Moves & Max/G-Max Moves")
	var all_moves: Array = _DataRegistry.get_all_moves()
	_assert(all_moves.size() >= 45, "Expected >= 45 moves (got %d)" % all_moves.size())
	var z_test: Dictionary = _DataRegistry.get_z_move("ember")
	if z_test.is_empty():
		z_test = _DataRegistry.get_z_move(str(all_moves[0].get("id", "")))
	_assert(not z_test.is_empty(), "get_z_move returns a valid Z-Move dict")
	var max_test: Dictionary = _DataRegistry.get_max_move("ember")
	if max_test.is_empty():
		max_test = _DataRegistry.get_max_move(str(all_moves[0].get("id", "")))
	_assert(not max_test.is_empty(), "get_max_move returns a valid Max Move dict")
	# Verify Z-Move exists for every attacking move type found
	var types_seen: Dictionary = {}
	for mv in all_moves:
		if str(mv.get("category", "")) != "status" and int(mv.get("power", 0)) > 0:
			var mtype := str(mv.get("type", ""))
			if not types_seen.has(mtype):
				types_seen[mtype] = true
				var zm: Dictionary = _DataRegistry.get_z_move(str(mv["id"]))
				_assert(not zm.is_empty(), "Z-Move exists for type %s (via %s)" % [mtype, str(mv["id"])])
				var mm: Dictionary = _DataRegistry.get_max_move(str(mv["id"]))
				_assert(not mm.is_empty(), "Max Move exists for type %s (via %s)" % [mtype, str(mv["id"])])

	_section("DataRegistry: Items, Trainers, Gyms, Elite Four, Encounters & Story")
	var all_items: Array = _DataRegistry.get_all_items()
	_assert(all_items.size() >= 10, "Expected >= 10 items (got %d)" % all_items.size())
	var orbs: Array = _DataRegistry.get_items_by_category("orb")
	_assert(orbs.size() >= 4, "Expected >= 4 capture orbs (got %d)" % orbs.size())
	var master: Dictionary = _DataRegistry.get_item("master_crown")
	_assert(not master.is_empty(), "master_crown item exists")
	_assert(float(master.get("catch_mult", 0.0)) >= 255.0, "master_crown catch_mult >= 255")

	var gyms: Array = _DataRegistry.get_gym_leaders()
	_assert(gyms.size() >= 4, "Expected >= 4 Gym Leaders (got %d)" % gyms.size())
	var elite_four: Array = _DataRegistry.get_elite_four()
	_assert_eq(elite_four.size(), 4, "Expected exactly 4 Elite Four members (got %d)" % elite_four.size())
	for e4 in elite_four:
		var eid := str(e4.get("id", ""))
		var eparty: Array = _DataRegistry.build_trainer_party(eid)
		_assert(not eparty.is_empty(), "Elite Four member %s builds non-empty party" % eid)
	var all_trainers: Array = _DataRegistry.get_all_trainers()
	_assert(all_trainers.size() >= 14, "Expected >= 14 trainers incl. Elite Four (got %d)" % all_trainers.size())
	for tr in all_trainers:
		var tid := str(tr.get("id", ""))
		if str(tr.get("role", "")) == "mentor":
			continue
		var tparty: Array = _DataRegistry.build_trainer_party(tid)
		_assert(not tparty.is_empty(), "Trainer %s builds non-empty party" % tid)

	var quests: Array = _DataRegistry.get_quests()
	_assert(quests.size() >= 8, "Expected >= 8 campaign quests (got %d)" % quests.size())
	_assert(not _DataRegistry.get_story_node("act1_intro").is_empty(), "Story node act1_intro exists")
	for ez in ["oakhaven_meadow", "wild_area_south", "wild_area_north", "dynamax_den", "eclipse_sanctum"]:
		var encs: Array = _DataRegistry.get_encounters(ez)
		_assert(not encs.is_empty(), "Encounter table '%s' non-empty" % ez)


func _test_save_system(game_state: Node, save_system: Node) -> void:
	_section("SaveSystem: Round-Trip Persistence")
	var test_path := "user://qa_roundtrip_save.json"
	if save_system.has_save(test_path):
		save_system.delete_save(test_path)

	game_state.reset_new_game("TestChampion")
	var starters: Array = _DataRegistry.get_starter_ids()
	var st_id := str(starters[0])
	var starter: Dictionary = _DataRegistry.create_creature_instance(st_id, 12, "BlazeQA")
	game_state.starter_id = st_id
	game_state.add_creature_to_party(starter)
	game_state.add_badge("badge_verdant")
	game_state.add_badge("badge_crucible")
	game_state.unlock_gimmick("mega_ring")
	game_state.unlock_gimmick("z_ring")
	game_state.unlock_gimmick("dynamax_band")
	game_state.set_flag("has_starter", true)
	game_state.set_flag("beat_malakor", true)
	game_state.set_quest_step("q10_champion_finals")
	game_state.add_item("master_crown", 2)
	game_state.mark_seen("eclipse_sovereign")
	game_state.add_money(5000)

	var saved: bool = save_system.save_game(test_path)
	_assert(saved, "save_game returns true")
	_assert(save_system.has_save(test_path), "has_save returns true after save")

	game_state.reset_new_game("Wiped")
	_assert_eq(game_state.player_name, "Wiped", "State reset before load")
	_assert_eq(game_state.badges.size(), 0, "Badges cleared before load")

	var loaded: bool = save_system.load_game(test_path)
	_assert(loaded, "load_game returns true")
	_assert_eq(game_state.player_name, "TestChampion", "player_name restored")
	_assert_eq(game_state.starter_id, st_id, "starter_id restored")
	_assert_eq(game_state.party.size(), 1, "party size restored")
	_assert_eq(str(game_state.party[0].get("nickname", "")), "BlazeQA", "party creature nickname restored")
	_assert_eq(game_state.badges.size(), 2, "badges count restored")
	_assert(game_state.has_badge("badge_verdant"), "badge_verdant restored")
	_assert(game_state.has_badge("badge_crucible"), "badge_crucible restored")
	_assert(game_state.has_gimmick("mega_ring"), "mega_ring restored")
	_assert(game_state.has_gimmick("z_ring"), "z_ring restored")
	_assert(game_state.has_gimmick("dynamax_band"), "dynamax_band restored")
	_assert(game_state.has_flag("has_starter"), "story flag has_starter restored")
	_assert(game_state.has_flag("beat_malakor"), "story flag beat_malakor restored")
	_assert_eq(game_state.current_quest_step, "q10_champion_finals", "current_quest_step restored")
	_assert_eq(game_state.get_item_count("master_crown"), 2, "inventory master_crown count restored")
	_assert(game_state.pokedex_seen.has("eclipse_sovereign"), "pokedex_seen restored")
	_assert(game_state.pokedex_caught.has(st_id), "pokedex_caught restored")
	_assert_eq(game_state.money, 8000, "money restored")

	var deleted: bool = save_system.delete_save(test_path)
	_assert(deleted, "delete_save cleans up temp save")
	_assert(not save_system.has_save(test_path), "has_save false after delete")

	# Wave 4: 3-slot API & settings check
	if save_system.has_method("list_slots"):
		var slots: Array = save_system.list_slots()
		_assert_eq(slots.size(), 3, "SaveSystem.list_slots() returns 3 slots")
	if save_system.has_method("get_slot_summary"):
		var sum1: Dictionary = save_system.get_slot_summary(1)
		_assert(sum1.has("exists") and sum1.has("slot"), "get_slot_summary(1) returns exists & slot keys")
	if save_system.has_method("get_settings"):
		var cfg: Dictionary = save_system.get_settings()
		_assert(cfg.has("master_volume") and cfg.has("bgm_volume") and cfg.has("sfx_volume") and cfg.has("muted"), "SaveSystem.get_settings() returns volume/mute keys")
	var eb: Node = root.get_node_or_null("EventBus")
	if eb != null:
		for sig_name in ["save_completed", "bgm_requested", "shop_requested", "settings_requested", "evolution_requested", "move_learn_requested"]:
			_assert(eb.has_signal(sig_name), "EventBus has Wave 4 signal '%s'" % sig_name)


func _test_story_progression(game_state: Node) -> void:
	_section("Story Progression & Flags")
	game_state.reset_new_game("StoryHero")
	var quests: Array = _DataRegistry.get_quests()
	var seen_flags: Dictionary = {}
	for q in quests:
		var req := str(q.get("required_flag", ""))
		if req != "":
			_assert(seen_flags.has(req), "Quest %s required_flag '%s' is produced by earlier quest" % [str(q.get("id", "")), req])
		var comp := str(q.get("completed_flag", ""))
		_assert(comp != "", "Quest %s defines completed_flag" % str(q.get("id", "")))
		seen_flags[comp] = true

	# Walk through key progression milestones on GameState
	game_state.set_flag("has_starter", true)
	game_state.set_quest_step("q2_rival_1")
	_assert(game_state.has_flag("has_starter"), "has_starter flag set")
	_assert_eq(game_state.current_quest_step, "q2_rival_1", "Quest advanced to q2_rival_1")

	for badge in ["badge_verdant", "badge_crucible", "badge_maelstrom", "badge_stormspire"]:
		game_state.add_badge(badge)
		game_state.set_flag(badge, true)
	_assert_eq(game_state.badges.size(), 4, "All 4 Gym badges awarded")

	game_state.set_flag("beat_rival_3", true)
	game_state.set_flag("beat_malakor", true)
	game_state.set_flag("is_champion", true)
	_assert(game_state.has_flag("beat_malakor"), "Darkest Day finale flag set")
	_assert(game_state.has_flag("is_champion"), "Champion flag set")


func _test_battle_engine_if_present() -> void:
	if not ResourceLoader.exists("res://scripts/battle/battle_engine.gd"):
		print("\n[BattleEngine] Skipped (scripts/battle/battle_engine.gd not yet created)")
		return
	var be_script: GDScript = load("res://scripts/battle/battle_engine.gd")
	var ai_script: GDScript = load("res://scripts/battle/battle_ai.gd") if ResourceLoader.exists("res://scripts/battle/battle_ai.gd") else null

	_section("BattleEngine: Damage, STAB, Crit, Stages & Status")
	var eng = be_script.new(42)
	var atk_cr := _DataRegistry.create_creature_instance("solarmonarch", 50, "", false, "solarmonarchite")
	var def_cr := _DataRegistry.create_creature_instance("sylvanlord", 50)
	var fire_mv := _DataRegistry.get_move("crown_flare")
	if fire_mv.is_empty():
		fire_mv = _DataRegistry.get_move("ember")
	var neut_mv := _DataRegistry.get_move("tackle")

	var dmg_se: Dictionary = eng.calculate_damage(atk_cr, def_cr, fire_mv, {}, {}, false, 1.0)
	var dmg_crit: Dictionary = eng.calculate_damage(atk_cr, def_cr, fire_mv, {}, {}, true, 1.0)
	var dmg_neu: Dictionary = eng.calculate_damage(atk_cr, def_cr, neut_mv, {}, {}, false, 1.0)
	_assert(bool(dmg_se.get("stab", false)), "STAB detected for Fire move on Fire-type solarmonarch")
	_assert_approx(float(dmg_se.get("effectiveness", 0.0)), 2.0, 0.001, "Fire vs Grass effectiveness = 2.0")
	_assert(int(dmg_se.get("damage", 0)) > int(dmg_neu.get("damage", 0)), "Super-effective STAB damage > neutral damage")
	_assert(int(dmg_crit.get("damage", 0)) > int(dmg_se.get("damage", 0)), "Critical hit deals more damage than normal hit")

	var dmg_boost: Dictionary = eng.calculate_damage(atk_cr, def_cr, fire_mv, {"atk": 2, "spa": 2}, {}, false, 1.0)
	_assert(int(dmg_boost.get("damage", 0)) > int(dmg_se.get("damage", 0)), "+2 stat stage boosts damage")

	var burned_atk := atk_cr.duplicate(true)
	burned_atk["status"] = "burn"
	var phys_mv := {"id": "test_slash", "name": "Test Slash", "type": "Normal", "category": "physical", "power": 80, "accuracy": 100}
	var dmg_unburned: Dictionary = eng.calculate_damage(atk_cr, def_cr, phys_mv, {}, {}, false, 1.0)
	var dmg_burned: Dictionary = eng.calculate_damage(burned_atk, def_cr, phys_mv, {}, {}, false, 1.0)
	_assert(int(dmg_burned.get("damage", 0)) < int(dmg_unburned.get("damage", 0)), "Burn reduces physical attack damage")

	_section("BattleEngine: Mega Evolution")
	var mega_eng = be_script.new(101)
	var mega_mon := _DataRegistry.create_creature_instance("solarmonarch", 50, "", false, "solarmonarchite")
	var dummy_foe := _DataRegistry.create_creature_instance("sylvanlord", 50)
	mega_eng.start_battle(
		{"kind": "gym", "can_run": false, "can_catch": false, "allow_mega": true, "allow_z_move": true, "allow_dynamax": true},
		[mega_mon], [dummy_foe],
		{"mega_ring": true, "z_ring": true, "dynamax_band": true}
	)
	_assert(mega_eng.can_mega_evolve("player"), "solarmonarch with solarmonarchite can Mega Evolve")
	var pre_stats: Dictionary = mega_eng.get_active("player").get("stats", {}).duplicate(true)
	var mega_res: Dictionary = mega_eng.perform_mega_evolution("player")
	_assert(bool(mega_res.get("ok", false)), "perform_mega_evolution succeeds")
	var post_mon: Dictionary = mega_eng.get_active("player")
	_assert(bool(post_mon.get("is_mega", false)), "Creature flagged is_mega = true after Mega Evolution")
	_assert(not mega_eng.can_mega_evolve("player"), "Mega Evolution locked once per battle")
	var post_stats: Dictionary = post_mon.get("stats", {})
	var stat_sum_pre := 0
	var stat_sum_post := 0
	for k in ["atk", "def", "spa", "spd", "spe"]:
		stat_sum_pre += int(pre_stats.get(k, 0))
		stat_sum_post += int(post_stats.get(k, 0))
	_assert(stat_sum_post > stat_sum_pre, "Mega Evolution increases base stat total")
	mega_eng._revert_all_transient_states()
	_assert(not bool(mega_eng.get_active("player").get("is_mega", false)), "Mega Evolution reverts on battle end")

	_section("BattleEngine: Z-Moves")
	var z_eng = be_script.new(202)
	var z_mon := _DataRegistry.create_creature_instance("solarmonarch", 50, "", false, "solarium_z")
	var z_foe := _DataRegistry.create_creature_instance("bastionite", 50)
	z_eng.start_battle(
		{"kind": "gym", "can_run": false, "can_catch": false, "allow_mega": true, "allow_z_move": true, "allow_dynamax": true},
		[z_mon], [z_foe],
		{"mega_ring": true, "z_ring": true, "dynamax_band": true}
	)
	var z_avail: Dictionary = z_eng.can_use_z_move("player")
	_assert(bool(z_avail.get("allowed", false)), "solarmonarch with solarium_z can use Z-Move")
	var z_preview: Array = z_eng.get_available_moves("player", false, true)
	var found_z := false
	for mv in z_preview:
		if bool(mv.get("is_z_move", false)):
			found_z = true
			_assert(int(mv.get("power", 0)) >= 140, "Z-Move power >= 140 (got %d)" % int(mv.get("power", 0)))
			_assert_eq(int(mv.get("accuracy", -1)), 0, "Z-Move cannot miss (accuracy == 0)")
	_assert(found_z, "Preview exposes at least one Z-Move")

	_section("BattleEngine: Dynamax / Gigantamax (3-Turn Timer)")
	var d_eng = be_script.new(303)
	var d_mon := _DataRegistry.create_creature_instance("sylvanlord", 50)
	var d_foe := _DataRegistry.create_creature_instance("bastionite", 50)
	d_eng.start_battle(
		{"kind": "gym", "can_run": false, "can_catch": false, "allow_mega": true, "allow_z_move": true, "allow_dynamax": true},
		[d_mon], [d_foe],
		{"mega_ring": true, "z_ring": true, "dynamax_band": true}
	)
	_assert(d_eng.can_dynamax("player"), "can_dynamax returns true when Dynamax Band unlocked")
	var orig_max_hp := int(d_eng.get_active("player").get("max_hp", 0))
	var d_res: Dictionary = d_eng.activate_dynamax("player", true)
	_assert(bool(d_res.get("ok", false)), "activate_dynamax succeeds")
	var d_active: Dictionary = d_eng.get_active("player")
	_assert(bool(d_active.get("is_dynamax", false)), "Creature flagged is_dynamax = true")
	_assert_eq(int(d_active.get("max_hp", 0)), orig_max_hp * 2, "Dynamax doubles Max HP")
	_assert_eq(int(d_active.get("dynamax_turns", 0)), 3, "Dynamax lasts exactly 3 turns")
	_assert(not d_eng.can_dynamax("player"), "Dynamax locked once per battle")
	var max_moves: Array = d_eng.get_available_moves("player", true, false)
	var has_max_move := false
	for mm in max_moves:
		if bool(mm.get("is_max_move", false)) or bool(mm.get("is_gmax", false)):
			has_max_move = true
	_assert(has_max_move, "Dynamax converts moves into Max/G-Max Moves")
	var revert_res: Dictionary = d_eng.revert_dynamax("player", false)
	_assert(bool(revert_res.get("ok", false)), "revert_dynamax succeeds")
	_assert(not bool(d_eng.get_active("player").get("is_dynamax", false)), "Dynamax cleared after revert")
	_assert_eq(int(d_eng.get_active("player").get("max_hp", 0)), orig_max_hp, "Max HP restored after Dynamax revert")

	_section("BattleEngine: Capture System")
	var c_eng = be_script.new(404)
	var c_player := _DataRegistry.create_creature_instance("solarmonarch", 50)
	var c_wild := _DataRegistry.create_creature_instance("pebblo", 10)
	c_eng.start_battle(
		{"kind": "wild", "can_run": true, "can_catch": true},
		[c_player], [c_wild],
		{"mega_ring": false, "z_ring": false, "dynamax_band": false}
	)
	var a_full := float(c_eng.attempt_capture("aero_ball").get("a_value", 0.0))
	# Reset if caught at full HP so we can compare catch formula scaling
	c_eng.start_battle({"kind": "wild", "can_run": true, "can_catch": true}, [c_player], [c_wild])
	c_eng.get_active("enemy")["current_hp"] = 1
	c_eng.get_active("enemy")["hp"] = 1
	var a_low := float(c_eng.attempt_capture("aero_ball").get("a_value", 0.0))
	_assert(a_low > a_full, "Catch formula 'a' value increases when target HP is low (%.1f > %.1f)" % [a_low, a_full])

	c_eng.start_battle({"kind": "wild", "can_run": true, "can_catch": true}, [c_player], [c_wild])
	c_eng.get_active("enemy")["current_hp"] = 1
	c_eng.get_active("enemy")["hp"] = 1
	c_eng.get_active("enemy")["status"] = "sleep"
	var a_sleep := float(c_eng.attempt_capture("ultra_orb").get("a_value", 0.0))
	_assert(a_sleep > a_low, "Catch formula 'a' value scales with status & orb multiplier (%.1f > %.1f)" % [a_sleep, a_low])

	c_eng.start_battle({"kind": "wild", "can_run": true, "can_catch": true}, [c_player], [_DataRegistry.create_creature_instance("eclipsesovereign", 50)])
	var master_res: Dictionary = c_eng.attempt_capture("master_crown")
	_assert(bool(master_res.get("success", false)), "Master Crown always captures legendary")
	_assert_eq(int(master_res.get("shakes", 0)), 3, "Master Crown plays 3 shakes")

	c_eng.start_battle({"kind": "trainer", "can_run": false, "can_catch": false}, [c_player], [c_wild])
	var blocked_res: Dictionary = c_eng.attempt_capture("master_crown")
	_assert(not bool(blocked_res.get("ok", true)), "Trainer battles block capture")

	if ai_script != null:
		_section("BattleAI: Selection")
		var ai = ai_script.new(77)
		var ai_eng = be_script.new(77)
		ai_eng.start_battle(
			{"kind": "gym", "trainer_role": "champion", "can_run": false, "can_catch": false},
			[_DataRegistry.create_creature_instance("solarmonarch", 50)],
			[_DataRegistry.create_creature_instance("astralseraph", 52, "", false, "seraphite")],
			{"mega_ring": true, "z_ring": true, "dynamax_band": true}
		)
		var ai_action: Dictionary = ai.choose_action(ai_eng, "enemy")
		_assert(not ai_action.is_empty(), "BattleAI returns non-empty action for champion")
		_assert(ai_action.has("type") or ai_action.has("kind"), "BattleAI action specifies type/kind")
