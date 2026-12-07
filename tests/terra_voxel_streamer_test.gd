extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var streamer_script := load("res://scripts/terra_voxel_streamer.gd") as Script
	var target := Node3D.new()
	target.name = "StreamTarget"
	target.position = Vector3(0.0, 64.0, 0.0)
	root.add_child(target)
	var streamer := streamer_script.new() as Node3D
	streamer.name = "TestVoxelStreamer"
	root.add_child(streamer)
	if not bool(streamer.call("configure", target, 4401, 64.0, 8, 2.0, 0, 4)):
		_fail("Streamer should accept a bounded single-chunk profile.")
		return
	for frame in range(8):
		await process_frame
		var stats: Dictionary = streamer.call("get_stream_stats")
		if int(stats.get("loaded_chunks", 0)) == 1:
			break
	var stats: Dictionary = streamer.call("get_stream_stats")
	if int(stats.get("loaded_chunks", 0)) != 1:
		_fail("Streamer should generate the target chunk incrementally.")
		return
	var coordinate := Vector3i(0, 4, 0)
	var chunk := streamer.call("get_chunk", coordinate) as Node3D
	if not is_instance_valid(chunk):
		_fail("The target chunk must be indexed by its stable integer coordinate.")
		return
	if not bool(chunk.call("is_configured")):
		_fail("Streamed chunk must have initialized voxel samples.")
		return

	var model: RefCounted = streamer.get("planet_model")
	var surface_y := float(model.call("surface_radius", Vector3.UP))
	target.position = Vector3(0.0, surface_y + 1.0, 0.0)
	for frame in range(8):
		await process_frame
	var surface_chunk_coordinate := Vector3i(0, floori((surface_y + 1.0) / 16.0), 0)
	var surface_chunk := streamer.call("get_chunk", surface_chunk_coordinate) as Node3D
	if not is_instance_valid(surface_chunk):
		_fail("Streamer should load the chunk containing the player's planetary surface.")
		return
	var dig_result: Dictionary = streamer.call("dig_at", Vector3(0.0, surface_y, 0.0), 2.8, "shovel")
	if not bool(dig_result.get("ok", false)):
		_fail("A shovel strike against the planetary soil should excavate real voxel samples.")
		return
	var saved_edits: Array = streamer.call("get_chunk_save_data")
	if saved_edits.is_empty():
		_fail("Voxel mining must produce sparse chunk edit save records.")
		return

	target.position = Vector3(160.0, 64.0, 0.0)
	for frame in range(8):
		await process_frame
		stats = streamer.call("get_stream_stats")
		if int(stats.get("generated_total", 0)) >= 2:
			break
	stats = streamer.call("get_stream_stats")
	if int(stats.get("unloaded_total", 0)) < 1:
		_fail("Moving beyond the stream radius must unload distant chunks.")
		return
	if int(stats.get("loaded_chunks", 0)) != 1:
		_fail("Streamer must respect its active chunk budget after movement.")
		return
	var preserved_edits: Array = streamer.call("get_chunk_save_data")
	if preserved_edits.is_empty():
		_fail("Unloading a mined chunk must preserve its edits for later reload.")
		return

	if bool(streamer.call("set_stream_profile", 3, 1, 125)):
		_fail("Streamer must reject a profile above its bounded radius.")
		return
	streamer.call("clear_streamed_chunks")
	if int(streamer.call("get_stream_stats").get("loaded_chunks", 0)) != 0:
		_fail("Explicit stream cleanup must release all chunk nodes.")
		return
	if (streamer.call("get_chunk_save_data") as Array).is_empty():
		_fail("Explicit stream cleanup must retain excavated voxel edits.")
		return
	target.queue_free()
	streamer.queue_free()
	print("TERRA VOXEL STREAMER TEST PASSED: incremental loading, stable chunk indexing, movement-based unloading, and bounded memory profile.")
	quit(0)

func _fail(message: String) -> void:
	push_error("TERRA VOXEL STREAMER TEST FAILED: " + message)
	quit(1)
