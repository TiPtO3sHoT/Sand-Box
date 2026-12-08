extends Node3D

var player: CharacterBody3D
var world: Node3D
var ship_system: Node3D
var ship_external_camera: Camera3D
var ship_camera_active := false
var player_first_person := false
var ship_camera_yaw := 0.0
var ship_camera_pitch := 0.28
var ship_camera_distance := 112.0
var world_seed: int
var world_id := "default"
var world_name := "My First World"
var world_playstyle := "Explorer"
var terrain_mode := "legacy"
var voxel_streamer: Node3D
var planet_gravity: Node
const VOXEL_PLANET_CENTER := Vector3(0.0, -6000.0, 0.0)
var survival: Node
var impact_feedback: Node3D
var save_manager: Node
var loaded_world_data: Dictionary = {}
var map_markers: Array = []
var explored_cells: Array = []
var discovered_resources: Array = []
var discovered_landmarks: Array = []
var credits := 250
var active_contracts: Array = []
var completed_contract_ids: Array = []
const CONTRACT_BOARD := [
	{"id": "ore_survey_01", "title": "IRON FRONTIER", "description": "Deliver 5 Iron Ore to the ship cargo terminal.", "item": "iron_ore", "amount": 5, "reward": 450},
	{"id": "crystal_sample_02", "title": "CRYSTAL RESEARCH", "description": "Deliver 3 Crystal samples to the ship cargo terminal.", "item": "crystal", "amount": 3, "reward": 600},
	{"id": "copper_supply_03", "title": "COPPER SUPPLY RUN", "description": "Deliver 8 Copper Ore to the ship cargo terminal.", "item": "copper_ore", "amount": 8, "reward": 520},
	{"id": "planetary_survey_04", "title": "FRONTIER CARTOGRAPHY", "description": "Discover a new planetary landmark, then report to the ship cargo terminal.", "type": "survey", "amount": 1, "reward": 700},
	{"id": "orbital_relic_05", "title": "DEEP ORBIT RELIC", "description": "Recover 1 Ancient Artifact from planetary ruins and deliver it to the Frontier 01 exchange.", "item": "ancient_artifact", "amount": 1, "reward": 1200, "station_only": true}
]
var resource_scan_elapsed := 0.0
var landmark_scan_elapsed := 0.0
const RESOURCE_DISCOVERY_RADIUS := 24.0
const LANDMARK_DISCOVERY_RADIUS := 36.0
const RESOURCE_SCAN_INTERVAL := 1.0
const LANDMARK_SCAN_INTERVAL := 1.25
const MAX_DISCOVERED_RESOURCES := 2000
const MAX_DISCOVERED_LANDMARKS := 1000
const EXPLORE_CELL_SIZE := 16.0
var last_explored_cell := Vector2i(2147483647, 2147483647)
var world_environment: WorldEnvironment
var procedural_sky_material: ProceduralSkyMaterial
var sun_light: DirectionalLight3D
var weather_controller: Node3D
var ambient_wildlife: Node3D
var ambient_fireflies: Node3D
var ambient_butterflies: Node3D
var ambient_soundscape: Node
var ambient_clouds: Node3D
var saved_weather := "clear"
var day_clock := 0.25
const DAY_LENGTH_SECONDS := 720.0
var quality_level := "low"
var settings_config := ConfigFile.new()
var startup_diagnostics := ConfigFile.new()
var startup_status_label: Label

func _record_startup_stage(stage: String) -> void:
	startup_diagnostics.set_value("startup", "last_stage", stage)
	startup_diagnostics.set_value("startup", "timestamp", Time.get_datetime_string_from_system())
	var save_result := startup_diagnostics.save("user://terra_startup_diagnostics.cfg")
	if save_result != OK:
		push_warning("Terra could not save startup diagnostics.")
	if is_instance_valid(startup_status_label):
		startup_status_label.text = "Terra startup: " + stage

func _create_startup_diagnostic_overlay(previous_stage: String) -> void:
	var layer := CanvasLayer.new()
	layer.name = "StartupDiagnostics"
	layer.layer = 100
	startup_status_label = Label.new()
	startup_status_label.name = "StartupStatus"
	startup_status_label.position = Vector2(14.0, 14.0)
	startup_status_label.size = Vector2(900.0, 72.0)
	startup_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	startup_status_label.add_theme_font_size_override("font_size", 18)
	startup_status_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	startup_status_label.text = "Previous startup stopped at: " + previous_stage
	layer.add_child(startup_status_label)
	add_child(layer)


func _safe_saved_array(key: String, deep_copy: bool) -> Array:
	var value: Variant = loaded_world_data.get(key, [])
	if not value is Array:
		push_warning("Terra ignored invalid saved array: " + key)
		return []
	return value.duplicate(deep_copy)

func _ready() -> void:
	startup_diagnostics.load("user://terra_startup_diagnostics.cfg")
	var previous_stage := String(startup_diagnostics.get_value("startup", "last_stage", "No previous diagnostic"))
	_create_startup_diagnostic_overlay(previous_stage)
	_record_startup_stage("starting save manager")
	await get_tree().process_frame
	save_manager = Node.new()
	save_manager.name = "WorldSaveManager"
	var save_script := load("res://scripts/world_save_manager.gd")
	if save_script == null:
		_record_startup_stage("ERROR: save manager script missing")
		push_error("Terra could not load world_save_manager.gd")
		return
	save_manager.set_script(save_script)
	add_child(save_manager)
	_record_startup_stage("finding active world")
	await get_tree().process_frame
	world_id = String(save_manager.call("get_active_world_id"))
	if world_id.is_empty():
		# A missing or unwritable save must never prevent the base game from starting.
		# Use a fresh recovery ID so a damaged existing save is never overwritten.
		world_id = "recovery_%d" % int(Time.get_unix_time_from_system())
		loaded_world_data = {}
		push_warning("Terra is starting a fresh recovery world because no active save was available.")
		_record_startup_stage("no active save; starting recovery world")
	else:
		_record_startup_stage("reading saved world: " + world_id)
		await get_tree().process_frame
		loaded_world_data = save_manager.call("load_world_data", world_id)
		if not loaded_world_data is Dictionary or loaded_world_data.is_empty():
			# Keep the original save untouched and continue in a new world.
			push_warning("Terra could not read the selected save; starting a recovery world.")
			world_id = "recovery_%d" % int(Time.get_unix_time_from_system())
			loaded_world_data = {}
			_record_startup_stage("saved world unavailable; starting recovery world")
	_record_startup_stage("restoring saved world metadata")
	await get_tree().process_frame
	world_name = String(loaded_world_data.get("world_name", "My First World"))
	world_playstyle = String(loaded_world_data.get("playstyle", "Explorer"))
	terrain_mode = String(loaded_world_data.get("terrain_mode", "legacy"))
	map_markers = _safe_saved_array("map_markers", true)
	explored_cells = _safe_saved_array("explored_cells", false)
	discovered_resources = _safe_saved_array("discovered_resources", true)
	discovered_landmarks = _safe_saved_array("discovered_landmarks", true)
	var saved_economy: Variant = loaded_world_data.get("economy", {})
	if saved_economy is Dictionary:
		credits = maxi(0, int(saved_economy.get("credits", 250)))
		var saved_active: Variant = saved_economy.get("active_contracts", [])
		var saved_completed: Variant = saved_economy.get("completed_contract_ids", [])
		active_contracts = saved_active.duplicate(true) if saved_active is Array else []
		completed_contract_ids = saved_completed.duplicate(true) if saved_completed is Array else []
	saved_weather = String(loaded_world_data.get("weather", "clear"))
	day_clock = clampf(float(loaded_world_data.get("day_clock", 0.25)), 0.0, 0.999999)
	world_seed = int(loaded_world_data.get("world_seed", randi()))
	# Android starts with the low-cost preset until the player explicitly chooses a graphics level.
	var is_mobile_device := OS.has_feature("mobile") or OS.has_feature("android")
	if not is_mobile_device:
		quality_level = "medium"
	if settings_config.load("user://terra_settings.cfg") == OK:
		var saved_quality := String(settings_config.get_value("graphics", "quality", quality_level))
		var mobile_quality_configured := bool(settings_config.get_value("graphics", "mobile_quality_configured", false))
		if not is_mobile_device or mobile_quality_configured:
			quality_level = saved_quality
	_record_startup_stage("creating environment")
	_setup_environment()
	await get_tree().process_frame
	_record_startup_stage("creating player")
	_setup_impact_feedback()
	_setup_player()
	await get_tree().process_frame
	_record_startup_stage("generating terrain and loading saved objects")
	_setup_world()
	await get_tree().process_frame
	_record_startup_stage("building spacecraft")
	_setup_ship()
	await get_tree().process_frame
	_record_startup_stage("setting up lighting and weather")
	_setup_lighting()
	_setup_weather()
	await get_tree().process_frame
	_record_startup_stage("loading wildlife and atmosphere")
	_setup_ambient_wildlife()
	_setup_ambient_fireflies()
	_setup_ambient_butterflies()
	_setup_ambient_soundscape()
	_setup_ambient_clouds()
	await get_tree().process_frame
	_record_startup_stage("creating interface")
	_setup_hud()
	_restore_player_state()
	_record_startup_stage("complete")
	print("Terra world: ", world_name, " (", world_seed, ")")

func _setup_environment() -> void:
	world_environment = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	procedural_sky_material = ProceduralSkyMaterial.new()
	var sky_mat := procedural_sky_material
	sky_mat.sky_top_color = Color(0.16, 0.32, 0.52)
	sky_mat.sky_horizon_color = Color(0.72, 0.82, 0.88)
	sky_mat.ground_bottom_color = Color(0.12, 0.15, 0.12)
	sky_mat.ground_horizon_color = Color(0.55, 0.62, 0.52)
	sky.sky_material = sky_mat
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	world_environment.environment = env
	add_child(world_environment)


func _setup_ship() -> void:
	ship_system = Node3D.new()
	ship_system.name = "ShipSystem"
	ship_system.set_script(load("res://scripts/ship_system.gd"))
	add_child(ship_system)
	ship_system.call("configure", player, world)
	ship_external_camera = Camera3D.new()
	ship_external_camera.name = "ShipExternalCamera"
	ship_external_camera.fov = 58.0
	ship_external_camera.near = 0.2
	ship_external_camera.far = 200000.0
	ship_external_camera.current = false
	add_child(ship_external_camera)

func _setup_lighting() -> void:
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(0.0, -32.0, 0.0)
	sun_light.light_energy = 1.25
	sun_light.shadow_enabled = quality_level != "low"
	sun_light.directional_shadow_max_distance = 140.0 if quality_level == "high" else 105.0
	sun_light.shadow_bias = 0.08
	sun_light.shadow_normal_bias = 1.5
	sun_light.light_angular_distance = 0.0 if quality_level == "low" else (0.35 if quality_level == "medium" else 0.55)
	add_child(sun_light)

func _setup_impact_feedback() -> void:
	impact_feedback = Node3D.new()
	impact_feedback.name = "ImpactFeedback"
	impact_feedback.set_script(load("res://scripts/impact_feedback.gd"))
	add_child(impact_feedback)

func _setup_weather() -> void:
	weather_controller = Node3D.new()
	weather_controller.name = "WeatherController"
	weather_controller.set_script(load("res://scripts/weather_controller.gd"))
	add_child(weather_controller)
	weather_controller.call("configure", player, world_environment.environment, sun_light, quality_level, procedural_sky_material)
	weather_controller.call("set_weather", saved_weather)

func _setup_ambient_wildlife() -> void:
	ambient_wildlife = Node3D.new()
	ambient_wildlife.name = "AmbientWildlife"
	ambient_wildlife.set_script(load("res://scripts/ambient_wildlife.gd"))
	add_child(ambient_wildlife)
	ambient_wildlife.call("configure", player, quality_level)

func _setup_ambient_fireflies() -> void:
	ambient_fireflies = Node3D.new()
	ambient_fireflies.name = "AmbientFireflies"
	ambient_fireflies.set_script(load("res://scripts/ambient_fireflies.gd"))
	add_child(ambient_fireflies)
	ambient_fireflies.call("configure", player, quality_level)

func _setup_ambient_butterflies() -> void:
	ambient_butterflies = Node3D.new()
	ambient_butterflies.name = "AmbientButterflies"
	ambient_butterflies.set_script(load("res://scripts/ambient_butterflies.gd"))
	add_child(ambient_butterflies)
	ambient_butterflies.call("configure", player, quality_level)

func _setup_ambient_clouds() -> void:
	ambient_clouds = Node3D.new()
	ambient_clouds.name = "AmbientClouds"
	ambient_clouds.set_script(load("res://scripts/ambient_clouds.gd"))
	add_child(ambient_clouds)
	ambient_clouds.call("configure", player, quality_level)
	ambient_clouds.call("set_conditions", maxf(sin(day_clock * TAU), 0.0), saved_weather)

func _setup_ambient_soundscape() -> void:
	ambient_soundscape = Node.new()
	ambient_soundscape.name = "AmbientSoundscape"
	ambient_soundscape.set_script(load("res://scripts/ambient_soundscape.gd"))
	add_child(ambient_soundscape)
	ambient_soundscape.call("configure", quality_level)

func _setup_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	player.add_child(collision)
	var visual := Node3D.new()
	visual.name = "AstronautVisual"
	var astronaut_script := load("res://scripts/terra_astronaut_visual.gd")
	if astronaut_script == null:
		push_error("Terra astronaut visual script could not be loaded.")
	else:
		visual.set_script(astronaut_script)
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
	world.call("set_quality_preset", quality_level)
	if terrain_mode == "voxel":
		voxel_streamer = Node3D.new()
		voxel_streamer.name = "VoxelPlanetStreamer"
		voxel_streamer.set_script(load("res://scripts/terra_voxel_streamer.gd"))
		voxel_streamer.position = VOXEL_PLANET_CENTER
		add_child(voxel_streamer)
		var stream_radius := 1
		var max_chunks := 27
		if not bool(voxel_streamer.call("configure", player, world_seed, 6000.0, 16, 2.0, stream_radius, max_chunks)):
			_record_startup_stage("ERROR: voxel planet streamer configuration failed")
			push_error("Terra could not initialize the voxel planet streamer.")
			return
		world.call("set_voxel_planet_mode", true, voxel_streamer, VOXEL_PLANET_CENTER)
		planet_gravity = Node.new()
		planet_gravity.name = "PlanetGravity"
		planet_gravity.set_script(load("res://scripts/terra_planet_gravity.gd"))
		player.add_child(planet_gravity)
		planet_gravity.call("configure", player, VOXEL_PLANET_CENTER, 9.8)
	world.call("configure", player, world_seed, loaded_world_data.get("harvested_objects", []), loaded_world_data.get("paint_deltas", []), loaded_world_data.get("placed_objects", []))
	survival.call("configure_world", world)
	world.call("restore_terrain_deltas", loaded_world_data.get("terrain_deltas", []))
	if is_instance_valid(voxel_streamer):
		var saved_voxel_edits: Variant = loaded_world_data.get("voxel_chunk_edits", [])
		if saved_voxel_edits is Array and not bool(voxel_streamer.call("restore_chunk_save_data", saved_voxel_edits)):
			push_warning("Terra ignored invalid voxel chunk edits; the original save remains untouched.")
	var saved_inventory: Variant = loaded_world_data.get("inventory", {})
	if saved_inventory is Dictionary:
		survival.call("restore_inventory", saved_inventory)
	var saved_storage: Variant = loaded_world_data.get("storage", {})
	if saved_storage is Dictionary:
		survival.call("restore_storage", saved_storage)
	player.position = Vector3(0, world.call("get_height_at", 0.0, 0.0) + 2.0, 0)

func _restore_player_state() -> void:
	# Existing worlds are migrated into the ship once, then preserve the player's later location.
	if is_instance_valid(ship_system) and bool(ship_system.get("intro_pending")):
		ship_system.call("complete_intro_spawn")
		return
	var saved_position: Variant = loaded_world_data.get("player_position", [])
	if saved_position is Array and saved_position.size() == 3:
		player.position = Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))

func _setup_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "MobileHUD"
	hud.set_script(load("res://scripts/mobile_hud.gd"))
	hud.set("player", player)
	hud.set("survival", survival)
	hud.set("main_node", self)
	add_child(hud)

func set_graphics_quality(preset: String) -> bool:
	var normalized := preset.to_lower()
	if normalized not in ["low", "medium", "high"]:
		return false
	quality_level = normalized
	settings_config.set_value("graphics", "quality", quality_level)
	if OS.has_feature("mobile") or OS.has_feature("android"):
		settings_config.set_value("graphics", "mobile_quality_configured", true)
	if settings_config.save("user://terra_settings.cfg") != OK:
		push_warning("Terra graphics setting could not be saved.")
	if is_instance_valid(world):
		world.call("set_quality_preset", quality_level)
	if is_instance_valid(weather_controller):
		weather_controller.call("set_quality_preset", quality_level)
	if is_instance_valid(ambient_wildlife):
		ambient_wildlife.call("set_quality_preset", quality_level)
	if is_instance_valid(ambient_fireflies):
		ambient_fireflies.call("set_quality_preset", quality_level)
	if is_instance_valid(ambient_butterflies):
		ambient_butterflies.call("set_quality_preset", quality_level)
	if is_instance_valid(ambient_soundscape):
		ambient_soundscape.call("set_quality_preset", quality_level)
	if is_instance_valid(ambient_clouds):
		ambient_clouds.call("set_quality_preset", quality_level)
	if is_instance_valid(sun_light):
		sun_light.shadow_enabled = quality_level != "low"
		sun_light.directional_shadow_max_distance = 140.0 if quality_level == "high" else 105.0
		sun_light.light_angular_distance = 0.0 if quality_level == "low" else (0.35 if quality_level == "medium" else 0.55)
	return true

func save_world() -> bool:
	if not is_instance_valid(save_manager) or not is_instance_valid(player) or not is_instance_valid(world) or not is_instance_valid(survival):
		return false
	if is_instance_valid(ship_system):
		ship_system.call("save_ship")
	var saved := bool(save_manager.call(
		"save_world_data",
		world_id,
		world_name,
		world_seed,
		player.global_position,
		world.call("get_terrain_save_data"),
		survival.get("inventory"),
		world.call("get_harvested_save_data"),
		world.call("get_paint_save_data"),
		world.call("get_placed_objects_save_data"),
		map_markers,
		explored_cells,
		discovered_resources,
		discovered_landmarks,
		saved_weather,
		day_clock,
		survival.get("storage"),
		world_playstyle,
		voxel_streamer.call("get_chunk_save_data") if is_instance_valid(voxel_streamer) else [],
		terrain_mode,
		{"credits": credits, "active_contracts": active_contracts, "completed_contract_ids": completed_contract_ids}
	))
	if saved:
		print("Terra world saved: ", world_name)
	else:
		push_warning("Terra world save failed.")
	return saved

func _update_exploration_memory() -> void:
	if not is_instance_valid(player):
		return
	var cell := Vector2i(floori(player.global_position.x / EXPLORE_CELL_SIZE), floori(player.global_position.z / EXPLORE_CELL_SIZE))
	if cell == last_explored_cell:
		return
	last_explored_cell = cell
	var key := "%d:%d" % [cell.x, cell.y]
	if not explored_cells.has(key):
		explored_cells.append(key)
		# Save a bounded discovery set to protect mobile save size.
		if explored_cells.size() > 12000:
			explored_cells.pop_front()

func set_world_weather(next_weather: String) -> bool:
	var normalized := next_weather.to_lower()
	if normalized not in ["clear", "overcast", "rain"] or not is_instance_valid(weather_controller):
		return false
	if not bool(weather_controller.call("set_weather", normalized)):
		return false
	saved_weather = normalized
	return save_world()

func get_world_weather() -> String:
	return saved_weather

func get_day_clock() -> float:
	return day_clock

func get_explored_cells() -> Array:
	return explored_cells

func get_discovered_resources() -> Array:
	var active: Array = []
	for resource in discovered_resources:
		if not resource is Dictionary:
			continue
		var object_id := String(resource.get("id", ""))
		if object_id.is_empty() or not is_instance_valid(world) or not bool(world.call("is_object_depleted", object_id)):
			active.append(resource)
	return active

func get_discovered_landmarks() -> Array:
	return discovered_landmarks.duplicate(true)

func _update_landmark_discoveries() -> void:
	if not is_instance_valid(player) or not is_instance_valid(world):
		return
	landmark_scan_elapsed += get_process_delta_time()
	if landmark_scan_elapsed < LANDMARK_SCAN_INTERVAL:
		return
	landmark_scan_elapsed = 0.0
	var known: Dictionary = {}
	for entry in discovered_landmarks:
		if entry is Dictionary:
			known[String(entry.get("id", ""))] = true
	var changed := false
	for entry in world.call("get_landmarks_near", player.global_position, LANDMARK_DISCOVERY_RADIUS):
		if not entry is Dictionary:
			continue
		var landmark_id := String(entry.get("id", ""))
		if landmark_id.is_empty() or known.has(landmark_id):
			continue
		discovered_landmarks.append(entry.duplicate(true))
		known[landmark_id] = true
		if discovered_landmarks.size() > MAX_DISCOVERED_LANDMARKS:
			discovered_landmarks.pop_front()
		changed = true
	if changed:
		save_world()

func _update_resource_discoveries() -> void:
	if not is_instance_valid(player) or not is_instance_valid(world):
		return
	resource_scan_elapsed += get_process_delta_time()
	if resource_scan_elapsed < RESOURCE_SCAN_INTERVAL:
		return
	resource_scan_elapsed = 0.0
	var known: Dictionary = {}
	var changed := false
	for entry in discovered_resources:
		if entry is Dictionary:
			known[String(entry.get("id", ""))] = true
	for entry in world.call("get_resource_nodes_near", player.global_position, RESOURCE_DISCOVERY_RADIUS):
		if not entry is Dictionary:
			continue
		var object_id := String(entry.get("id", ""))
		if object_id.is_empty() or known.has(object_id):
			continue
		discovered_resources.append(entry.duplicate(true))
		known[object_id] = true
		if discovered_resources.size() > MAX_DISCOVERED_RESOURCES:
			discovered_resources.pop_front()
		changed = true
	if changed:
		save_world()

func get_contract_board() -> Array:
	var board: Array = []
	for contract in CONTRACT_BOARD:
		var entry: Dictionary = contract.duplicate(true)
		entry["active"] = _is_contract_active(String(entry.get("id", "")))
		entry["completed"] = completed_contract_ids.has(String(entry.get("id", "")))
		entry["available"] = not bool(entry.get("station_only", false)) or (is_instance_valid(ship_system) and bool(ship_system.call("is_player_at_orbital_service", "missions")))
		board.append(entry)
	return board

func _is_contract_active(contract_id: String) -> bool:
	for contract in active_contracts:
		if contract is Dictionary and String(contract.get("id", "")) == contract_id:
			return true
	return false

func accept_contract(contract_id: String) -> bool:
	if _is_contract_active(contract_id) or completed_contract_ids.has(contract_id):
		return false
	for contract in CONTRACT_BOARD:
		if String(contract.get("id", "")) != contract_id:
			continue
		if bool(contract.get("station_only", false)) and (not is_instance_valid(ship_system) or not bool(ship_system.call("is_player_at_orbital_service", "missions"))):
			return false
		var accepted_contract: Dictionary = contract.duplicate(true)
		if String(accepted_contract.get("type", "delivery")) == "survey":
			accepted_contract["starting_discoveries"] = discovered_landmarks.size()
		active_contracts.append(accepted_contract)
		if save_world():
			return true
		active_contracts.pop_back()
		return false
	return false

func deliver_contract(contract_id: String) -> bool:
	if not is_instance_valid(ship_system) or not bool(ship_system.call("can_access_cargo_terminal")):
		return false
	for index in range(active_contracts.size()):
		var contract: Dictionary = active_contracts[index]
		if String(contract.get("id", "")) != contract_id:
			continue
		var is_survey := String(contract.get("type", "delivery")) == "survey"
		var item_id := String(contract.get("item", ""))
		var amount := int(contract.get("amount", 0))
		var manifest: Dictionary = ship_system.call("get_cargo_manifest")
		if is_survey:
			if discovered_landmarks.size() <= int(contract.get("starting_discoveries", 0)):
				return false
		elif amount < 1 or int(manifest.get(item_id, 0)) < amount:
			return false
		var old_manifest := manifest.duplicate(true)
		var old_credits := credits
		if not is_survey:
			manifest[item_id] = int(manifest[item_id]) - amount
			if int(manifest[item_id]) <= 0:
				manifest.erase(item_id)
			ship_system.set("ship_cargo", manifest)
		credits += int(contract.get("reward", 0))
		active_contracts.remove_at(index)
		completed_contract_ids.append(contract_id)
		ship_system.call("save_ship")
		if save_world():
			return true
		credits = old_credits
		completed_contract_ids.erase(contract_id)
		active_contracts.insert(index, contract)
		ship_system.set("ship_cargo", old_manifest)
		ship_system.call("save_ship")
		return false
	return false

func get_cargo_market_price(item_id: String) -> int:
	var prices := {"wood": 4, "stone": 3, "sand": 2, "clay": 3, "soil": 1, "iron_ore": 18, "coal": 8, "gold_ore": 45, "crystal": 55, "copper_ore": 14, "sea_glass": 22, "pearl": 65, "abyssal_crystal": 90, "glow_kelp": 12, "ancient_artifact": 180, "wood_plank": 9, "stone_brick": 7}
	return int(prices.get(item_id, 0))

func buy_cargo(item_id: String, amount: int) -> int:
	if not is_instance_valid(ship_system) or not bool(ship_system.call("can_access_cargo_terminal")) or amount < 1:
		return 0
	var unit_price := get_cargo_market_price(item_id)
	var item_mass := float(ship_system.call("get_cargo_item_mass_kg", item_id))
	if unit_price <= 0 or item_mass <= 0.0:
		return 0
	var total_cost := unit_price * amount
	if credits < total_cost:
		return 0
	var capacity_kg := float(ship_system.get("cargo_capacity_tonnes")) * 1000.0
	var current_mass := float(ship_system.call("get_cargo_mass_kg"))
	if current_mass + item_mass * amount > capacity_kg:
		return 0
	var manifest: Dictionary = ship_system.call("get_cargo_manifest")
	var previous_manifest := manifest.duplicate(true)
	manifest[item_id] = int(manifest.get(item_id, 0)) + amount
	ship_system.set("ship_cargo", manifest)
	credits -= total_cost
	ship_system.call("save_ship")
	if not save_world():
		credits += total_cost
		ship_system.set("ship_cargo", previous_manifest)
		ship_system.call("save_ship")
		return 0
	return total_cost

func sell_cargo(item_id: String, amount: int) -> int:
	if not is_instance_valid(ship_system) or not bool(ship_system.call("can_access_cargo_terminal")) or amount < 1:
		return 0
	var unit_price := get_cargo_market_price(item_id)
	if unit_price <= 0:
		return 0
	var manifest: Dictionary = ship_system.call("get_cargo_manifest")
	if int(manifest.get(item_id, 0)) < amount:
		return 0
	manifest[item_id] = int(manifest[item_id]) - amount
	if int(manifest[item_id]) <= 0:
		manifest.erase(item_id)
	ship_system.set("ship_cargo", manifest)
	var payout := unit_price * amount
	credits += payout
	ship_system.call("save_ship")
	if not save_world():
		credits -= payout
		manifest[item_id] = int(manifest.get(item_id, 0)) + amount
		ship_system.set("ship_cargo", manifest)
		ship_system.call("save_ship")
		return 0
	return payout

func purchase_ship_fuel(amount_kg: float) -> bool:
	if not is_instance_valid(ship_system) or not bool(ship_system.call("can_access_engineering_terminal")):
		return false
	var requested := minf(maxf(amount_kg, 0.0), maxf(750000.0 - float(ship_system.get("fuel_kg")), 0.0))
	var cost := ceili(requested / 1000.0)
	if requested <= 0.0 or credits < cost:
		return false
	var accepted := float(ship_system.call("apply_fuel_service", requested))
	if accepted <= 0.0:
		return false
	var actual_cost := ceili(accepted / 1000.0)
	if credits < actual_cost:
		ship_system.set("fuel_kg", float(ship_system.get("fuel_kg")) - accepted)
		ship_system.call("save_ship")
		return false
	credits -= actual_cost
	if not save_world():
		credits += actual_cost
		ship_system.set("fuel_kg", float(ship_system.get("fuel_kg")) - accepted)
		ship_system.call("save_ship")
		return false
	return true

func purchase_hull_repair(amount_percent: float) -> bool:
	if not is_instance_valid(ship_system) or not bool(ship_system.call("can_access_engineering_terminal")):
		return false
	var requested := minf(maxf(amount_percent, 0.0), maxf(100.0 - float(ship_system.get("hull_integrity")), 0.0))
	var cost := ceili(requested * 5.0)
	if requested <= 0.0 or credits < cost:
		return false
	var repaired := float(ship_system.call("apply_hull_repair", requested))
	if repaired <= 0.0:
		return false
	var actual_cost := ceili(repaired * 5.0)
	if credits < actual_cost:
		ship_system.set("hull_integrity", float(ship_system.get("hull_integrity")) - repaired)
		ship_system.call("save_ship")
		return false
	credits -= actual_cost
	if not save_world():
		credits += actual_cost
		ship_system.set("hull_integrity", float(ship_system.get("hull_integrity")) - repaired)
		ship_system.call("save_ship")
		return false
	return true

func scan_planetary_surface(radius: float = 180.0) -> String:
	if not is_instance_valid(player) or not is_instance_valid(world):
		return "PLANETARY SURVEY\nScanner unavailable: planetary systems are offline."
	var scan_radius := clampf(radius, 24.0, 5000.0)
	var known_resources: Dictionary = {}
	for entry in discovered_resources:
		if entry is Dictionary:
			known_resources[String(entry.get("id", ""))] = true
	var resource_counts: Dictionary = {}
	var resource_total := 0
	var changed := false
	for entry in world.call("get_resource_nodes_near", player.global_position, scan_radius):
		if not entry is Dictionary:
			continue
		var object_id := String(entry.get("id", ""))
		if object_id.is_empty() or bool(world.call("is_object_depleted", object_id)):
			continue
		var resource_type := String(entry.get("type", "unknown"))
		resource_counts[resource_type] = int(resource_counts.get(resource_type, 0)) + 1
		resource_total += 1
		if not known_resources.has(object_id):
			discovered_resources.append(entry.duplicate(true))
			known_resources[object_id] = true
			changed = true
	var known_landmarks: Dictionary = {}
	for entry in discovered_landmarks:
		if entry is Dictionary:
			known_landmarks[String(entry.get("id", ""))] = true
	var landmark_total := 0
	var new_landmarks := 0
	for entry in world.call("get_landmarks_near", player.global_position, scan_radius):
		if not entry is Dictionary:
			continue
		var landmark_id := String(entry.get("id", ""))
		if landmark_id.is_empty():
			continue
		landmark_total += 1
		if not known_landmarks.has(landmark_id):
			discovered_landmarks.append(entry.duplicate(true))
			known_landmarks[landmark_id] = true
			new_landmarks += 1
			changed = true
	if changed:
		save_world()
	var lines: Array[String] = [
		"PLANETARY SURVEY  •  RADIUS %.0f m" % scan_radius,
		"RESOURCE DEPOSITS: %d  •  LANDMARKS: %d  •  NEW LANDMARKS: %d" % [resource_total, landmark_total, new_landmarks]
	]
	var resource_types: Array = resource_counts.keys()
	resource_types.sort()
	for resource_type in resource_types:
		lines.append("%s  ×%d" % [String(resource_type).replace("_", " ").to_upper(), int(resource_counts[resource_type])])
	if resource_total == 0:
		lines.append("No active deposits detected in the loaded survey radius.")
	if landmark_total == 0:
		lines.append("No landmarks detected in the loaded survey radius.")
	return "\n".join(lines)

func add_map_marker(marker_name: String) -> bool:
	var clean_name := marker_name.strip_edges()
	if clean_name.is_empty() or map_markers.size() >= 20 or not is_instance_valid(player):
		return false
	map_markers.append({
		"name": clean_name.substr(0, 28),
		"x": snappedf(player.global_position.x, 1.0),
		"z": snappedf(player.global_position.z, 1.0)
	})
	save_world()
	return true

func add_map_marker_at_position(marker_name: String, world_x: float, world_z: float) -> bool:
	var clean_name := marker_name.strip_edges()
	if clean_name.is_empty() or map_markers.size() >= 20:
		return false
	map_markers.append({
		"name": clean_name.substr(0, 28),
		"x": snappedf(world_x, 1.0),
		"z": snappedf(world_z, 1.0)
	})
	save_world()
	return true

func remove_map_marker(marker_index: int) -> bool:
	if marker_index < 0 or marker_index >= map_markers.size():
		return false
	map_markers.remove_at(marker_index)
	save_world()
	return true

func get_nearest_waypoint() -> Dictionary:
	if not is_instance_valid(player) or map_markers.is_empty():
		return {}
	var nearest: Dictionary = {}
	var nearest_distance := INF
	for marker in map_markers:
		if not marker is Dictionary:
			continue
		var dx := float(marker.get("x", 0.0)) - player.global_position.x
		var dz := float(marker.get("z", 0.0)) - player.global_position.z
		var distance := Vector2(dx, dz).length()
		if distance < nearest_distance:
			nearest_distance = distance
			var bearing := fposmod(rad_to_deg(atan2(dx, -dz)), 360.0)
			nearest = marker.duplicate(true)
			nearest["distance"] = distance
			nearest["bearing"] = bearing
			nearest["direction"] = _compass_direction(bearing)
	return nearest

func _compass_direction(bearing: float) -> String:
	var directions := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	return directions[int(floorf(fposmod(bearing + 22.5, 360.0) / 45.0)) % directions.size()]

func get_world_library() -> Array:
	return save_manager.call("list_worlds")

func create_new_world(new_name: String) -> bool:
	save_world()
	var new_id := String(save_manager.call("create_world", new_name))
	if new_id.is_empty():
		return false
	return bool(save_manager.call("set_active_world", new_id)) and _reload_game()

func switch_world(selected_id: String) -> bool:
	if selected_id == world_id:
		return true
	save_world()
	if not bool(save_manager.call("set_active_world", selected_id)):
		return false
	return _reload_game()

func rename_world(selected_id: String, new_name: String) -> bool:
	var renamed := bool(save_manager.call("rename_world", selected_id, new_name))
	if renamed and selected_id == world_id:
		world_name = new_name.strip_edges()
		var hud := get_node_or_null("MobileHUD")
		if hud and hud.has_method("set_world_title"):
			hud.call("set_world_title", world_name)
	return renamed

func delete_world(selected_id: String) -> bool:
	if get_world_library().size() <= 1:
		return false
	var deleting_active := selected_id == world_id
	if deleting_active:
		save_world()
	var deleted := bool(save_manager.call("delete_world", selected_id))
	if deleted and deleting_active:
		return _reload_game()
	return deleted

func _reload_game() -> bool:
	get_tree().reload_current_scene()
	return true

func apply_creation_tool(tool_name: String) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(world):
		return false
	var camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if camera == null:
		return false
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_transform.basis.z * 18.0)
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var collider := hit.get("collider") as Node
	if collider == null or not collider.has_meta("terrain_chunk"):
		return false
	var point: Vector3 = hit.get("position")
	if tool_name == "foundation" or tool_name == "wall" or tool_name == "pillar":
		return bool(world.call("place_build_piece", point, tool_name))
	if tool_name == "paint":
		var paint_result: Dictionary = world.call("paint_at", point, Color(0.24, 0.42, 0.22), 3.4)
		if survival:
			survival.inventory_changed.emit(survival.get("inventory"), String(paint_result.get("message", "Paint ready.")))
		return bool(paint_result.get("ok", false))
	var result: Dictionary = world.call("edit_terrain_at", point, tool_name, 3.4, 0.72)
	if bool(result.get("ok", false)) and is_instance_valid(impact_feedback):
		impact_feedback.call("play_impact", point, "rock")
	if survival:
		survival.inventory_changed.emit(survival.get("inventory"), String(result.get("message", "Creation tool ready.")))
	return bool(result.get("ok", false))

func undo_creation_edit() -> bool:
	return bool(world.call("undo_edit")) if is_instance_valid(world) else false

func redo_creation_edit() -> bool:
	return bool(world.call("redo_edit")) if is_instance_valid(world) else false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_world()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			_toggle_camera()
		elif event.keycode == KEY_F5:
			save_world()
	elif ship_camera_active and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		ship_camera_yaw -= event.relative.x * 0.006
		ship_camera_pitch = clampf(ship_camera_pitch + event.relative.y * 0.004, -0.05, 1.05)
	elif ship_camera_active and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			ship_camera_distance = maxf(78.0, ship_camera_distance - 8.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			ship_camera_distance = minf(260.0, ship_camera_distance + 8.0)
	elif ship_camera_active and event is InputEventScreenDrag:
		ship_camera_yaw -= event.relative.x * 0.004
		ship_camera_pitch = clampf(ship_camera_pitch + event.relative.y * 0.003, -0.05, 1.05)

func _toggle_camera() -> void:
	var player_camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if not player_first_person and not ship_camera_active:
		player_first_person = true
		if is_instance_valid(player_camera):
			player_camera.position = Vector3(0.0, 1.78, -0.43)
			player_camera.rotation = Vector3.ZERO
			player_camera.fov = 82.0
			player_camera.current = true
	elif player_first_person:
		player_first_person = false
		ship_camera_active = true
		if is_instance_valid(player_camera):
			player_camera.current = false
		if is_instance_valid(ship_external_camera):
			ship_external_camera.current = true
			_update_ship_external_camera()
	else:
		ship_camera_active = false
		if is_instance_valid(ship_external_camera):
			ship_external_camera.current = false
		if is_instance_valid(player_camera):
			player_camera.position = Vector3(0.0, 0.15, 4.2)
			player_camera.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
			player_camera.fov = 68.0
			player_camera.current = true

func get_camera_mode() -> String:
	if player_first_person:
		return "FIRST PERSON"
	if ship_camera_active:
		return "SHIP EXTERIOR"
	return "THIRD PERSON"

func _update_ship_external_camera() -> void:
	if not ship_camera_active or not is_instance_valid(ship_external_camera) or not is_instance_valid(ship_system):
		return
	var ship_position: Vector3 = ship_system.call("get_ship_position")
	var target := ship_position + Vector3(0.0, 2.0, 0.0)
	var horizontal := cos(ship_camera_pitch) * ship_camera_distance
	var offset := Vector3(sin(ship_camera_yaw) * horizontal, sin(ship_camera_pitch) * ship_camera_distance, cos(ship_camera_yaw) * horizontal)
	ship_external_camera.global_position = target + offset
	ship_external_camera.look_at(target, Vector3.UP)

func _process(delta: float) -> void:
	_update_ship_external_camera()
	_update_exploration_memory()
	_update_resource_discoveries()
	_update_landmark_discoveries()
	day_clock = fposmod(day_clock + delta / DAY_LENGTH_SECONDS, 1.0)
	var daylight := maxf(sin(day_clock * TAU), 0.0)
	var golden_hour := smoothstep(0.0, 0.22, daylight) * (1.0 - smoothstep(0.22, 0.75, daylight))
	if is_instance_valid(sun_light):
		sun_light.rotation_degrees.x = day_clock * 360.0 - 90.0
		sun_light.light_energy = 0.025 + daylight * 1.35
		sun_light.light_color = Color(1.0, 0.72, 0.48).lerp(Color(1.0, 0.97, 0.88), daylight)
	if is_instance_valid(world_environment) and world_environment.environment:
		world_environment.environment.ambient_light_energy = 0.12 + daylight * 0.58
		world_environment.environment.ambient_light_color = Color(0.30, 0.34, 0.48).lerp(Color(0.88, 0.91, 1.0), daylight)
	if is_instance_valid(weather_controller):
		weather_controller.call("apply_weather_lighting", daylight, golden_hour)
	if is_instance_valid(ambient_wildlife):
		ambient_wildlife.call("set_conditions", daylight, saved_weather)
	if is_instance_valid(ambient_fireflies):
		ambient_fireflies.call("set_conditions", daylight, saved_weather)
	if is_instance_valid(ambient_butterflies):
		ambient_butterflies.call("set_conditions", daylight, saved_weather)
	if is_instance_valid(ambient_soundscape):
		ambient_soundscape.call("set_conditions", daylight, saved_weather)
	if is_instance_valid(ambient_clouds):
		ambient_clouds.call("set_conditions", daylight, saved_weather)
