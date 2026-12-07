extends Node
## Procedural, looping ambience generated locally; no external audio files or network use.

var player: AudioStreamPlayer
var quality := "medium"
var daylight := 1.0
var weather := "clear"
var sound_profile := ""
var elapsed := 0.0

const SAMPLE_RATE := 22050
const LOOP_SECONDS := 6
const FADE_SECONDS := 0.12

func configure(quality_preset: String) -> void:
	quality = quality_preset
	player = AudioStreamPlayer.new()
	player.name = "ForestAmbiencePlayer"
	player.volume_db = _quality_volume()
	add_child(player)
	_update_sound_profile(true)

func set_quality_preset(preset: String) -> void:
	if preset not in ["low", "medium", "high"]:
		return
	quality = preset
	if is_instance_valid(player):
		player.volume_db = _quality_volume()

func set_conditions(day_value: float, weather_value: String) -> void:
	daylight = clampf(day_value, 0.0, 1.0)
	weather = weather_value
	_update_sound_profile(false)

func _quality_volume() -> float:
	return -25.0 if quality == "low" else (-21.0 if quality == "medium" else -18.0)

func _update_sound_profile(force: bool) -> void:
	var time_band := "day" if daylight > 0.20 else "night"
	var next_profile := weather + "_" + time_band
	if not force and next_profile == sound_profile:
		return
	sound_profile = next_profile
	if not is_instance_valid(player):
		return
	var stream := _build_loop(weather, time_band)
	player.stream = stream
	player.play()

func _build_loop(weather_mode: String, time_band: String) -> AudioStreamWAV:
	var frames := SAMPLE_RATE * LOOP_SECONDS
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 781239
	var low_noise := 0.0
	var mid_noise := 0.0
	for i in range(frames):
		var t := float(i) / float(SAMPLE_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		low_noise = lerpf(low_noise, white, 0.012)
		mid_noise = lerpf(mid_noise, white, 0.085)
		var wind := low_noise * 0.42 + mid_noise * 0.12
		var sample := wind
		if weather_mode == "rain":
			sample += white * 0.13 + mid_noise * 0.10
		elif weather_mode == "overcast":
			sample += mid_noise * 0.07
		else:
			sample += mid_noise * 0.035
		if time_band == "day" and weather_mode != "rain":
			for chirp_index in range(3):
				var chirp_start := 0.55 + float(chirp_index) * 1.83
				var chirp_time := t - chirp_start
				if chirp_time >= 0.0 and chirp_time < 0.34:
					var envelope := sin(PI * chirp_time / 0.34)
					var frequency := 1850.0 + float(chirp_index) * 370.0 + 240.0 * sin(chirp_time * 18.0)
					sample += sin(TAU * frequency * chirp_time) * envelope * 0.055
		elif time_band == "night" and weather_mode != "rain":
			var night_phase := fposmod(t + 0.4, 2.7)
			if night_phase < 0.22:
				sample += sin(TAU * 2650.0 * night_phase) * sin(PI * night_phase / 0.22) * 0.018
		var fade := minf(1.0, minf(t / FADE_SECONDS, (float(LOOP_SECONDS) - t) / FADE_SECONDS))
		sample = clampf(sample * fade * 0.72, -0.92, 0.92)
		bytes.encode_s16(i * 2, int(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frames
	stream.data = bytes
	return stream
