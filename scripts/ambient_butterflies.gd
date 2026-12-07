extends Node3D
## Small daytime butterflies flutter around the player as ambient scenery.

var follow_target: Node3D
var quality := "medium"
var daylight := 1.0
var current_weather := "clear"
var elapsed := 0.0
var butterflies: Array[Dictionary] = []

const DAYLIGHT_THRESHOLD := 0.18

func configure(target: Node3D, quality_preset: String) -> void:
	follow_target = target
	quality = quality_preset
	_build_butterflies()

func set_quality_preset(preset: String) -> void:
	if preset not in ["low", "medium", "high"] or quality == preset:
		return
	quality = preset
	_build_butterflies()

func set_conditions(day_value: float, weather_value: String) -> void:
	daylight = clampf(day_value, 0.0, 1.0)
	current_weather = weather_value

func _build_butterflies() -> void:
	for entry in butterflies:
		var old_root := entry.get("root") as Node3D
		if is_instance_valid(old_root):
			old_root.queue_free()
	butterflies.clear()
	var count := 2 if quality == "low" else (4 if quality == "medium" else 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261207
	for index in range(count):
		var root := _make_butterfly(index)
		add_child(root)
		butterflies.append({
			"root": root,
			"angle": rng.randf_range(0.0, TAU),
			"radius": rng.randf_range(3.5, 9.0),
			"height": rng.randf_range(0.9, 2.8),
			"speed": rng.randf_range(0.16, 0.34),
			"phase": rng.randf_range(0.0, TAU),
			"wing_left": root.get_meta("wing_left"),
			"wing_right": root.get_meta("wing_right")
		})

func _make_butterfly(index: int) -> Node3D:
	var root := Node3D.new()
	root.name = "AmbientButterfly"
	var palettes := [
		[Color(0.95, 0.62, 0.28), Color(0.98, 0.84, 0.54)],
		[Color(0.48, 0.68, 0.92), Color(0.76, 0.86, 0.98)],
		[Color(0.76, 0.48, 0.82), Color(0.94, 0.72, 0.91)]
	]
	var palette: Array = palettes[index % palettes.size()]
	var wing_material := StandardMaterial3D.new()
	wing_material.albedo_color = palette[0]
	wing_material.roughness = 0.82
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.13, 0.11, 0.10)
	body_material.roughness = 0.9
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.035
	body_mesh.height = 0.22
	body.mesh = body_mesh
	body.material_override = body_material
	root.add_child(body)
	var left := _make_wing(wing_material, -1.0)
	left.position.x = -0.025
	root.add_child(left)
	var right := _make_wing(wing_material, 1.0)
	right.position.x = 0.025
	root.add_child(right)
	root.set_meta("wing_left", left)
	root.set_meta("wing_right", right)
	return root

func _make_wing(material: Material, side: float) -> Node3D:
	var pivot := Node3D.new()
	var mesh_instance := MeshInstance3D.new()
	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(0.22, 0.025, 0.20)
	mesh_instance.mesh = wing_mesh
	mesh_instance.position.x = side * 0.105
	mesh_instance.position.z = -0.015
	mesh_instance.material_override = material
	pivot.add_child(mesh_instance)
	return pivot

func _process(delta: float) -> void:
	if not is_instance_valid(follow_target):
		return
	elapsed += delta
	var active := daylight > DAYLIGHT_THRESHOLD and current_weather != "rain"
	for entry in butterflies:
		var root := entry.get("root") as Node3D
		if not is_instance_valid(root):
			continue
		root.visible = active
		if not active:
			continue
		var angle := float(entry.get("angle", 0.0)) + elapsed * float(entry.get("speed", 0.2))
		var phase := float(entry.get("phase", 0.0))
		var radius := float(entry.get("radius", 5.0))
		var center := follow_target.global_position
		var next_position := center + Vector3(
			cos(angle) * radius + sin(elapsed * 0.75 + phase) * 1.1,
			float(entry.get("height", 1.5)) + sin(elapsed * 1.6 + phase) * 0.55,
			sin(angle) * radius + cos(elapsed * 0.63 + phase) * 1.1
		)
		root.global_position = next_position
		var tangent := Vector3(-sin(angle), 0.0, cos(angle)).normalized()
		root.look_at(next_position + tangent, Vector3.UP)
		var flap := sin(elapsed * 12.0 + phase) * 0.72
		var left := entry.get("wing_left") as Node3D
		var right := entry.get("wing_right") as Node3D
		if is_instance_valid(left) and is_instance_valid(right):
			left.rotation.z = flap
			right.rotation.z = -flap
