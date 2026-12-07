extends Node3D
## Lightweight procedural cloud layer made from one mobile-friendly MultiMesh.

var target: Node3D
var quality_level := "medium"
var cloud_multimesh: MultiMesh
var cloud_instance: MultiMeshInstance3D
var cloud_count := 10
var elapsed := 0.0
var daylight := 1.0
var weather := "clear"
var current_alpha := 0.0
var target_alpha := 0.42
var current_tint := Color(1.0, 1.0, 1.0, 1.0)
var target_tint := Color(1.0, 1.0, 1.0, 1.0)
const LOBES_PER_CLOUD := 4

func configure(follow_target: Node3D, quality: String) -> void:
	target = follow_target
	quality_level = quality
	_build_cloud_layer()

func set_quality_preset(preset: String) -> void:
	if preset not in ["low", "medium", "high"]:
		return
	quality_level = preset
	_build_cloud_layer()

func _build_cloud_layer() -> void:
	cloud_count = 6 if quality_level == "low" else (10 if quality_level == "medium" else 14)
	if is_instance_valid(cloud_instance):
		cloud_instance.queue_free()
	var sphere := SphereMesh.new()
	sphere.radial_segments = 8
	sphere.rings = 5
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.roughness = 1.0
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shadow_to_opacity = false
	sphere.material = material
	cloud_multimesh = MultiMesh.new()
	cloud_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	cloud_multimesh.use_colors = true
	cloud_multimesh.mesh = sphere
	cloud_multimesh.instance_count = cloud_count * LOBES_PER_CLOUD
	var rng := RandomNumberGenerator.new()
	rng.seed = 83471
	for cloud_index in range(cloud_count):
		var center := Vector3(rng.randf_range(-115.0, 115.0), rng.randf_range(0.0, 13.0), rng.randf_range(-115.0, 115.0))
		for lobe in range(LOBES_PER_CLOUD):
			var index := cloud_index * LOBES_PER_CLOUD + lobe
			var offset := Vector3(rng.randf_range(-7.0, 7.0), rng.randf_range(-0.8, 1.0), rng.randf_range(-3.5, 3.5))
			var scale := Vector3(rng.randf_range(5.0, 9.0), rng.randf_range(1.35, 2.15), rng.randf_range(3.5, 6.0))
			cloud_multimesh.set_instance_transform(index, Transform3D(Basis.from_scale(scale), center + offset))
			cloud_multimesh.set_instance_color(index, Color(1.0, 1.0, 1.0, 0.0))
	cloud_instance = MultiMeshInstance3D.new()
	cloud_instance.name = "ProceduralClouds"
	cloud_instance.multimesh = cloud_multimesh
	cloud_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality_level != "low" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud_instance)

func set_conditions(daylight_value: float, weather_value: String) -> void:
	daylight = clampf(daylight_value, 0.0, 1.0)
	weather = weather_value
	var night := 1.0 - daylight
	match weather:
		"overcast":
			target_alpha = 0.78
			target_tint = Color(0.73, 0.78, 0.86, 1.0).lerp(Color(0.38, 0.44, 0.55, 1.0), night)
		"rain":
			target_alpha = 0.9
			target_tint = Color(0.57, 0.65, 0.76, 1.0).lerp(Color(0.28, 0.34, 0.45, 1.0), night)
		_:
			target_alpha = 0.48
			target_tint = Color(1.0, 0.98, 0.92, 1.0).lerp(Color(0.48, 0.56, 0.72, 1.0), night)

func _process(delta: float) -> void:
	if not is_instance_valid(target) or not is_instance_valid(cloud_instance):
		return
	elapsed += delta
	var blend := 1.0 - exp(-delta * 0.8)
	current_alpha = lerpf(current_alpha, target_alpha, blend)
	current_tint = current_tint.lerp(target_tint, blend)
	cloud_instance.global_position = target.global_position + Vector3(sin(elapsed * 0.012) * 12.0, 38.0, cos(elapsed * 0.009) * 10.0)
	for index in range(cloud_multimesh.instance_count):
		var lobe_tint := current_tint
		lobe_tint.a = current_alpha
		cloud_multimesh.set_instance_color(index, lobe_tint)
