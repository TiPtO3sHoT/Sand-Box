extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var model_script := load("res://scripts/terra_voxel_planet_model.gd") as Script
	var chunk_script := load("res://scripts/terra_voxel_chunk_data.gd") as Script
	var mesher_script := load("res://scripts/terra_voxel_mesher.gd") as Script
	var model := model_script.new() as RefCounted
	model.call("configure", 918221, 6000.0)
	var chunk := chunk_script.new() as RefCounted
	if not bool(chunk.call("configure", model, Vector3i.ZERO, 16, 1.0)):
		_fail("Test chunk should initialize.")
		return

	var removed := int(chunk.call("apply_sphere_edit", Vector3(8.0, 8.0, 8.0), 3.5, "remove"))
	if removed <= 0:
		_fail("Test cave excavation should change voxel samples.")
		return
	var mesher := mesher_script.new() as RefCounted
	var mesh: ArrayMesh = mesher.call("build_mesh", chunk)
	if mesh.get_surface_count() != 1:
		_fail("An enclosed excavated cave should generate one triangle surface.")
		return
	var arrays: Array = mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	if vertices.is_empty() or vertices.size() % 3 != 0:
		_fail("Voxel mesher must produce complete triangles.")
		return
	if normals.size() != vertices.size():
		_fail("Every generated vertex must have a normal.")
		return
	if colors.size() != vertices.size():
		_fail("Every generated geology vertex must have a matching material color.")
		return
	for index in range(vertices.size()):
		if not is_finite(vertices[index].x) or not is_finite(vertices[index].y) or not is_finite(vertices[index].z):
			_fail("Mesh vertices must be finite.")
			return
		if normals[index].length_squared() < 0.9:
			_fail("Generated face normals must be normalized.")
			return
		if absf(vertices[index].x) > 16.1 or absf(vertices[index].y) > 16.1 or absf(vertices[index].z) > 16.1:
			_fail("Chunk mesh vertices must remain in chunk-local coordinates.")
			return

	var left := chunk_script.new() as RefCounted
	var right := chunk_script.new() as RefCounted
	left.call("configure", model, Vector3i(0, 0, 0), 16, 1.0)
	right.call("configure", model, Vector3i(1, 0, 0), 16, 1.0)
	left.call("apply_sphere_edit", Vector3(16.0, 8.0, 8.0), 2.5, "remove")
	right.call("apply_sphere_edit", Vector3(16.0, 8.0, 8.0), 2.5, "remove")
	var left_mesh: ArrayMesh = mesher.call("build_mesh", left)
	var right_mesh: ArrayMesh = mesher.call("build_mesh", right)
	if left_mesh.get_surface_count() != 1 or right_mesh.get_surface_count() != 1:
		_fail("A tunnel crossing a chunk border must produce mesh geometry on both sides.")
		return

	print("TERRA VOXEL MESHER TEST PASSED: enclosed cave surfaces, finite normals, chunk-local geometry, and cross-border tunnel meshes.")
	quit(0)

func _fail(message: String) -> void:
	push_error("TERRA VOXEL MESHER TEST FAILED: " + message)
	quit(1)
