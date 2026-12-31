extends Node
## Global authoritative game state singleton.
## Registered as autoload singleton `GameState`.

const MAX_PARTY_SIZE: int = 6
const DEFAULT_ZONE: String = "thornwick_town"
const DEFAULT_QUEST_STEP: String = "choose_starter"

var player_name: String = "Alex"
var rival_name: String = "Mira"
var starter_id: String = ""
var money: int = 3000

var party: Array[Dictionary] = []
var pc_box: Array[Dictionary] = []
var inventory: Dictionary = {}
var badges: Array[String] = []
var story_flags: Dictionary = {}

## Keys: "mega_ring", "z_ring", "dynamax_band"
var unlocked_gimmicks: Dictionary = {
	"mega_ring": false,
	"z_ring": false,
	"dynamax_band": false,
}

var pokedex_seen: Array[String] = []
var pokedex_caught: Array[String] = []

var active_zone: String = DEFAULT_ZONE
var player_position: Vector3 = Vector3.ZERO
var player_facing_yaw: float = 0.0
var current_quest_step: String = DEFAULT_QUEST_STEP
var play_time_seconds: float = 0.0

## Transient context passed to the battle scene before transition.
var pending_battle: Dictionary = {}

var _uid_counter: int = 1


func _ready() -> void:
	_init_default_inventory()


func _process(delta: float) -> void:
	play_time_seconds += delta


func _init_default_inventory() -> void:
	if inventory.is_empty():
		inventory = {
			"pokeball": 10,
			"great_ball": 3,
			"potion": 5,
			"super_potion": 2,
			"revive": 1,
		}


func reset_new_game(new_player_name: String = "Alex") -> void:
	player_name = new_player_name
	rival_name = "Mira"
	starter_id = ""
	money = 3000
	party.clear()
	pc_box.clear()
	inventory.clear()
	_init_default_inventory()
	badges.clear()
	story_flags.clear()
	unlocked_gimmicks = {
		"mega_ring": false,
		"z_ring": false,
		"dynamax_band": false,
	}
	pokedex_seen.clear()
	pokedex_caught.clear()
	active_zone = DEFAULT_ZONE
	player_position = Vector3.ZERO
	player_facing_yaw = 0.0
	current_quest_step = DEFAULT_QUEST_STEP
	play_time_seconds = 0.0
	pending_battle.clear()
	_uid_counter = 1
	EventBus.game_reset.emit()
	EventBus.party_changed.emit()
	EventBus.hud_update_requested.emit()


func next_creature_uid() -> String:
	var uid := "cr_%06d" % _uid_counter
	_uid_counter += 1
	return uid


# --- Party & PC Box ---

## Adds a creature to the player's party if space remains; otherwise sends to PC box.
## Returns true if placed in party, false if sent to PC box.
func add_creature_to_party(creature: Dictionary) -> bool:
	var entry := creature.duplicate(true)
	if not entry.has("uid") or str(entry["uid"]).is_empty():
		entry["uid"] = next_creature_uid()

	var sp_id := str(entry.get("species_id", ""))
	if not sp_id.is_empty():
		mark_caught(sp_id)

	if party.size() < MAX_PARTY_SIZE:
		party.append(entry)
		EventBus.party_changed.emit()
		EventBus.hud_update_requested.emit()
		return true

	pc_box.append(entry)
	EventBus.pc_box_changed.emit()
	EventBus.creature_sent_to_pc.emit(entry)
	return false


func heal_all_party() -> void:
	for creature in party:
		if creature.has("max_hp"):
			creature["current_hp"] = int(creature["max_hp"])
		creature["status"] = ""
		var moves: Variant = creature.get("moves", [])
		if moves is Array:
			for move in moves:
				if move is Dictionary and move.has("max_pp"):
					move["pp"] = int(move["max_pp"])
	EventBus.party_changed.emit()
	EventBus.hud_update_requested.emit()


func get_first_alive_creature() -> Dictionary:
	for creature in party:
		if int(creature.get("current_hp", 0)) > 0:
			return creature
	return {}


func get_alive_party_count() -> int:
	var count := 0
	for creature in party:
		if int(creature.get("current_hp", 0)) > 0:
			count += 1
	return count


func get_creature_by_uid(uid: String) -> Dictionary:
	for creature in party:
		if str(creature.get("uid", "")) == uid:
			return creature
	for creature in pc_box:
		if str(creature.get("uid", "")) == uid:
			return creature
	return {}


func swap_party_slots(idx_a: int, idx_b: int) -> bool:
	if idx_a < 0 or idx_a >= party.size() or idx_b < 0 or idx_b >= party.size():
		return false
	if idx_a == idx_b:
		return true
	var tmp: Dictionary = party[idx_a]
	party[idx_a] = party[idx_b]
	party[idx_b] = tmp
	EventBus.party_changed.emit()
	return true


func move_party_to_pc(party_idx: int) -> bool:
	if party_idx < 0 or party_idx >= party.size() or party.size() <= 1:
		return false
	var creature: Dictionary = party[party_idx]
	party.remove_at(party_idx)
	pc_box.append(creature)
	EventBus.party_changed.emit()
	EventBus.pc_box_changed.emit()
	return true


func move_pc_to_party(pc_idx: int) -> bool:
	if pc_idx < 0 or pc_idx >= pc_box.size() or party.size() >= MAX_PARTY_SIZE:
		return false
	var creature: Dictionary = pc_box[pc_idx]
	pc_box.remove_at(pc_idx)
	party.append(creature)
	EventBus.party_changed.emit()
	EventBus.pc_box_changed.emit()
	return true


# --- Inventory & Money ---

func add_item(item_id: String, count: int = 1) -> void:
	if count <= 0:
		return
	var current := int(inventory.get(item_id, 0))
	var updated := current + count
	inventory[item_id] = updated
	EventBus.inventory_changed.emit(item_id, updated)
	EventBus.hud_update_requested.emit()


func remove_item(item_id: String, count: int = 1) -> bool:
	if count <= 0:
		return true
	var current := int(inventory.get(item_id, 0))
	if current < count:
		return false
	var updated := current - count
	if updated == 0:
		inventory.erase(item_id)
	else:
		inventory[item_id] = updated
	EventBus.inventory_changed.emit(item_id, updated)
	EventBus.hud_update_requested.emit()
	return true


func has_item(item_id: String, count: int = 1) -> bool:
	return int(inventory.get(item_id, 0)) >= count


func get_item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))


func add_money(amount: int) -> void:
	money = max(0, money + amount)
	EventBus.money_changed.emit(money)
	EventBus.hud_update_requested.emit()


func spend_money(amount: int) -> bool:
	if amount < 0 or money < amount:
		return false
	money -= amount
	EventBus.money_changed.emit(money)
	EventBus.hud_update_requested.emit()
	return true


# --- Badges, Flags, Quest Steps & Gimmicks ---

func add_badge(badge_id: String) -> void:
	if not badges.has(badge_id):
		badges.append(badge_id)
		EventBus.gym_badge_earned.emit(badge_id)
		EventBus.hud_update_requested.emit()


func has_badge(badge_id: String) -> bool:
	return badges.has(badge_id)


func set_flag(flag_name: String, value: Variant = true) -> void:
	story_flags[flag_name] = value
	EventBus.story_flag_changed.emit(flag_name, value)


func get_flag(flag_name: String, default_value: Variant = false) -> Variant:
	return story_flags.get(flag_name, default_value)


func has_flag(flag_name: String) -> bool:
	return bool(story_flags.get(flag_name, false))


func set_quest_step(step: String) -> void:
	if current_quest_step == step:
		return
	current_quest_step = step
	EventBus.quest_step_changed.emit(step)
	EventBus.hud_update_requested.emit()


func unlock_gimmick(gimmick_id: String) -> bool:
	if not unlocked_gimmicks.has(gimmick_id):
		return false
	if not bool(unlocked_gimmicks[gimmick_id]):
		unlocked_gimmicks[gimmick_id] = true
		EventBus.gimmick_unlocked.emit(gimmick_id)
		EventBus.hud_update_requested.emit()
	return true


func has_gimmick(gimmick_id: String) -> bool:
	return bool(unlocked_gimmicks.get(gimmick_id, false))


# --- Pokedex ---

func mark_seen(species_id: String) -> void:
	if species_id.is_empty():
		return
	if not pokedex_seen.has(species_id):
		pokedex_seen.append(species_id)
		EventBus.pokedex_updated.emit(species_id, true, pokedex_caught.has(species_id))


func mark_caught(species_id: String) -> void:
	if species_id.is_empty():
		return
	mark_seen(species_id)
	if not pokedex_caught.has(species_id):
		pokedex_caught.append(species_id)
		EventBus.pokedex_updated.emit(species_id, true, true)


# --- Zone ---

func set_active_zone(zone_id: String, spawn_pos: Vector3 = Vector3.ZERO) -> void:
	active_zone = zone_id
	player_position = spawn_pos
	EventBus.zone_changed.emit(zone_id, spawn_pos)
	EventBus.hud_update_requested.emit()


# --- Serialization ---

func to_dict() -> Dictionary:
	return {
		"version": 1,
		"player_name": player_name,
		"rival_name": rival_name,
		"starter_id": starter_id,
		"money": money,
		"party": party.duplicate(true),
		"pc_box": pc_box.duplicate(true),
		"inventory": inventory.duplicate(true),
		"badges": badges.duplicate(),
		"story_flags": story_flags.duplicate(true),
		"unlocked_gimmicks": unlocked_gimmicks.duplicate(true),
		"pokedex_seen": pokedex_seen.duplicate(),
		"pokedex_caught": pokedex_caught.duplicate(),
		"active_zone": active_zone,
		"player_position": [player_position.x, player_position.y, player_position.z],
		"player_facing_yaw": player_facing_yaw,
		"current_quest_step": current_quest_step,
		"play_time_seconds": play_time_seconds,
		"uid_counter": _uid_counter,
	}


func from_dict(data: Dictionary) -> void:
	player_name = str(data.get("player_name", "Alex"))
	rival_name = str(data.get("rival_name", "Mira"))
	starter_id = str(data.get("starter_id", ""))
	money = int(data.get("money", 3000))

	party.clear()
	var raw_party: Variant = data.get("party", [])
	if raw_party is Array:
		for item in raw_party:
			if item is Dictionary:
				party.append(item.duplicate(true))

	pc_box.clear()
	var raw_pc: Variant = data.get("pc_box", [])
	if raw_pc is Array:
		for item in raw_pc:
			if item is Dictionary:
				pc_box.append(item.duplicate(true))

	var raw_inv: Variant = data.get("inventory", {})
	inventory = raw_inv.duplicate(true) if raw_inv is Dictionary else {}

	badges.clear()
	var raw_badges: Variant = data.get("badges", [])
	if raw_badges is Array:
		for b in raw_badges:
			badges.append(str(b))

	var raw_flags: Variant = data.get("story_flags", {})
	story_flags = raw_flags.duplicate(true) if raw_flags is Dictionary else {}

	var raw_gimmicks: Variant = data.get("unlocked_gimmicks", {})
	unlocked_gimmicks = {
		"mega_ring": bool(raw_gimmicks.get("mega_ring", false)) if raw_gimmicks is Dictionary else false,
		"z_ring": bool(raw_gimmicks.get("z_ring", false)) if raw_gimmicks is Dictionary else false,
		"dynamax_band": bool(raw_gimmicks.get("dynamax_band", false)) if raw_gimmicks is Dictionary else false,
	}

	pokedex_seen.clear()
	var raw_seen: Variant = data.get("pokedex_seen", [])
	if raw_seen is Array:
		for s in raw_seen:
			pokedex_seen.append(str(s))

	pokedex_caught.clear()
	var raw_caught: Variant = data.get("pokedex_caught", [])
	if raw_caught is Array:
		for s in raw_caught:
			pokedex_caught.append(str(s))

	active_zone = str(data.get("active_zone", DEFAULT_ZONE))
	var pos_arr: Variant = data.get("player_position", [0.0, 0.0, 0.0])
	if pos_arr is Array and pos_arr.size() >= 3:
		player_position = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	else:
		player_position = Vector3.ZERO
	player_facing_yaw = float(data.get("player_facing_yaw", 0.0))
	current_quest_step = str(data.get("current_quest_step", DEFAULT_QUEST_STEP))
	play_time_seconds = float(data.get("play_time_seconds", 0.0))
	_uid_counter = max(1, int(data.get("uid_counter", 1)))

	EventBus.party_changed.emit()
	EventBus.pc_box_changed.emit()
	EventBus.hud_update_requested.emit()
