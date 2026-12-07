extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var streamer_script := load("res://scripts/terra_voxel_streamer.gd") as Script
	var gravity_script := load("res://scripts/terra_planet_gravity.gd") as Script
	var target := Node3D.new()
	root.add_child(target)
	var streamer := streamer_script.new() as Node3D
	root.add_child(streamer)
	if not bool(streamer.call("configure", target, 73011, 64.0, 4, 2.0, 1, 27)):
		_fail("Test planet streamer should configure.")
		return
	var model: RefCounted = streamer.get("planet_model")
	var approximate_direction := Vector3(4.0, 60.0, 4.0).normalized()
	var surface_radius := float(model.call("surface_radius", approximate_direction))
	var surface_point := approximate_direction * surface_radius
	target.position = surface_point + approximate_direction * 2.0
	for frame in range(45):
		await process_frame
	var coordinate := Vector3i(
		floori(surface_point.x / 8.0),
		floori(surface_point.y / 8.0),
		floori(surface_point.z / 8.0)
	)
	var chunk := streamer.call("get_chunk", coordinate) as Node3D
	if not is_instance_valid(chunk):
		_fail("Surface chunk must stream around the player spawn.")
		return
	var collision_shape := chunk.get("collision_shape") as CollisionShape3D
	if collision_shape == null or collision_shape.shape == null:
		_fail("Planet surface chunk must expose static collision.")
		return

	var body := CharacterBody3D.new()
	body.name = "PlanetSurfaceWalker"
	body.position = target.position
	body.floor_snap_length = 0.35
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.2
	var body_shape := CollisionShape3D.new()
	body_shape.shape = capsule
	body.add_child(body_shape)
	root.add_child(body)
	var gravity := gravity_script.new() as Node
	gravity.name = "PlanetGravity"
	body.add_child(gravity)
	if not bool(gravity.call("configure", body, Vector3.ZERO, 9.8)):
		_fail("Planet radial gravity should configure for the test walker.")
		return
	for frame in range(90):
		await physics_frame
		gravity.call("move_character", Vector2.ZERO, 1.0 / 60.0)
	if not body.is_on_floor():
		var mesh_instance := chunk.get("mesh_instance") as MeshInstance3D
		var mesh_surface_count := mesh_instance.mesh.get_surface_count() if is_instance_valid(mesh_instance) and mesh_instance.mesh != null else -1
		var face_count := 0
		if collision_shape.shape is ConcavePolygonShape3D:
			face_count = (collision_shape.shape as ConcavePolygonShape3D).get_faces().size()
		print("SURFACE WALK DIAGNOSTICS: surface_y=", surface_point.y, " chunk=", coordinate, " mesh_surfaces=", mesh_surface_count, " vertices=", chunk.get("last_rebuild_vertex_count"), " collision_faces=", face_count, " body=", body.position, " velocity=", body.velocity, " up=", body.up_direction, " floor=", body.is_on_floor())
		_fail("A character falling onto the generated spherical surface must land on voxel collision.")
		return
	var radius_before := body.position.length()
	var position_before := body.position
	for frame in range(24):
		await physics_frame
		gravity.call("move_character", Vector2(1.0, 0.0), 1.0 / 60.0)
	var radius_after := body.position.length()
	if body.position.distance_to(position_before) < 0.4:
		_fail("Radial character movement must move along the planetary surface.")
		return
	if absf(radius_after - radius_before) > 1.25:
		_fail("Walking must remain constrained to the spherical surface instead of falling through it.")
		return

	body.queue_free()
	streamer.queue_free()
	target.queue_free()
	print("TERRA VOXEL SURFACE WALK TEST PASSED: generated collision, radial landing, tangent walking, and surface constraint.")
	quit(0)

func _fail(message: String) -> void:
	push_error("TERRA VOXEL SURFACE WALK TEST FAILED: " + message)
	quit(1)
