extends CanvasLayer

var player: CharacterBody3D
var joystick_value := Vector2.ZERO
var joystick_origin := Vector2.ZERO
var look_delta := Vector2.ZERO
var joystick_touch := -1
var look_touch := -1
var look_sensitivity := 0.004

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var stick := Panel.new()
	stick.custom_minimum_size = Vector2(150, 150)
	stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick.position = Vector2(34, -184)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.10, 0.34)
	style.corner_radius_top_left = 75
	style.corner_radius_top_right = 75
	style.corner_radius_bottom_left = 75
	style.corner_radius_bottom_right = 75
	stick.add_theme_stylebox_override("panel", style)
	root.add_child(stick)
	var jump := Button.new()
	jump.text = "JUMP"
	jump.custom_minimum_size = Vector2(92, 58)
	jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.position = Vector2(-126, -104)
	jump.pressed.connect(_jump)
	root.add_child(jump)
	var cam := Button.new()
	cam.text = "CAM"
	cam.custom_minimum_size = Vector2(76, 48)
	cam.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cam.position = Vector2(-116, -174)
	cam.pressed.connect(_toggle_camera)
	root.add_child(cam)
	var hint := Label.new()
	hint.text = "TERRA  •  FOUNDATION BUILD"
	hint.position = Vector2(18, 14)
	root.add_child(hint)

func _jump() -> void:
	if player and player.is_on_floor():
		player.velocity.y = 5.2

func _toggle_camera() -> void:
	if not player:
		return
	var camera: Camera3D = player.get_node("CameraPivot/Camera3D")
	if camera.position.z > 0.0:
		camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3.ZERO
	else:
		camera.position = Vector3(0, 0.15, 4.2)
		camera.rotation_degrees.x = -8.0

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().size.x * 0.42 and joystick_touch == -1:
				joystick_touch = event.index
				joystick_origin = event.position
			elif event.position.x >= get_viewport().size.x * 0.42 and look_touch == -1:
				look_touch = event.index
		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick_value = Vector2.ZERO
			if event.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			joystick_value = (event.position - joystick_origin).limit_length(65.0) / 65.0
		elif event.index == look_touch:
			look_delta += event.relative

func _process(delta: float) -> void:
	if not player:
		return
	var keys := Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var input_vector := keys if keys.length() > 0.1 else joystick_value
	var direction := (player.global_transform.basis.x * input_vector.x + player.global_transform.basis.z * input_vector.y).normalized()
	if player.is_on_floor():
		player.velocity.x = direction.x * 5.0
		player.velocity.z = direction.z * 5.0
	else:
		player.velocity.x = move_toward(player.velocity.x, direction.x * 5.0, 0.12)
		player.velocity.z = move_toward(player.velocity.z, direction.z * 5.0, 0.12)
	if not player.is_on_floor():
		player.velocity.y -= 9.8 * delta
	player.move_and_slide()
	if look_delta.length() > 0.0:
		player.rotate_y(-look_delta.x * look_sensitivity)
		var pivot: Node3D = player.get_node("CameraPivot")
		pivot.rotation.x = clampf(pivot.rotation.x - look_delta.y * look_sensitivity, -1.1, 0.7)
		look_delta = Vector2.ZERO
