extends Node
## JSON save/load persistence manager for GameState.
## Registered as autoload singleton `SaveSystem`.

const DEFAULT_SAVE_PATH: String = "user://save.json"
const SAVE_SCHEMA_VERSION: int = 1


func has_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


func save_game(path: String = DEFAULT_SAVE_PATH) -> bool:
	var payload: Dictionary = {
		"schema_version": SAVE_SCHEMA_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"state": GameState.to_dict(),
	}
	var json_text := JSON.stringify(payload, "\t")
	var tmp_path := path + ".tmp"

	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveSystem: failed to open %s for writing (err=%d)" % [tmp_path, FileAccess.get_open_error()])
		EventBus.save_completed.emit(path, false)
		return false

	file.store_string(json_text)
	file.flush()
	file.close()

	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_dst := ProjectSettings.globalize_path(path)
	var err := DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		# Fallback: direct write if atomic rename fails on this filesystem.
		var direct := FileAccess.open(path, FileAccess.WRITE)
		if direct == null:
			push_error("SaveSystem: rename failed (%d) and direct write failed (%d)" % [err, FileAccess.get_open_error()])
			EventBus.save_completed.emit(path, false)
			return false
		direct.store_string(json_text)
		direct.flush()
		direct.close()
		DirAccess.remove_absolute(abs_tmp)

	EventBus.save_completed.emit(path, true)
	return true


func load_game(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		push_warning("SaveSystem: save file not found at %s" % path)
		EventBus.load_completed.emit(path, false)
		return false

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("SaveSystem: failed to open %s for reading (err=%d)" % [path, FileAccess.get_open_error()])
		EventBus.load_completed.emit(path, false)
		return false

	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var parse_err := json.parse(text)
	if parse_err != OK:
		push_error("SaveSystem: JSON parse error in %s at line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		EventBus.load_completed.emit(path, false)
		return false

	var parsed: Variant = json.data
	if not (parsed is Dictionary):
		push_error("SaveSystem: root JSON in %s is not a Dictionary" % path)
		EventBus.load_completed.emit(path, false)
		return false

	var state_data: Variant = parsed.get("state", parsed)
	if not (state_data is Dictionary):
		push_error("SaveSystem: missing state Dictionary in %s" % path)
		EventBus.load_completed.emit(path, false)
		return false

	GameState.from_dict(state_data)
	EventBus.load_completed.emit(path, true)
	return true


func delete_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var abs_path := ProjectSettings.globalize_path(path)
	var err := DirAccess.remove_absolute(abs_path)
	return err == OK
