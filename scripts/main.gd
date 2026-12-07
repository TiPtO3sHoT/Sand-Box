extends Node3D

var player: CharacterBody3D
var world: Node3D
var world_seed: int
var survival: Node
var save_manager: Node
var loaded_world_data: Dictionary = {}

func _ready() -> void:
	save_manager = Node.new()
	save_manager.name = "WorldSaveManager"
	save_manager.set_script(load("res://scripts/world_save_manager.gd"))
	add_child(save_manager)
	loaded_world_data = save_manager.call("load_world_data")
	world_seed = int(loaded_world_data.get("world_seed", randi()))
	_setup_environment()
	_setup_player()
	_setup_world()
	_setup_lighting()
	_setup_hud()
	_restore_player_state()
	print("Terra world seed: ", world_seed)

func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.32, 0.52)
	sky_mat.sky_horizon_color = Color(0.72, 0.82, 0.88)
	sky_mat.ground_bottom_color = Color(0.12, 0.15, 0.12)
	sky_mat.ground_horizon_color = Color(0.55, 0.62, 0.52)
	sky.sky_material = sky_mat
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	world_env.environment = env
	add_child(world_env)

func _setup_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _setup_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	player.add_child(collision)
	var visual := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.38
	capsule_mesh.height = 1.8
	visual.mesh = capsule_mesh
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.72, 0.48, 0.36)
	visual.material_override = skin
	visual.position.y = 0.9
	player.add_child(visual)
	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 1.55
	player.add_child(pivot)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0, 0.15, 4.2)
	camera.rotation_degrees.x = -8.0
	camera.current = true
	pivot.add_child(camera)
	add_child(player)
	survival = Node.new()
	survival.name = "SurvivalController"
	survival.set_script(load("res://scripts/survival_controller.gd"))
	player.add_child(survival)
	survival.call("configure", player)

func _setup_world() -> void:
	world = Node3D.new()
	world.name = "WorldStreamer"
	world.set_script(load("res://scripts/world_streamer.gd"))
	add_child(world)
	world.call("configure", player, world_seed)
	survival.call("configure_world", world)
	world.call("restore_terrain_deltas", loaded_world_data.get("terrain_deltas", []))
	var saved_inventory: Variant = loaded_world_data.get("inventory", {})
	if saved_inventory is Dictionary:
		survival.call("restore_inventory", saved_inventory)
	player.position = Vector3(0, world.call("get_height_at", 0.0, 0.0) + 2.0, 0)

func _restore_player_state() -> void:
	var saved_position: Variant = loaded_world_data.get("player_position", [])
	if saved_position is Array and saved_position.size() == 3:
		player.position = Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))

func _setup_hud() -> void:
	var hud := CanvasLayer.new()
	hud.set_script(load("res://scripts/mobile_hud.gd"))
	hud.set("player", player)
	hud.set("survival", survival)
	hud.set("main_node", self)
	add_child(hud)

func save_world() -> void:
	if not is_instance_valid(save_manager) or not is_instance_valid(player) or not is_instance_valid(world) or not is_instance_valid(survival):
		return
	var saved := bool(save_manager.call(
		"save_world_data",
		world_seed,
		player.global_position,
		world.call("get_terrain_save_data"),
		survival.get("inventory")
	))
	if saved:
		print("Terra world saved.")
	else:
		push_warning("Terra world save failed.")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_world()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			_toggle_camera()
		elif event.keycode == KEY_F5:
			save_world()

func _toggle_camera() -> void:
	var camera: Camera3D = player.get_node("CameraPivot/Camera3D")
	if camera.position.z > 0.0:
		camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3.ZERO
	else:
		camera.position = Vector3(0, 0.15, 4.2)
		camera.rotation_degrees.x = -8.0
