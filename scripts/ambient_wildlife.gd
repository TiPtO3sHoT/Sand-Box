extends Node3D
## Lightweight distant bird flocks that add life to the sky without gameplay or save overhead.

var follow_target: Node3D
var birds: Array[Dictionary] = []
var daylight := 1.0
var current_weather := "clear"
var quality := "medium"
var elapsed := 0.0

const ORBIT_SPEED := 0.035
const DAYLIGHT_THRESHOLD := 0.10

func configure(target: Node3D, quality_preset: String) -> void:
	follow_target = target
	quality = quality_preset
	_build_flock()

func set_quality_preset(preset: String) -> void:
	quality = preset
	_build_flock()

func set_conditions(day_value: float, weather_value: String) -> void:
	daylight = clampf(day_value, 0.0, 1.0)
	current_weather = weather_value

func _build_flock() -> void:
	for entry in birds:
		var old_bird: Node3D = entry.get("root") as Node3D
		if is_instance_valid(old_bird):
			old_bird.queue_free()
	birds.clear()
	var count := 3 if quality == "low" else (5 if quality == "medium" else 7)
	for index in range(count):
		var bird := _make_bird()
		add_child(bird)
		var angle := TAU * float(index) / float(count)
		birds.append({
			"root": bird,
			"angle": angle,
			"radius": 25.0 + float((index * 13) % 17),
			"height": 17.0 + float((index * 7) % 9),
			"speed": ORBIT_SPEED * (0.72 + float(index % 4) * 0.12),
			"phase": float(index) * 1.7
		})

func _make_bird() -> Node3D:
	var root := Node3D.new()
	root.name = "DistantBird"
	var dark_material := StandardMaterial3D.new()
	dark_material.albedo_color = Color(0.075, 0.09, 0.11)
	dark_material.roughness = 0.92
	dark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.12
	body_mesh.height = 0.34
	body.mesh = body_mesh
	body.scale = Vector3(0.72, 0.65, 1.45)
	body.material_override = dark_material
	root.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.075
	head_mesh.height = 0.15
	head.mesh = head_mesh
	head.position = Vector3(0.0, 0.025, -0.19)
	head.material_override = dark_material
	root.add_child(head)
	var left_wing := _make_wing(dark_material)
	left_wing.position = Vector3(-0.075, 0.015, -0.015)
	root.add_child(left_wing)
	var right_wing := _make_wing(dark_material)
	right_wing.position = Vector3(0.075, 0.015, -0.015)
	root.add_child(right_wing)
	root.set_meta("left_wing", left_wing)
	root.set_meta("right_wing", right_wing)
	return root

func _make_wing(material: Material) -> Node3D:
	var pivot := Node3D.new()
	var mesh_instance := MeshInstance3D.new()
	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(0.52, 0.045, 0.20)
	mesh_instance.mesh = wing_mesh
	mesh_instance.position.x = 0.25
	mesh_instance.material_override = material
	pivot.add_child(mesh_instance)
	return pivot

func _process(delta: float) -> void:
	if not is_instance_valid(follow_target):
		return
	elapsed += delta
	var active := daylight > DAYLIGHT_THRESHOLD and current_weather != "rain"
	for entry in birds:
		var bird: Node3D = entry.get("root") as Node3D
		if not is_instance_valid(bird):
			continue
		bird.visible = active
		if not active:
			continue
		var angle := float(entry.get("angle", 0.0)) + elapsed * float(entry.get("speed", ORBIT_SPEED))
		var radius := float(entry.get("radius", 30.0))
		var phase := float(entry.get("phase", 0.0))
		var center := follow_target.global_position
		var next_position := center + Vector3(cos(angle) * radius, float(entry.get("height", 20.0)) + sin(elapsed * 0.7 + phase) * 1.1, sin(angle) * radius)
		bird.global_position = next_position
		var tangent := Vector3(-sin(angle), 0.0, cos(angle)).normalized()
		bird.look_at(next_position + tangent, Vector3.UP)
		var flap := sin(elapsed * 7.5 + phase) * 0.58
		var left_wing := bird.get_meta("left_wing") as Node3D
		var right_wing := bird.get_meta("right_wing") as Node3D
		if is_instance_valid(left_wing) and is_instance_valid(right_wing):
			left_wing.rotation.z = flap
			right_wing.rotation.z = -flap
