extends Node
## Top-level Creatrez game orchestrator.
## Wires Title Screen -> Overworld <-> Battle <-> Story Dialogue <-> Pause Menu via EventBus.

enum AppMode {
	TITLE,
	OVERWORLD,
	BATTLE,
	DIALOGUE,
	STARTER_SELECT,
	PAUSE,
}

const TITLE_SCENE_PATH: String = "res://scenes/ui/title_screen.tscn"
const HUD_SCENE_PATH: String = "res://scenes/ui/hud_overworld.tscn"
const DIALOGUE_SCENE_PATH: String = "res://scenes/ui/dialogue_box.tscn"
const STARTER_SCENE_PATH: String = "res://scenes/ui/starter_select.tscn"
const PAUSE_SCENE_PATH: String = "res://scenes/ui/pause_menu.tscn"
const BATTLE_SCENE_PATH: String = "res://scenes/battle/battle_scene.tscn"
const BATTLE_HUD_SCENE_PATH: String = "res://scenes/ui/battle_hud.tscn"
const WORLD_SCENE_PATH: String = "res://scenes/overworld/world.tscn"
const SHOP_SCENE_PATH: String = "res://scenes/ui/shop_menu.tscn"
const SETTINGS_SCENE_PATH: String = "res://scenes/ui/settings_menu.tscn"
const SAVE_SLOTS_SCENE_PATH: String = "res://scenes/ui/save_slots_modal.tscn"
const EVOLUTION_SCENE_PATH: String = "res://scenes/ui/evolution_screen.tscn"
const MOVE_LEARN_SCENE_PATH: String = "res://scenes/ui/move_learn_modal.tscn"

const _WorldManager := preload("res://scripts/overworld/world_manager.gd")
const _StoryManager := preload("res://scripts/story/story_manager.gd")
const _DataRegistry := preload("res://scripts/data/data_registry.gd")

var mode: AppMode = AppMode.TITLE
var _world = null
var _story = null
var _battle_instance: Node = null
var _battle_hud: Control = null
var _battle_ending: bool = false
var _scene_cache: Dictionary = {}
var _audio_cache: Dictionary = {}

var _bgm_player: AudioStreamPlayer = null
var _current_bgm_track: String = ""

var _ui_layer: CanvasLayer = null
var _title_ui: Control = null
var _hud_ui: Control = null
var _dialogue_ui: Control = null
var _starter_ui: Control = null
var _pause_ui: Control = null
var _shop_ui: Control = null
var _settings_ui: Control = null
var _save_slots_ui: Control = null
var _evo_ui: Control = null
var _move_learn_ui: Control = null
var _interact_banner: PanelContainer = null
var _interact_label: Label = null

var _pending_evos: Array = []
var _pending_move_learns: Array = []


func _ready() -> void:
	_setup_bgm()
	_setup_story()
	_setup_world()
	_setup_ui_layer()
	_connect_events()
	_enter_title_mode()


func _exit_tree() -> void:
	if EventBus.battle_requested.is_connected(_on_battle_requested):
		EventBus.battle_requested.disconnect(_on_battle_requested)
	if EventBus.battle_ended.is_connected(_on_battle_ended):
		EventBus.battle_ended.disconnect(_on_battle_ended)
	if EventBus.dialogue_requested.is_connected(_on_dialogue_requested):
		EventBus.dialogue_requested.disconnect(_on_dialogue_requested)
	if EventBus.dialogue_ended.is_connected(_on_dialogue_ended):
		EventBus.dialogue_ended.disconnect(_on_dialogue_ended)
	if EventBus.zone_changed.is_connected(_on_zone_changed_bgm):
		EventBus.zone_changed.disconnect(_on_zone_changed_bgm)
	if EventBus.has_signal("bgm_requested") and EventBus.is_connected("bgm_requested", _play_bgm_track):
		EventBus.disconnect("bgm_requested", _play_bgm_track)
	if EventBus.has_signal("shop_requested") and EventBus.is_connected("shop_requested", _on_shop_requested):
		EventBus.disconnect("shop_requested", _on_shop_requested)
	if EventBus.has_signal("settings_requested") and EventBus.is_connected("settings_requested", _on_settings_requested):
		EventBus.disconnect("settings_requested", _on_settings_requested)
	if _bgm_player != null and is_instance_valid(_bgm_player):
		_bgm_player.stop()
	_clear_battle_scene()
	_audio_cache.clear()
	_scene_cache.clear()


func _setup_story() -> void:
	_story = _StoryManager.new()
	_story.name = "StoryManager"
	add_child(_story)
	_story.starter_selection_requested.connect(_on_starter_selection_requested)
	_story.campaign_completed.connect(_on_campaign_completed)


func _setup_world() -> void:
	if ResourceLoader.exists(WORLD_SCENE_PATH):
		var packed := load(WORLD_SCENE_PATH)
		if packed is PackedScene:
			_world = packed.instantiate()
	if _world == null:
		_world = _WorldManager.new()
		_world.name = "World"
	add_child(_world)
	_world.interact_prompt_updated.connect(_on_interact_prompt_updated)
	_world.zone_banner_requested.connect(_on_zone_banner_requested)
	_world.wild_battle_requested.connect(_on_wild_battle_requested)
	_world.set_world_active(false)


func _setup_ui_layer() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "UILayer"
	_ui_layer.layer = 10
	add_child(_ui_layer)

	# Overworld HUD
	_hud_ui = _instantiate_control(HUD_SCENE_PATH)
	if _hud_ui != null:
		_hud_ui.name = "HUD_Overworld"
		_ui_layer.add_child(_hud_ui)
		if _hud_ui.has_signal("menu_requested"):
			_hud_ui.connect("menu_requested", _toggle_pause_menu)

	# Interact Prompt Pill (clean floating bottom-center cue)
	_build_interact_prompt_pill()

	# Dialogue Box (subscribes to EventBus.dialogue_requested internally)
	_dialogue_ui = _instantiate_control(DIALOGUE_SCENE_PATH)
	if _dialogue_ui != null:
		_dialogue_ui.name = "DialogueBox"
		_ui_layer.add_child(_dialogue_ui)
		_dialogue_ui.visible = false

	# Starter Select Modal
	_starter_ui = _instantiate_control(STARTER_SCENE_PATH)
	if _starter_ui != null:
		_starter_ui.name = "StarterSelect"
		_ui_layer.add_child(_starter_ui)
		_starter_ui.visible = false
		if _starter_ui.has_signal("starter_confirmed"):
			_starter_ui.connect("starter_confirmed", _on_starter_confirmed)
		if _starter_ui.has_signal("cancelled"):
			_starter_ui.connect("cancelled", _on_starter_cancelled)

	# Pause Menu (optional scene from @ui)
	_pause_ui = _instantiate_control(PAUSE_SCENE_PATH)
	if _pause_ui != null:
		_pause_ui.name = "PauseMenu"
		_ui_layer.add_child(_pause_ui)
		_pause_ui.visible = false
		if _pause_ui.has_signal("closed"):
			_pause_ui.connect("closed", _close_pause_menu)
		if _pause_ui.has_signal("resume_requested"):
			_pause_ui.connect("resume_requested", _close_pause_menu)
		if _pause_ui.has_signal("return_to_title_requested"):
			_pause_ui.connect("return_to_title_requested", _enter_title_mode)
		if _pause_ui.has_signal("title_requested"):
			_pause_ui.connect("title_requested", _enter_title_mode)

	# Title Screen (on top when active)
	_title_ui = _instantiate_control(TITLE_SCENE_PATH)
	if _title_ui != null:
		_title_ui.name = "TitleScreen"
		_ui_layer.add_child(_title_ui)
		if _title_ui.has_signal("new_game_requested"):
			_title_ui.connect("new_game_requested", _on_new_game_requested)
		if _title_ui.has_signal("continue_requested"):
			_title_ui.connect("continue_requested", _on_continue_requested)
		if _title_ui.has_signal("quit_requested"):
			_title_ui.connect("quit_requested", _on_quit_requested)


func _build_interact_prompt_pill() -> void:
	_interact_banner = PanelContainer.new()
	_interact_banner.name = "InteractPrompt"
	_interact_banner.visible = false
	_interact_banner.anchor_left = 0.5
	_interact_banner.anchor_right = 0.5
	_interact_banner.anchor_top = 1.0
	_interact_banner.anchor_bottom = 1.0
	_interact_banner.offset_left = -180.0
	_interact_banner.offset_right = 180.0
	_interact_banner.offset_top = -110.0
	_interact_banner.offset_bottom = -68.0
	_interact_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.059, 0.09, 0.165, 0.88)
	sb.border_color = Color("#06B6D4")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_interact_banner.add_theme_stylebox_override("panel", sb)

	_interact_label = Label.new()
	_interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_interact_label.add_theme_color_override("font_color", Color("#F8FAFC"))
	_interact_label.add_theme_font_size_override("font_size", 16)
	_interact_banner.add_child(_interact_label)
	_ui_layer.add_child(_interact_banner)


func _setup_bgm() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "ZoneBGMPlayer"
	_bgm_player.volume_db = -8.0
	add_child(_bgm_player)
	_bgm_player.finished.connect(func():
		if _bgm_player != null and is_instance_valid(_bgm_player) and mode != AppMode.BATTLE and _bgm_player.stream != null:
			_bgm_player.play()
	)


func _play_bgm_track(track_id: String) -> void:
	if _bgm_player == null or not is_instance_valid(_bgm_player):
		return
	if track_id.is_empty():
		_bgm_player.stop()
		_current_bgm_track = ""
		return
	var file_name := track_id if track_id.ends_with(".wav") else (track_id + ".wav")
	if _current_bgm_track == file_name and _bgm_player.playing:
		return
	var res_path := "res://assets/audio/" + file_name
	var stream: Variant = _audio_cache.get(res_path, null)
	if stream == null:
		if not ResourceLoader.exists(res_path):
			_audio_cache[res_path] = false
			return
		stream = load(res_path)
		_audio_cache[res_path] = stream if stream is AudioStream else false
	if not (stream is AudioStream):
		return
	_apply_bgm_volume()
	_current_bgm_track = file_name
	_bgm_player.stream = stream as AudioStream
	_bgm_player.play()


func _apply_bgm_volume() -> void:
	if _bgm_player == null or not is_instance_valid(_bgm_player):
		return
	var bgm_vol := 0.75
	var muted := false
	if SaveSystem.has_method("get_setting"):
		bgm_vol = float(SaveSystem.call("get_setting", "bgm_volume", 0.75))
		muted = bool(SaveSystem.call("get_setting", "muted", false))
	elif GameState.get("settings") is Dictionary:
		var st: Dictionary = GameState.get("settings")
		bgm_vol = float(st.get("bgm_volume", 0.75))
		muted = bool(st.get("muted", false))
	if muted or bgm_vol <= 0.001:
		_bgm_player.volume_db = -80.0
	else:
		_bgm_player.volume_db = linear_to_db(clampf(bgm_vol, 0.0, 1.0)) - 4.0


func _play_zone_bgm(zone_id: String) -> void:
	match zone_id:
		"player_house", "player_bedroom", "oakhaven_village":
			_play_bgm_track("bgm_oakhaven")
		"wild_area_south", "wild_area_north", "dynamax_den":
			_play_bgm_track("bgm_wild_area")
		"verdant_stadium", "crucible_stadium", "maelstrom_stadium", "stormspire_stadium":
			_play_bgm_track("bgm_stadium")
		"crownhold_arena", "eclipse_sanctum":
			_play_bgm_track("bgm_battle_finale")
		_:
			_play_bgm_track("bgm_wild_area")


func _on_zone_changed_bgm(zone_id: String, _spawn_pos: Vector3) -> void:
	if mode != AppMode.BATTLE and mode != AppMode.TITLE:
		_play_zone_bgm(zone_id)


func _connect_events() -> void:
	EventBus.battle_requested.connect(_on_battle_requested)
	EventBus.battle_ended.connect(_on_battle_ended)
	EventBus.dialogue_requested.connect(_on_dialogue_requested)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)
	EventBus.zone_changed.connect(_on_zone_changed_bgm)
	if EventBus.has_signal("bgm_requested"):
		EventBus.connect("bgm_requested", _play_bgm_track)
	if EventBus.has_signal("shop_requested"):
		EventBus.connect("shop_requested", _on_shop_requested)
	if EventBus.has_signal("settings_requested"):
		EventBus.connect("settings_requested", _on_settings_requested)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _shop_ui != null and is_instance_valid(_shop_ui) and _shop_ui.visible:
			_close_modal(_shop_ui)
			return
		if _settings_ui != null and is_instance_valid(_settings_ui) and _settings_ui.visible:
			_close_modal(_settings_ui)
			return
		if _save_slots_ui != null and is_instance_valid(_save_slots_ui) and _save_slots_ui.visible:
			_close_modal(_save_slots_ui)
			return
		if mode == AppMode.OVERWORLD or mode == AppMode.PAUSE:
			_toggle_pause_menu()


# ==============================================================================
# MODE TRANSITIONS & MODALS
# ==============================================================================

func _enter_title_mode() -> void:
	_clear_battle_scene()
	mode = AppMode.TITLE
	_play_bgm_track("bgm_title")
	if _world:
		_world.set_world_active(false)
	if _hud_ui:
		_hud_ui.visible = false
	if _dialogue_ui:
		_dialogue_ui.visible = false
	if _starter_ui:
		_starter_ui.visible = false
	if _pause_ui:
		_pause_ui.visible = false
	if _shop_ui:
		_shop_ui.visible = false
	if _settings_ui:
		_settings_ui.visible = false
	if _save_slots_ui:
		_save_slots_ui.visible = false
	if _interact_banner:
		_interact_banner.visible = false
	if _title_ui:
		_title_ui.visible = true
		if _title_ui.has_method("refresh_save_state"):
			_title_ui.call("refresh_save_state")
	else:
		_on_new_game_requested()


func _enter_overworld_mode() -> void:
	mode = AppMode.OVERWORLD
	if _title_ui:
		_title_ui.visible = false
	if _pause_ui:
		_pause_ui.visible = false
	if _starter_ui:
		_starter_ui.visible = false
	if _hud_ui:
		_hud_ui.visible = true
		if _hud_ui.has_method("refresh_all"):
			_hud_ui.call("refresh_all")
	if _world:
		_world.set_world_active(true)
		_world.set_controls_enabled(true)
	_play_zone_bgm(GameState.active_zone)


func _on_new_game_requested() -> void:
	_enter_overworld_mode()
	_story.start_new_campaign()


func _on_continue_requested() -> void:
	if SaveSystem.has_method("list_slots") and _ensure_modal("_save_slots_ui", SAVE_SLOTS_SCENE_PATH) != null:
		if _save_slots_ui.has_method("open_modal"):
			_save_slots_ui.call("open_modal", "load")
		else:
			_save_slots_ui.visible = true
		return
	if SaveSystem.has_save():
		SaveSystem.load_game()
	_enter_overworld_mode()
	_story.resume_campaign()


func _on_shop_requested(shop_id: String = "default_mart") -> void:
	var modal := _ensure_modal("_shop_ui", SHOP_SCENE_PATH)
	if modal == null:
		EventBus.hud_message.emit("Poké Mart is currently closed.", 2.0)
		return
	if _world:
		_world.set_controls_enabled(false)
	if _interact_banner:
		_interact_banner.visible = false
	if modal.has_method("open_shop"):
		modal.call("open_shop", shop_id)
	else:
		modal.visible = true


func _on_settings_requested() -> void:
	var modal := _ensure_modal("_settings_ui", SETTINGS_SCENE_PATH)
	if modal == null:
		return
	if _world and mode == AppMode.OVERWORLD:
		_world.set_controls_enabled(false)
	if modal.has_method("open_settings"):
		modal.call("open_settings")
	else:
		modal.visible = true


func _on_save_slot_selected(slot: int, slot_mode: String) -> void:
	_close_modal(_save_slots_ui)
	if slot_mode == "load":
		if SaveSystem.has_method("load_game"):
			SaveSystem.call("load_game", slot)
		_enter_overworld_mode()
		_story.resume_campaign()
	elif slot_mode == "save":
		if SaveSystem.has_method("save_game"):
			var ok: bool = bool(SaveSystem.call("save_game", slot))
			EventBus.hud_message.emit("Saved to Slot %d!" % slot if ok else "Save failed.", 2.2)


func _ensure_modal(field_name: String, scene_path: String) -> Control:
	var existing: Control = get(field_name)
	if existing != null and is_instance_valid(existing):
		return existing
	var created := _instantiate_control(scene_path)
	if created == null:
		return null
	_ui_layer.add_child(created)
	created.visible = false
	set(field_name, created)
	if created.has_signal("closed"):
		created.connect("closed", func(): _close_modal(created))
	if field_name == "_save_slots_ui" and created.has_signal("slot_selected"):
		created.connect("slot_selected", _on_save_slot_selected)
	return created


func _close_modal(modal: Control) -> void:
	if modal != null and is_instance_valid(modal):
		modal.visible = false
	_apply_bgm_volume()
	if mode == AppMode.OVERWORLD and _world:
		_world.set_controls_enabled(true)
	if _hud_ui and _hud_ui.has_method("refresh_all"):
		_hud_ui.call("refresh_all")


func _on_quit_requested() -> void:
	get_tree().quit()


func _toggle_pause_menu() -> void:
	if mode == AppMode.PAUSE:
		_close_pause_menu()
	elif mode == AppMode.OVERWORLD:
		if _pause_ui == null:
			# Quick-save fallback if pause_menu.tscn is not yet present
			var ok := SaveSystem.save_game()
			EventBus.hud_message.emit("Game Saved!" if ok else "Save failed.", 2.2)
			return
		mode = AppMode.PAUSE
		if _world:
			_world.set_controls_enabled(false)
		if _interact_banner:
			_interact_banner.visible = false
		_pause_ui.visible = true
		if _pause_ui.has_method("open_menu"):
			_pause_ui.call("open_menu")
		elif _pause_ui.has_method("refresh_all"):
			_pause_ui.call("refresh_all")
		EventBus.menu_opened.emit("pause")


func _close_pause_menu() -> void:
	if _pause_ui:
		_pause_ui.visible = false
	if mode == AppMode.PAUSE:
		mode = AppMode.OVERWORLD
		if _world:
			_world.set_controls_enabled(true)
		if _hud_ui and _hud_ui.has_method("refresh_all"):
			_hud_ui.call("refresh_all")
		EventBus.menu_closed.emit("pause")


# ==============================================================================
# STORY, STARTER & DIALOGUE HANDLERS
# ==============================================================================

func _on_dialogue_requested(_lines: Array, _speaker: String, _metadata: Dictionary) -> void:
	if mode == AppMode.OVERWORLD:
		mode = AppMode.DIALOGUE
		if _world:
			_world.set_controls_enabled(false)
		if _interact_banner:
			_interact_banner.visible = false


func _on_dialogue_ended(_metadata: Dictionary) -> void:
	if mode == AppMode.DIALOGUE:
		mode = AppMode.OVERWORLD
		if _world:
			_world.set_controls_enabled(true)


func _on_starter_selection_requested() -> void:
	if _starter_ui == null:
		return
	mode = AppMode.STARTER_SELECT
	if _dialogue_ui and _dialogue_ui.has_method("close_dialogue"):
		_dialogue_ui.visible = false
	if _world:
		_world.set_controls_enabled(false)
	if _interact_banner:
		_interact_banner.visible = false
	if _starter_ui.has_method("open_select"):
		_starter_ui.call("open_select")
	else:
		_starter_ui.visible = true


func _on_starter_confirmed(species_id: String) -> void:
	if _starter_ui:
		if _starter_ui.has_method("close_select"):
			_starter_ui.call("close_select")
		else:
			_starter_ui.visible = false
	mode = AppMode.OVERWORLD
	if _world:
		_world.set_controls_enabled(true)
	_story.choose_starter(species_id)
	if _hud_ui and _hud_ui.has_method("refresh_all"):
		_hud_ui.call("refresh_all")


func _on_starter_cancelled() -> void:
	if _starter_ui:
		_starter_ui.visible = false
	if mode == AppMode.STARTER_SELECT:
		mode = AppMode.OVERWORLD
		if _world:
			_world.set_controls_enabled(true)


func _on_campaign_completed() -> void:
	SaveSystem.save_game()
	if _hud_ui and _hud_ui.has_method("show_toast"):
		_hud_ui.call("show_toast", "Champion of Crownhold! Game Saved.", 4.5)


# ==============================================================================
# OVERWORLD & BATTLE HANDLERS
# ==============================================================================

func _on_interact_prompt_updated(prompt_text: String) -> void:
	if _interact_banner == null or _interact_label == null:
		return
	var show := (mode == AppMode.OVERWORLD) and (not prompt_text.is_empty())
	_interact_banner.visible = show
	if show:
		_interact_label.text = prompt_text


func _on_zone_banner_requested(display_name: String) -> void:
	if _hud_ui and _hud_ui.has_method("show_zone_banner"):
		_hud_ui.call("show_zone_banner", display_name)


func _on_wild_battle_requested(species_id: String, level: int, zone_id: String, overrides: Dictionary) -> void:
	_story.start_wild_battle(species_id, level, zone_id, overrides)


func _on_battle_requested(context: Dictionary) -> void:
	if mode == AppMode.BATTLE:
		return
	mode = AppMode.BATTLE
	if _world:
		_world.set_world_active(false)
	if _hud_ui:
		_hud_ui.visible = false
	if _dialogue_ui:
		_dialogue_ui.visible = false
	if _bgm_player != null and is_instance_valid(_bgm_player):
		_bgm_player.stop()
		_current_bgm_track = ""
	if _interact_banner:
		_interact_banner.visible = false

	_clear_battle_scene()
	_battle_ending = false

	var packed: Variant = _get_cached_scene(BATTLE_SCENE_PATH)
	if packed is PackedScene:
		_battle_instance = (packed as PackedScene).instantiate()
		add_child(_battle_instance)

		# Instantiate BattleHUD overlay and wire signals to BattleScene
		_battle_hud = _instantiate_control(BATTLE_HUD_SCENE_PATH)
		if _battle_hud != null:
			_battle_hud.name = "BattleHUD"
			_ui_layer.add_child(_battle_hud)
			_wire_battle_hud(_battle_instance, _battle_hud)

		if _battle_instance.has_signal("ui_state_updated") and not _battle_instance.is_connected("ui_state_updated", _on_battle_ui_state_updated):
			_battle_instance.connect("ui_state_updated", _on_battle_ui_state_updated)
		if _battle_instance.has_signal("log_message") and not _battle_instance.is_connected("log_message", _on_battle_log_message):
			_battle_instance.connect("log_message", _on_battle_log_message)
		if _battle_instance.has_signal("damage_popup") and not _battle_instance.is_connected("damage_popup", _on_battle_damage_popup):
			_battle_instance.connect("damage_popup", _on_battle_damage_popup)
		if _battle_instance.has_signal("gimmick_banner") and not _battle_instance.is_connected("gimmick_banner", _on_battle_gimmick_banner):
			_battle_instance.connect("gimmick_banner", _on_battle_gimmick_banner)
		if _battle_instance.has_signal("battle_finished") and not _battle_instance.is_connected("battle_finished", _on_battle_scene_finished):
			_battle_instance.connect("battle_finished", _on_battle_scene_finished)

		if _battle_instance.has_method("setup_battle"):
			_battle_instance.call("setup_battle", context)
		elif _battle_instance.has_method("start_battle"):
			_battle_instance.call("start_battle", context)
		return

	# Graceful fallback if battle_scene.tscn isn't present yet
	var fallback_ctx := context.duplicate(true)
	fallback_ctx["auto_resolved"] = true
	push_warning("Main: %s not found; auto-resolving battle." % BATTLE_SCENE_PATH)
	EventBus.battle_ended.emit({
		"outcome": "win",
		"context": fallback_ctx,
		"xp_awards": {},
		"money_earned": int(context.get("money_reward", 200)),
		"caught_creature": {},
	})


func _on_battle_scene_finished(res: Dictionary) -> void:
	if _battle_ending:
		return
	_battle_ending = true
	EventBus.battle_ended.emit(res)


func _wire_battle_hud(battle_node: Node, hud: Control) -> void:
	if hud.has_signal("move_selected"):
		hud.connect("move_selected", func(move_idx: int, move_id: String, use_mega: bool, use_z: bool, use_dmax: bool):
			if _battle_ending or not is_instance_valid(battle_node) or not battle_node.is_inside_tree():
				return
			if battle_node.has_method("submit_player_action"):
				if is_instance_valid(hud) and hud.has_method("set_actions_enabled"):
					hud.call("set_actions_enabled", false)
				battle_node.call("submit_player_action", {
					"type": "move",
					"move_index": move_idx,
					"move_id": move_id,
					"mega": use_mega,
					"z_move": use_z,
					"dynamax": use_dmax,
				})
		)
	if hud.has_signal("item_selected"):
		hud.connect("item_selected", func(item_id: String):
			if _battle_ending or not is_instance_valid(battle_node) or not battle_node.is_inside_tree():
				return
			if battle_node.has_method("submit_player_action"):
				if is_instance_valid(hud) and hud.has_method("set_actions_enabled"):
					hud.call("set_actions_enabled", false)
				var item_def: Dictionary = _DataRegistry.get_item(item_id)
				var cat := str(item_def.get("category", ""))
				if cat == "orb" or item_id.ends_with("_ball") or item_id.ends_with("_orb") or item_id == "master_crown":
					battle_node.call("submit_player_action", {"type": "ball", "ball_id": item_id})
				else:
					battle_node.call("submit_player_action", {"type": "item", "item_id": item_id})
		)
	if hud.has_signal("switch_selected"):
		hud.connect("switch_selected", func(party_idx: int):
			if _battle_ending or not is_instance_valid(battle_node) or not battle_node.is_inside_tree():
				return
			if battle_node.has_method("submit_player_action"):
				if is_instance_valid(hud) and hud.has_method("set_actions_enabled"):
					hud.call("set_actions_enabled", false)
				battle_node.call("submit_player_action", {"type": "switch", "party_index": party_idx})
		)
	if hud.has_signal("run_selected"):
		hud.connect("run_selected", func():
			if _battle_ending or not is_instance_valid(battle_node) or not battle_node.is_inside_tree():
				return
			if battle_node.has_method("submit_player_action"):
				if is_instance_valid(hud) and hud.has_method("set_actions_enabled"):
					hud.call("set_actions_enabled", false)
				battle_node.call("submit_player_action", {"type": "run"})
		)


func _to_bool(v: Variant) -> bool:
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	if v is Dictionary:
		return bool((v as Dictionary).get("available", false))
	return false


func _on_battle_ui_state_updated(state: Dictionary) -> void:
	if _battle_hud == null or not is_instance_valid(_battle_hud) or _battle_ending:
		return
	var enemy: Dictionary = state.get("enemy_active", {})
	var player_cr: Dictionary = state.get("player_active", {})
	if not enemy.is_empty() and _battle_hud.has_method("set_enemy_creature"):
		_battle_hud.call("set_enemy_creature", enemy)
	if not player_cr.is_empty() and _battle_hud.has_method("set_player_creature"):
		_battle_hud.call("set_player_creature", player_cr)
	var b_run := _to_bool(state.get("can_run", _battle_instance.call("can_run") if _battle_instance != null and _battle_instance.has_method("can_run") else false))
	var b_catch := _to_bool(state.get("can_catch", _battle_instance.call("can_catch") if _battle_instance != null and _battle_instance.has_method("can_catch") else false))
	var gimmicks: Dictionary = state.get("gimmicks", {}) if state.get("gimmicks") is Dictionary else {}
	var b_mega := _to_bool(state.get("can_mega", gimmicks.get("mega", false)))
	var b_z := _to_bool(state.get("can_z_move", gimmicks.get("z_move", false)))
	var b_dmax := _to_bool(state.get("can_dynamax", gimmicks.get("dynamax", false)))
	if _battle_hud.has_method("set_battle_options"):
		_battle_hud.call("set_battle_options", {
			"can_run": b_run,
			"can_catch": b_catch,
			"can_mega": b_mega,
			"can_z_move": b_z,
			"can_dynamax": b_dmax,
		})
	var moves: Array = state.get("moves", [])
	var enemy_types: Array = enemy.get("types", [])
	if _battle_hud.has_method("set_moves"):
		_battle_hud.call("set_moves", moves, enemy_types, false, _to_bool(player_cr.get("is_dynamax", false)))
	if _battle_hud.has_method("reset_gimmick_toggles"):
		_battle_hud.call("reset_gimmick_toggles")
	if _battle_hud.has_method("set_actions_enabled"):
		_battle_hud.call("set_actions_enabled", not _to_bool(state.get("is_over", false)))


func _on_battle_log_message(text: String) -> void:
	if _battle_hud != null and is_instance_valid(_battle_hud) and _battle_hud.has_method("log_message"):
		_battle_hud.call("log_message", text)


func _on_battle_damage_popup(side: String, amount: int, is_crit: bool, effectiveness: float) -> void:
	if _battle_hud != null and is_instance_valid(_battle_hud) and _battle_hud.has_method("show_damage_popup"):
		_battle_hud.call("show_damage_popup", side, amount, effectiveness, is_crit)


func _on_battle_gimmick_banner(title: String, subtitle: String, _color: Color) -> void:
	if _battle_hud != null and is_instance_valid(_battle_hud) and _battle_hud.has_method("show_gimmick_banner"):
		var gid := "mega"
		if title.to_upper().contains("Z-"):
			gid = "z_move"
		elif title.to_upper().contains("MAX"):
			gid = "dynamax"
		_battle_hud.call("show_gimmick_banner", gid, title, subtitle)


func _on_battle_ended(result: Dictionary) -> void:
	_battle_ending = true
	_clear_battle_scene()
	_battle_ending = false
	_pending_evos = result.get("pending_evolutions", []).duplicate(true) if result.get("pending_evolutions", []) is Array else []
	_pending_move_learns = result.get("pending_move_learns", []).duplicate(true) if result.get("pending_move_learns", []) is Array else []
	_enter_overworld_mode()
	if not _pending_evos.is_empty():
		_show_pending_evolutions()
	elif not _pending_move_learns.is_empty():
		_show_next_move_learn()


func _show_pending_evolutions() -> void:
	var modal := _ensure_modal("_evo_ui", EVOLUTION_SCENE_PATH)
	if modal == null or not modal.has_method("show_evolutions"):
		_pending_evos.clear()
		if not _pending_move_learns.is_empty():
			_show_next_move_learn()
		return
	if _world:
		_world.set_controls_enabled(false)
	if modal.has_signal("finished") and not modal.is_connected("finished", _on_evolution_screen_finished):
		modal.connect("finished", _on_evolution_screen_finished)
	modal.call("show_evolutions", _pending_evos)
	_pending_evos.clear()


func _on_evolution_screen_finished() -> void:
	_close_modal(_evo_ui)
	if not _pending_move_learns.is_empty():
		_show_next_move_learn()


func _show_next_move_learn() -> void:
	if _pending_move_learns.is_empty():
		return
	var modal := _ensure_modal("_move_learn_ui", MOVE_LEARN_SCENE_PATH)
	if modal == null or not modal.has_method("show_request"):
		_pending_move_learns.clear()
		return
	if _world:
		_world.set_controls_enabled(false)
	if modal.has_signal("decision_made") and not modal.is_connected("decision_made", _on_move_learn_decision):
		modal.connect("decision_made", _on_move_learn_decision)
	var req: Dictionary = _pending_move_learns.pop_front()
	modal.call("show_request", req)


func _on_move_learn_decision(party_index: int, forget_index: int, learn_move_id: String) -> void:
	if forget_index >= 0 and party_index >= 0 and party_index < GameState.party.size():
		var cr: Dictionary = GameState.party[party_index]
		var moves: Variant = cr.get("moves", [])
		if moves is Array and forget_index < moves.size():
			var m_def: Dictionary = _DataRegistry.get_move(learn_move_id)
			var max_pp: int = int(m_def.get("pp", 15))
			if moves[forget_index] is Dictionary:
				moves[forget_index] = {"id": learn_move_id, "pp": max_pp, "max_pp": max_pp}
			else:
				moves[forget_index] = learn_move_id
			EventBus.party_changed.emit()
	_close_modal(_move_learn_ui)
	if not _pending_move_learns.is_empty():
		_show_next_move_learn()


func _clear_battle_scene() -> void:
	if _battle_hud != null and is_instance_valid(_battle_hud):
		if _battle_hud.get_parent() != null:
			_battle_hud.get_parent().remove_child(_battle_hud)
		_battle_hud.queue_free()
	_battle_hud = null
	if _battle_instance != null and is_instance_valid(_battle_instance):
		if _battle_instance.has_signal("ui_state_updated") and _battle_instance.is_connected("ui_state_updated", _on_battle_ui_state_updated):
			_battle_instance.disconnect("ui_state_updated", _on_battle_ui_state_updated)
		if _battle_instance.has_signal("log_message") and _battle_instance.is_connected("log_message", _on_battle_log_message):
			_battle_instance.disconnect("log_message", _on_battle_log_message)
		if _battle_instance.has_signal("damage_popup") and _battle_instance.is_connected("damage_popup", _on_battle_damage_popup):
			_battle_instance.disconnect("damage_popup", _on_battle_damage_popup)
		if _battle_instance.has_signal("gimmick_banner") and _battle_instance.is_connected("gimmick_banner", _on_battle_gimmick_banner):
			_battle_instance.disconnect("gimmick_banner", _on_battle_gimmick_banner)
		if _battle_instance.has_signal("battle_finished") and _battle_instance.is_connected("battle_finished", _on_battle_scene_finished):
			_battle_instance.disconnect("battle_finished", _on_battle_scene_finished)
		if _battle_instance.get_parent() != null:
			_battle_instance.get_parent().remove_child(_battle_instance)
		_battle_instance.queue_free()
	_battle_instance = null


func _get_cached_scene(scene_path: String) -> Variant:
	if _scene_cache.has(scene_path):
		return _scene_cache[scene_path]
	if not ResourceLoader.exists(scene_path):
		_scene_cache[scene_path] = null
		return null
	var packed := load(scene_path)
	_scene_cache[scene_path] = packed if packed is PackedScene else null
	return _scene_cache[scene_path]


func _instantiate_control(scene_path: String) -> Control:
	var packed: Variant = _get_cached_scene(scene_path)
	if packed is PackedScene:
		var node: Node = (packed as PackedScene).instantiate()
		if node is Control:
			return node as Control
		node.queue_free()
	return null
