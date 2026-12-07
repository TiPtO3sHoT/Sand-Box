extends Node
## Versioned local save storage with a last-known-good backup.

const SAVE_DIRECTORY := "user://terra_worlds"
const SAVE_PATH := SAVE_DIRECTORY + "/default.json"
const BACKUP_PATH := SAVE_DIRECTORY + "/default.json.bak"
const TEMP_PATH := SAVE_DIRECTORY + "/default.json.tmp"
const SCHEMA_VERSION := 1

func load_world_data() -> Dictionary:
	var data := _read_save(SAVE_PATH)
	if not data.is_empty():
		return data
	data = _read_save(BACKUP_PATH)
	if not data.is_empty():
		push_warning("Terra loaded the backup world save.")
	return data

func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return {}
	if int(parsed.get("schema_version", 0)) != SCHEMA_VERSION:
		push_warning("Terra save version is not supported: " + path)
		return {}
	return parsed

func save_world_data(world_seed: int, player_position: Vector3, terrain_deltas: Array, inventory: Dictionary) -> bool:
	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIRECTORY))
	if directory_error != OK:
		push_error("Could not create Terra save directory.")
		return false
	var payload := {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"player_position": [player_position.x, player_position.y, player_position.z],
		"terrain_deltas": terrain_deltas,
		"inventory": inventory,
		"saved_at_unix": int(Time.get_unix_time_from_system())
	}
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not open temporary Terra save.")
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_PATH))
		push_error("Could not write Terra save.")
		return false
	var absolute_save := ProjectSettings.globalize_path(SAVE_PATH)
	var absolute_backup := ProjectSettings.globalize_path(BACKUP_PATH)
	var absolute_temp := ProjectSettings.globalize_path(TEMP_PATH)
	if FileAccess.file_exists(BACKUP_PATH):
		DirAccess.remove_absolute(absolute_backup)
	if FileAccess.file_exists(SAVE_PATH):
		var backup_error := DirAccess.rename_absolute(absolute_save, absolute_backup)
		if backup_error != OK:
			DirAccess.remove_absolute(absolute_temp)
			push_error("Could not rotate Terra backup save.")
			return false
	var rename_error := DirAccess.rename_absolute(absolute_temp, absolute_save)
	if rename_error != OK:
		if FileAccess.file_exists(BACKUP_PATH):
			DirAccess.rename_absolute(absolute_backup, absolute_save)
		push_error("Could not finalize Terra save.")
		return false
	return true
