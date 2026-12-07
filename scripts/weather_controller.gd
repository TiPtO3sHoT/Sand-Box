extends Node3D
## Lightweight local weather effects designed for mobile hardware.

var target: Node3D
var environment: Environment
var sun: DirectionalLight3D
var quality_level := "medium"
var weather := "clear"
var rain_particles: GPUParticles3D
var target_fog_density := 0.0
var target_fog_color := Color(0.55, 0.61, 0.68)
var target_fog_begin := 28.0
var target_fog_end := 220.0

func configure(follow_target: Node3D, world_environment: Environment, sun_light: DirectionalLight3D, quality: String) -> void:
	target = follow_target
	environment = world_environment
	sun = sun_light
	quality_level = quality
	_build_rain_effect()
	set_weather("clear")

func set_quality_preset(preset: String) -> void:
	if preset not in ["low", "medium", "high"]:
		return
	quality_level = preset
	if is_instance_valid(rain_particles):
		rain_particles.amount = 110 if quality_level == "low" else (260 if quality_level == "medium" else 420)
	set_weather(weather)

func _build_rain_effect() -> void:
	rain_particles = GPUParticles3D.new()
	rain_particles.name = "RainParticles"
	rain_particles.amount = 110 if quality_level == "low" else (260 if quality_level == "medium" else 420)
	rain_particles.lifetime = 1.25
	rain_particles.explosiveness = 0.0
	rain_particles.emitting = false
	rain_particles.local_coords = true
	var process_material := ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process_material.emission_box_extents = Vector3(19.0, 7.0, 19.0)
	process_material.direction = Vector3(0.0, -1.0, 0.0)
	process_material.spread = 3.0
	process_material.initial_velocity_min = 17.0
	process_material.initial_velocity_max = 22.0
	process_material.gravity = Vector3(0.0, -9.8, 0.0)
	rain_particles.process_material = process_material
	var drop_mesh := QuadMesh.new()
	drop_mesh.size = Vector2(0.025, 0.42)
	var drop_material := StandardMaterial3D.new()
	drop_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_material.albedo_color = Color(0.62, 0.78, 0.94, 0.62)
	drop_material.no_depth_test = false
	drop_mesh.material = drop_material
	rain_particles.draw_pass_1 = drop_mesh
	add_child(rain_particles)

func set_weather(next_weather: String) -> bool:
	var normalized := next_weather.to_lower()
	if normalized not in ["clear", "overcast", "rain"]:
		return false
	weather = normalized
	match weather:
		"overcast":
			target_fog_color = Color(0.55, 0.61, 0.68)
			target_fog_density = 0.0038
			target_fog_begin = 24.0
			target_fog_end = 185.0 if quality_level == "low" else (230.0 if quality_level == "medium" else 285.0)
		"rain":
			target_fog_color = Color(0.43, 0.51, 0.61)
			target_fog_density = 0.0075
			target_fog_begin = 14.0
			target_fog_end = 105.0 if quality_level == "low" else (138.0 if quality_level == "medium" else 175.0)
		_:
			target_fog_color = Color(0.62, 0.70, 0.77)
			target_fog_density = 0.0
			target_fog_begin = 30.0
			target_fog_end = 260.0
	if is_instance_valid(environment):
		environment.fog_enabled = true
		environment.fog_aerial_perspective = 0.18
		environment.fog_sky_affect = 0.12
		environment.fog_depth_begin = target_fog_begin
		environment.fog_depth_end = target_fog_end
		environment.fog_depth_curve = 1.25
	if is_instance_valid(rain_particles):
		rain_particles.emitting = weather == "rain"
	return true

func get_weather() -> String:
	return weather

func apply_weather_lighting(daylight: float) -> void:
	if not is_instance_valid(sun) or not is_instance_valid(environment):
		return
	var base_sun := 0.025 + daylight * 1.35
	var base_ambient := 0.12 + daylight * 0.58
	match weather:
		"overcast":
			sun.light_energy = base_sun * 0.66
			sun.light_color = Color(0.66, 0.72, 0.80)
			environment.ambient_light_energy = base_ambient * 0.82
			environment.ambient_light_color = Color(0.48, 0.54, 0.64)
		"rain":
			sun.light_energy = base_sun * 0.48
			sun.light_color = Color(0.52, 0.61, 0.72)
			environment.ambient_light_energy = base_ambient * 0.68
			environment.ambient_light_color = Color(0.38, 0.46, 0.58)
		_:
			sun.light_energy = base_sun
			sun.light_color = Color(1.0, 0.72, 0.48).lerp(Color(1.0, 0.97, 0.88), daylight)
			environment.ambient_light_energy = base_ambient
			environment.ambient_light_color = Color(0.30, 0.34, 0.48).lerp(Color(0.88, 0.91, 1.0), daylight)

func _process(delta: float) -> void:
	if is_instance_valid(target):
		global_position = target.global_position + Vector3(0.0, 8.0, 0.0)
	if is_instance_valid(environment):
		var blend := 1.0 - exp(-delta * 0.65)
		environment.fog_density = lerpf(environment.fog_density, target_fog_density, blend)
		environment.fog_light_color = environment.fog_light_color.lerp(target_fog_color, blend)
		environment.fog_depth_begin = lerpf(environment.fog_depth_begin, target_fog_begin, blend)
		environment.fog_depth_end = lerpf(environment.fog_depth_end, target_fog_end, blend)
