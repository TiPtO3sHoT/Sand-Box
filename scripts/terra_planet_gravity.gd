extends Node
class_name TerraPlanetGravity
## Radial gravity and tangent-frame locomotion for a spherical planetary body.

var body: CharacterBody3D
var planet_center := Vector3.ZERO
var gravity_strength := 9.8
var walk_speed := 5.0
var air_control := 0.12
var jump_speed := 5.2
var enabled := true
var up_override := Vector3.ZERO
var last_up := Vector3.UP

func configure(character: CharacterBody3D, center: Vector3 = Vector3.ZERO, gravity: float = 9.8) -> bool:
	if not is_instance_valid(character) or gravity <= 0.0:
		return false
	body = character
	planet_center = center
	gravity_strength = gravity
	enabled = true
	prepare_character()
	return true

func is_active() -> bool:
	return enabled and is_instance_valid(body)

func set_enabled(value: bool) -> void:
	enabled = value
	if enabled:
		prepare_character()

func set_up_override(direction: Vector3) -> void:
	if direction.length_squared() <= 0.0001:
		clear_up_override()
		return
	up_override = direction.normalized()
	prepare_character()

func clear_up_override() -> void:
	up_override = Vector3.ZERO
	prepare_character()

func radial_up() -> Vector3:
	if up_override.length_squared() > 0.0001:
		return up_override.normalized()
	if not is_instance_valid(body):
		return Vector3.UP
	var radial := body.global_position - planet_center
	return radial.normalized() if radial.length_squared() > 0.000001 else Vector3.UP

func prepare_character() -> void:
	if not is_active():
		return
	var up := radial_up()
	var old_forward := -body.global_transform.basis.z
	var forward := old_forward - up * old_forward.dot(up)
	if forward.length_squared() < 0.0001:
		var fallback := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.92 else Vector3.RIGHT
		forward = fallback - up * fallback.dot(up)
	forward = forward.normalized()
	var right := forward.cross(up).normalized()
	forward = up.cross(right).normalized()
	body.up_direction = up
	var aligned_transform := body.global_transform
	aligned_transform.basis = Basis(right, up, -forward).orthonormalized()
	body.global_transform = aligned_transform
	last_up = up

func apply_jump(strength: float = -1.0, require_floor: bool = true) -> bool:
	if not is_active() or (require_floor and not body.is_on_floor()):
		return false
	var up := radial_up()
	var speed := jump_speed if strength <= 0.0 else strength
	var tangent_velocity := body.velocity - up * body.velocity.dot(up)
	body.velocity = tangent_velocity + up * speed
	return true

func move_character(input_vector: Vector2, delta: float, speed_scale: float = 1.0) -> void:
	if not is_active():
		return
	prepare_character()
	var up := radial_up()
	var direction := body.global_transform.basis.x * input_vector.x + body.global_transform.basis.z * input_vector.y
	direction -= up * direction.dot(up)
	if direction.length_squared() > 0.0001:
		direction = direction.normalized()
	var vertical_speed := body.velocity.dot(up)
	var tangent_velocity := body.velocity - up * vertical_speed
	var target_velocity := direction * walk_speed * speed_scale
	if body.is_on_floor():
		tangent_velocity = target_velocity
	else:
		tangent_velocity = tangent_velocity.move_toward(target_velocity, air_control * delta * walk_speed)
		vertical_speed -= gravity_strength * delta
	body.velocity = tangent_velocity + up * vertical_speed
	body.move_and_slide()
	prepare_character()

func get_altitude() -> float:
	if not is_active():
		return 0.0
	return (body.global_position - planet_center).length()
