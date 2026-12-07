extends SceneTree

const MANAGER_SCRIPT := preload("res://scripts/world_save_manager.gd")
const SAVE_DIR := "user://terra_worlds"
const ACTIVE_PATH := SAVE_DIR + "/active_world.txt"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var manager := Node.new()
	manager.set_script(MANAGER_SCRIPT)
	root.add_child(manager)
	await process_frame

	# A clean install must create a usable world without a pre-existing save.
	var first_id := String(manager.call("get_active_world_id"))
	assert(not first_id.is_empty(), "Fresh install did not create an active world")
	var first_data: Dictionary = manager.call("load_world_data", first_id)
	assert(not first_data.is_empty(), "Freshly created world could not be loaded")

	# Removing the active pointer must recover an existing world, not fail startup.
	if FileAccess.file_exists(ACTIVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ACTIVE_PATH))
	var recovered_id := String(manager.call("get_active_world_id"))
	assert(recovered_id == first_id, "Missing active pointer did not recover the existing world")

	# A stale pointer must also recover the existing library entry.
	var pointer := FileAccess.open(ACTIVE_PATH, FileAccess.WRITE)
	assert(pointer != null, "Could not create active pointer for test")
	pointer.store_string("world_that_does_not_exist")
	pointer.close()
	recovered_id = String(manager.call("get_active_world_id"))
	assert(recovered_id == first_id, "Invalid active pointer did not recover the existing world")

	# A damaged primary save should remain recoverable from its last-known-good backup.
	var renamed := bool(manager.call("rename_world", first_id, "Backup Recovery Test"))
	assert(renamed, "Could not create a last-known-good backup")
	var primary := FileAccess.open(SAVE_DIR + "/" + first_id + ".json", FileAccess.WRITE)
	assert(primary != null, "Could not corrupt primary save for recovery test")
	primary.store_string("{ definitely not valid json")
	primary.close()
	var backup_data: Dictionary = manager.call("load_world_data", first_id)
	assert(not backup_data.is_empty(), "Damaged primary did not recover from backup")
	assert(String(backup_data.get("world_name", "")) == "My First World", "Backup did not preserve the previous valid world state")

	# New-world creation records the selected playstyle for later game setup.
	var creative_id := String(manager.call("create_world", "Creative Test", 24680, "Creative"))
	assert(not creative_id.is_empty(), "Could not create a playstyle world")
	var creative_data: Dictionary = manager.call("load_world_data", creative_id)
	assert(String(creative_data.get("playstyle", "")) == "Creative", "New world did not preserve its selected playstyle")
	if String(creative_data.get("terrain_mode", "")) != "voxel":
		_fail("New worlds must opt into voxel terrain while legacy saves remain unchanged")
		return
	var listed_worlds: Array = manager.call("list_worlds")
	var found_creative := false
	for world_entry in listed_worlds:
		if world_entry is Dictionary and String(world_entry.get("id", "")) == creative_id:
			found_creative = String(world_entry.get("playstyle", "")) == "Creative"
	assert(found_creative, "World library did not expose the saved playstyle")

	# Voxel terrain edits are stored with the world and survive a normal save/load cycle.
	var voxel_edits := [{
		"coordinate": [1, 2, 3],
		"chunk_size": 16,
		"cell_size": 2.0,
		"edits": [{"index": 120, "density": -1.25, "material_id": 0}]
	}]
	var voxel_saved := bool(manager.call(
		"save_world_data",
		creative_id, "Creative Test", 24680, Vector3(12.0, 34.0, 56.0),
		[], {}, [], [], [], [], [], [], [], "clear", 0.25, {}, "Creative",
		voxel_edits, "voxel"
	))
	if not voxel_saved:
		_fail("Could not save voxel terrain edit records: " + String(manager.call("get_last_storage_error")))
		return
	var voxel_reloaded: Dictionary = manager.call("load_world_data", creative_id)
	if String(voxel_reloaded.get("terrain_mode", "")) != "voxel":
		_fail("Saving a voxel world must preserve its terrain mode")
		return
	var loaded_voxel_edits: Array = voxel_reloaded.get("voxel_chunk_edits", [])
	if loaded_voxel_edits.size() != 1:
		_fail("Voxel edit chunk count changed during save/load: " + JSON.stringify(loaded_voxel_edits))
		return
	var loaded_chunk: Dictionary = loaded_voxel_edits[0]
	var loaded_coordinate: Array = loaded_chunk.get("coordinate", [])
	if loaded_coordinate.size() != 3 or int(loaded_coordinate[0]) != 1 or int(loaded_coordinate[1]) != 2 or int(loaded_coordinate[2]) != 3:
		_fail("Voxel edit chunk coordinates changed during save/load: " + JSON.stringify(loaded_chunk))
		return
	var loaded_edits: Array = loaded_chunk.get("edits", [])
	if loaded_edits.size() != 1 or not is_equal_approx(float(loaded_edits[0].get("density", 0.0)), -1.25):
		_fail("Voxel sample edits changed during save/load: " + JSON.stringify(loaded_chunk))
		return

	print("TERRA_WORLD_SAVE_TESTS: PASS")
	quit(0)

func _fail(message: String) -> void:
	push_error("TERRA WORLD SAVE TEST FAILED: " + message)
	quit(1)
