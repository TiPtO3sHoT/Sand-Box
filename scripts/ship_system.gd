extends Node3D
class_name TerraShipSystem

signal ship_status_changed(message: String)

const WATER_LEVEL := -2.0
const PLANET_RADIUS_UNITS := 637100.0
# Game scale: one world unit represents ten metres.
const PLANET_MU_UNITS := 3.986004418e11
const METRES_PER_UNIT := 10.0
const AIR_SCALE_HEIGHT_METRES := 8500.0
const SPACE_ALTITUDE_THRESHOLD_UNITS := 10000.0
const ORBIT_TARGET_ALTITUDE_UNITS := 20000.0

var player: CharacterBody3D
var world: Node3D
var ship_root: Node3D
var velocity := Vector3.ZERO
var manual_forward := 0.0
var manual_vertical := 0.0
var manual_brake := 0.0
var manual_yaw := 0.0
var manual_pitch := 0.0
var manual_roll := 0.0
var landing_gear_deployed := true
var landing_state := "LANDED"
var autopilot_enabled := false
var autopilot_target := Vector3.ZERO
var engine_online := true
var control_mode := "manual"
var environment_mode := "surface"
var orbit_transfer_requested := false
var orbit_insertion_active := false
var orbit_hold_enabled := false
var life_support_online := true
var cabin_oxygen_percent := 100.0
var fuel_kg := 750000.0
var dry_mass_kg := 2500000.0
var thrust_newtons := 50000000.0
var hull_integrity := 100.0
var thermal_load := 0.0
var peak_thermal_load := 0.0
var thermal_shield_deployed := false
const THERMAL_DAMAGE_THRESHOLD := 100.0
var sensor_range_km := 120.0
var cargo_capacity_tonnes := 250.0
var ship_cargo: Dictionary = {}
const CARGO_ITEM_MASS_KG := {"wood": 0.8, "stone": 2.5, "sand": 1.6, "clay": 2.0, "soil": 1.4, "iron_ore": 3.5, "coal": 1.2, "gold_ore": 4.0, "crystal": 0.3, "copper_ore": 3.2, "sea_glass": 0.5, "pearl": 0.1, "abyssal_crystal": 0.4, "glow_kelp": 0.2, "ancient_artifact": 2.0, "wood_plank": 1.0, "stone_brick": 3.0}
var upgrade_levels := {"engine": 0, "hull": 0, "sensors": 0, "cargo": 0}
var ship_config := ConfigFile.new()
var status_elapsed := 0.0
var player_was_inside := true
var previous_ship_position := Vector3.ZERO
var station_nodes: Dictionary = {}
var airlock_door: StaticBody3D
var airlock_door_collision: CollisionShape3D
var airlock_open := false
var eva_oxygen_percent := 100.0
var eva_oxygen_depleted_announced := false
const EVA_OXYGEN_DRAIN_PER_SECOND := 0.035
const EVA_OXYGEN_REFILL_PER_SECOND := 0.5
var ship_name := "TERRA EXPLORER"
var hull_color := Color(0.12, 0.19, 0.26)
var intro_pending := true
var saved_ship_position := Vector3.ZERO
var has_saved_ship_position := false

func configure(target_player: CharacterBody3D, terrain_world: Node3D) -> void:
	player = target_player
	world = terrain_world
	_load_ship_config()
	_build_ship()
	var ground := maxf(_terrain_height(0.0, 0.0), WATER_LEVEL)
	ship_root.global_position = saved_ship_position if has_saved_ship_position else Vector3(0.0, ground, 0.0)
	if has_saved_ship_position:
		ship_root.rotation.y = float(ship_config.get_value("ship", "rotation_y", 0.0))
	player.global_position = ship_root.to_global(Vector3(0.0, 1.15, -22.0))
	previous_ship_position = ship_root.global_position
	ship_status_changed.emit("Welcome aboard the " + ship_name + ". Command systems online.")

func _build_ship() -> void:
	ship_root = Node3D.new()
	ship_root.name = "TerraExplorer"
	add_child(ship_root)
	_build_hull()
	_apply_hull_color()
	_build_interior()
	_build_command_stations()

	_build_orbital_station()
	_refresh_upgrade_visuals()

func _build_hull() -> void:
	_add_box(ship_root, "MainKeel", Vector3(25.0, 1.1, 70.0), Vector3(0.0, -0.65, 0.0), Color(0.075, 0.105, 0.15), true)
	_add_box(ship_root, "PortHullFore", Vector3(1.2, 5.5, 33.0), Vector3(-13.0, 2.1, -18.5), Color(0.12, 0.19, 0.26), true)
	_add_box(ship_root, "PortHullAft", Vector3(1.2, 5.5, 33.0), Vector3(-13.0, 2.1, 18.5), Color(0.12, 0.19, 0.26), true)
	# A starboard airlock opening and landing ramp let the player leave the ship.
	_add_box(ship_root, "StarboardHullFore", Vector3(1.2, 5.5, 33.0), Vector3(13.0, 2.1, -18.5), Color(0.12, 0.19, 0.26), true)
	_add_box(ship_root, "StarboardHullAft", Vector3(1.2, 5.5, 33.0), Vector3(13.0, 2.1, 18.5), Color(0.12, 0.19, 0.26), true)
	_add_box(ship_root, "AirlockLanding", Vector3(6.0, 0.35, 5.0), Vector3(16.0, -0.28, 0.0), Color(0.20, 0.28, 0.32), true)
	_add_box(ship_root, "AirlockFrameFore", Vector3(1.0, 4.2, 0.35), Vector3(13.0, 2.0, -2.55), Color(0.24, 0.42, 0.49), false)
	_add_box(ship_root, "AirlockFrameAft", Vector3(1.0, 4.2, 0.35), Vector3(13.0, 2.0, 2.55), Color(0.24, 0.42, 0.49), false)
	_build_airlock_door()
	_add_box(ship_root, "BowHull", Vector3(26.0, 5.5, 1.2), Vector3(0.0, 2.1, -35.0), Color(0.16, 0.24, 0.32), true)
	_add_box(ship_root, "SternHull", Vector3(26.0, 5.5, 1.2), Vector3(0.0, 2.1, 35.0), Color(0.10, 0.15, 0.22), true)
	_add_box(ship_root, "UpperSpine", Vector3(5.0, 1.2, 56.0), Vector3(0.0, 5.0, 0.0), Color(0.12, 0.18, 0.24), false)
	_add_box(ship_root, "PortEnginePod", Vector3(4.5, 3.0, 10.0), Vector3(-9.0, -0.3, 31.0), Color(0.18, 0.25, 0.31), true)
	_add_box(ship_root, "StarboardEnginePod", Vector3(4.5, 3.0, 10.0), Vector3(9.0, -0.3, 31.0), Color(0.18, 0.25, 0.31), true)
	_add_box(ship_root, "BridgeCanopy", Vector3(17.0, 0.45, 9.0), Vector3(0.0, 5.4, -26.0), Color(0.10, 0.30, 0.39, 0.72), false)
	# Three reinforced landing struts and foot pads; retracted gear is hidden.
	for gear in [{"id": "Port", "x": -9.0, "z": -25.0}, {"id": "Starboard", "x": 9.0, "z": -25.0}, {"id": "Aft", "x": 0.0, "z": 29.0}]:
		var gear_x := float(gear["x"])
		var gear_z := float(gear["z"])
		var gear_id := String(gear["id"])
		_add_box(ship_root, "LandingGear%sStrut" % gear_id, Vector3(0.8, 3.2, 0.8), Vector3(gear_x, -2.0, gear_z), Color(0.32, 0.40, 0.46), false)
		_add_box(ship_root, "LandingGear%sFoot" % gear_id, Vector3(2.4, 0.35, 1.8), Vector3(gear_x, -3.7, gear_z), Color(0.12, 0.15, 0.18), false)

func _build_airlock_door() -> void:
	airlock_door = StaticBody3D.new()
	airlock_door.name = "AirlockDoor"
	airlock_door.position = Vector3(13.0, 2.0, 0.0)
	ship_root.add_child(airlock_door)
	var panel := MeshInstance3D.new()
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(0.32, 3.8, 4.7)
	panel.mesh = panel_mesh
	var panel_material := StandardMaterial3D.new()
	panel_material.albedo_color = Color(0.12, 0.30, 0.37)
	panel_material.metallic = 0.78
	panel_material.roughness = 0.28
	panel_material.emission_enabled = true
	panel_material.emission = Color(0.02, 0.16, 0.20)
	panel.material_override = panel_material
	airlock_door.add_child(panel)
	airlock_door_collision = CollisionShape3D.new()
	var door_shape := BoxShape3D.new()
	door_shape.size = Vector3(0.4, 3.8, 4.7)
	airlock_door_collision.shape = door_shape
	airlock_door.add_child(airlock_door_collision)

func _build_interior() -> void:
	# The open-roof cutaway keeps the full walkable deck visible on mobile.
	_add_box(ship_root, "InteriorDeck", Vector3(24.0, 0.18, 68.0), Vector3(0.0, 0.05, 0.0), Color(0.18, 0.22, 0.26), true)
	# Central longitudinal corridor and room partitions.
	for z_pos in [-18.0, -7.0, 5.0, 17.0, 28.0]:
		_add_box(ship_root, "PortRoomDivider", Vector3(9.0, 3.5, 0.35), Vector3(-8.0, 1.8, z_pos), Color(0.20, 0.29, 0.36), true)
		_add_box(ship_root, "StarboardRoomDivider", Vector3(9.0, 3.5, 0.35), Vector3(8.0, 1.8, z_pos), Color(0.20, 0.29, 0.36), true)
	# Corridor bulkheads are split around door openings so every compartment is accessible.
	for segment in [[-20.9, 14.2], [-6.75, 8.9], [5.0, 9.4], [16.75, 8.9], [27.9, 8.2]]:
		_add_box(ship_root, "PortCorridorBulkhead", Vector3(0.35, 3.5, float(segment[1])), Vector3(-3.2, 1.8, float(segment[0])), Color(0.14, 0.22, 0.29), true)
		_add_box(ship_root, "StarboardCorridorBulkhead", Vector3(0.35, 3.5, float(segment[1])), Vector3(3.2, 1.8, float(segment[0])), Color(0.14, 0.22, 0.29), true)
	_add_room_label("COMMAND BRIDGE", Vector3(0.0, 4.2, -25.0))
	_add_room_label("SCIENCE LAB", Vector3(-8.0, 3.9, -12.0))
	_add_room_label("ENGINEERING", Vector3(8.0, 3.9, -12.0))
	_add_room_label("MEDICAL BAY", Vector3(-8.0, 3.9, 0.0))
	_add_room_label("FABRICATION", Vector3(8.0, 3.9, 0.0))
	_add_room_label("CREW QUARTERS", Vector3(-8.0, 3.9, 12.0))
	_add_room_label("CARGO HOLD", Vector3(8.0, 3.9, 12.0))
	_add_room_label("REACTOR & DRIVE", Vector3(0.0, 3.9, 31.0))
	_add_box(ship_root, "BridgeConsoleBank", Vector3(13.0, 1.0, 1.4), Vector3(0.0, 1.0, -29.0), Color(0.06, 0.18, 0.24), false)
	_add_box(ship_root, "ScienceBench", Vector3(5.0, 1.0, 1.2), Vector3(-9.0, 1.0, -13.5), Color(0.08, 0.22, 0.25), false)
	_add_box(ship_root, "EngineeringConsole", Vector3(5.0, 1.0, 1.2), Vector3(9.0, 1.0, -13.5), Color(0.23, 0.14, 0.08), false)
	_add_box(ship_root, "MedicalBed", Vector3(2.0, 0.55, 4.0), Vector3(-9.0, 0.45, 1.0), Color(0.55, 0.68, 0.70), false)
	_add_box(ship_root, "Fabricator", Vector3(3.2, 2.4, 2.2), Vector3(9.0, 1.3, 1.0), Color(0.18, 0.30, 0.34), false)
	_add_box(ship_root, "CargoCrates", Vector3(6.0, 2.2, 5.0), Vector3(8.5, 1.2, 12.0), Color(0.34, 0.27, 0.16), false)
	_add_box(ship_root, "ReactorCore", Vector3(5.0, 3.2, 5.0), Vector3(0.0, 1.6, 31.0), Color(0.10, 0.35, 0.43), false)

func _build_command_stations() -> void:
	_add_station("helm", "HELM / FLIGHT CONTROL", Vector3(-4.0, 1.4, -27.0))
	_add_station("navigation", "NAVIGATION / AUTOPILOT", Vector3(4.0, 1.4, -27.0))
	_add_station("science", "SCIENCE / SENSOR ARRAY", Vector3(-9.0, 1.4, -13.0))
	_add_station("engineering", "ENGINEERING / POWER", Vector3(9.0, 1.4, -13.0))
	_add_station("fabrication", "FABRICATION / MODS", Vector3(9.0, 1.4, 1.0))
	_add_station("medical", "MEDICAL / CREW DIAGNOSTICS", Vector3(-9.0, 1.4, 1.0))
	_add_station("life_support", "LIFE SUPPORT / ENVIRONMENT", Vector3(-9.0, 1.4, 12.0))
	_add_station("cargo", "CARGO HOLD / MANIFEST TERMINAL", Vector3(4.0, 1.4, 12.0))

func _add_station(station_id: String, station_title: String, station_position: Vector3) -> void:
	var console := Node3D.new()
	console.name = "Station_" + station_id
	console.position = station_position
	ship_root.add_child(console)
	_add_box(console, "ConsoleBody", Vector3(2.8, 1.2, 1.2), Vector3.ZERO, Color(0.07, 0.16, 0.22), false)
	var screen := MeshInstance3D.new()
	var screen_mesh := BoxMesh.new()
	screen_mesh.size = Vector3(2.3, 0.8, 0.08)
	screen.mesh = screen_mesh
	screen.position = Vector3(0.0, 1.05, -0.28)
	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.08, 0.48, 0.58)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.04, 0.45, 0.62)
	screen.material_override = screen_mat
	console.add_child(screen)
	var label := Label3D.new()
	label.text = station_title
	label.font_size = 32
	label.modulate = Color(0.58, 0.90, 1.0)
	label.position = Vector3(0.0, 2.0, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	console.add_child(label)
	station_nodes[station_id] = console

func _set_airlock_open(opened: bool) -> void:
	airlock_open = opened
	if is_instance_valid(airlock_door_collision):
		airlock_door_collision.disabled = opened
	if is_instance_valid(airlock_door):
		airlock_door.visible = not opened
	ship_status_changed.emit("Airlock " + ("OPEN — EVA route clear." if opened else "SEALED — pressure boundary restored."))

func update_eva_oxygen(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(ship_root):
		return
	if is_player_inside_ship() and life_support_online:
		eva_oxygen_percent = minf(eva_oxygen_percent + EVA_OXYGEN_REFILL_PER_SECOND * delta, 100.0)
	else:
		eva_oxygen_percent = maxf(eva_oxygen_percent - EVA_OXYGEN_DRAIN_PER_SECOND * delta, 0.0)
	if eva_oxygen_percent <= 0.0 and not eva_oxygen_depleted_announced:
		eva_oxygen_depleted_announced = true
		ship_status_changed.emit("WARNING: EVA suit oxygen depleted. Return to a pressurized air supply.")
	elif eva_oxygen_percent > 0.0:
		eva_oxygen_depleted_announced = false

func get_eva_oxygen_percent() -> float:
	return eva_oxygen_percent

func get_airlock_prompt() -> String:
	if not is_instance_valid(player) or not is_instance_valid(ship_root):
		return ""
	var local_player := ship_root.to_local(player.global_position)
	var near_height := local_player.y > -0.5 and local_player.y < 4.8
	if not near_height or absf(local_player.z) > 5.0:
		return ""
	if local_player.x >= 7.0 and local_player.x <= 12.8:
		return "EXIT SHIP" if airlock_open else "OPEN AIRLOCK"
	if local_player.x >= 14.0 and local_player.x <= 23.0 and airlock_open:
		return "BOARD SHIP"
	return ""

func use_airlock() -> bool:
	var prompt := get_airlock_prompt()
	if prompt.is_empty():
		return false
	if not orbital_station_docked and (_current_altitude() > 2.5 or velocity.length() > 1.5 or landing_state != "LANDED"):
		ship_status_changed.emit("Airlock interlock: land the ship and stop all movement first.")
		return false
	match prompt:
		"OPEN AIRLOCK":
			_set_airlock_open(true)
		"EXIT SHIP":
			player.global_position = ship_root.to_global(Vector3(18.5, 1.15, 0.0))
			docked_player_attached = false
			ship_status_changed.emit("EVA initiated. You are outside the vessel.")
		"BOARD SHIP":
			player.global_position = ship_root.to_global(Vector3(10.5, 1.15, 0.0))
			if orbital_station_docked:
				docked_player_local_transform = ship_root.global_transform.affine_inverse() * player.global_transform
				docked_player_attached = true
			_set_airlock_open(false)
	return true

func get_nearby_station(max_distance: float = 5.5) -> Dictionary:
	if not is_instance_valid(player):
		return {}
	var nearest: Dictionary = {}
	var nearest_distance := max_distance
	for station_id in station_nodes:
		var station := station_nodes[station_id] as Node3D
		if not is_instance_valid(station):
			continue
		var distance := player.global_position.distance_to(station.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			var label := station.get_node_or_null("Label3D") as Label3D
			nearest = {"id": String(station_id), "title": label.text if label != null else String(station_id).to_upper(), "distance": distance}
	return nearest

func activate_station(station_id: String) -> bool:
	if not station_nodes.has(station_id) or not is_instance_valid(station_nodes[station_id]):
		return false
	var nearby := get_nearby_station()
	if String(nearby.get("id", "")) != station_id:
		return false
	var title := String(nearby.get("title", station_id.to_upper()))
	ship_status_changed.emit("Crew station accessed: " + title)
	return true

const ORBITAL_STATION_POSITION := Vector3(0.0, 20000.0, 0.0)
const ORBITAL_STATION_DOCK_RANGE := 240.0
const ORBITAL_STATION_RELATIVE_SPEED_LIMIT := 12.0
var orbital_station: Node3D
var orbital_station_docked := false
var orbital_station_services: Dictionary = {}
var orbital_station_orbit_angle := 0.0
var orbital_station_orbit_radius := 0.0
var orbital_station_angular_speed := 0.0
var docked_ship_local_transform := Transform3D.IDENTITY
var docked_player_local_transform := Transform3D.IDENTITY
var docked_player_attached := false
var docked_previous_landing_state := "AIRBORNE"

func _build_orbital_station() -> void:
	# A compact, high-contrast orbital hub on the planet's equatorial reference orbit.
	orbital_station = Node3D.new()
	orbital_station.name = "FrontierOrbitalStation"
	orbital_station.position = ORBITAL_STATION_POSITION
	add_child(orbital_station)
	_add_box(orbital_station, "StationSpine", Vector3(28.0, 12.0, 210.0), Vector3.ZERO, Color(0.12, 0.19, 0.27), false)
	# Docking deck and enclosed habitat are walkable, collision-backed station spaces.
	_add_box(orbital_station, "DockingDeck", Vector3(150.0, 2.0, 18.0), Vector3(-115.0, -1.0, -55.0), Color(0.12, 0.23, 0.29), true)
	_add_box(orbital_station, "HabitatConnectorDeck", Vector3(18.0, 2.0, 70.0), Vector3(-50.0, -1.0, -20.0), Color(0.12, 0.23, 0.29), true)
	_add_box(orbital_station, "HabitatFloor", Vector3(105.0, 2.0, 74.0), Vector3(0.0, -1.0, 0.0), Color(0.16, 0.24, 0.30), true)
	_add_box(orbital_station, "HabitatRoof", Vector3(105.0, 2.0, 74.0), Vector3(0.0, 33.0, 0.0), Color(0.18, 0.29, 0.38), false)
	_add_box(orbital_station, "HabitatNorthWall", Vector3(105.0, 30.0, 2.0), Vector3(0.0, 17.0, -36.0), Color(0.18, 0.29, 0.38), true)
	_add_box(orbital_station, "HabitatSouthWall", Vector3(105.0, 30.0, 2.0), Vector3(0.0, 17.0, 36.0), Color(0.18, 0.29, 0.38), true)
	_add_box(orbital_station, "HabitatEastWall", Vector3(2.0, 30.0, 74.0), Vector3(51.0, 17.0, 0.0), Color(0.18, 0.29, 0.38), true)
	_add_box(orbital_station, "HabitatWestWallFore", Vector3(2.0, 30.0, 20.0), Vector3(-51.0, 17.0, -27.0), Color(0.18, 0.29, 0.38), true)
	_add_box(orbital_station, "HabitatWestWallAft", Vector3(2.0, 30.0, 20.0), Vector3(-51.0, 17.0, 27.0), Color(0.18, 0.29, 0.38), true)
	_add_box(orbital_station, "DockingDeckRailNorth", Vector3(150.0, 4.0, 1.0), Vector3(-115.0, 1.0, -64.0), Color(0.25, 0.43, 0.50), true)
	_add_box(orbital_station, "DockingDeckRailSouth", Vector3(150.0, 4.0, 1.0), Vector3(-115.0, 1.0, -46.0), Color(0.25, 0.43, 0.50), true)
	_build_orbital_service_console("market", "TRADE / CARGO EXCHANGE", Vector3(-25.0, 1.5, -20.0), Color(0.18, 0.68, 0.82))
	_build_orbital_service_console("engineering", "FUEL / HULL ENGINEERING", Vector3(-25.0, 1.5, 0.0), Color(0.92, 0.62, 0.20))
	_build_orbital_service_console("missions", "CONTRACTS / MISSION BOARD", Vector3(-25.0, 1.5, 20.0), Color(0.45, 0.78, 0.43))
	_build_orbital_crew_member("Quartermaster", "TRADE QUARTERMASTER", Vector3(-15.0, 0.0, -20.0))
	_build_orbital_crew_member("Engineer", "STATION ENGINEER", Vector3(-15.0, 0.0, 0.0))
	_build_orbital_crew_member("Dispatcher", "MISSION DISPATCH", Vector3(-15.0, 0.0, 20.0))
	_add_box(orbital_station, "PortDockArm", Vector3(150.0, 10.0, 24.0), Vector3(-105.0, 4.0, -55.0), Color(0.22, 0.32, 0.39), false)
	_add_box(orbital_station, "StarboardDockArm", Vector3(150.0, 10.0, 24.0), Vector3(105.0, 4.0, 55.0), Color(0.22, 0.32, 0.39), false)
	_add_box(orbital_station, "PortLandingPad", Vector3(92.0, 5.0, 92.0), Vector3(-190.0, -3.0, -55.0), Color(0.08, 0.22, 0.29), false)
	_add_box(orbital_station, "StarboardLandingPad", Vector3(92.0, 5.0, 92.0), Vector3(190.0, -3.0, 55.0), Color(0.08, 0.22, 0.29), false)
	for beacon_offset in [Vector3(-190.0, 18.0, -55.0), Vector3(190.0, 18.0, 55.0)]:
		var beacon := MeshInstance3D.new()
		var beacon_mesh := BoxMesh.new()
		beacon_mesh.size = Vector3(5.0, 32.0, 5.0)
		beacon.mesh = beacon_mesh
		var beacon_material := StandardMaterial3D.new()
		beacon_material.albedo_color = Color(0.12, 0.78, 0.92)
		beacon_material.emission_enabled = true
		beacon_material.emission = Color(0.05, 0.55, 0.82)
		beacon.material_override = beacon_material
		beacon.position = beacon_offset
		orbital_station.add_child(beacon)
	var station_label := Label3D.new()
	station_label.name = "StationIdentity"
	station_label.text = "FRONTIER 01  •  ORBITAL EXCHANGE"
	station_label.font_size = 48
	station_label.modulate = Color(0.62, 0.91, 1.0)
	station_label.position = Vector3(0.0, 43.0, 0.0)
	station_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	orbital_station.add_child(station_label)
	var planet_center := Vector3(0.0, -PLANET_RADIUS_UNITS, 0.0)
	orbital_station_orbit_radius = (orbital_station.position - planet_center).length()
	orbital_station_angular_speed = sqrt(PLANET_MU_UNITS / pow(orbital_station_orbit_radius, 3.0))

func _build_orbital_service_console(service_id: String, title: String, at: Vector3, tint: Color) -> void:
	var console := Node3D.new()
	console.name = "Service_" + service_id
	console.position = at
	orbital_station.add_child(console)
	_add_box(console, "ConsoleBody", Vector3(6.0, 3.0, 3.0), Vector3.ZERO, Color(0.07, 0.12, 0.17), true)
	var screen := MeshInstance3D.new()
	var screen_mesh := BoxMesh.new()
	screen_mesh.size = Vector3(4.8, 1.4, 0.18)
	screen.mesh = screen_mesh
	screen.position = Vector3(0.0, 0.3, -1.6)
	var screen_material := StandardMaterial3D.new()
	screen_material.albedo_color = tint
	screen_material.emission_enabled = true
	screen_material.emission = tint * 0.45
	screen.material_override = screen_material
	console.add_child(screen)
	var label := Label3D.new()
	label.text = title
	label.font_size = 24
	label.modulate = Color(0.78, 0.91, 0.96)
	label.position = Vector3(0.0, 3.0, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	console.add_child(label)
	orbital_station_services[service_id] = console

func _build_orbital_crew_member(role_id: String, role_title: String, at: Vector3) -> void:
	var astronaut_script := load("res://scripts/terra_astronaut_visual.gd") as Script
	if astronaut_script == null:
		push_warning("Frontier 01 could not load its station crew visual.")
		return
	var crew_member := astronaut_script.new() as Node3D
	if crew_member == null:
		return
	crew_member.name = "StationCrew_" + role_id
	crew_member.position = at
	crew_member.rotation.y = PI * 0.5
	orbital_station.add_child(crew_member)
	var role_label := Label3D.new()
	role_label.text = role_title
	role_label.font_size = 18
	role_label.modulate = Color(0.68, 0.86, 0.94)
	role_label.position = Vector3(0.0, 3.1, 0.0)
	role_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	crew_member.add_child(role_label)

func _advance_orbital_station(delta: float) -> Transform3D:
	if not is_instance_valid(orbital_station) or delta <= 0.0:
		return Transform3D.IDENTITY
	var previous_transform := orbital_station.global_transform
	orbital_station_orbit_angle -= orbital_station_angular_speed * delta
	var radial := Vector3(0.0, orbital_station_orbit_radius, 0.0).rotated(Vector3.BACK, orbital_station_orbit_angle)
	orbital_station.position = Vector3(0.0, -PLANET_RADIUS_UNITS, 0.0) + radial
	orbital_station.rotation = Vector3(0.0, 0.0, orbital_station_orbit_angle)
	return orbital_station.global_transform * previous_transform.affine_inverse()

func get_orbital_station_velocity() -> Vector3:
	if not is_instance_valid(orbital_station):
		return Vector3.ZERO
	var radial := orbital_station.global_position - Vector3(0.0, -PLANET_RADIUS_UNITS, 0.0)
	var tangent := Vector3.FORWARD.cross(radial.normalized()).normalized()
	return tangent * sqrt(PLANET_MU_UNITS / maxf(radial.length(), 1.0))

func is_player_at_orbital_service(service_id: String, max_distance: float = 6.0) -> bool:
	if not is_instance_valid(player) or not orbital_station_services.has(service_id):
		return false
	var console := orbital_station_services[service_id] as Node3D
	return is_instance_valid(console) and player.global_position.distance_to(console.global_position) <= max_distance

func get_nearby_orbital_service(max_distance: float = 6.0) -> Dictionary:
	if not orbital_station_docked or not is_instance_valid(player):
		return {}
	var titles := {"market": "TRADE / CARGO EXCHANGE", "engineering": "FUEL / HULL ENGINEERING", "missions": "CONTRACTS / MISSION BOARD"}
	var nearest_id := ""
	var nearest_distance := max_distance
	for service_id in orbital_station_services:
		var console := orbital_station_services[service_id] as Node3D
		if not is_instance_valid(console):
			continue
		var distance := player.global_position.distance_to(console.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_id = String(service_id)
	if nearest_id.is_empty():
		return {}
	return {"id": nearest_id, "title": String(titles.get(nearest_id, nearest_id.to_upper())), "distance": nearest_distance}

func get_orbital_station_status() -> Dictionary:
	if not is_instance_valid(orbital_station) or not is_instance_valid(ship_root):
		return {"available": false, "distance": -1.0, "relative_speed": -1.0, "can_dock": false, "docked": false}
	var distance := ship_root.global_position.distance_to(orbital_station.global_position)
	var station_velocity := get_orbital_station_velocity()
	var relative_speed := 0.0 if orbital_station_docked else (velocity - station_velocity).length()
	var stable_orbit := orbit_hold_enabled and environment_mode == "space"
	var crew_secured := is_player_inside_ship()
	return {"available": true, "distance": distance, "relative_speed": relative_speed, "can_dock": stable_orbit and crew_secured and distance <= ORBITAL_STATION_DOCK_RANGE and relative_speed <= ORBITAL_STATION_RELATIVE_SPEED_LIMIT and landing_state != "HARD LANDING", "docked": orbital_station_docked, "station": "FRONTIER 01"}

func request_orbital_docking() -> bool:
	var status := get_orbital_station_status()
	if orbital_station_docked:
		return true
	if not bool(status.get("can_dock", false)):
		ship_status_changed.emit("Docking denied: enter stable orbit, close to the station, and match orbital velocity.")
		return false
	var crew_local_transform := ship_root.global_transform.affine_inverse() * player.global_transform
	docked_previous_landing_state = landing_state
	docked_ship_local_transform = Transform3D(Basis.IDENTITY, Vector3(-190.0, 0.0, -55.0))
	docked_player_local_transform = crew_local_transform
	docked_player_attached = true
	orbital_station_docked = true
	ship_root.global_transform = orbital_station.global_transform * docked_ship_local_transform
	player.global_transform = ship_root.global_transform * docked_player_local_transform
	var docked_gravity := player.get_node_or_null("PlanetGravity")
	if is_instance_valid(docked_gravity):
		docked_gravity.call("set_up_override", orbital_station.global_transform.basis.y)
	landing_state = "LANDED"
	orbit_hold_enabled = false
	velocity = get_orbital_station_velocity()
	manual_forward = 0.0
	manual_vertical = 0.0
	manual_brake = 0.0
	manual_yaw = 0.0
	manual_pitch = 0.0
	manual_roll = 0.0
	ship_status_changed.emit("Docking clamps engaged at FRONTIER 01. Station services are now accessible.")
	return true

func undock_from_orbital_station() -> bool:
	if not orbital_station_docked or not is_player_inside_ship():
		ship_status_changed.emit("Undocking denied: crew must be aboard the vessel.")
		return false
	velocity = get_orbital_station_velocity()
	orbital_station_docked = false
	docked_player_attached = false
	orbit_hold_enabled = true
	var released_gravity := player.get_node_or_null("PlanetGravity")
	if is_instance_valid(released_gravity):
		released_gravity.call("clear_up_override")
	environment_mode = "space"
	landing_state = docked_previous_landing_state if docked_previous_landing_state != "LANDED" else "AIRBORNE"
	ship_status_changed.emit("Docking clamps released. Orbital flight controls restored.")
	return true

func _add_room_label(text_value: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text_value
	label.font_size = 34
	label.modulate = Color(0.68, 0.86, 0.94)
	label.position = at
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ship_root.add_child(label)

func _add_box(parent: Node3D, node_name: String, dimensions: Vector3, at: Vector3, tint: Color, solid: bool) -> void:
	var holder: Node3D = StaticBody3D.new() if solid else Node3D.new()
	holder.name = node_name
	holder.position = at
	parent.add_child(holder)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.55
	material.roughness = 0.42
	mesh_instance.material_override = material
	holder.add_child(mesh_instance)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dimensions
		collision.shape = shape
		holder.add_child(collision)

func set_manual_input(axis: String, value: float) -> void:
	match axis:
		"forward":
			manual_forward = clampf(value, -1.0, 1.0)
		"vertical":
			manual_vertical = clampf(value, -1.0, 1.0)
		"brake":
			manual_brake = clampf(value, 0.0, 1.0)
		"yaw":
			manual_yaw = clampf(value, -1.0, 1.0)
		"pitch":
			manual_pitch = clampf(value, -1.0, 1.0)
		"roll":
			manual_roll = clampf(value, -1.0, 1.0)
	if control_mode != "manual":
		set_control_mode("manual")

func set_control_mode(next_mode: String) -> void:
	if next_mode not in ["manual", "autopilot"]:
		return
	control_mode = next_mode
	autopilot_enabled = next_mode == "autopilot"
	if next_mode == "manual":
		orbit_hold_enabled = false
		orbit_transfer_requested = false
		orbit_insertion_active = false
	ship_status_changed.emit("Flight control: " + control_mode.to_upper())

func engage_autopilot(target: Vector3) -> void:
	autopilot_target = target
	set_control_mode("autopilot")
	engine_online = true
	ship_status_changed.emit("Autopilot course locked.")

func engage_orbit_autopilot() -> void:
	var altitude := _current_altitude()
	orbit_transfer_requested = true
	orbit_insertion_active = false
	orbit_hold_enabled = false
	autopilot_target = Vector3(ship_root.global_position.x, _terrain_height(ship_root.global_position.x, ship_root.global_position.z) + maxf(altitude, ORBIT_TARGET_ALTITUDE_UNITS), ship_root.global_position.z)
	set_control_mode("autopilot")
	orbit_transfer_requested = true
	engine_online = true
	ship_status_changed.emit("Autopilot: ascending to high-altitude survey orbit.")

func engage_orbital_station_autopilot() -> bool:
	if not is_instance_valid(orbital_station):
		ship_status_changed.emit("Frontier 01 navigation beacon unavailable.")
		return false
	if orbital_station_docked:
		ship_status_changed.emit("Undock from Frontier 01 before plotting an approach.")
		return false
	orbit_transfer_requested = true
	orbit_insertion_active = false
	orbit_hold_enabled = false
	autopilot_target = orbital_station.global_position
	set_control_mode("autopilot")
	orbit_transfer_requested = true
	engine_online = true
	ship_status_changed.emit("Autopilot: plotting intercept with Frontier 01 orbital exchange.")
	return true

func cancel_autopilot() -> void:
	autopilot_enabled = false
	orbit_transfer_requested = false
	orbit_insertion_active = false
	orbit_hold_enabled = false
	control_mode = "manual"
	manual_forward = 0.0
	manual_vertical = 0.0
	manual_brake = 0.0
	manual_yaw = 0.0
	manual_pitch = 0.0
	manual_roll = 0.0
	ship_status_changed.emit("Autopilot disengaged. Manual helm active.")

func toggle_life_support() -> void:
	life_support_online = not life_support_online
	ship_status_changed.emit("Life support " + ("ONLINE" if life_support_online else "OFFLINE"))

func medical_diagnostics() -> String:
	return "MEDICAL BAY DIAGNOSTICS\\nCabin oxygen: %.1f%%\\nLife support: %s\\nHull pressure boundary: %s\\nCrew systems: nominal simulation status." % [cabin_oxygen_percent, "ONLINE" if life_support_online else "OFFLINE", "SEALED" if hull_integrity > 0.0 else "BREACHED"]

func set_landing_gear(deployed: bool) -> bool:
	if deployed and not landing_gear_deployed:
		if _current_altitude() * METRES_PER_UNIT > 2500.0 or velocity.length() * METRES_PER_UNIT > 120.0:
			ship_status_changed.emit("Landing gear deployment inhibited: reduce altitude and speed.")
			return false
	landing_gear_deployed = deployed
	for gear_id in ["Port", "Starboard", "Aft"]:
		for part in ["Strut", "Foot"]:
			var gear_part := ship_root.get_node_or_null("LandingGear%s%s" % [gear_id, part])
			if is_instance_valid(gear_part):
				gear_part.visible = landing_gear_deployed
	_save_ship_config()
	ship_status_changed.emit("Landing gear " + ("DEPLOYED" if landing_gear_deployed else "RETRACTED"))
	return true

func toggle_landing_gear() -> bool:
	return set_landing_gear(not landing_gear_deployed)

func set_thermal_shield_deployed(deployed: bool) -> bool:
	if deployed and environment_mode != "air":
		ship_status_changed.emit("Thermal shield deployment requires atmospheric flight.")
		return false
	thermal_shield_deployed = deployed
	ship_status_changed.emit("Thermal shield " + ("DEPLOYED" if deployed else "RETRACTED"))
	return true

func _update_thermal_load(delta: float, airspeed_m_s: float, density_ratio: float) -> void:
	var safe_delta := maxf(delta, 0.0)
	var density := clampf(density_ratio, 0.0, 1.0)
	var heating_speed := maxf(airspeed_m_s - 180.0, 0.0) / 320.0
	var shield_factor := 0.32 if thermal_shield_deployed else 1.0
	var heating_rate := heating_speed * heating_speed * density * 2.2 * shield_factor
	var cooling_rate := 4.0 + maxf(180.0 - airspeed_m_s, 0.0) * 0.012
	thermal_load = clampf(thermal_load + (heating_rate - cooling_rate) * safe_delta, 0.0, 150.0)
	peak_thermal_load = maxf(peak_thermal_load, thermal_load)
	if thermal_load > THERMAL_DAMAGE_THRESHOLD:
		var thermal_excess := thermal_load - THERMAL_DAMAGE_THRESHOLD
		hull_integrity = maxf(hull_integrity - thermal_excess * 0.04 * safe_delta, 0.0)

func _resolve_touchdown(vertical_impact_m_s: float, lateral_impact_m_s: float = 0.0) -> String:
	if landing_state != "AIRBORNE":
		return landing_state
	var vertical_impact := maxf(vertical_impact_m_s, 0.0)
	var lateral_impact := maxf(lateral_impact_m_s, 0.0)
	var vertical_excess := maxf(vertical_impact - 8.0, 0.0)
	var lateral_excess := maxf(lateral_impact - 5.0, 0.0)
	var safe_touchdown := landing_gear_deployed and vertical_excess <= 0.0 and lateral_excess <= 0.0
	if safe_touchdown:
		landing_state = "LANDED"
		ship_status_changed.emit("Touchdown confirmed. Vertical and lateral loads are within landing limits.")
	else:
		var damage := 12.0 if not landing_gear_deployed else 0.0
		damage += clampf(vertical_excess * 1.25 + lateral_excess * 0.65, 0.0, 45.0)
		hull_integrity = maxf(hull_integrity - maxf(damage, 4.0), 0.0)
		landing_state = "HARD LANDING"
		ship_status_changed.emit("Hard landing! Vertical %.1f m/s, lateral %.1f m/s. Hull integrity reduced by %.1f%%." % [vertical_impact, lateral_impact, maxf(damage, 4.0)])
	return landing_state


func toggle_engine() -> void:
	engine_online = not engine_online
	if not engine_online:
		cancel_autopilot()
	ship_status_changed.emit("Main drive " + ("ONLINE" if engine_online else "OFFLINE"))

func _physics_process(delta: float) -> void:
	if not is_instance_valid(ship_root):
		return
	var station_delta := _advance_orbital_station(delta)
	if orbital_station_docked and is_instance_valid(orbital_station):
		ship_root.global_transform = orbital_station.global_transform * docked_ship_local_transform
		if is_instance_valid(player):
			if docked_player_attached:
				player.global_transform = ship_root.global_transform * docked_player_local_transform
			else:
				player.global_transform = station_delta * player.global_transform
			var station_gravity := player.get_node_or_null("PlanetGravity")
			if is_instance_valid(station_gravity):
				station_gravity.call("set_up_override", orbital_station.global_transform.basis.y)
		velocity = get_orbital_station_velocity()
		return
	var old_position := ship_root.global_position
	if environment_mode == "surface" and manual_vertical > 0.1 and engine_online and fuel_kg > 0.0:
		landing_state = "AIRBORNE"
	var player_local_before := ship_root.to_local(player.global_position) if is_instance_valid(player) else Vector3.ZERO
	var player_inside_before := is_instance_valid(player) and absf(player_local_before.x) < 12.0 and player_local_before.z > -34.0 and player_local_before.z < 34.0 and player_local_before.y > -0.5 and player_local_before.y < 5.0
	var surface := maxf(_terrain_height(ship_root.global_position.x, ship_root.global_position.z), WATER_LEVEL)
	var altitude := _current_altitude()
	var in_water := _terrain_height(ship_root.global_position.x, ship_root.global_position.z) < WATER_LEVEL and altitude < 2.0
	if altitude > SPACE_ALTITUDE_THRESHOLD_UNITS:
		environment_mode = "space"
	elif altitude > 2.0:
		environment_mode = "air"
	elif in_water:
		environment_mode = "water"
	else:
		environment_mode = "surface"
	var total_mass := maxf(dry_mass_kg + fuel_kg, 1.0)
	var acceleration_m_s2 := thrust_newtons / total_mass
	var game_acceleration := acceleration_m_s2 / METRES_PER_UNIT
	if environment_mode == "air":
		var atmospheric_density_ratio := exp(-altitude * METRES_PER_UNIT / AIR_SCALE_HEIGHT_METRES)
		_update_thermal_load(delta, velocity.length() * METRES_PER_UNIT, atmospheric_density_ratio)
	if not engine_online:
		# Engine shutdown removes thrust, not inertia or gravity.
		if environment_mode == "space":
			var coast_radial := ship_root.global_position - Vector3(0.0, -PLANET_RADIUS_UNITS, 0.0)
			var coast_radius := maxf(coast_radial.length(), 1.0)
			velocity += -coast_radial.normalized() * (PLANET_MU_UNITS / pow(coast_radius, 2.0)) * delta
		elif environment_mode == "air":
			var coast_gravity := PLANET_MU_UNITS / pow(PLANET_RADIUS_UNITS + maxf(altitude, 0.0), 2.0)
			velocity.y -= coast_gravity * delta
			var coast_density := exp(-altitude * METRES_PER_UNIT / AIR_SCALE_HEIGHT_METRES)
			var shield_drag := 1.8 if thermal_shield_deployed else 1.0
			velocity *= 1.0 - clampf(0.035 * coast_density * shield_drag * delta, 0.0, 0.2)
		elif environment_mode == "surface":
			velocity.x = move_toward(velocity.x, 0.0, 0.45 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 0.45 * delta)
		elif environment_mode == "water":
			velocity.x = move_toward(velocity.x, 0.0, 0.12 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 0.12 * delta)
	else:
		var forward := -ship_root.global_transform.basis.z
		var right := ship_root.global_transform.basis.x
		var desired_direction := Vector3.ZERO
		var desired_vertical := 0.0
		if autopilot_enabled:
			var to_target := autopilot_target - ship_root.global_position
			var flat_target := Vector3(to_target.x, 0.0, to_target.z)
			desired_direction = flat_target.normalized()
			desired_vertical = signf(to_target.y) if absf(to_target.y) > 3.0 else 0.0
			if to_target.length() < 4.0:
				if orbit_transfer_requested:
					orbit_insertion_active = true
					orbit_transfer_requested = false
					autopilot_enabled = false
					control_mode = "autopilot"
					ship_status_changed.emit("Orbit insertion burn started. Autopilot is matching circular orbital velocity.")
				else:
					autopilot_enabled = false
					control_mode = "manual"
					velocity = velocity.move_toward(Vector3.ZERO, 2.0 * delta)
					ship_status_changed.emit("Autopilot destination reached.")
		else:
			desired_direction = forward * manual_forward
			desired_vertical = manual_vertical
			ship_root.rotate_y(manual_yaw * 0.42 * delta)
			ship_root.rotate_object_local(Vector3.RIGHT, manual_pitch * 0.32 * delta)
			ship_root.rotate_object_local(Vector3.FORWARD, manual_roll * 0.42 * delta)
		var horizontal_accel := game_acceleration
		if environment_mode == "surface":
			horizontal_accel *= 0.45
		elif environment_mode == "water":
			horizontal_accel *= 0.22
		var max_speed := 22.0 if environment_mode == "surface" else (14.0 if environment_mode == "water" else (180.0 if environment_mode == "air" else 820.0))
		var desired_horizontal := desired_direction * max_speed
		if environment_mode == "air" or environment_mode == "space":
			# Atmospheric and orbital flight preserve momentum: thrust changes velocity,
			# while drag (in atmosphere only) gradually bleeds speed when coasting.
			velocity.x += desired_direction.x * game_acceleration * delta
			velocity.z += desired_direction.z * game_acceleration * delta
			var horizontal_velocity := Vector2(velocity.x, velocity.z)
			if horizontal_velocity.length() > max_speed:
				horizontal_velocity = horizontal_velocity.normalized() * max_speed
				velocity.x = horizontal_velocity.x
				velocity.z = horizontal_velocity.y
		else:
			# Ground and water handling remain deliberately assisted for touch play.
			velocity.x = move_toward(velocity.x, desired_horizontal.x, horizontal_accel * delta)
			velocity.z = move_toward(velocity.z, desired_horizontal.z, horizontal_accel * delta)
		if environment_mode == "surface":
			if desired_vertical > 0.0:
				velocity.y = move_toward(velocity.y, 0.0, 0.6 * delta)
				velocity.y += game_acceleration * delta
			else:
				velocity.y = 0.0
		elif environment_mode == "water":
			velocity.y = move_toward(velocity.y, desired_vertical * 2.0, 1.2 * delta)
		else:
			if environment_mode == "space":
				var radial_vector := ship_root.global_position - Vector3(0.0, -PLANET_RADIUS_UNITS, 0.0)
				var radial_distance := maxf(radial_vector.length(), 1.0)
				var radial_up := radial_vector.normalized()
				var gravity_vector := -radial_up * (PLANET_MU_UNITS / pow(radial_distance, 2.0))
				var forward_thrust_radial := forward.dot(radial_up) * manual_forward
				velocity += (gravity_vector + radial_up * (desired_vertical + forward_thrust_radial) * game_acceleration) * delta
			else:
				var gravity := PLANET_MU_UNITS / pow(PLANET_RADIUS_UNITS + maxf(altitude, 0.0), 2.0)
				var forward_thrust_vertical := forward.y * manual_forward
				velocity.y += ((desired_vertical + forward_thrust_vertical) * game_acceleration - gravity) * delta
			if environment_mode == "air":
				var density_ratio := exp(-altitude * METRES_PER_UNIT / AIR_SCALE_HEIGHT_METRES)
				# Banked aerodynamic lift gives atmospheric flight real attitude response:
				# the ship's lift axis tilts with roll, producing coordinated climb/turn forces.
				var airspeed_m_s := velocity.length() * METRES_PER_UNIT
				if airspeed_m_s > 8.0:
					var air_velocity_direction := velocity.normalized()
					var lift_axis := ship_root.global_transform.basis.y
					var lift_direction := lift_axis - air_velocity_direction * lift_axis.dot(air_velocity_direction)
					if lift_direction.length_squared() > 0.0001:
						var lift_acceleration_m_s2 := minf(0.00008 * airspeed_m_s * airspeed_m_s * density_ratio, 25.0)
						velocity += lift_direction.normalized() * (lift_acceleration_m_s2 / METRES_PER_UNIT) * delta
				var shield_drag := 1.8 if thermal_shield_deployed else 1.0
				velocity *= 1.0 - clampf(0.035 * density_ratio * shield_drag * delta, 0.0, 0.2)
		if manual_brake > 0.01 and not autopilot_enabled and not orbit_insertion_active:
			# Retro-thrusters oppose current motion regardless of ship heading.
			# Stronger atmospheric braking gives mobile pilots landing-speed control.
			var brake_multiplier := 3.0 if environment_mode == "air" else 2.0
			velocity = velocity.move_toward(Vector3.ZERO, game_acceleration * brake_multiplier * manual_brake * delta)
		if autopilot_enabled and absf(autopilot_target.y - ship_root.global_position.y) < 3.0:
			velocity.y = move_toward(velocity.y, 0.0, game_acceleration * delta)
	if orbit_insertion_active and engine_online:
		var orbit_radial := ship_root.global_position - Vector3(0.0, -PLANET_RADIUS_UNITS, 0.0)
		var orbit_radius := maxf(orbit_radial.length(), 1.0)
		var radial_direction := orbit_radial.normalized()
		var tangent_direction := Vector3.FORWARD.cross(radial_direction).normalized()
		var desired_orbital_speed := sqrt(PLANET_MU_UNITS / orbit_radius)
		var radial_speed := velocity.dot(radial_direction)
		var tangential_speed := velocity.dot(tangent_direction)
		var velocity_correction := tangent_direction * (desired_orbital_speed - tangential_speed) - radial_direction * radial_speed
		var remaining_delta_v := velocity_correction.length()
		if remaining_delta_v > 0.0:
			velocity += velocity_correction.normalized() * minf(remaining_delta_v, game_acceleration * delta)
		if remaining_delta_v < 2.0:
			orbit_insertion_active = false
			orbit_hold_enabled = true
			control_mode = "autopilot"
			ship_status_changed.emit("Stable circular orbit achieved. Main engines can now coast; gravity maintains the trajectory.")
	if engine_online and fuel_kg > 0.0 and (absf(manual_forward) > 0.01 or absf(manual_vertical) > 0.01 or manual_brake > 0.01 or autopilot_enabled or orbit_insertion_active):
		fuel_kg = maxf(fuel_kg - total_mass * acceleration_m_s2 * delta / 2800000.0, 0.0)
	elif engine_online and fuel_kg <= 0.0:
		engine_online = false
		ship_status_changed.emit("Propellant depleted. Main drive shutdown.")
	ship_root.global_position += velocity * delta
	if environment_mode == "surface" and not autopilot_enabled and manual_vertical <= 0.0:
		var floor_y := maxf(_terrain_height(ship_root.global_position.x, ship_root.global_position.z), WATER_LEVEL)
		if landing_state == "AIRBORNE" and ship_root.global_position.y <= floor_y + 0.2 and velocity.y <= 0.0:
			var lateral_speed_m_s := Vector2(velocity.x, velocity.z).length() * METRES_PER_UNIT
			var vertical_speed_m_s := absf(velocity.y) * METRES_PER_UNIT
			_resolve_touchdown(vertical_speed_m_s, lateral_speed_m_s)
		ship_root.global_position.y = move_toward(ship_root.global_position.y, floor_y, 5.0 * delta)
		velocity.y = 0.0
		if landing_state != "AIRBORNE":
			velocity.x = move_toward(velocity.x, 0.0, 0.45 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 0.45 * delta)
	elif environment_mode == "water" and not autopilot_enabled and absf(manual_vertical) < 0.01:
		ship_root.global_position.y = move_toward(ship_root.global_position.y, WATER_LEVEL, 2.2 * delta)
		if absf(ship_root.global_position.y - WATER_LEVEL) < 0.05:
			velocity.y = 0.0
	if player_inside_before and is_instance_valid(player):
		player.global_position = ship_root.to_global(player_local_before)
	update_eva_oxygen(delta)
	if life_support_online:
		cabin_oxygen_percent = minf(cabin_oxygen_percent + 0.08 * delta, 100.0)
	else:
		cabin_oxygen_percent = maxf(cabin_oxygen_percent - 0.018 * delta, 0.0)
	status_elapsed += delta

func _carry_player(old_position: Vector3, new_position: Vector3) -> void:
	if not is_instance_valid(player):
		return
	var local_player := ship_root.to_local(player.global_position)
	var inside := absf(local_player.x) < 12.0 and local_player.z > -34.0 and local_player.z < 34.0 and local_player.y > -0.5 and local_player.y < 5.0
	if inside:
		player.global_position += new_position - old_position
	player_was_inside = inside

func _current_altitude() -> float:
	if orbit_hold_enabled:
		var radial := ship_root.global_position - Vector3(0.0, -PLANET_RADIUS_UNITS, 0.0)
		return maxf(radial.length() - PLANET_RADIUS_UNITS, 0.0)
	var local_surface := maxf(_terrain_height(ship_root.global_position.x, ship_root.global_position.z), WATER_LEVEL)
	return maxf(ship_root.global_position.y - local_surface, 0.0)

func _terrain_height(x: float, z: float) -> float:
	if is_instance_valid(world) and world.has_method("get_height_at"):
		return float(world.call("get_height_at", x, z))
	return 0.0

func get_status_report() -> String:
	var altitude := _current_altitude()
	var mass := dry_mass_kg + fuel_kg
	var acceleration := thrust_newtons / maxf(mass, 1.0)
	var gravity := PLANET_MU_UNITS / pow(PLANET_RADIUS_UNITS + altitude, 2.0)
	var orbital_speed := sqrt(PLANET_MU_UNITS / (PLANET_RADIUS_UNITS + altitude))
	var density := 1.225 * exp(-(altitude * METRES_PER_UNIT) / AIR_SCALE_HEIGHT_METRES)
	return "SHIP: %s\nMODE: %s  •  CONTROL: %s\nALTITUDE: %.1f m\nVELOCITY: %.1f m/s\nMASS: %.0f kg  •  FUEL: %.0f kg\nTHRUST: %.2f MN  •  a = F/m = %.2f m/s²\nLOCAL g: %.3f m/s²\nORBITAL SPEED ESTIMATE: %.0f m/s\nAIR DENSITY ESTIMATE: %.3f kg/m³\nTHERMAL LOAD: %.0f%% (PEAK %.0f%%)  •  SHIELD: %s  •  HULL: %.0f%%  •  ENGINE: %s  •  GEAR: %s  •  LANDING: %s  •  EVA O₂: %.0f%%  •  LIFE SUPPORT: %s  •  ORBIT STATE: %s" % [ship_name, environment_mode.to_upper(), control_mode.to_upper(), altitude * METRES_PER_UNIT, velocity.length() * METRES_PER_UNIT, mass, fuel_kg, thrust_newtons / 1000000.0, acceleration, gravity * METRES_PER_UNIT, orbital_speed * METRES_PER_UNIT, density, thermal_load, peak_thermal_load, "DEPLOYED" if thermal_shield_deployed else "RETRACTED", hull_integrity, "ONLINE" if engine_online else "OFFLINE", "DOWN" if landing_gear_deployed else "UP", landing_state, eva_oxygen_percent, "ONLINE" if life_support_online else "OFFLINE", ("HOLD" if orbit_hold_enabled else ("INSERTION BURN" if orbit_insertion_active else "OFF"))]

func scan_environment() -> String:
	var altitude := _current_altitude() * METRES_PER_UNIT
	var density := 1.225 * exp(-altitude / AIR_SCALE_HEIGHT_METRES)
	var pressure := 101325.0 * density / 1.225
	var depth := maxf(WATER_LEVEL - ship_root.global_position.y, 0.0) * METRES_PER_UNIT
	var water_pressure := 101325.0 + 1025.0 * 9.81 * depth
	return "SENSOR ARRAY\nAtmospheric density: %.4f kg/m³\nEstimated air pressure: %.0f Pa\nWater pressure at local depth: %.0f Pa\nSensor radius: %.0f km\nEnvironment: %s\nReadings are simplified local simulation estimates." % [density, pressure, water_pressure, sensor_range_km, environment_mode.to_upper()]

func upgrade_system(system_id: String) -> String:
	if not can_access_fabrication_terminal():
		return "Upgrade denied: access the fabrication console inside the ship."
	var costs := {"engine": 120, "hull": 90, "sensors": 75, "cargo": 80}
	if not costs.has(system_id):
		return "Unknown ship system."
	var current_level := int(upgrade_levels.get(system_id, 0))
	if current_level >= 3:
		return system_id.to_upper() + " system is already at maximum level 3."
	var material_cost := int(costs[system_id]) * (current_level + 1)
	if fuel_kg < 0.0:
		return "Upgrade unavailable."
	var inventory: Dictionary = {}
	if is_instance_valid(player):
		var survival := player.get_node_or_null("SurvivalController")
		if is_instance_valid(survival):
			inventory = survival.get("inventory")
	var metal := int(inventory.get("iron_ore", 0)) + int(inventory.get("stone", 0))
	if metal < material_cost:
		return "Upgrade level %d requires %d metal units (iron ore + stone)." % [current_level + 1, material_cost]
	var remaining := material_cost
	var iron_used := mini(remaining, int(inventory.get("iron_ore", 0)))
	inventory["iron_ore"] = int(inventory.get("iron_ore", 0)) - iron_used
	remaining -= iron_used
	inventory["stone"] = int(inventory.get("stone", 0)) - remaining
	upgrade_levels[system_id] = current_level + 1
	_refresh_upgrade_visuals()
	match system_id:
		"engine":
			thrust_newtons *= 1.18
		"hull":
			hull_integrity = minf(hull_integrity + 20.0, 200.0)
		"sensors":
			sensor_range_km *= 1.35
		"cargo":
			cargo_capacity_tonnes += 50.0
	_save_ship_config()
	if is_instance_valid(player):
		var survival := player.get_node_or_null("SurvivalController")
		if is_instance_valid(survival):
			survival.emit_signal("inventory_changed", inventory, "Ship " + system_id + " upgrade installed.")
	return system_id.to_upper() + " upgrade installed. Level %d." % int(upgrade_levels[system_id])



func set_hull_color(next_color: Color) -> void:
	hull_color = next_color
	_apply_hull_color()
	_save_ship_config()
	ship_status_changed.emit("Hull finish updated.")

func _apply_hull_color() -> void:
	if not is_instance_valid(ship_root):
		return
	for node_name in ["MainKeel", "PortHullFore", "PortHullAft", "StarboardHullFore", "StarboardHullAft", "BowHull", "SternHull"]:
		var mesh_instance := ship_root.get_node_or_null(node_name + "/MeshInstance3D") as MeshInstance3D
		if not is_instance_valid(mesh_instance):
			continue
		var material := mesh_instance.material_override as StandardMaterial3D
		if is_instance_valid(material):
			material.albedo_color = hull_color

func _refresh_upgrade_visuals() -> void:
	var previous := ship_root.get_node_or_null("InstalledShipModules")
	if is_instance_valid(previous):
		previous.queue_free()
	var modules := Node3D.new()
	modules.name = "InstalledShipModules"
	ship_root.add_child(modules)
	var engine_level := int(upgrade_levels.get("engine", 0))
	for index in range(engine_level):
		var offset := float(index) * 1.6
		_add_box(modules, "PortAuxiliaryThruster_%d" % index, Vector3(2.0, 2.2, 3.2), Vector3(-9.0, -0.5, 36.0 + offset), Color(0.12, 0.36, 0.48), false)
		_add_box(modules, "StarboardAuxiliaryThruster_%d" % index, Vector3(2.0, 2.2, 3.2), Vector3(9.0, -0.5, 36.0 + offset), Color(0.12, 0.36, 0.48), false)
	var hull_level := int(upgrade_levels.get("hull", 0))
	for index in range(hull_level):
		var z_pos := -23.0 + float(index % 6) * 9.0
		var side := -13.7 if index % 2 == 0 else 13.7
		_add_box(modules, "ArmorModule_%d" % index, Vector3(0.45, 2.8, 6.0), Vector3(side, 2.0, z_pos), Color(0.28, 0.39, 0.48), false)
	var sensor_level := int(upgrade_levels.get("sensors", 0))
	if sensor_level > 0:
		_add_box(modules, "SensorMast", Vector3(0.45, 3.2 + float(sensor_level), 0.45), Vector3(0.0, 7.0, -20.0), Color(0.24, 0.48, 0.58), false)
		_add_box(modules, "SensorDish", Vector3(2.8 + float(sensor_level), 0.25, 2.8 + float(sensor_level)), Vector3(0.0, 9.0 + float(sensor_level), -20.0), Color(0.42, 0.66, 0.72), false)
	var cargo_level := int(upgrade_levels.get("cargo", 0))
	for index in range(cargo_level):
		var side := -9.5 if index % 2 == 0 else 9.5
		var row := float(index / 2)
		_add_box(modules, "CargoPod_%d" % index, Vector3(3.8, 2.8, 4.5), Vector3(side, 1.8, 19.0 + row * 5.5), Color(0.38, 0.31, 0.20), false)

func can_access_cargo_terminal() -> bool:
	if orbital_station_docked and (is_player_inside_ship() or is_player_at_orbital_service("market")):
		return true
	if not is_player_inside_ship():
		return false
	return String(get_nearby_station().get("id", "")) == "cargo"

func can_access_engineering_terminal() -> bool:
	if orbital_station_docked and (is_player_inside_ship() or is_player_at_orbital_service("engineering")):
		return true
	if not is_player_inside_ship():
		return false
	return String(get_nearby_station().get("id", "")) == "engineering"

func can_access_fabrication_terminal() -> bool:
	if not is_player_inside_ship():
		return false
	return String(get_nearby_station().get("id", "")) == "fabrication"

func apply_fuel_service(amount_kg: float) -> float:
	if not can_access_engineering_terminal() or amount_kg <= 0.0:
		return 0.0
	var accepted := minf(amount_kg, maxf(750000.0 - fuel_kg, 0.0))
	if accepted <= 0.0:
		return 0.0
	fuel_kg += accepted
	_save_ship_config()
	ship_status_changed.emit("Engineering refuel complete: +%.0f kg." % accepted)
	return accepted

func apply_hull_repair(amount_percent: float) -> float:
	if not can_access_engineering_terminal() or amount_percent <= 0.0:
		return 0.0
	var repaired := minf(amount_percent, maxf(100.0 - hull_integrity, 0.0))
	if repaired <= 0.0:
		return 0.0
	hull_integrity += repaired
	_save_ship_config()
	ship_status_changed.emit("Hull repair complete: +%.1f%% integrity." % repaired)
	return repaired

func get_cargo_mass_kg() -> float:
	var total := 0.0
	for item_id in ship_cargo:
		total += float(CARGO_ITEM_MASS_KG.get(String(item_id), 1.0)) * float(ship_cargo[item_id])
	return total

func get_cargo_manifest() -> Dictionary:
	return ship_cargo.duplicate(true)

func get_cargo_item_mass_kg(item_id: String) -> float:
	return float(CARGO_ITEM_MASS_KG.get(item_id, 0.0))

func get_cargo_status_report() -> String:
	var lines: Array[String] = ["CARGO HOLD  •  %.1f / %.1f TONNES" % [get_cargo_mass_kg() / 1000.0, cargo_capacity_tonnes]]
	if ship_cargo.is_empty():
		lines.append("Manifest empty.")
	else:
		for item_id in ship_cargo.keys():
			lines.append("%s  ×%d" % [String(item_id).replace("_", " ").to_upper(), int(ship_cargo[item_id])])
	return "\n".join(lines)

func transfer_cargo_to_ship(item_id: String, amount: int) -> bool:
	if not can_access_cargo_terminal():
		ship_status_changed.emit("Cargo terminal access requires the crew member to be at the cargo hold console.")
		return false
	if amount < 1 or not CARGO_ITEM_MASS_KG.has(item_id) or not is_instance_valid(player):
		return false
	var survival := player.get_node_or_null("SurvivalController")
	if not is_instance_valid(survival):
		return false
	var inventory: Dictionary = survival.get("inventory")
	if int(inventory.get(item_id, 0)) < amount:
		return false
	var added_mass := float(CARGO_ITEM_MASS_KG[item_id]) * float(amount)
	if get_cargo_mass_kg() + added_mass > cargo_capacity_tonnes * 1000.0:
		ship_status_changed.emit("Cargo transfer blocked: hold capacity exceeded.")
		return false
	inventory[item_id] = int(inventory[item_id]) - amount
	ship_cargo[item_id] = int(ship_cargo.get(item_id, 0)) + amount
	survival.emit_signal("inventory_changed", inventory, "Loaded %s ×%d into ship cargo." % [item_id.replace("_", " "), amount])
	_save_ship_config()
	return true

func transfer_cargo_to_player(item_id: String, amount: int) -> bool:
	if not can_access_cargo_terminal():
		ship_status_changed.emit("Cargo terminal access requires the crew member to be at the cargo hold console.")
		return false
	if amount < 1 or int(ship_cargo.get(item_id, 0)) < amount or not is_instance_valid(player):
		return false
	var survival := player.get_node_or_null("SurvivalController")
	if not is_instance_valid(survival):
		return false
	var inventory: Dictionary = survival.get("inventory")
	if not inventory.has(item_id):
		return false
	ship_cargo[item_id] = int(ship_cargo[item_id]) - amount
	if int(ship_cargo[item_id]) <= 0:
		ship_cargo.erase(item_id)
	inventory[item_id] = int(inventory.get(item_id, 0)) + amount
	survival.emit_signal("inventory_changed", inventory, "Unloaded %s ×%d from ship cargo." % [item_id.replace("_", " "), amount])
	_save_ship_config()
	return true

func rename_ship(next_name: String) -> bool:
	var clean_name := next_name.strip_edges()
	if clean_name.is_empty():
		return false
	ship_name = clean_name.substr(0, 32)
	_save_ship_config()
	ship_status_changed.emit("Vessel designation updated: " + ship_name)
	return true

func _load_ship_config() -> void:
	if ship_config.load("user://terra_ship.cfg") != OK:
		return
	ship_name = String(ship_config.get_value("ship", "name", ship_name))
	hull_color = ship_config.get_value("ship", "hull_color", hull_color)
	intro_pending = bool(ship_config.get_value("ship", "intro_pending", intro_pending))
	fuel_kg = float(ship_config.get_value("ship", "fuel_kg", fuel_kg))
	thrust_newtons = float(ship_config.get_value("ship", "thrust_newtons", thrust_newtons))
	hull_integrity = float(ship_config.get_value("ship", "hull_integrity", hull_integrity))
	sensor_range_km = float(ship_config.get_value("ship", "sensor_range_km", sensor_range_km))
	cargo_capacity_tonnes = float(ship_config.get_value("ship", "cargo_capacity_tonnes", cargo_capacity_tonnes))
	upgrade_levels = ship_config.get_value("ship", "upgrade_levels", upgrade_levels)
	var saved_cargo: Variant = ship_config.get_value("ship", "cargo_manifest", {})
	if saved_cargo is Dictionary:
		ship_cargo = saved_cargo.duplicate(true)
	life_support_online = bool(ship_config.get_value("ship", "life_support_online", life_support_online))
	cabin_oxygen_percent = float(ship_config.get_value("ship", "cabin_oxygen_percent", cabin_oxygen_percent))
	engine_online = bool(ship_config.get_value("ship", "engine_online", engine_online))
	landing_gear_deployed = bool(ship_config.get_value("ship", "landing_gear_deployed", landing_gear_deployed))
	orbit_hold_enabled = bool(ship_config.get_value("ship", "orbit_hold_enabled", orbit_hold_enabled))
	orbit_insertion_active = bool(ship_config.get_value("ship", "orbit_insertion_active", orbit_insertion_active))
	var saved_velocity: Variant = ship_config.get_value("ship", "velocity", [])
	if saved_velocity is Array and saved_velocity.size() == 3:
		velocity = Vector3(float(saved_velocity[0]), float(saved_velocity[1]), float(saved_velocity[2]))
	var saved_position: Variant = ship_config.get_value("ship", "position", [])
	if saved_position is Array and saved_position.size() == 3:
		saved_ship_position = Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))
		has_saved_ship_position = true

func _save_ship_config() -> void:
	ship_config.set_value("ship", "name", ship_name)
	ship_config.set_value("ship", "hull_color", hull_color)
	ship_config.set_value("ship", "intro_pending", intro_pending)
	ship_config.set_value("ship", "fuel_kg", fuel_kg)
	ship_config.set_value("ship", "thrust_newtons", thrust_newtons)
	ship_config.set_value("ship", "hull_integrity", hull_integrity)
	ship_config.set_value("ship", "sensor_range_km", sensor_range_km)
	ship_config.set_value("ship", "cargo_capacity_tonnes", cargo_capacity_tonnes)
	ship_config.set_value("ship", "upgrade_levels", upgrade_levels)
	ship_config.set_value("ship", "cargo_manifest", ship_cargo)
	ship_config.set_value("ship", "life_support_online", life_support_online)
	ship_config.set_value("ship", "cabin_oxygen_percent", cabin_oxygen_percent)
	ship_config.set_value("ship", "engine_online", engine_online)
	ship_config.set_value("ship", "landing_gear_deployed", landing_gear_deployed)
	ship_config.set_value("ship", "orbit_hold_enabled", orbit_hold_enabled)
	ship_config.set_value("ship", "orbit_insertion_active", orbit_insertion_active)
	ship_config.set_value("ship", "velocity", [velocity.x, velocity.y, velocity.z])
	if is_instance_valid(ship_root):
		ship_config.set_value("ship", "position", [ship_root.global_position.x, ship_root.global_position.y, ship_root.global_position.z])
		ship_config.set_value("ship", "rotation_y", ship_root.rotation.y)
	ship_config.save("user://terra_ship.cfg")

func complete_intro_spawn() -> void:
	intro_pending = false
	_save_ship_config()

func save_ship() -> void:
	_save_ship_config()

func get_ship_position() -> Vector3:
	return ship_root.global_position if is_instance_valid(ship_root) else Vector3.ZERO

func is_player_inside_ship() -> bool:
	if not is_instance_valid(ship_root) or not is_instance_valid(player):
		return false
	var local_player := ship_root.to_local(player.global_position)
	return absf(local_player.x) < 12.0 and local_player.z > -34.0 and local_player.z < 34.0 and local_player.y > -0.5 and local_player.y < 5.0
