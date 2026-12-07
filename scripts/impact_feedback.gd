extends Node3D
## Lightweight, asset-free impact feedback for mobile devices.

const AUDIO_RATE := 22050
const AUDIO_DURATION := 0.16

func play_impact(world_position: Vector3, material_kind: String = "soil") -> void:
	_spawn_particles(world_position, material_kind)
	_play_impact_sound(world_position, material_kind)

func _material_color(material_kind: String) -> Color:
	match material_kind:
		"wood":
			return Color(0.62, 0.39, 0.19)
		"stone", "rock", "iron_ore", "gold_ore", "crystal", "coal":
			return Color(0.48, 0.49, 0.47)
		"sand":
			return Color(0.78, 0.68, 0.48)
		"clay", "soil":
			return Color(0.48, 0.31, 0.20)
		_:
			return Color(0.56, 0.48, 0.34)

func _spawn_particles(world_position: Vector3, material_kind: String) -> void:
	var particles := GPUParticles3D.new()
	particles.name = "ImpactParticles"
	particles.amount = 12
	particles.lifetime = 0.42
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.local_coords = false
	var process_material := ParticleProcessMaterial.new()
	process_material.direction = Vector3.UP
	process_material.spread = 58.0
	process_material.initial_velocity_min = 0.7
	process_material.initial_velocity_max = 2.6
	process_material.gravity = Vector3(0.0, -7.0, 0.0)
	process_material.scale_min = 0.045
	process_material.scale_max = 0.105
	process_material.color = _material_color(material_kind)
	particles.process_material = process_material
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.055
	particle_mesh.height = 0.11
	particle_mesh.radial_segments = 5
	particle_mesh.rings = 3
	particles.draw_pass_1 = particle_mesh
	add_child(particles)
	particles.global_position = world_position + Vector3(0.0, 0.08, 0.0)
	particles.finished.connect(particles.queue_free)
	particles.emitting = true

func _play_impact_sound(world_position: Vector3, material_kind: String) -> void:
	var frequency := 145.0
	match material_kind:
		"wood":
			frequency = 210.0
		"sand", "soil", "clay":
			frequency = 105.0
		"crystal":
			frequency = 620.0
		"iron_ore", "gold_ore", "coal", "stone", "rock":
			frequency = 175.0
	var sample_count := int(AUDIO_RATE * AUDIO_DURATION)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for index in range(sample_count):
		var time := float(index) / float(AUDIO_RATE)
		var envelope := exp(-time * 24.0) * minf(time * 90.0, 1.0)
		var fundamental := sin(TAU * frequency * time) * 0.68
		var overtone := sin(TAU * frequency * 2.37 * time) * 0.20
		var noise := rng.randf_range(-1.0, 1.0) * 0.12
		var sample := clampf((fundamental + overtone + noise) * envelope * 0.24, -1.0, 1.0)
		pcm.encode_s16(index * 2, int(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = AUDIO_RATE
	stream.stereo = false
	stream.data = pcm
	var audio := AudioStreamPlayer3D.new()
	audio.name = "ImpactSound"
	audio.stream = stream
	audio.unit_size = 4.0
	audio.max_distance = 16.0
	audio.volume_db = -9.0
	add_child(audio)
	audio.global_position = world_position
	audio.finished.connect(audio.queue_free)
	audio.play()
