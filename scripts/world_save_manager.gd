extends Node
## Versioned local world library. Each world owns its seed, terrain, inventory,
## harvested-object state, and a last-known-good backup.

const SAVE_DIRECTORY := "user://terra_worlds"
const ACTIVE_PATH := SAVE_DIRECTORY + "/active_world.txt"
const SCHEMA_VERSION := 9
const DEFAULT_WORLD_ID := "default"

var last_storage_error := ""

func _ready() -> void:
	_ensure_save_directory()

func _ensure_save_directory() -> bool:
	var absolute_directory := ProjectSettings.globalize_path(SAVE_DIRECTORY)
	if DirAccess.dir_exists_absolute(absolute_directory):
		last_storage_error = ""
		return true
	var directory_error := DirAccess.make_dir_recursive_absolute(absolute_directory)
	if directory_error != OK and not DirAccess.dir_exists_absolute(absolute_directory):
		last_storage_error = "Could not create save folder (error %d)." % directory_error
		push_error("Terra: " + last_storage_error)
		return false
	last_storage_error = ""
	return true

func get_last_storage_error() -> String:
	return last_storage_error

func _world_path(world_id: String) -> String:
	return SAVE_DIRECTORY + "/" + _safe_id(world_id) + ".json"

func _backup_path(world_id: String) -> String:
	return _world_path(world_id) + ".bak"

func _temp_path(world_id: String) -> String:
	return _world_path(world_id) + ".tmp"

func _safe_id(value: String) -> String:
	var cleaned := ""
	for character in value.to_lower():
		if character in "abcdefghijklmnopqrstuvwxyz0123456789_-":
			cleaned += character
	return cleaned if not cleaned.is_empty() else DEFAULT_WORLD_ID

func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Terra could not open world save: " + path)
		return {}
	var save_size := file.get_length()
	if save_size <= 0 or save_size > 67108864:
		push_warning("Terra skipped an empty or oversized world save: " + path)
		file.close()
		return {}
	var save_text := file.get_as_text()
	file.close()
	var json := JSON.new()
	var parse_error := json.parse(save_text)
	if parse_error != OK:
		push_warning("Terra world save JSON error at line %d: %s" % [json.get_error_line(), json.get_error_message()])
		return {}
	var parsed: Variant = json.data
	if not parsed is Dictionary:
		push_warning("Terra world save did not contain a JSON object: " + path)
		return {}
	var version := int(parsed.get("schema_version", 0))
	if version < 1 or version > SCHEMA_VERSION:
		push_warning("Terra save version is not supported: " + path)
		return {}
	return parsed

func get_active_world_id() -> String:
	if FileAccess.file_exists(ACTIVE_PATH):
		var file := FileAccess.open(ACTIVE_PATH, FileAccess.READ)
		if file:
			var stored := _safe_id(file.get_as_text().strip_edges())
			file.close()
			if FileAccess.file_exists(_world_path(stored)):
				return stored
	var legacy := _read_save(_world_path(DEFAULT_WORLD_ID))
	if not legacy.is_empty():
		set_active_world(DEFAULT_WORLD_ID)
		return DEFAULT_WORLD_ID
	var worlds := list_worlds()
	if not worlds.is_empty():
		var first_id := String(worlds[0].get("id", DEFAULT_WORLD_ID))
		set_active_world(first_id)
		return first_id
	# Never recurse when first-world creation fails. A failed save or active-pointer
	# write must return a clear error to the launcher instead of overflowing the stack.
	var created_id := create_world("My First World", randi())
	if created_id.is_empty():
		push_error("Terra could not create the initial world save.")
		return ""
	if not set_active_world(created_id):
		# The world file is valid and can still be loaded this session. A later
		# startup can discover it through list_worlds() and repair the pointer.
		push_warning("Terra created the initial world but could not write the active-world pointer.")
	return created_id

func set_active_world(world_id: String) -> bool:
	var safe_id := _safe_id(world_id)
	if not FileAccess.file_exists(_world_path(safe_id)):
		last_storage_error = "The new world file was not found at " + _world_path(safe_id) + "."
		push_error("Terra: " + last_storage_error)
		return false
	var file := FileAccess.open(ACTIVE_PATH, FileAccess.WRITE)
	if file == null:
		last_storage_error = "Could not write the active-world pointer (FileAccess error %d)." % FileAccess.get_open_error()
		push_error("Terra: " + last_storage_error)
		return false
	file.store_string(safe_id)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		last_storage_error = "Could not finish writing the active-world pointer (error %d)." % write_error
		push_error("Terra: " + last_storage_error)
		return false
	last_storage_error = ""
	return true

func load_world_data(world_id: String = "") -> Dictionary:
	var selected_id := _safe_id(world_id if not world_id.is_empty() else get_active_world_id())
	print("Terra save load: checking primary file for ", selected_id)
	var data := _read_save(_world_path(selected_id))
	if not data.is_empty():
		data["world_id"] = selected_id
		return data
	print("Terra save load: primary unavailable; checking backup for ", selected_id)
	data = _read_save(_backup_path(selected_id))
	if not data.is_empty():
		push_warning("Terra loaded a backup save for world " + selected_id)
		data["world_id"] = selected_id
	return data

func list_worlds() -> Array:
	var result: Array = []
	var absolute_directory := ProjectSettings.globalize_path(SAVE_DIRECTORY)
	var directory := DirAccess.open(absolute_directory)
	if directory == null:
		return result
	for filename in directory.get_files():
		if not filename.ends_with(".json") or filename.ends_with(".json.bak") or filename.ends_with(".json.tmp"):
			continue
		var world_id := filename.trim_suffix(".json")
		var data := _read_save(_world_path(world_id))
		if data.is_empty():
			data = _read_save(_backup_path(world_id))
		if data.is_empty():
			continue
		result.append({
			"id": world_id,
			"name": String(data.get("world_name", world_id)),
			"seed": int(data.get("world_seed", 0)),
			"saved_at_unix": int(data.get("saved_at_unix", 0)),
			"playstyle": String(data.get("playstyle", "Explorer"))
		})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("saved_at_unix", 0)) > int(b.get("saved_at_unix", 0))
	)
	return result

func create_world(world_name: String, seed_value: int = 0, playstyle: String = "Explorer") -> String:
	var clean_name := world_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Untitled World"
	var id := "world_%d_%d" % [int(Time.get_unix_time_from_system()), randi_range(1000, 9999)]
	while FileAccess.file_exists(_world_path(id)):
		id = "world_%d_%d" % [int(Time.get_unix_time_from_system()), randi_range(1000, 9999)]
	var seed_to_use := seed_value if seed_value != 0 else randi()
	var initial := {
		"schema_version": SCHEMA_VERSION,
		"world_id": id,
		"world_name": clean_name,
		"world_seed": seed_to_use,
		"playstyle": playstyle if playstyle in ["Creative", "Survival", "Explorer", "Hardcore"] else "Explorer",
		"terrain_mode": "voxel",
		"player_position": [],
		"terrain_deltas": [],
		"inventory": {},
		"storage": {},
		"harvested_objects": [],
		"paint_deltas": [],
		"placed_objects": [],
		"map_markers": [],
		"explored_cells": [],
		"discovered_resources": [],
		"discovered_landmarks": [],
		"weather": "clear",
		"day_clock": 0.25,
		"saved_at_unix": int(Time.get_unix_time_from_system())
	}
	if not _write_payload(id, initial):
		return ""
	set_active_world(id)
	return id

func rename_world(world_id: String, new_name: String) -> bool:
	var clean_name := new_name.strip_edges()
	if clean_name.is_empty():
		return false
	var data := load_world_data(world_id)
	if data.is_empty():
		return false
	data["world_name"] = clean_name
	data["saved_at_unix"] = int(Time.get_unix_time_from_system())
	return _write_payload(world_id, data)

func delete_world(world_id: String) -> bool:
	var worlds := list_worlds()
	if worlds.size() <= 1:
		return false
	var safe_id := _safe_id(world_id)
	var primary := ProjectSettings.globalize_path(_world_path(safe_id))
	var backup := ProjectSettings.globalize_path(_backup_path(safe_id))
	if FileAccess.file_exists(_world_path(safe_id)):
		var error := DirAccess.remove_absolute(primary)
		if error != OK:
			return false
	if FileAccess.file_exists(_backup_path(safe_id)):
		DirAccess.remove_absolute(backup)
	if get_active_world_id() == safe_id:
		var remaining := list_worlds()
		if not remaining.is_empty():
			set_active_world(String(remaining[0].get("id", DEFAULT_WORLD_ID)))
	return true

func save_world_data(world_id: String, world_name: String, world_seed: int, player_position: Vector3, terrain_deltas: Array, inventory: Dictionary, harvested_objects: Array, paint_deltas: Array = [], placed_objects: Array = [], map_markers: Array = [], explored_cells: Array = [], discovered_resources: Array = [], discovered_landmarks: Array = [], weather: String = "clear", day_clock: float = 0.25, storage: Dictionary = {}, playstyle: String = "Explorer", voxel_chunk_edits: Array = [], terrain_mode: String = "legacy", economy: Dictionary = {}) -> bool:
	var payload := {
		"schema_version": SCHEMA_VERSION,
		"world_id": _safe_id(world_id),
		"world_name": world_name,
		"world_seed": world_seed,
		"playstyle": playstyle if playstyle in ["Creative", "Survival", "Explorer", "Hardcore"] else "Explorer",
		"terrain_mode": terrain_mode if terrain_mode in ["legacy", "voxel"] else "legacy",
		"voxel_chunk_edits": voxel_chunk_edits.duplicate(true),
		"player_position": [player_position.x, player_position.y, player_position.z],
		"terrain_deltas": terrain_deltas,
		"inventory": inventory.duplicate(true),
		"storage": storage.duplicate(true),
		"harvested_objects": harvested_objects.duplicate(),
		"paint_deltas": paint_deltas.duplicate(true),
		"placed_objects": placed_objects.duplicate(true),
		"map_markers": map_markers.duplicate(true),
		"explored_cells": explored_cells.duplicate(),
		"discovered_resources": discovered_resources.duplicate(true),
		"discovered_landmarks": discovered_landmarks.duplicate(true),
		"weather": weather if weather in ["clear", "overcast", "rain"] else "clear",
		"day_clock": clampf(day_clock, 0.0, 0.999999),
		"economy": economy.duplicate(true),
		"saved_at_unix": int(Time.get_unix_time_from_system())
	}
	return _write_payload(world_id, payload)

func _write_payload(world_id: String, payload: Dictionary) -> bool:
	if not _ensure_save_directory():
		return false
	var save_path := _world_path(world_id)
	var backup_path := _backup_path(world_id)

	# Keep the last-known-good save without relying on absolute-path rename,
	# which can fail on some Android app-private storage implementations.
	if FileAccess.file_exists(save_path):
		var previous_bytes := FileAccess.get_file_as_bytes(save_path)
		if previous_bytes.is_empty():
			last_storage_error = "Could not read the previous save before updating it."
			push_error("Terra: " + last_storage_error)
			return false
		var backup_file := FileAccess.open(backup_path, FileAccess.WRITE)
		if backup_file == null:
			last_storage_error = "Could not create the recovery backup (FileAccess error %d)." % FileAccess.get_open_error()
			push_error("Terra: " + last_storage_error)
			return false
		backup_file.store_buffer(previous_bytes)
		backup_file.flush()
		var backup_error := backup_file.get_error()
		backup_file.close()
		if backup_error != OK:
			last_storage_error = "Could not finish writing the recovery backup (error %d)." % backup_error
			push_error("Terra: " + last_storage_error)
			return false

	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		last_storage_error = "Could not open world save for writing (FileAccess error %d)." % FileAccess.get_open_error()
		push_error("Terra: " + last_storage_error)
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		last_storage_error = "Writing the world save failed (error %d)." % write_error
		push_error("Terra: " + last_storage_error)
		return false
	last_storage_error = ""
	return true
