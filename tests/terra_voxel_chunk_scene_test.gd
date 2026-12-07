extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var model_script := load("res://scripts/terra_voxel_planet_model.gd") as Script
	var chunk_script := load("res://scripts/terra_voxel_chunk.gd") as Script
	var model := model_script.new() as RefCounted
	model.call("configure", 561002, 6000.0)

	var chunk := chunk_script.new() as Node3D
	root.add_child(chunk)
	if not bool(chunk.call("configure", model, Vector3i.ZERO, 16, 1.0, true)):
		_fail("Voxel chunk scene should configure.")
		return
	if not is_instance_valid(chunk.get("mesh_instance")) or not is_instance_valid(chunk.get("collision_body")):
		_fail("Configured voxel chunk must create render and collision nodes.")
		return
	if int(chunk.get("last_rebuild_vertex_count")) != 0:
		_fail("Unedited solid interior chunk should not generate a cave surface.")

	var edit: Dictionary = chunk.call("apply_sphere_edit", Vector3(8.0, 8.0, 8.0), 3.0, "remove")
	if not edit.get("ok", false):
		_fail("Excavating a cave should rebuild voxel geometry.")
		return
	if int(chunk.get("last_rebuild_vertex_count")) <= 0:
		_fail("Excavated cave must have visible mesh vertices.")
		return
	var collision_shape := chunk.get("collision_shape") as CollisionShape3D
	if collision_shape == null or collision_shape.shape == null:
		_fail("Visible cave geometry must have a matching static collision shape.")
		return

	var saved: Dictionary = chunk.call("get_save_data")
	var restored := chunk_script.new() as Node3D
	root.add_child(restored)
	if not bool(restored.call("configure", model, Vector3i.ZERO, 16, 1.0, true)):
		_fail("Restore target chunk should configure.")
		return
	if not bool(restored.call("restore_save_data", saved)):
		_fail("Chunk edit state should restore and rebuild.")
		return
	if int(restored.get("last_rebuild_vertex_count")) != int(chunk.get("last_rebuild_vertex_count")):
		_fail("Restored chunk must reproduce the same mesh vertex count.")
		return
	var mismatched: Dictionary = saved.duplicate(true)
	mismatched["coordinate"] = [5, 0, 0]
	if bool(restored.call("restore_save_data", mismatched)):
		_fail("Chunk save data for a different coordinate must be rejected.")
		return

	chunk.queue_free()
	restored.queue_free()
	print("TERRA VOXEL CHUNK SCENE TEST PASSED: render mesh, static collision, excavation rebuild, and save restoration.")
	quit(0)

func _fail(message: String) -> void:
	push_error("TERRA VOXEL CHUNK SCENE TEST FAILED: " + message)
	quit(1)
