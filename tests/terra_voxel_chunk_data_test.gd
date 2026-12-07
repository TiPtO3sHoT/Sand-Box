extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var model_script := load("res://scripts/terra_voxel_planet_model.gd") as Script
	var chunk_script := load("res://scripts/terra_voxel_chunk_data.gd") as Script
	var model := model_script.new() as RefCounted
	model.call("configure", 882041, 6000.0)

	var left := chunk_script.new() as RefCounted
	var right := chunk_script.new() as RefCounted
	if not bool(left.call("configure", model, Vector3i(0, 0, 0), 16, 1.0)):
		_fail("Left chunk should initialize from the deterministic planet model.")
		return
	if not bool(right.call("configure", model, Vector3i(1, 0, 0), 16, 1.0)):
		_fail("Right chunk should initialize from the deterministic planet model.")
		return

	var left_edge := Vector3i(17, 9, 9)
	var right_edge := Vector3i(1, 9, 9)
	if not is_equal_approx(float(left.call("get_density", left_edge)), float(right.call("get_density", right_edge))):
		_fail("Neighboring chunks must sample the shared border at identical planet coordinates.")
		return

	var edit_center := Vector3(16.0, 8.0, 8.0)
	var left_changed := int(left.call("apply_sphere_edit", edit_center, 2.5, "remove"))
	var right_changed := int(right.call("apply_sphere_edit", edit_center, 2.5, "remove"))
	if left_changed <= 0 or right_changed <= 0:
		_fail("A spherical excavation must modify samples in both adjacent chunks.")
		return
	if float(left.call("get_density", left_edge)) >= 0.0 or float(right.call("get_density", right_edge)) >= 0.0:
		_fail("Excavation crossing a chunk boundary must leave a continuous empty tunnel opening.")
		return

	var saved: Array = left.call("get_edit_save_data")
	if saved.is_empty():
		_fail("Edited voxel samples must produce sparse save records.")
		return
	var restored := chunk_script.new() as RefCounted
	if not bool(restored.call("configure", model, Vector3i(0, 0, 0), 16, 1.0)):
		_fail("Restoration chunk should initialize.")
		return
	if not bool(restored.call("restore_edit_save_data", saved)):
		_fail("Valid sparse voxel edit data should restore.")
		return
	if not is_equal_approx(float(left.call("get_density", left_edge)), float(restored.call("get_density", left_edge))):
		_fail("Restored chunk density must exactly match the edited source chunk.")

	var bad_records: Array = [{"index": 999999, "density": -1.0, "material_id": 0}]
	if bool(restored.call("restore_edit_save_data", bad_records)):
		_fail("Out-of-range voxel edit records must be rejected.")
		return
	if int(restored.call("apply_sphere_edit", edit_center, 2.0, "invalid")) != 0:
		_fail("Unknown edit operations must not alter chunk samples.")
		return

	print("TERRA VOXEL CHUNK TEST PASSED: deterministic borders, cross-chunk excavation, sparse persistence, and invalid-edit rejection.")
	quit(0)

func _fail(message: String) -> void:
	push_error("TERRA VOXEL CHUNK TEST FAILED: " + message)
	quit(1)
