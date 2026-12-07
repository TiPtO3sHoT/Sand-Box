extends Node3D

var player: CharacterBody3D
var world: Node3D
var world_seed: int
var survival: Node

func _ready() -> void:
	world_seed = randi()
	_setup_environment()
	_setup_player()
	_setup_world()
	_setup_lighting()
	_setup_hud()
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
	player.position = Vector3(0, world.call("get_height_at", 0.0, 0.0) + 2.0, 0)

func _setup_hud() -> void:
	var hud := CanvasLayer.new()
	hud.set_script(load("res://scripts/mobile_hud.gd"))
	hud.set("player", player)
	hud.set("survival", survival)
	add_child(hud)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		_toggle_camera()

func _toggle_camera() -> void:
	var camera: Camera3D = player.get_node("CameraPivot/Camera3D")
	if camera.position.z > 0.0:
		camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3.ZERO
	else:
		camera.position = Vector3(0, 0.15, 4.2)
		camera.rotation_degrees.x = -8.0
