extends Node3D
## Small emissive fireflies that drift near the player after dark.

var follow_target: Node3D
var quality := "medium"
var daylight := 1.0
var current_weather := "clear"
var elapsed := 0.0
var lights: Array[Dictionary] = []

const NIGHT_THRESHOLD := 0.22
const RAIN_HIDE_THRESHOLD := 0.0

func configure(target: Node3D, quality_preset: String) -> void:
	follow_target = target
	quality = quality_preset
	_build_fireflies()

func set_quality_preset(preset: String) -> void:
	if preset not in ["low", "medium", "high"]:
		return
	if quality == preset:
		return
	quality = preset
	_build_fireflies()

func set_conditions(day_value: float, weather_value: String) -> void:
	daylight = clampf(day_value, 0.0, 1.0)
	current_weather = weather_value

func _build_fireflies() -> void:
	for entry in lights:
		var glow: MeshInstance3D = entry.get("node") as MeshInstance3D
		if is_instance_valid(glow):
			glow.queue_free()
	lights.clear()
	var count := 5 if quality == "low" else (9 if quality == "medium" else 14)
	var rng := RandomNumberGenerator.new()
	rng.seed = 481516
	for index in range(count):
		var glow := MeshInstance3D.new()
		glow.name = "FireflyGlow"
		var sphere := SphereMesh.new()
		sphere.radius = 0.045 if quality == "low" else 0.055
		sphere.height = sphere.radius * 2.0
		glow.mesh = sphere
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.72, 1.0, 0.42)
		material.emission_enabled = true
		material.emission = Color(0.48, 1.0, 0.18)
		material.emission_energy_multiplier = 1.5
		glow.material_override = material
		add_child(glow)
		lights.append({
			"node": glow,
			"angle": rng.randf_range(0.0, TAU),
			"radius": rng.randf_range(4.0, 15.0),
			"height": rng.randf_range(0.45, 2.1),
			"speed": rng.randf_range(0.12, 0.34),
			"phase": rng.randf_range(0.0, TAU),
			"material": material
		})

func _process(delta: float) -> void:
	if not is_instance_valid(follow_target):
		return
	elapsed += delta
	var active := daylight < NIGHT_THRESHOLD and current_weather != "rain"
	for entry in lights:
		var glow: MeshInstance3D = entry.get("node") as MeshInstance3D
		if not is_instance_valid(glow):
			continue
		glow.visible = active
		if not active:
			continue
		var angle := float(entry.get("angle", 0.0)) + elapsed * float(entry.get("speed", 0.2))
		var radius := float(entry.get("radius", 8.0))
		var phase := float(entry.get("phase", 0.0))
		var center := follow_target.global_position
		glow.global_position = center + Vector3(
			cos(angle) * radius + sin(elapsed * 0.31 + phase) * 0.8,
			float(entry.get("height", 1.0)) + sin(elapsed * 0.8 + phase) * 0.35,
			sin(angle) * radius + cos(elapsed * 0.27 + phase) * 0.8
		)
		var pulse := 0.35 + (0.65 * (0.5 + 0.5 * sin(elapsed * 2.4 + phase)))
		var material := entry.get("material") as StandardMaterial3D
		if is_instance_valid(material):
			material.emission_energy_multiplier = 0.35 + pulse * 1.7
