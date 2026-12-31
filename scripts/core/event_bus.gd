extends Node
## Global signal bus decoupling battle, overworld, story, capture, gimmicks, and UI.
## Registered as autoload singleton `EventBus`.

# --- Battle Lifecycle ---
signal battle_requested(context: Dictionary)
signal battle_started(context: Dictionary)
signal battle_ended(result: Dictionary)
signal battle_turn_started(turn_number: int)
signal battle_action_selected(action: Dictionary)
signal battle_message(text: String)
signal battle_hp_changed(side: String, creature_uid: String, current_hp: int, max_hp: int)
signal battle_fainted(side: String, creature: Dictionary)
signal battle_xp_gained(creature_uid: String, amount: int)
signal battle_level_up(creature_uid: String, new_level: int)
signal battle_move_learned(creature_uid: String, move_id: String)

# --- Capture ---
signal capture_attempted(ball_id: String, target: Dictionary)
signal capture_succeeded(ball_id: String, creature: Dictionary)
signal capture_failed(ball_id: String, target: Dictionary, shakes: int)
signal creature_caught(creature: Dictionary)
signal creature_sent_to_pc(creature: Dictionary)

# --- Battle Gimmicks (Mega Evolution, Z-Move, Dynamax) ---
signal gimmick_unlocked(gimmick_id: String)
signal gimmick_triggered(gimmick_id: String, side: String, creature: Dictionary)
signal mega_evolved(side: String, creature: Dictionary, form_id: String)
signal z_move_used(side: String, creature: Dictionary, move_id: String)
signal dynamaxed(side: String, creature: Dictionary, duration_turns: int)
signal dynamax_ended(side: String, creature: Dictionary)

# --- Story, Quests & Dialogue ---
signal story_flag_changed(flag_name: String, value: Variant)
signal quest_step_changed(quest_step: String)
signal dialogue_requested(lines: Array, speaker: String, metadata: Dictionary)
signal dialogue_started(speaker: String)
signal dialogue_ended(metadata: Dictionary)
signal choice_selected(choice_id: String, choice_index: int)
signal cutscene_started(cutscene_id: String)
signal cutscene_ended(cutscene_id: String)
signal gym_badge_earned(badge_id: String)
signal starter_chosen(species_id: String)

# --- Overworld & Zones ---
signal zone_change_requested(zone_id: String, spawn_point: String)
signal zone_changed(zone_id: String, spawn_pos: Vector3)
signal player_moved(world_position: Vector3)
signal wild_encounter_triggered(species_id: String, level: int, zone_id: String)
signal trainer_battle_triggered(trainer_id: String)
signal healing_station_used(station_id: String)
signal npc_interacted(npc_id: String)
signal item_picked_up(item_id: String, count: int)

# --- Party, Inventory & Pokedex ---
signal party_changed()
signal pc_box_changed()
signal inventory_changed(item_id: String, new_count: int)
signal pokedex_updated(species_id: String, seen: bool, caught: bool)
signal money_changed(new_amount: int)

# --- Audio, Shop & Settings ---
signal bgm_requested(track_id: String)
signal shop_requested(shop_id: String)
signal settings_requested()
signal evolution_requested(evolutions: Array)
signal move_learn_requested(requests: Array)

# --- UI, HUD & Persistence ---
signal hud_update_requested()
signal hud_message(text: String, duration_sec: float)
signal menu_opened(menu_id: String)
signal menu_closed(menu_id: String)
signal save_completed(slot: int, is_auto: bool)
signal load_completed(path: String, success: bool)
signal game_reset()
