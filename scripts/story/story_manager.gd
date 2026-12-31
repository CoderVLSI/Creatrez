class_name StoryManager
extends Node
## Drives the 4-Act Crownhold Region campaign using CreatrezStory / DataRegistry.
## Evaluates flags & prerequisites, advances quest tracker, triggers dialogue,
## grants starters, gimmicks (Mega Ring, Z-Ring, Dynamax Band), items, and Gym Badges.

const _DataRegistry := preload("res://scripts/data/data_registry.gd")

signal starter_selection_requested()
signal campaign_completed()
signal zone_transition_requested(zone_id: String, spawn_point: String)
signal story_battle_requested(context: Dictionary)
signal dialogue_show_requested(node_data: Dictionary)

const GIMMICK_KEY_MAP: Dictionary = {
	"mega": "mega_ring",
	"mega_ring": "mega_ring",
	"z_move": "z_ring",
	"z_ring": "z_ring",
	"dynamax": "dynamax_band",
	"dynamax_band": "dynamax_band",
}

const BADGE_ITEMS: Array[String] = [
	"verdant_badge",
	"crucible_badge",
	"maelstrom_badge",
	"stormspire_badge",
]

const ZONE_ALIASES: Dictionary = {
	"thornwick_town": "player_house",
	"player_bedroom": "player_house",
}

var current_node_id: String = ""
var pending_post_battle_node: String = ""
var pending_battle_trainer_id: String = ""
var is_dialogue_active: bool = false
var _last_dialogue_node_id: String = ""
var _last_choice_index: int = -1
var _choice_handled_for_node: String = ""


func _ready() -> void:
	EventBus.npc_interacted.connect(_on_npc_interacted)
	EventBus.starter_chosen.connect(_on_starter_chosen)
	EventBus.battle_ended.connect(_on_battle_ended)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)
	EventBus.choice_selected.connect(_on_choice_selected)
	EventBus.zone_changed.connect(_on_zone_changed)


func _exit_tree() -> void:
	if EventBus.npc_interacted.is_connected(_on_npc_interacted):
		EventBus.npc_interacted.disconnect(_on_npc_interacted)
	if EventBus.starter_chosen.is_connected(_on_starter_chosen):
		EventBus.starter_chosen.disconnect(_on_starter_chosen)
	if EventBus.battle_ended.is_connected(_on_battle_ended):
		EventBus.battle_ended.disconnect(_on_battle_ended)
	if EventBus.dialogue_ended.is_connected(_on_dialogue_ended):
		EventBus.dialogue_ended.disconnect(_on_dialogue_ended)
	if EventBus.choice_selected.is_connected(_on_choice_selected):
		EventBus.choice_selected.disconnect(_on_choice_selected)
	if EventBus.zone_changed.is_connected(_on_zone_changed):
		EventBus.zone_changed.disconnect(_on_zone_changed)


func start_new_campaign() -> void:
	GameState.reset_new_game(GameState.player_name)
	current_node_id = ""
	pending_post_battle_node = ""
	pending_battle_trainer_id = ""
	is_dialogue_active = false
	GameState.set_active_zone("player_house", Vector3(-2.6, 0.5, -1.6))
	sync_quest_tracker()
	EventBus.zone_change_requested.emit("player_house", "default")
	EventBus.hud_message.emit("Talk to Mom [E] or head outside to meet Prof. Alder!", 4.5)


func resume_campaign() -> void:
	var zone := _normalize_zone(GameState.active_zone)
	if zone.is_empty():
		zone = "player_house"
	GameState.active_zone = zone
	sync_quest_tracker()
	EventBus.zone_change_requested.emit(zone, "saved")


func _normalize_zone(zone_id: String) -> String:
	return str(ZONE_ALIASES.get(zone_id, zone_id))


func get_story_node(node_id: String) -> Dictionary:
	return _DataRegistry.get_story_node(node_id)


func get_active_quest() -> Dictionary:
	var quests: Array = _DataRegistry.get_quests()
	for q in quests:
		var req := str(q.get("required_flag", ""))
		var done := str(q.get("completed_flag", ""))
		var req_ok := req.is_empty() or GameState.has_flag(req)
		var is_done := (not done.is_empty()) and GameState.has_flag(done)
		if req_ok and not is_done:
			return q
	if not quests.is_empty():
		return quests[quests.size() - 1]
	return {}


func sync_quest_tracker() -> Dictionary:
	var active := get_active_quest()
	if not active.is_empty():
		var q_id := str(active.get("id", "free_roam"))
		GameState.set_quest_step(q_id)
		var obj := str(active.get("objective", ""))
		if obj != "":
			EventBus.hud_update_requested.emit()
	return active


func is_zone_unlocked(zone_id: String) -> bool:
	var z := _normalize_zone(zone_id)
	match z:
		"oakhaven_village", "wild_area_south", "wild_area_north", "dynamax_den":
			return true
		"verdant_stadium":
			return GameState.has_flag("has_starter")
		"crucible_stadium":
			return GameState.has_flag("badge_verdant")
		"maelstrom_stadium":
			return GameState.has_flag("badge_crucible")
		"stormspire_stadium":
			return GameState.has_flag("badge_maelstrom")
		"crownhold_arena":
			return GameState.has_flag("badge_stormspire")
		"eclipse_sanctum":
			return GameState.has_flag("beat_rival_3")
		_:
			return true


func play_story_node(node_id: String) -> void:
	if node_id.is_empty() or not is_instance_valid(self) or not is_inside_tree():
		return
	var node := get_story_node(node_id)
	if node.is_empty():
		push_warning("StoryManager: unknown story node '%s'" % node_id)
		return

	current_node_id = node_id
	_last_dialogue_node_id = node_id
	is_dialogue_active = true

	var speaker := str(node.get("speaker", "Narrator"))
	var text := str(node.get("text", ""))
	var choices: Array = node.get("choices", [])
	var metadata := {
		"node_id": node_id,
		"act": int(node.get("act", 1)),
		"title": str(node.get("title", "")),
		"speaker_role": str(node.get("speaker_role", "")),
		"mood": str(node.get("mood", "")),
		"choices": choices,
		"next_id": str(node.get("next_id", "")),
		"zone": str(node.get("zone", "")),
	}

	# Special hook: if this is the starter pick node, emit starter selection signal
	# while also providing dialogue metadata so either starter_select or dialogue_box works.
	if node_id == "act1_starter_pick":
		starter_selection_requested.emit()

	dialogue_show_requested.emit(node)
	EventBus.dialogue_requested.emit([text], speaker, metadata)


func choose_starter(species_id: String) -> bool:
	var valid := ["sproutling", "cindercub", "droplett"]
	if not valid.has(species_id):
		push_warning("StoryManager.choose_starter: invalid species '%s'" % species_id)
		return false
	if GameState.has_flag("has_starter") and not GameState.party.is_empty():
		return true

	var starter := _create_synced_creature(species_id, 5)
	if starter.is_empty():
		return false

	GameState.starter_id = species_id
	GameState.add_creature_to_party(starter)
	GameState.mark_caught(species_id)
	GameState.set_flag("has_starter", true)
	# Grant starter supplies
	GameState.add_item("aero_ball", 10)
	GameState.add_item("potion", 5)
	# Also ensure GameState default pokeball/great_ball don't clash; keep both usable.
	EventBus.starter_chosen.emit(species_id)
	EventBus.hud_message.emit("%s joined your team!" % str(starter.get("name", species_id.capitalize())), 3.0)
	sync_quest_tracker()

	var picked_node := "act1_picked_" + species_id
	if not get_story_node(picked_node).is_empty():
		# Avoid double-triggering give_starter inside picked_node
		current_node_id = picked_node
		is_dialogue_active = true
		var n := get_story_node(picked_node)
		var meta := {
			"node_id": picked_node,
			"act": 1,
			"title": str(n.get("title", "")),
			"speaker_role": str(n.get("speaker_role", "")),
			"choices": [],
			"next_id": str(n.get("next_id", "")),
			"skip_triggers": true,
		}
		dialogue_show_requested.emit(n)
		EventBus.dialogue_requested.emit([str(n.get("text", ""))], str(n.get("speaker", "Professor Alder")), meta)
	return true


func advance_from_node(node_id: String, choice_index: int = -1) -> void:
	var node := get_story_node(node_id)
	if node.is_empty():
		is_dialogue_active = false
		return

	var choices: Array = node.get("choices", [])
	var triggers: Array = node.get("triggers", [])

	if not choices.is_empty() and choice_index >= 0 and choice_index < choices.size():
		var choice: Dictionary = choices[choice_index]
		var action := str(choice.get("action", ""))
		var next_id := str(choice.get("next_id", ""))
		is_dialogue_active = false

		if action.begins_with("pick_starter_"):
			var sp := action.trim_prefix("pick_starter_")
			choose_starter(sp)
			return
		elif action == "heal_then_rival_1":
			GameState.heal_all_party()
			start_trainer_battle("rival_leo_1", next_id)
			return
		elif action == "battle_rival_1":
			start_trainer_battle("rival_leo_1", next_id)
			return
		elif action == "battle_rival_2":
			start_trainer_battle("rival_leo_2", next_id)
			return
		elif action == "battle_rival_3":
			start_trainer_battle("rival_leo_3", next_id)
			return
		elif action == "battle_scout_1":
			start_trainer_battle("grunt_eclipse_1", next_id)
			return
		elif action == "battle_gym_fern":
			start_trainer_battle("gym_fern", next_id)
			return
		elif action == "battle_gym_forge":
			start_trainer_battle("gym_forge", next_id)
			return
		elif action == "battle_gym_marina":
			start_trainer_battle("gym_marina", next_id)
			return
		elif action == "battle_gym_volta":
			start_trainer_battle("gym_volta", next_id)
			return
		elif action == "battle_malakor":
			start_trainer_battle("chairman_malakor", next_id)
			return
		elif action == "battle_champion":
			start_trainer_battle("champion_aurelia", next_id)
			return
		elif action == "enter_postgame":
			execute_triggers(triggers)
			campaign_completed.emit()
			EventBus.hud_message.emit("You are the Champion of Crownhold! Post-game unlocked.", 4.0)
			sync_quest_tracker()
			return
		elif not next_id.is_empty():
			execute_triggers(triggers)
			play_story_node(next_id)
			return

	# Non-choice progression: execute triggers (unless skipped for already-applied starter)
	is_dialogue_active = false
	var start_battle_trainer := ""
	var change_zone_target := ""
	var filtered_triggers: Array = []

	for t in triggers:
		var t_type := str(t.get("type", ""))
		if t_type == "start_battle":
			start_battle_trainer = str(t.get("trainer_id", ""))
		elif t_type == "change_zone":
			change_zone_target = str(t.get("zone", ""))
		else:
			filtered_triggers.append(t)

	if not (node_id.begins_with("act1_picked_") and GameState.has_flag("has_starter")):
		if node_id == "act2_unlock_gimmicks":
			# Stagger gimmick unlocks: only grant Dynamax Band at the Den in Act 2.
			var den_triggers: Array = []
			for ft in filtered_triggers:
				var ft_type := str(ft.get("type", ""))
				if ft_type == "unlock_gimmick":
					if str(ft.get("gimmick", "")) == "dynamax":
						den_triggers.append(ft)
				elif ft_type == "give_item" and str(ft.get("item_id", "")) in ["mega_ring", "z_ring"]:
					continue
				else:
					den_triggers.append(ft)
			execute_triggers(den_triggers)
		elif node_id == "act3_verdant_win":
			execute_triggers(filtered_triggers)
			if GameState.unlock_gimmick("mega_ring"):
				GameState.add_item("mega_ring", 1)
				EventBus.hud_message.emit("Gym 1 Reward: Mega Ring unlocked!", 3.5)
		elif node_id == "act3_maelstrom_win":
			execute_triggers(filtered_triggers)
			if GameState.unlock_gimmick("z_ring"):
				GameState.add_item("z_ring", 1)
				EventBus.hud_message.emit("Gym 3 Reward: Z-Power Ring unlocked!", 3.5)
		else:
			execute_triggers(filtered_triggers)

	sync_quest_tracker()

	if not start_battle_trainer.is_empty():
		var next_after_battle := str(node.get("next_id", ""))
		if next_after_battle.is_empty() and not choices.is_empty():
			next_after_battle = str(choices[0].get("next_id", ""))
		start_trainer_battle(start_battle_trainer, next_after_battle)
		return

	if not change_zone_target.is_empty():
		var target := _normalize_zone(change_zone_target)
		zone_transition_requested.emit(target, "default")
		EventBus.zone_change_requested.emit(target, "default")
		return

	var next_id := str(node.get("next_id", ""))
	if not next_id.is_empty():
		# Only auto-chain nodes inside the same zone to avoid jarring forced teleports during free roam.
		var next_node := get_story_node(next_id)
		var next_zone := _normalize_zone(str(next_node.get("zone", "")))
		var cur_zone := _normalize_zone(GameState.active_zone)
		if next_zone.is_empty() or next_zone == cur_zone or node_id == "act1_picked_sproutling" or node_id == "act1_picked_cindercub" or node_id == "act1_picked_droplett" or node_id == "act1_intro":
			play_story_node(next_id)
		else:
			var q := get_active_quest()
			var hint := str(q.get("objective", "Continue your journey!"))
			EventBus.hud_message.emit(hint, 4.0)


func execute_triggers(triggers: Array) -> void:
	for raw_t in triggers:
		if not (raw_t is Dictionary):
			continue
		var t: Dictionary = raw_t
		var t_type := str(t.get("type", ""))
		match t_type:
			"give_starter":
				var sp_id := str(t.get("species_id", ""))
				var lv := int(t.get("level", 5))
				if not sp_id.is_empty() and not GameState.has_flag("has_starter"):
					var cr := _create_synced_creature(sp_id, lv)
					if not cr.is_empty():
						GameState.starter_id = sp_id
						GameState.add_creature_to_party(cr)
						EventBus.starter_chosen.emit(sp_id)
			"give_item":
				var item_id := str(t.get("item_id", ""))
				var qty := int(t.get("qty", 1))
				if not item_id.is_empty():
					if BADGE_ITEMS.has(item_id):
						GameState.add_badge(item_id)
					GameState.add_item(item_id, qty)
					EventBus.item_picked_up.emit(item_id, qty)
			"set_flag":
				var flag_name := str(t.get("flag", ""))
				var flag_val: Variant = t.get("value", true)
				if not flag_name.is_empty():
					GameState.set_flag(flag_name, flag_val)
			"unlock_gimmick":
				var raw_g := str(t.get("gimmick", ""))
				var mapped := str(GIMMICK_KEY_MAP.get(raw_g, raw_g))
				if GameState.unlock_gimmick(mapped):
					EventBus.hud_message.emit("Unlocked %s!" % mapped.replace("_", " ").capitalize(), 3.0)
			"heal_party":
				GameState.heal_all_party()
				EventBus.hud_message.emit("Your party was fully healed!", 2.5)
			"change_zone":
				var target := _normalize_zone(str(t.get("zone", "")))
				if not target.is_empty():
					zone_transition_requested.emit(target, "default")
					EventBus.zone_change_requested.emit(target, "default")
			_:
				pass
	sync_quest_tracker()


func start_trainer_battle(trainer_id: String, next_story_node: String = "") -> void:
	var trainer := _DataRegistry.get_trainer(trainer_id)
	if trainer.is_empty():
		push_warning("StoryManager: unknown trainer '%s'" % trainer_id)
		return

	var enemy_party := _DataRegistry.build_trainer_party(trainer_id)
	for cr in enemy_party:
		_sync_creature_hp_fields(cr)

	var role := str(trainer.get("role", "trainer"))
	var kind := "trainer"
	if role == "gym_leader":
		kind = "gym"
	elif role == "rival":
		kind = "rival"
	elif role == "champion":
		kind = "champion"
	elif role == "villain_boss":
		kind = "boss"

	var zone_id := _normalize_zone(str(trainer.get("zone", GameState.active_zone)))
	var is_stadium := bool(trainer.get("is_stadium", false))
	var ctx := {
		"kind": kind,
		"zone_id": zone_id,
		"can_run": false,
		"can_catch": false,
		"trainer_id": trainer_id,
		"trainer_name": str(trainer.get("name", trainer_id)),
		"trainer_title": str(trainer.get("title", "")),
		"intro_line": str(trainer.get("intro_line", "")),
		"defeat_line": str(trainer.get("defeat_line", "")),
		"badge_reward": str(trainer.get("badge_id", "")),
		"money_reward": int(trainer.get("reward_money", 500)),
		"enemy_party": enemy_party,
		"arena_model": _arena_model_for_zone(zone_id, is_stadium),
		"is_stadium": is_stadium,
		"crowd_hype_start": int(trainer.get("crowd_hype_start", 1)),
		"gimmick": str(trainer.get("gimmick", "")),
		"allow_mega": GameState.has_gimmick("mega_ring"),
		"allow_z_move": GameState.has_gimmick("z_ring"),
		"allow_dynamax": GameState.has_gimmick("dynamax_band"),
	}

	pending_post_battle_node = next_story_node
	pending_battle_trainer_id = trainer_id
	GameState.pending_battle = ctx
	story_battle_requested.emit(ctx)
	EventBus.battle_requested.emit(ctx)


func start_wild_battle(species_id: String, level: int, zone_id: String, overrides: Dictionary = {}) -> void:
	if GameState.party.is_empty():
		EventBus.hud_message.emit("Choose your starter partner first!", 2.5)
		return
	if GameState.get_alive_party_count() <= 0:
		GameState.heal_all_party()

	var cr := _create_synced_creature(species_id, level, overrides)
	if cr.is_empty():
		return

	GameState.mark_seen(species_id)
	var is_dmax := bool(overrides.get("is_dynamax_raid", false))
	var ctx := {
		"kind": "wild",
		"zone_id": _normalize_zone(zone_id),
		"can_run": true,
		"can_catch": true,
		"trainer_id": "",
		"trainer_name": "",
		"badge_reward": "",
		"money_reward": 0,
		"enemy_party": [cr],
		"arena_model": _arena_model_for_zone(zone_id, is_dmax),
		"is_stadium": is_dmax,
		"crowd_hype_start": 2 if is_dmax else 0,
		"allow_mega": GameState.has_gimmick("mega_ring"),
		"allow_z_move": GameState.has_gimmick("z_ring"),
		"allow_dynamax": GameState.has_gimmick("dynamax_band"),
	}

	pending_post_battle_node = ""
	pending_battle_trainer_id = ""
	GameState.pending_battle = ctx
	story_battle_requested.emit(ctx)
	EventBus.battle_requested.emit(ctx)


func handle_npc_interaction(npc_id: String, current_zone: String) -> void:
	var zone := _normalize_zone(current_zone)
	match npc_id:
		"mart_clerk":
			if EventBus.has_signal("shop_requested"):
				EventBus.emit_signal("shop_requested", "default_mart")
			else:
				EventBus.hud_message.emit("Poké Mart is opening soon!", 2.2)
		"mom":
			if not GameState.has_flag("has_starter"):
				EventBus.dialogue_requested.emit(
					["Good morning, sweetie! Today's the big day—Professor Alder is waiting outside in Oakhaven Village with three Starter Capture Orbs just for you! Head out the front door when you're ready!"],
					"Mom",
					{"node_id": "", "choices": [], "next_id": ""}
				)
			else:
				GameState.heal_all_party()
				EventBus.dialogue_requested.emit(
					["Look how strong you and your partner look! Rest in your bed anytime if you need to heal up. Good luck in the Crownhold Stadiums!"],
					"Mom",
					{"node_id": "", "choices": [], "next_id": ""}
				)
		"starter_orb_sproutling", "starter_orb_cindercub", "starter_orb_droplett":
			if GameState.has_flag("has_starter"):
				EventBus.hud_message.emit("You already chose your first partner!", 2.2)
				return
			var sp_id := npc_id.trim_prefix("starter_orb_")
			var label_map := {
				"sproutling": "Sproutling (Grass)",
				"cindercub": "Cindercub (Fire)",
				"droplett": "Droplett (Water)",
			}
			var sp_label := str(label_map.get(sp_id, sp_id.capitalize()))
			current_node_id = "confirm_orb_" + sp_id
			_last_dialogue_node_id = current_node_id
			is_dialogue_active = true
			EventBus.dialogue_requested.emit(
				["This Capture Orb holds %s! Choose %s as your first partner?" % [sp_label, sp_id.capitalize()]],
				"Starter Orb",
				{
					"node_id": current_node_id,
					"choices": [
						{"label": "Choose %s!" % sp_label, "action": "pick_starter_" + sp_id},
						{"label": "Check the other orbs", "action": "cancel_orb"},
					],
					"next_id": "",
				}
			)
		"prof_alder":
			if not GameState.has_flag("has_starter"):
				EventBus.dialogue_requested.emit(
					["Welcome to Oakhaven Village! Three Starter Capture Orbs are resting on the lab table right beside me—walk up and press [E] on the Grass, Fire, or Water orb to choose your first partner!"],
					"Professor Alder",
					{"node_id": "", "choices": [], "next_id": ""}
				)
			elif zone == "dynamax_den" and GameState.has_flag("beat_rival_1") and not GameState.has_flag("unlocked_gimmicks"):
				play_story_node("act2_unlock_gimmicks")
			elif not GameState.has_flag("unlocked_gimmicks"):
				EventBus.dialogue_requested.emit(
					["Your rival Leo is waiting near the plaza! Defeat him to earn your Gym Endorsement, then head north to the Wild Area."],
					"Professor Alder",
					{"node_id": "", "choices": [], "next_id": ""}
				)
			else:
				GameState.heal_all_party()
				EventBus.dialogue_requested.emit(
					["Your party looks stronger every time I see them! I've patched them up—keep shining in the Crownhold Stadiums!"],
					"Professor Alder",
					{"node_id": "", "choices": [], "next_id": ""}
				)
		"starter_pedestal":
			if not GameState.has_flag("has_starter"):
				play_story_node("act1_starter_pick")
			else:
				EventBus.hud_message.emit("You already chose your first partner!", 2.0)
		"rival_leo":
			if not GameState.has_flag("has_starter"):
				EventBus.dialogue_requested.emit(
					["Go talk to Professor Alder first and pick your partner! I can't wait to battle you!"],
					"Leo",
					{"node_id": "", "choices": [], "next_id": ""}
				)
			elif not GameState.has_flag("beat_rival_1"):
				play_story_node("act1_leo_challenge")
			elif zone == "wild_area_north" and GameState.has_flag("unlocked_gimmicks") and not GameState.has_flag("badge_verdant"):
				play_story_node("act2_rival_2_optional")
			elif zone == "crownhold_arena" and GameState.has_flag("badge_stormspire") and not GameState.has_flag("beat_rival_3"):
				play_story_node("act4_semifinal_intro")
			else:
				EventBus.dialogue_requested.emit(
					["Keep pushing! Next stop is the next Gym Stadium on our quest tracker!"],
					"Leo",
					{"node_id": "", "choices": [], "next_id": ""}
				)
		"eclipse_scout":
			if not GameState.has_flag("unlocked_gimmicks"):
				play_story_node("act2_den_scout")
			else:
				EventBus.dialogue_requested.emit(
					["Hmph... Chairman Malakor won't forget this!"],
					"Eclipse Scout",
					{"node_id": "", "choices": [], "next_id": ""}
				)
		"gym_fern":
			if not GameState.has_flag("badge_verdant"):
				play_story_node("act3_verdant_intro")
			else:
				EventBus.dialogue_requested.emit(
					["Your Verdant Badge gleams proudly! Crucible Stadium awaits across the Wild Area."],
					"Gym Leader Fern",
					{"node_id": "", "choices": [], "next_id": ""}
				)
		"gym_forge":
			if not GameState.has_flag("badge_crucible"):
				play_story_node("act3_crucible_intro")
			else:
				EventBus.dialogue_requested.emit(
					["Steel forged in flame! Head to Maelstrom Stadium for your third badge!"],
					"Gym Leader Forge",
					{"node_id": "", "choices": [], "next_id": ""}
				)
		"gym_marina":
			if not GameState.has_flag("badge_maelstrom"):
				play_story_node("act3_maelstrom_intro")
			else:
				EventBus.dialogue_requested.emit(
					["Only Stormspire Stadium stands between you and the Champion Cup!"],
					"Gym Leader Marina",
					{"node_id": "", "choices": [], "next_id": ""}
				)
		"gym_volta":
			if not GameState.has_flag("badge_stormspire"):
				play_story_node("act3_stormspire_intro")
			else:
				EventBus.dialogue_requested.emit(
					["All four badges! Charge into Crownhold Arena for the Champion Cup!"],
					"Gym Leader Volta",
					{"node_id": "", "choices": [], "next_id": ""}
				)
		"chairman_malakor":
			if not GameState.has_flag("beat_malakor"):
				play_story_node("act4_malakor_confront")
			else:
				EventBus.dialogue_requested.emit(
					["The Eclipse energy has faded... Perhaps your generation holds the answer."],
					"Chairman Malakor",
					{"node_id": "", "choices": [], "next_id": ""}
				)
		"champion_aurelia":
			if not GameState.has_flag("beat_rival_3"):
				EventBus.dialogue_requested.emit(
					["Defeat Leo in the Semifinal first! I'll be waiting right here on the championship pitch."],
					"Champion Aurelia",
					{"node_id": "", "choices": [], "next_id": ""}
				)
			elif not GameState.has_flag("beat_malakor"):
				play_story_node("act4_darkest_day_alarm")
			elif not GameState.has_flag("is_champion"):
				play_story_node("act4_champion_intro")
			else:
				EventBus.dialogue_requested.emit(
					["Want a Champion rematch sometime? The crowd would go wild!"],
					"Champion Aurelia",
					{"node_id": "", "choices": [], "next_id": ""}
				)
		"dynamax_crystal":
			if not GameState.has_flag("unlocked_gimmicks"):
				play_story_node("act2_den_scout")
			else:
				var raid := _DataRegistry.roll_wild_encounter("dynamax_den")
				if not raid.is_empty():
					start_wild_battle(
						str(raid.get("species_id", "stormwyrm")),
						int(raid.get("level", 26)),
						"dynamax_den",
						{"is_dynamax_raid": true, "has_gmax_factor": bool(raid.get("has_gmax_factor", true))}
					)
		_:
			EventBus.dialogue_requested.emit(
				["Good luck in the Crownhold Gym Challenge!"],
				"Townsperson",
				{"node_id": "", "choices": [], "next_id": ""}
			)


func _on_npc_interacted(npc_id: String) -> void:
	handle_npc_interaction(npc_id, GameState.active_zone)


func _on_starter_chosen(_species_id: String) -> void:
	sync_quest_tracker()


func _on_choice_selected(choice_id: String, choice_index: int) -> void:
	_last_choice_index = choice_index
	var target_node := current_node_id if not current_node_id.is_empty() else _last_dialogue_node_id
	if target_node.begins_with("confirm_orb_"):
		_choice_handled_for_node = target_node
		is_dialogue_active = false
		if choice_index == 0:
			var sp_id := target_node.trim_prefix("confirm_orb_")
			call_deferred("choose_starter", sp_id)
		return
	if choice_id == target_node or not target_node.is_empty():
		_choice_handled_for_node = target_node
		call_deferred("advance_from_node", target_node, choice_index)


func _on_dialogue_ended(metadata: Dictionary) -> void:
	var node_id := str(metadata.get("node_id", ""))
	var skip_triggers := bool(metadata.get("skip_triggers", false))
	var chosen_idx := int(metadata.get("choice_index", _last_choice_index))
	_last_choice_index = -1

	if node_id.is_empty():
		is_dialogue_active = false
		return

	if _choice_handled_for_node == node_id:
		_choice_handled_for_node = ""
		is_dialogue_active = false
		return

	if skip_triggers:
		is_dialogue_active = false
		var next_id := str(metadata.get("next_id", ""))
		if not next_id.is_empty():
			call_deferred("play_story_node", next_id)
		return

	# Wait briefly via call_deferred so UI closes cleanly before opening next dialogue or battle.
	call_deferred("advance_from_node", node_id, chosen_idx)


func _on_battle_ended(result: Dictionary) -> void:
	var outcome := str(result.get("outcome", "loss"))
	var ctx: Dictionary = result.get("context", {})
	var trainer_id := str(ctx.get("trainer_id", pending_battle_trainer_id))
	var money_earned := int(result.get("money_earned", 0))
	if money_earned > 0 and bool(ctx.get("auto_resolved", false)):
		GameState.add_money(money_earned)

	if outcome == "win":
		var badge_reward := str(ctx.get("badge_reward", ""))
		if not badge_reward.is_empty():
			GameState.add_badge(badge_reward)
			if SaveSystem.has_method("auto_save"):
				SaveSystem.call("auto_save")
		if trainer_id != "" and not pending_post_battle_node.is_empty():
			var next_node := pending_post_battle_node
			pending_post_battle_node = ""
			pending_battle_trainer_id = ""
			call_deferred("play_story_node", next_node)
			return
	elif outcome == "loss":
		GameState.heal_all_party()
		EventBus.hud_message.emit("Your team retreated and recovered at full strength.", 3.5)

	pending_post_battle_node = ""
	pending_battle_trainer_id = ""
	sync_quest_tracker()


func _on_zone_changed(zone_id: String, _spawn_pos: Vector3) -> void:
	var z := _normalize_zone(zone_id)
	# Auto-save on entering major hub/stadium/finale zones once player has a starter
	if GameState.has_flag("has_starter") and z in ["wild_area_south", "wild_area_north", "dynamax_den", "verdant_stadium", "crucible_stadium", "maelstrom_stadium", "stormspire_stadium", "crownhold_arena", "eclipse_sanctum"]:
		if SaveSystem.has_method("auto_save"):
			SaveSystem.call("auto_save")
	# Auto-trigger key story beats on first entry to story zones
	if z == "dynamax_den" and GameState.has_flag("beat_rival_1") and not GameState.has_flag("unlocked_gimmicks") and not is_dialogue_active:
		call_deferred("play_story_node", "act2_den_scout")
	elif z == "eclipse_sanctum" and GameState.has_flag("beat_rival_3") and not GameState.has_flag("beat_malakor") and not is_dialogue_active:
		call_deferred("play_story_node", "act4_malakor_confront")


func _create_synced_creature(species_id: String, level: int, overrides: Dictionary = {}) -> Dictionary:
	var cr := _DataRegistry.create_creature_instance(species_id, level, "", false, "", overrides)
	if not cr.is_empty():
		_sync_creature_hp_fields(cr)
	return cr


func _sync_creature_hp_fields(creature: Dictionary) -> void:
	var hp := int(creature.get("hp", creature.get("max_hp", 20)))
	creature["hp"] = hp
	creature["current_hp"] = hp
	if not creature.has("max_hp"):
		creature["max_hp"] = hp


func _arena_model_for_zone(zone_id: String, is_stadium: bool) -> String:
	if is_stadium:
		return "res://assets/models/stadium_arena.glb"
	match _normalize_zone(zone_id):
		"dynamax_den":
			return "res://assets/models/dynamax_den.glb"
		"eclipse_sanctum":
			return "res://assets/models/eclipse_sanctum.glb"
		_:
			return "res://assets/models/arena_grass.glb"
