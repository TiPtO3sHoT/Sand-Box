extends Node3D

const WORLD_SIZE := 128.0
const GRID_STEPS := 96
const HEIGHT_SCALE := 15.0

var terrain_noise := FastNoiseLite.new()
var player: CharacterBody3D

func _ready() -> void:
	_setup_environment()
	_setup_terrain()
	_setup_player()
	_setup_lighting()
	_setup_hud()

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

func _height_at(x: float, z: float) -> float:
	return terrain_noise.get_noise_2d(x, z) * HEIGHT_SCALE

func _setup_terrain() -> void:
	terrain_noise.seed = randi()
	terrain_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	terrain_noise.frequency = 0.012
	terrain_noise.fractal_octaves = 4
	terrain_noise.fractal_gain = 0.48
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var colors := PackedColorArray()
	for z in range(GRID_STEPS + 1):
		for x in range(GRID_STEPS + 1):
			var px := (float(x) / GRID_STEPS - 0.5) * WORLD_SIZE
			var pz := (float(z) / GRID_STEPS - 0.5) * WORLD_SIZE
			var h := _height_at(px, pz)
			vertices.append(Vector3(px, h, pz))
			var tint := clampf(0.38 + h * 0.012, 0.18, 0.68)
			colors.append(Color(0.28 + tint * 0.35, 0.32 + tint * 0.42, 0.20 + tint * 0.16))
	for z in range(GRID_STEPS):
		for x in range(GRID_STEPS):
			var a := z * (GRID_STEPS + 1) + x
			var b := a + 1
			var c := a + GRID_STEPS + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var terrain := MeshInstance3D.new()
	terrain.mesh = mesh
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	terrain.material_override = material
	add_child(terrain)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _setup_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, _height_at(0, 0) + 2.0, 0)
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

func _setup_hud() -> void:
	var hud := CanvasLayer.new()
	hud.set_script(load("res://scripts/mobile_hud.gd"))
	add_child(hud)
	hud.set("player", player)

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
