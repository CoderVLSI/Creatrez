class_name WorldManager
extends Node3D
## Manages active OverworldZone transitions, PlayerController spawning,
## roaming wild creature movement, tall grass encounters, portals, and heal beacons.

const _DataRegistry := preload("res://scripts/data/data_registry.gd")
const _OverworldZone := preload("res://scripts/overworld/overworld_zone.gd")
const _PlayerController := preload("res://scripts/overworld/player_controller.gd")

signal interact_prompt_updated(prompt_text: String)
signal zone_banner_requested(display_name: String)
signal wild_battle_requested(species_id: String, level: int, zone_id: String, overrides: Dictionary)

const ZONE_ALIASES: Dictionary = {
	"thornwick_town": "player_house",
	"player_bedroom": "player_house",
}

const ZONE_REQUIREMENTS: Dictionary = {
	"verdant_stadium": {"flag": "has_starter", "msg": "Choose your starter partner in Oakhaven first!"},
	"crucible_stadium": {"flag": "badge_verdant", "msg": "Earn the Verdant Badge before entering Crucible Stadium!"},
	"maelstrom_stadium": {"flag": "badge_crucible", "msg": "Earn the Crucible Badge before entering Maelstrom Stadium!"},
	"stormspire_stadium": {"flag": "badge_maelstrom", "msg": "Earn the Maelstrom Badge before entering Stormspire Stadium!"},
	"crownhold_arena": {"flag": "badge_stormspire", "msg": "Collect all 4 Gym Badges to enter the Champion Cup!"},
	"eclipse_sanctum": {"flag": "beat_rival_3", "msg": "Finish the Champion Cup Semifinal before entering Eclipse Sanctum!"},
}

var current_zone = null
var player = null
var is_active: bool = true

var _encounter_cooldown: float = 0.0
var _grass_step_chance: float = 0.22
var _float_time: float = 0.0
var _is_loading_zone: bool = false
var _in_battle: bool = false

var _follower_node: Node3D = null
var _follower_species_id: String = ""
var _follower_glb_cache: Dictionary = {}


func _ready() -> void:
	_ensure_player()
	if not EventBus.zone_change_requested.is_connected(_on_zone_change_requested):
		EventBus.zone_change_requested.connect(_on_zone_change_requested)
	if not EventBus.battle_requested.is_connected(_on_battle_started_guard):
		EventBus.battle_requested.connect(_on_battle_started_guard)
	if not EventBus.battle_ended.is_connected(_on_battle_ended_guard):
		EventBus.battle_ended.connect(_on_battle_ended_guard)
	if not EventBus.starter_chosen.is_connected(_on_starter_chosen_world):
		EventBus.starter_chosen.connect(_on_starter_chosen_world)
	if not EventBus.party_changed.is_connected(_refresh_follower):
		EventBus.party_changed.connect(_refresh_follower)


func _exit_tree() -> void:
	if EventBus.zone_change_requested.is_connected(_on_zone_change_requested):
		EventBus.zone_change_requested.disconnect(_on_zone_change_requested)
	if EventBus.battle_requested.is_connected(_on_battle_started_guard):
		EventBus.battle_requested.disconnect(_on_battle_started_guard)
	if EventBus.battle_ended.is_connected(_on_battle_ended_guard):
		EventBus.battle_ended.disconnect(_on_battle_ended_guard)
	if EventBus.starter_chosen.is_connected(_on_starter_chosen_world):
		EventBus.starter_chosen.disconnect(_on_starter_chosen_world)
	if EventBus.party_changed.is_connected(_refresh_follower):
		EventBus.party_changed.disconnect(_refresh_follower)
	if _follower_node != null and is_instance_valid(_follower_node):
		_follower_node.queue_free()
	_follower_node = null
	_follower_glb_cache.clear()
	current_zone = null


func _on_starter_chosen_world(species_id: String) -> void:
	if current_zone != null and is_instance_valid(current_zone):
		var orb: Node = current_zone.find_child("StarterOrb_" + species_id, true, false)
		if orb != null and is_instance_valid(orb):
			if orb is Node3D:
				(orb as Node3D).visible = false
			orb.remove_from_group("interactable")
	_refresh_follower()


func _on_battle_started_guard(_ctx: Dictionary) -> void:
	_in_battle = true


func _on_battle_ended_guard(_res: Dictionary) -> void:
	_in_battle = false
	_encounter_cooldown = 2.5


func _ensure_player() -> void:
	if player != null and is_instance_valid(player):
		return
	var player_scene_path := "res://scenes/overworld/player.tscn"
	if ResourceLoader.exists(player_scene_path):
		var packed := load(player_scene_path)
		if packed is PackedScene:
			player = packed.instantiate()
	if player == null:
		player = _PlayerController.new()
		player.name = "Player"
	add_child(player)
	player.interaction_prompt_changed.connect(_on_player_prompt_changed)
	player.interacted_with.connect(_on_player_interacted)
	player.step_taken.connect(_on_player_step_taken)


func set_world_active(active: bool) -> void:
	is_active = active
	visible = active
	if player:
		player.controls_enabled = active
		player.set_camera_active(active)


func set_controls_enabled(enabled: bool) -> void:
	if player:
		player.controls_enabled = enabled and is_active


func load_zone(raw_zone_id: String, spawn_point: String = "default") -> void:
	if _is_loading_zone or not is_instance_valid(self) or not is_inside_tree():
		return
	_is_loading_zone = true
	var zone_id := str(ZONE_ALIASES.get(raw_zone_id, raw_zone_id))
	_ensure_player()

	if current_zone != null and is_instance_valid(current_zone):
		remove_child(current_zone)
		current_zone.queue_free()
		current_zone = null

	var zone = _OverworldZone.new()
	zone.name = "Zone_" + zone_id
	add_child(zone)
	zone.build_zone(zone_id)
	current_zone = zone

	var spawn_pos := zone.get_spawn_position(spawn_point)
	if spawn_point == "saved" and GameState.player_position.length() > 0.1:
		spawn_pos = GameState.player_position
	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	if player.has_method("set_interior_mode"):
		player.set_interior_mode(zone.is_interior)
	if spawn_point == "saved":
		player.set_facing_yaw(GameState.player_facing_yaw)

	_encounter_cooldown = 2.0
	_is_loading_zone = false
	GameState.set_active_zone(zone_id, spawn_pos)
	_refresh_follower()
	if _follower_node != null and is_instance_valid(_follower_node):
		_follower_node.global_position = spawn_pos + Vector3(0.0, 0.0, 2.0)
	zone_banner_requested.emit(zone.zone_display_name)
	EventBus.hud_message.emit(zone.zone_display_name, 2.2)


func _refresh_follower() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var lead: Dictionary = GameState.get_first_alive_creature()
	if lead.is_empty() and not GameState.party.is_empty():
		lead = GameState.party[0]
	var sp_id := str(lead.get("model_id", lead.get("species_id", "")))
	if sp_id.is_empty():
		if _follower_node != null and is_instance_valid(_follower_node):
			_follower_node.queue_free()
			_follower_node = null
		_follower_species_id = ""
		return
	if sp_id == _follower_species_id and _follower_node != null and is_instance_valid(_follower_node):
		_follower_node.visible = is_active
		return

	if _follower_node != null and is_instance_valid(_follower_node):
		remove_child(_follower_node)
		_follower_node.queue_free()
		_follower_node = null

	_follower_species_id = sp_id
	var root := Node3D.new()
	root.name = "Follower_" + sp_id
	var glb_path := "res://assets/models/%s.glb" % sp_id
	var packed: Variant = _follower_glb_cache.get(glb_path, null)
	if packed == null:
		if ResourceLoader.exists(glb_path):
			packed = load(glb_path)
			_follower_glb_cache[glb_path] = packed if packed is PackedScene else false
		else:
			_follower_glb_cache[glb_path] = false
	if packed is PackedScene:
		var inst: Node = (packed as PackedScene).instantiate()
		if inst is Node3D:
			(inst as Node3D).scale = Vector3.ONE * 0.92
		root.add_child(inst)
	else:
		var mesh := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.42
		sm.height = 0.84
		mesh.mesh = sm
		mesh.position = Vector3(0.0, 0.45, 0.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#F59E0B")
		mesh.material_override = mat
		root.add_child(mesh)

	add_child(root)
	if player != null and is_instance_valid(player):
		root.global_position = player.global_position + Vector3(0.0, 0.0, 2.0)
	root.visible = is_active
	_follower_node = root


func _process(delta: float) -> void:
	if not is_active or current_zone == null or not is_instance_valid(current_zone):
		return

	_float_time += delta
	if _encounter_cooldown > 0.0:
		_encounter_cooldown = maxf(0.0, _encounter_cooldown - delta)

	# Update 3D follower creature trailing smoothly behind player
	if _follower_node != null and is_instance_valid(_follower_node) and player != null and is_instance_valid(player):
		var target_pos: Vector3 = player.global_position
		var to_player: Vector3 = target_pos - _follower_node.global_position
		to_player.y = 0.0
		var dist: float = to_player.length()
		if dist > 10.5:
			_follower_node.global_position = target_pos + Vector3(0.0, 0.0, 2.0)
		elif dist > 2.05:
			var dir: Vector3 = to_player.normalized()
			var move_speed := clampf((dist - 1.6) * 4.8, 3.0, 12.2)
			_follower_node.global_position += dir * move_speed * delta
			_follower_node.global_position.y = absf(sin(_float_time * (8.5 if move_speed > 7.5 else 6.2))) * (0.24 if move_speed > 7.5 else 0.16)
			_follower_node.rotation.y = lerp_angle(_follower_node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 10.0, 0.0, 1.0))
			_follower_node.scale.y = 0.96 + absf(sin(_float_time * 6.2)) * 0.08
		else:
			_follower_node.global_position.y = lerpf(_follower_node.global_position.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			_follower_node.scale.y = 1.0 + sin(_float_time * 2.6) * 0.03

	# Animate reactive tall grass tufts when player walks near/through them
	if player != null and is_instance_valid(player) and not current_zone.grass_tufts.is_empty():
		var p_pos: Vector3 = player.global_position
		for i in range(current_zone.grass_tufts.size()):
			var tuft: Node3D = current_zone.grass_tufts[i]
			if tuft == null or not is_instance_valid(tuft):
				continue
			var d_sq := tuft.global_position.distance_squared_to(p_pos)
			if d_sq < 6.25:
				tuft.rotation.z = sin(_float_time * 11.0 + float(i)) * 0.24
			else:
				tuft.rotation.z = sin(_float_time * 1.6 + float(i) * 0.9) * 0.045

	# Animate cached floating props directly (no per-frame scene tree group scan)
	for prop in current_zone.floating_props:
		if prop is Node3D and is_instance_valid(prop):
			(prop as Node3D).rotation.y += delta * 1.1

	# Animate NPC idle breathing & gentle sway so characters feel alive
	for i in range(current_zone.npc_nodes.size()):
		var npc: Node3D = current_zone.npc_nodes[i]
		if npc == null or not is_instance_valid(npc):
			continue
		var phase := float(i) * 1.37
		npc.scale.y = 1.0 + sin(_float_time * 2.3 + phase) * 0.025
		npc.rotation.z = sin(_float_time * 1.2 + phase) * 0.018

	# Update roaming wild creatures with wandering, correct +Z facing & bouncy hops
	for entry in current_zone.roaming_creatures:
		var node: Node3D = entry.get("node", null)
		if node == null or not is_instance_valid(node):
			continue
		var cd := float(entry.get("cooldown", 0.0))
		if cd > 0.0:
			entry["cooldown"] = maxf(0.0, cd - delta)
			continue
		var home: Vector3 = entry.get("home", Vector3.ZERO)
		var target: Vector3 = entry.get("target", home)
		var to_target := target - node.position
		to_target.y = 0.0
		var phase := home.x * 0.7 + home.z * 0.5
		if to_target.length() < 0.45:
			var wait := float(entry.get("wait_timer", 0.0)) - delta
			if wait <= 0.0:
				var offset := Vector3(randf_range(-5.2, 5.2), 0.0, randf_range(-5.2, 5.2))
				entry["target"] = home + offset
				entry["wait_timer"] = randf_range(0.9, 2.4)
			else:
				entry["wait_timer"] = wait
			# Gentle idle breath when resting
			node.position.y = absf(sin(_float_time * 2.6 + phase)) * 0.08
			node.scale.y = 1.0 + sin(_float_time * 2.6 + phase) * 0.03
		else:
			var dir := to_target.normalized()
			node.position += dir * delta * 2.15
			# Bob 1.4 creatures face +Z, so atan2(dir.x, dir.z) faces travel direction
			node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 7.5, 0.0, 1.0))
			var hop := absf(sin(_float_time * 5.8 + phase))
			node.position.y = hop * 0.24
			node.scale.y = 0.94 + hop * 0.12


func _on_zone_change_requested(zone_id: String, spawn_point: String) -> void:
	load_zone(zone_id, spawn_point)


func _on_player_prompt_changed(prompt_text: String) -> void:
	interact_prompt_updated.emit(prompt_text)


func _on_player_interacted(interactable: Node) -> void:
	if not is_active or _in_battle or _is_loading_zone or interactable == null or not is_instance_valid(interactable):
		return
	var i_type := str(interactable.get_meta("interactable_type", ""))
	match i_type:
		"npc":
			var npc_id := str(interactable.get_meta("interactable_id", ""))
			EventBus.npc_interacted.emit(npc_id)
		"heal":
			GameState.heal_all_party()
			EventBus.healing_station_used.emit(str(interactable.get_meta("interactable_id", "heal_station")))
			EventBus.hud_message.emit("All party creatures restored to full HP & PP!", 2.8)
		"signpost":
			var msg := str(interactable.get_meta("sign_text", ""))
			EventBus.dialogue_requested.emit([msg], "Signpost", {"node_id": "", "choices": [], "next_id": ""})
		"portal":
			var target := str(interactable.get_meta("target_zone", ""))
			var spawn := str(interactable.get_meta("spawn_point", "default"))
			if ZONE_REQUIREMENTS.has(target):
				var req: Dictionary = ZONE_REQUIREMENTS[target]
				var flag := str(req.get("flag", ""))
				if not flag.is_empty() and not GameState.has_flag(flag):
					EventBus.hud_message.emit(str(req.get("msg", "Area locked!")), 3.0)
					return
			EventBus.zone_change_requested.emit(target, spawn)
		"wild_creature":
			if GameState.party.is_empty():
				EventBus.hud_message.emit("Choose your first partner in Oakhaven first!", 2.5)
				return
			_in_battle = true
			var sp_id := str(interactable.get_meta("species_id", "voltpip"))
			var lv := int(interactable.get_meta("level", 10))
			wild_battle_requested.emit(sp_id, lv, current_zone.zone_id, {})
			EventBus.wild_encounter_triggered.emit(sp_id, lv, current_zone.zone_id)
		_:
			pass


func _on_player_step_taken(world_pos: Vector3) -> void:
	if not is_active or _in_battle or _is_loading_zone or current_zone == null:
		return
	if not current_zone.has_wild_encounters:
		return
	if GameState.party.is_empty():
		return
	if _encounter_cooldown > 0.0:
		return
	if not current_zone.is_in_tall_grass(world_pos):
		return
	if randf() <= _grass_step_chance:
		_encounter_cooldown = 4.5
		var enc := _DataRegistry.roll_wild_encounter(current_zone.encounter_zone_id)
		if not enc.is_empty():
			_in_battle = true
			var sp_id := str(enc.get("species_id", "voltpip"))
			var lv := int(enc.get("level", 5))
			var overrides: Dictionary = {}
			if bool(enc.get("is_dynamax_raid", false)):
				overrides["is_dynamax_raid"] = true
			if bool(enc.get("has_gmax_factor", false)):
				overrides["has_gmax_factor"] = true
			wild_battle_requested.emit(sp_id, lv, current_zone.zone_id, overrides)
			EventBus.wild_encounter_triggered.emit(sp_id, lv, current_zone.zone_id)
