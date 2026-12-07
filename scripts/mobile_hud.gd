extends CanvasLayer

var player: CharacterBody3D
var survival: Node
var main_node: Node
var joystick_value := Vector2.ZERO
var joystick_origin := Vector2.ZERO
var look_delta := Vector2.ZERO
var joystick_touch := -1
var look_touch := -1
var look_sensitivity := 0.004
var inventory_label: Label
var status_label: Label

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

	var title := Label.new()
	title.text = "TERRA  •  SURVIVAL TEST"
	title.position = Vector2(18, 14)
	root.add_child(title)

	inventory_label = Label.new()
	inventory_label.position = Vector2(18, 42)
	inventory_label.custom_minimum_size = Vector2(230, 108)
	inventory_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.88))
	root.add_child(inventory_label)

	status_label = Label.new()
	status_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	status_label.position = Vector2(28, -218)
	status_label.custom_minimum_size = Vector2(300, 32)
	root.add_child(status_label)

	var save_button := Button.new()
	save_button.text = "SAVE WORLD"
	save_button.custom_minimum_size = Vector2(124, 42)
	save_button.position = Vector2(18, 158)
	save_button.pressed.connect(_save_world)
	root.add_child(save_button)

	var pickaxe := Button.new()
	pickaxe.text = "PICK"
	pickaxe.custom_minimum_size = Vector2(76, 44)
	pickaxe.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pickaxe.position = Vector2(-258, 14)
	pickaxe.pressed.connect(_select_tool.bind("pickaxe"))
	root.add_child(pickaxe)

	var axe := Button.new()
	axe.text = "AXE"
	axe.custom_minimum_size = Vector2(76, 44)
	axe.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	axe.position = Vector2(-174, 14)
	axe.pressed.connect(_select_tool.bind("axe"))
	root.add_child(axe)

	var shovel := Button.new()
	shovel.text = "SHOVEL"
	shovel.custom_minimum_size = Vector2(86, 44)
	shovel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	shovel.position = Vector2(-88, 14)
	shovel.pressed.connect(_select_tool.bind("shovel"))
	root.add_child(shovel)

	var action := Button.new()
	action.text = "USE TOOL"
	action.custom_minimum_size = Vector2(112, 58)
	action.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action.position = Vector2(-134, -250)
	action.pressed.connect(_interact)
	root.add_child(action)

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

	if survival != null:
		survival.connect("inventory_changed", _on_inventory_changed)
		_on_inventory_changed(survival.get("inventory"), "Ready. Equip a tool and explore.")

func _on_inventory_changed(items: Dictionary, status: String) -> void:
	if inventory_label:
		inventory_label.text = "BACKPACK\nWood %d  Soil %d\nStone %d  Sand %d\nClay %d  Iron %d\nCoal %d  Gold %d\nCrystal %d" % [
			int(items.get("wood", 0)), int(items.get("soil", 0)),
			int(items.get("stone", 0)), int(items.get("sand", 0)),
			int(items.get("clay", 0)), int(items.get("iron_ore", 0)),
			int(items.get("coal", 0)), int(items.get("gold_ore", 0)),
			int(items.get("crystal", 0))
		]
	if status_label:
		status_label.text = status

func _save_world() -> void:
	if is_instance_valid(main_node):
		main_node.call("save_world")
		_on_inventory_changed(survival.get("inventory"), "Save requested. Check game log if it fails.")

func _select_tool(tool_name: String) -> void:
	if survival:
		survival.call("set_tool", tool_name)

func _interact() -> void:
	if survival:
		survival.call("interact")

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
	var keys := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	)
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
