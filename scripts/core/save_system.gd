extends Node
## JSON save/load persistence manager with 3 save slots, auto-save, and settings persistence.
## Registered as autoload singleton `SaveSystem`.

const MAX_SLOTS: int = 3
const LEGACY_SAVE_PATH: String = "user://save.json"
const DEFAULT_SAVE_PATH: String = "user://save_slot_1.json"
const SETTINGS_PATH: String = "user://settings.json"
const SAVE_SCHEMA_VERSION: int = 2

const DEFAULT_SETTINGS: Dictionary = {
	"master_volume": 1.0,
	"bgm_volume": 0.75,
	"sfx_volume": 0.85,
	"muted": false,
	"fullscreen": false,
	"fps_cap": 60,
}

var active_slot: int = 1
var settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)


func _ready() -> void:
	load_settings()


func _clamp_slot(slot: int) -> int:
	return clampi(slot, 1, MAX_SLOTS)


func get_slot_path(slot: int) -> String:
	return "user://save_slot_%d.json" % _clamp_slot(slot)


func _resolve_read_path(slot_or_path: Variant) -> String:
	if slot_or_path is String:
		return str(slot_or_path)
	var slot := _clamp_slot(int(slot_or_path))
	var path := get_slot_path(slot)
	if not FileAccess.file_exists(path) and slot == 1 and FileAccess.file_exists(LEGACY_SAVE_PATH):
		return LEGACY_SAVE_PATH
	return path


func _resolve_write_path(slot_or_path: Variant) -> String:
	if slot_or_path is String:
		return str(slot_or_path)
	return get_slot_path(_clamp_slot(int(slot_or_path)))


## Returns true if a save exists. Pass 0 to check if ANY slot (or legacy save) exists,
## 1..3 for a specific slot, or a String path for direct checks.
func has_save(slot_or_path: Variant = 0) -> bool:
	if slot_or_path is String:
		return FileAccess.file_exists(str(slot_or_path))
	var slot := int(slot_or_path)
	if slot == 0:
		for i in range(1, MAX_SLOTS + 1):
			if FileAccess.file_exists(get_slot_path(i)):
				return true
		return FileAccess.file_exists(LEGACY_SAVE_PATH)
	return FileAccess.file_exists(_resolve_read_path(slot))


func save_game(slot_or_path: Variant = 1, is_auto: bool = false) -> bool:
	var slot_num := active_slot
	if not (slot_or_path is String):
		slot_num = _clamp_slot(int(slot_or_path))
		active_slot = slot_num
	var path := _resolve_write_path(slot_or_path)

	var payload: Dictionary = {
		"schema_version": SAVE_SCHEMA_VERSION,
		"slot": slot_num,
		"is_auto": is_auto,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"saved_at_iso": Time.get_datetime_string_from_system(false, true),
		"state": GameState.to_dict(),
	}
	var ok := _write_json_atomic(path, payload)
	if ok:
		EventBus.save_completed.emit(slot_num, is_auto)
	return ok


func auto_save() -> bool:
	return save_game(active_slot, true)


func load_game(slot_or_path: Variant = 1) -> bool:
	var path := _resolve_read_path(slot_or_path)
	if not (slot_or_path is String):
		active_slot = _clamp_slot(int(slot_or_path))

	if not FileAccess.file_exists(path):
		push_warning("SaveSystem: save file not found at %s" % path)
		EventBus.load_completed.emit(path, false)
		return false

	var parsed: Variant = _read_json(path)
	if not (parsed is Dictionary):
		EventBus.load_completed.emit(path, false)
		return false

	var state_data: Variant = parsed.get("state", parsed)
	if not (state_data is Dictionary):
		push_error("SaveSystem: missing state Dictionary in %s" % path)
		EventBus.load_completed.emit(path, false)
		return false

	# Migrate legacy Capture Orb item IDs from older saves.
	var inv: Variant = state_data.get("inventory", null)
	if inv is Dictionary:
		var aliases := {
			"pokeball": "aero_ball",
			"great_ball": "great_orb",
			"ultra_ball": "ultra_orb",
		}
		for old_id in aliases.keys():
			if inv.has(old_id):
				var new_id: String = aliases[old_id]
				inv[new_id] = int(inv.get(new_id, 0)) + int(inv[old_id])
				inv.erase(old_id)
		state_data["inventory"] = inv

	GameState.from_dict(state_data)
	EventBus.load_completed.emit(path, true)
	return true


func get_slot_summary(slot: int) -> Dictionary:
	var s := _clamp_slot(slot)
	var empty := {
		"slot": s,
		"exists": false,
		"player_name": "",
		"zone": "",
		"badges_count": 0,
		"party_count": 0,
		"starter_id": "",
		"pokedex_caught": 0,
		"play_time_seconds": 0.0,
		"timestamp": 0.0,
		"is_auto": false,
	}
	var path := _resolve_read_path(s)
	if not FileAccess.file_exists(path):
		return empty

	var parsed: Variant = _read_json(path)
	if not (parsed is Dictionary):
		return empty

	var state_data: Variant = parsed.get("state", parsed)
	if not (state_data is Dictionary):
		return empty

	var badges_arr: Variant = state_data.get("badges", [])
	var party_arr: Variant = state_data.get("party", [])
	var caught_arr: Variant = state_data.get("pokedex_caught", [])
	return {
		"slot": s,
		"exists": true,
		"player_name": str(state_data.get("player_name", "Alex")),
		"zone": str(state_data.get("active_zone", "")),
		"badges_count": badges_arr.size() if badges_arr is Array else 0,
		"party_count": party_arr.size() if party_arr is Array else 0,
		"starter_id": str(state_data.get("starter_id", "")),
		"pokedex_caught": caught_arr.size() if caught_arr is Array else 0,
		"play_time_seconds": float(state_data.get("play_time_seconds", 0.0)),
		"timestamp": float(parsed.get("saved_at_unix", 0.0)),
		"is_auto": bool(parsed.get("is_auto", false)),
	}


func list_slots() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in range(1, MAX_SLOTS + 1):
		result.append(get_slot_summary(i))
	return result


func delete_slot(slot: int) -> bool:
	var s := _clamp_slot(slot)
	var removed := false
	var path := get_slot_path(s)
	if FileAccess.file_exists(path):
		var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		removed = (err == OK)
	if s == 1 and FileAccess.file_exists(LEGACY_SAVE_PATH):
		var leg_err := DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_SAVE_PATH))
		removed = removed or (leg_err == OK)
	return removed


func delete_save(slot_or_path: Variant = 1) -> bool:
	if slot_or_path is String:
		var path := str(slot_or_path)
		if not FileAccess.file_exists(path):
			return false
		return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
	return delete_slot(int(slot_or_path))


# --- Settings Persistence ---

func get_settings() -> Dictionary:
	return settings.duplicate(true)


func load_settings() -> Dictionary:
	settings = DEFAULT_SETTINGS.duplicate(true)
	if FileAccess.file_exists(SETTINGS_PATH):
		var parsed: Variant = _read_json(SETTINGS_PATH)
		if parsed is Dictionary:
			for k in DEFAULT_SETTINGS.keys():
				if parsed.has(k):
					settings[k] = parsed[k]
	apply_settings(settings)
	return get_settings()


func save_settings(new_settings: Dictionary = {}) -> bool:
	if not new_settings.is_empty():
		for k in DEFAULT_SETTINGS.keys():
			if new_settings.has(k):
				settings[k] = new_settings[k]
	settings["master_volume"] = clampf(float(settings.get("master_volume", 1.0)), 0.0, 1.0)
	settings["bgm_volume"] = clampf(float(settings.get("bgm_volume", 0.75)), 0.0, 1.0)
	settings["sfx_volume"] = clampf(float(settings.get("sfx_volume", 0.85)), 0.0, 1.0)
	settings["muted"] = bool(settings.get("muted", false))
	settings["fullscreen"] = bool(settings.get("fullscreen", false))
	var cap := int(settings.get("fps_cap", 60))
	if not (cap in [0, 30, 60, 120]):
		cap = 60
	settings["fps_cap"] = cap

	apply_settings(settings)
	return _write_json_atomic(SETTINGS_PATH, settings)


func apply_settings(cfg: Dictionary = {}) -> void:
	var target := cfg if not cfg.is_empty() else settings
	var muted := bool(target.get("muted", false))
	var master_vol := clampf(float(target.get("master_volume", 1.0)), 0.0, 1.0)

	# AudioServer master bus (safe even in headless Dummy audio driver).
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, muted)
		var db := linear_to_db(maxf(master_vol, 0.0001)) if master_vol > 0.001 else -80.0
		AudioServer.set_bus_volume_db(master_idx, db)

	# FPS cap
	Engine.max_fps = int(target.get("fps_cap", 60))

	# Fullscreen toggle (skip cleanly on headless / dummy display server).
	if DisplayServer.get_name() != "headless":
		var want_fs := bool(target.get("fullscreen", false))
		var cur_mode := DisplayServer.window_get_mode()
		var is_fs := cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if want_fs and not is_fs:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not want_fs and is_fs:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


# --- Internal JSON Helpers ---

func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("SaveSystem: failed to open %s for reading (err=%d)" % [path, FileAccess.get_open_error()])
		return null
	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var parse_err := json.parse(text)
	if parse_err != OK:
		push_error("SaveSystem: JSON parse error in %s at line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data


func _write_json_atomic(path: String, payload: Dictionary) -> bool:
	var json_text := JSON.stringify(payload, "\t")
	var tmp_path := path + ".tmp"

	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveSystem: failed to open %s for writing (err=%d)" % [tmp_path, FileAccess.get_open_error()])
		return false

	file.store_string(json_text)
	file.flush()
	file.close()

	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_dst := ProjectSettings.globalize_path(path)
	var err := DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		var direct := FileAccess.open(path, FileAccess.WRITE)
		if direct == null:
			push_error("SaveSystem: rename failed (%d) and direct write failed (%d)" % [err, FileAccess.get_open_error()])
			return false
		direct.store_string(json_text)
		direct.flush()
		direct.close()
		DirAccess.remove_absolute(abs_tmp)
	return true
