extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var first := _make_model(712903)
	var repeat := _make_model(712903)
	var other_seed := _make_model(712904)

	var interior := Vector3(0.0, 0.0, 3500.0)
	var surface := Vector3(0.0, 0.0, 6100.0)
	if first.call("sample_density", interior) <= 0.0:
		_fail("Deep unexcavated planetary material must be solid.")
		return
	if first.call("sample_density", surface) >= 0.0:
		_fail("Space above the generated planetary surface must be empty.")
		return
	if not is_equal_approx(float(first.call("sample_density", interior)), float(repeat.call("sample_density", interior))):
		_fail("The same seed and coordinate must produce identical density.")
		return
	if is_equal_approx(float(first.call("sample_density", interior)), float(other_seed.call("sample_density", interior))):
		_fail("Different seeds should alter the generated planetary surface.")
		return

	var face_pairs := [
		[0, 1.0, 0.25, 5, -1.0, 0.25],
		[0, -1.0, -0.4, 4, 1.0, -0.4],
		[0, 0.3, 1.0, 2, 1.0, 0.3],
		[0, 0.3, -1.0, 3, 1.0, -0.3],
		[4, 0.2, 1.0, 2, 0.2, -1.0],
		[4, 0.2, -1.0, 3, 0.2, 1.0]
	]
	for pair in face_pairs:
		var a: Vector3 = first.call("cube_face_to_direction", int(pair[0]), float(pair[1]), float(pair[2]))
		var b: Vector3 = first.call("cube_face_to_direction", int(pair[3]), float(pair[4]), float(pair[5]))
		if a.distance_to(b) > 0.00001:
			_fail("Adjacent cube-sphere faces must produce identical shared-edge directions.")
			return

	var cave_found := false
	for x in range(-5, 6):
		for y in range(-5, 6):
			for z in range(-5, 6):
				var point := Vector3(float(x) * 83.0, float(y) * 83.0, 5700.0 + float(z) * 83.0)
				if point.length() < 4200.0 or point.length() > 5950.0:
					continue
				var direction := point.normalized()\n\t\t\t\tvar shell_is_solid := point.length() < float(first.call("surface_radius", direction))\n\t\t\t\tif shell_is_solid and float(first.call("sample_density", point)) < 0.0 and 6000.0 - point.length() <= 1800.0:
					cave_found = true
					break
			if cave_found:
				break
		if cave_found:
			break
	if not cave_found:
		_fail("The deterministic near-surface geology sample should contain at least one volumetric cave cell in the test region.")
		return

	var material: String = first.call("sample_material", interior)
	if material != "deep_rock":
		_fail("Deep solid material should resolve to the deep-rock geological layer.")
		return

	print("TERRA VOXEL MODEL TEST PASSED: deterministic density, air/solid classification, cube-face seams, cave volume, and depth materials.")
	quit(0)

func _make_model(seed_value: int) -> RefCounted:
	var script := load("res://scripts/terra_voxel_planet_model.gd") as Script
	var model := script.new() as RefCounted
	model.call("configure", seed_value, 6000.0)
	return model

func _fail(message: String) -> void:
	push_error("TERRA VOXEL MODEL TEST FAILED: " + message)
	quit(1)
