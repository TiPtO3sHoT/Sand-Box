extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var gravity_script := load("res://scripts/terra_planet_gravity.gd") as Script
	var body := CharacterBody3D.new()
	body.name = "RadialTestBody"
	body.position = Vector3(0.0, 72.0, 0.0)
	root.add_child(body)
	var gravity := gravity_script.new() as Node
	body.add_child(gravity)
	if not bool(gravity.call("configure", body, Vector3.ZERO, 9.8)):
		_fail("Radial gravity controller should configure.")
		return
	gravity.call("prepare_character")
	var expected_up := body.global_position.normalized()
	if body.up_direction.distance_to(expected_up) > 0.0001:
		_fail("Character up direction must point away from the planet center.")
		return
	if body.global_transform.basis.y.distance_to(expected_up) > 0.0001:
		_fail("Character orientation must align its local up axis with radial gravity.")
		return
	if absf(body.global_transform.basis.determinant() - 1.0) > 0.001:
		_fail("Radial orientation must remain an orthonormal right-handed basis.")
		return
	var before := body.velocity.dot(expected_up)
	body.call("get_node", "PlanetGravity")
	gravity.call("apply_jump", 5.2)
	if body.velocity.dot(expected_up) <= before:
		_fail("Jump impulse must follow local radial up, not global Y.")
		return

	body.position = Vector3(72.0, 0.0, 0.0)
	gravity.call("prepare_character")
	expected_up = body.global_position.normalized()
	if body.up_direction.distance_to(expected_up) > 0.0001:
		_fail("Radial up must update as the player moves around the sphere.")
		return
	if body.global_transform.basis.y.distance_to(expected_up) > 0.0001:
		_fail("Player orientation must follow the new planetary surface normal.")
		return

	body.queue_free()
	print("TERRA PLANET GRAVITY TEST PASSED: radial up, stable orientation, local jump impulse, and changing surface normals.")
	quit(0)

func _fail(message: String) -> void:
	push_error("TERRA PLANET GRAVITY TEST FAILED: " + message)
	quit(1)
