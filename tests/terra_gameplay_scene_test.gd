extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var configured_scene := String(ProjectSettings.get_setting("application/run/main_scene", ""))
	if configured_scene != "res://scenes/launcher.tscn":
		_fail("Terra must boot through the world launcher, not directly into a legacy game mode")
		return
	var launcher_packed := load("res://scenes/launcher.tscn") as PackedScene
	if launcher_packed == null:
		_fail("The configured Terra launcher scene could not be loaded")
		return
	var launcher := launcher_packed.instantiate()
	root.add_child(launcher)
	var launcher_ready := false
	for frame in range(600):
		await process_frame
		if bool(launcher.get("is_ready")):
			launcher_ready = true
			break
		if launcher.call("current_error_visible"):
			break
	if not launcher_ready:
		var failure := String(launcher.get("startup_failure"))
		_fail("Terra launcher did not finish preparing the playable spacecraft world: " + failure)
		return
	launcher.queue_free()
	await process_frame

	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Could not load scenes/main.tscn")
		return

	var game := packed.instantiate()
	root.add_child(game)

	var startup_complete := false
	for frame in range(600):
		await process_frame
		var diagnostics: ConfigFile = game.get("startup_diagnostics")
		if diagnostics != null and String(diagnostics.get_value("startup", "last_stage", "")) == "complete":
			startup_complete = true
			break

	if not startup_complete:
		var diagnostics: ConfigFile = game.get("startup_diagnostics")
		var last_stage := "diagnostics unavailable"
		if diagnostics != null:
			last_stage = String(diagnostics.get_value("startup", "last_stage", "unknown"))
		_fail("Gameplay startup did not complete; last stage: " + last_stage)
		return

	var player := game.get("player") as CharacterBody3D
	if player == null or not is_instance_valid(player):
		_fail("Gameplay scene completed without a Player CharacterBody3D")
		return

	var astronaut := player.get_node_or_null("AstronautVisual")
	if astronaut == null or astronaut.get_node_or_null("Helmet") == null or astronaut.get_node_or_null("Visor") == null or astronaut.get_node_or_null("LifeSupportPack") == null:
		_fail("Player is missing the procedural EVA suit, helmet visor, or life-support pack")
		return
	if _count_meshes(astronaut) < 20:
		_fail("Astronaut visual does not contain the expected articulated suit geometry")
		return

	var camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if camera == null or not camera.current:
		_fail("Player camera is missing or is not the active camera")
		return

	var world := game.get("world") as Node3D
	if world == null or world.get_child_count() == 0:
		_fail("WorldStreamer did not produce any world chunks")
		return
	var voxel_streamer := game.get("voxel_streamer") as Node3D
	if is_instance_valid(voxel_streamer):
		for frame in range(120):
			await process_frame
			var stream_stats: Dictionary = voxel_streamer.call("get_stream_stats")
			if int(stream_stats.get("loaded_chunks", 0)) > 0 and _count_meshes(voxel_streamer) > 0:
				break
		if _count_meshes(voxel_streamer) == 0:
			_fail("The new voxel world did not generate visible spherical terrain geometry")
			return
	elif _count_meshes(world) == 0:
		_fail("Legacy terrain chunks contain no visible mesh instances")
		return

	var ship_system := game.get_node_or_null("ShipSystem")
	var ship := ship_system.get_node_or_null("TerraExplorer") if ship_system != null else null
	if ship == null or _count_meshes(ship) == 0:
		_fail("The spacecraft was not built with visible mesh geometry")
		return

	var orbital_station: Node3D = ship_system.get("orbital_station") as Node3D
	if orbital_station == null or orbital_station.name != "FrontierOrbitalStation":
		_fail("Frontier 01 orbital station was not constructed")
		return
	var denied_docking := bool(ship_system.call("request_orbital_docking"))
	if denied_docking:
		_fail("Orbital station allowed docking without a stable orbital approach")
		return
	var station_before_motion: Vector3 = orbital_station.global_position
	var station_orbit_radius_before := (station_before_motion - Vector3(0.0, -637100.0, 0.0)).length()
	ship_system.call("_advance_orbital_station", 1.0)
	var station_position: Vector3 = orbital_station.global_position
	if station_position.distance_to(station_before_motion) < 100.0:
		_fail("Frontier 01 did not advance along its orbital path")
		return
	if absf((station_position - Vector3(0.0, -637100.0, 0.0)).length() - station_orbit_radius_before) > 1.0:
		_fail("Frontier 01 orbital motion did not preserve its circular orbit radius")
		return
	if orbital_station.get_node_or_null("DockingDeck") == null or orbital_station.get_node_or_null("HabitatFloor") == null:
		_fail("Frontier 01 walkable docking deck and habitat floor were not constructed")
		return
	var station_services: Dictionary = ship_system.get("orbital_station_services")
	if not station_services.has("market") or not station_services.has("engineering") or not station_services.has("missions"):
		_fail("Frontier 01 did not construct its trade, engineering, and mission terminals")
		return
	for crew_id in ["Quartermaster", "Engineer", "Dispatcher"]:
		var crew_member := orbital_station.get_node_or_null("StationCrew_" + crew_id)
		if crew_member == null or _count_meshes(crew_member) < 8:
			_fail("Frontier 01 station crew visual missing: " + crew_id)
			return
	var station_radial := station_position - Vector3(0.0, -637100.0, 0.0)
	var station_tangent := Vector3.FORWARD.cross(station_radial.normalized()).normalized()
	var station_speed := sqrt(3.986004418e11 / station_radial.length())
	var docking_ship_root := ship_system.get("ship_root") as Node3D
	var saved_ship_position: Vector3 = docking_ship_root.global_position
	var saved_ship_velocity: Vector3 = ship_system.get("velocity")
	var saved_orbit_hold := bool(ship_system.get("orbit_hold_enabled"))
	var saved_environment_mode := String(ship_system.get("environment_mode"))
	docking_ship_root.global_position = station_position + Vector3(0.0, 0.0, 40.0)
	var saved_player_transform: Transform3D = player.global_transform
	player.global_position = docking_ship_root.to_global(Vector3(10.5, 1.15, 0.0))
	ship_system.set("velocity", station_tangent * station_speed)
	ship_system.set("orbit_hold_enabled", true)
	ship_system.set("environment_mode", "space")
	var approach_status: Dictionary = ship_system.call("get_orbital_station_status")
	if not bool(approach_status.get("can_dock", false)):
		_fail("A stable, velocity-matched approach inside docking range was rejected")
		return
	if not bool(ship_system.call("request_orbital_docking")) or not bool(ship_system.get("orbital_station_docked")):
		_fail("Frontier 01 failed to engage docking clamps")
		return
	if not bool(ship_system.call("can_access_cargo_terminal")) or not bool(ship_system.call("can_access_engineering_terminal")):
		_fail("Orbital station did not unlock cargo and engineering services while docked")
		return
	var station_gravity: Node = player.get_node_or_null("PlanetGravity")
	if station_gravity == null or (station_gravity.call("radial_up") as Vector3).dot(orbital_station.global_transform.basis.y) < 0.99:
		_fail("Crew gravity was not aligned with the rotating station deck")
		return
	if String(ship_system.call("get_airlock_prompt")) != "OPEN AIRLOCK" or not bool(ship_system.call("use_airlock")):
		_fail("Docked ship airlock could not open to the station access deck")
		return
	if String(ship_system.call("get_airlock_prompt")) != "EXIT SHIP" or not bool(ship_system.call("use_airlock")):
		_fail("Crew could not exit the docked ship onto Frontier 01")
		return
	var crew_station_local: Vector3 = orbital_station.to_local(player.global_position)
	if crew_station_local.x < -190.0 or crew_station_local.x > -40.0 or absf(crew_station_local.z + 55.0) > 10.0:
		_fail("Docked ship airlock did not place crew on the station access deck")
		return
	if bool(ship_system.call("can_access_cargo_terminal")):
		_fail("Station cargo services were accessible away from the trade terminal")
		return
	player.global_position = (station_services["market"] as Node3D).global_position
	var nearby_orbital_service: Dictionary = ship_system.call("get_nearby_orbital_service")
	if String(nearby_orbital_service.get("id", "")) != "market" or not bool(ship_system.call("can_access_cargo_terminal")):
		_fail("Frontier 01 trade terminal did not register as the active service interaction")
		return
	var station_market_manifest: Dictionary = ship_system.call("get_cargo_manifest")
	var station_market_credits := int(game.get("credits"))
	var station_market_cost := int(game.call("buy_cargo", "iron_ore", 2))
	if station_market_cost != 36 or int(game.get("credits")) != station_market_credits - 36 or int(ship_system.call("get_cargo_manifest").get("iron_ore", 0)) != int(station_market_manifest.get("iron_ore", 0)) + 2:
		_fail("Frontier 01 market could not purchase cargo into the ship manifest")
		return
	if int(game.call("sell_cargo", "iron_ore", 1)) != 18:
		_fail("Frontier 01 market could not sell cargo from the ship manifest")
		return
	player.global_position = (station_services["engineering"] as Node3D).global_position
	nearby_orbital_service = ship_system.call("get_nearby_orbital_service")
	if String(nearby_orbital_service.get("id", "")) != "engineering" or not bool(ship_system.call("can_access_engineering_terminal")):
		_fail("Frontier 01 engineering terminal did not grant repair and refuel access")
		return
	ship_system.set("fuel_kg", 700000.0)
	ship_system.set("hull_integrity", 80.0)
	ship_system.call("save_ship")
	if not bool(game.call("purchase_ship_fuel", 50000.0)) or float(ship_system.get("fuel_kg")) != 750000.0:
		_fail("Frontier 01 engineering console could not refuel the docked ship")
		return
	if not bool(game.call("purchase_hull_repair", 10.0)) or float(ship_system.get("hull_integrity")) != 90.0:
		_fail("Frontier 01 engineering console could not repair the docked ship")
		return
	player.global_position = (station_services["missions"] as Node3D).global_position
	nearby_orbital_service = ship_system.call("get_nearby_orbital_service")
	if String(nearby_orbital_service.get("id", "")) != "missions":
		_fail("Frontier 01 mission board did not register its physical interaction range")
		return
	player.global_position = (station_services["market"] as Node3D).global_position
	if bool(game.call("accept_contract", "orbital_relic_05")):
		_fail("Station-only orbital salvage contract was accepted away from the mission board")
		return
	player.global_position = (station_services["missions"] as Node3D).global_position
	var station_contracts: Array = game.call("get_contract_board")
	var relic_available := false
	for contract in station_contracts:
		if String(contract.get("id", "")) == "orbital_relic_05":
			relic_available = bool(contract.get("available", false))
	if not relic_available or not bool(game.call("accept_contract", "orbital_relic_05")):
		_fail("Frontier 01 mission board could not offer its station-only salvage contract")
		return
	player.global_position = docking_ship_root.to_global(Vector3(18.5, 1.15, 0.0))
	if String(ship_system.call("get_airlock_prompt")) != "BOARD SHIP" or not bool(ship_system.call("use_airlock")):
		_fail("Crew could not return from the station and reseal the ship airlock")
		return
	if not bool(ship_system.call("undock_from_orbital_station")) or bool(ship_system.get("orbital_station_docked")):
		_fail("Frontier 01 failed to release docking clamps")
		return
	if (station_gravity.get("up_override") as Vector3).length_squared() > 0.0001:
		_fail("Planetary gravity override was not released after undocking")
		return
	docking_ship_root.global_position = saved_ship_position
	player.global_transform = saved_player_transform
	ship_system.set("velocity", saved_ship_velocity)
	ship_system.set("orbit_hold_enabled", saved_orbit_hold)
	ship_system.set("environment_mode", saved_environment_mode)
	if not bool(ship_system.call("engage_orbital_station_autopilot")):
		_fail("Frontier 01 autopilot could not plot a station intercept")
		return
	if not bool(ship_system.get("orbit_transfer_requested")) or (ship_system.get("autopilot_target") as Vector3).distance_to(orbital_station.global_position) > 0.1:
		_fail("Frontier 01 autopilot did not target the orbital station")
		return
	ship_system.call("cancel_autopilot")

	var helm_station: Node3D = ship_system.get("station_nodes").get("helm") as Node3D
	if helm_station == null:
		_fail("The spacecraft helm station was not constructed")
		return
	player.global_position = helm_station.global_position + Vector3(0.0, 0.0, 2.5)
	var nearby_station: Dictionary = ship_system.call("get_nearby_station")
	if String(nearby_station.get("id", "")) != "helm":
		_fail("The player could not detect the nearby helm console")
		return
	if not bool(ship_system.call("activate_station", "helm")):
		_fail("The player could not activate the nearby helm console")
		return
	ship_system.call("set_manual_input", "pitch", 1.0)
	ship_system.call("set_manual_input", "roll", -1.0)
	if not is_equal_approx(float(ship_system.get("manual_pitch")), 1.0) or not is_equal_approx(float(ship_system.get("manual_roll")), -1.0):
		_fail("Helm pitch and roll controls did not accept input")
		return
	ship_system.call("set_manual_input", "pitch", 0.0)
	ship_system.call("set_manual_input", "roll", 0.0)

	if not bool(ship_system.call("set_landing_gear", false)) or bool(ship_system.get("landing_gear_deployed")):
		_fail("Landing gear did not retract on command")
		return
	if not bool(ship_system.call("set_landing_gear", true)) or not bool(ship_system.get("landing_gear_deployed")):
		_fail("Landing gear did not deploy at safe landing speed and altitude")
		return
	if not String(ship_system.call("get_status_report")).contains("GEAR: DOWN"):
		_fail("Flight telemetry did not report landing gear state")
		return
	ship_system.set("landing_state", "AIRBORNE")
	var hull_before_safe_landing := float(ship_system.get("hull_integrity"))
	if String(ship_system.call("_resolve_touchdown", 5.0)) != "LANDED" or not is_equal_approx(float(ship_system.get("hull_integrity")), hull_before_safe_landing):
		_fail("Safe touchdown with deployed gear should land without hull damage")
		return
	ship_system.set("landing_state", "AIRBORNE")
	ship_system.call("set_landing_gear", false)
	var hull_before_hard_landing := float(ship_system.get("hull_integrity"))
	if String(ship_system.call("_resolve_touchdown", 18.0)) != "HARD LANDING" or float(ship_system.get("hull_integrity")) >= hull_before_hard_landing:
		_fail("Unsafe touchdown without landing gear should damage the hull")
		return
	ship_system.call("set_landing_gear", true)
	ship_system.set("landing_state", "LANDED")

	var ship_root := ship_system.get("ship_root") as Node3D
	player.global_position = ship_root.to_global(Vector3(10.0, 1.15, 0.0))
	if String(ship_system.call("get_airlock_prompt")) != "OPEN AIRLOCK":
		_fail("The interior airlock interaction prompt did not appear")
		return
	if not bool(ship_system.call("use_airlock")) or not bool(ship_system.get("airlock_open")):
		_fail("The airlock could not open from inside the landed ship")
		return
	if String(ship_system.call("get_airlock_prompt")) != "EXIT SHIP":
		_fail("The open airlock did not offer an EVA exit")
		return
	if not bool(ship_system.call("use_airlock")) or String(ship_system.call("get_airlock_prompt")) != "BOARD SHIP":
		_fail("The astronaut could not transition outside through the airlock")
		return
	if not bool(ship_system.call("use_airlock")) or bool(ship_system.get("airlock_open")):
		_fail("The astronaut could not re-board and reseal the airlock")
		return
	player.global_position = ship_root.to_global(Vector3(18.5, 1.15, 0.0))
	ship_system.set("eva_oxygen_percent", 50.0)
	ship_system.call("update_eva_oxygen", 10.0)
	if float(ship_system.call("get_eva_oxygen_percent")) >= 50.0:
		_fail("EVA suit oxygen did not drain while the astronaut was outside")
		return
	player.global_position = ship_root.to_global(Vector3(10.5, 1.15, 0.0))
	ship_system.call("update_eva_oxygen", 100.0)
	if float(ship_system.call("get_eva_oxygen_percent")) <= 50.0:
		_fail("EVA suit oxygen did not recharge inside the pressurized ship")
		return
	ship_system.call("toggle_life_support")
	var oxygen_before_offline := float(ship_system.call("get_eva_oxygen_percent"))
	ship_system.call("update_eva_oxygen", 10.0)
	if float(ship_system.call("get_eva_oxygen_percent")) >= oxygen_before_offline:
		_fail("EVA suit oxygen incorrectly recharged with ship life support offline")
		return
	ship_system.call("toggle_life_support")
	var survival_controller: Node = player.get_node("SurvivalController")
	var inventory: Dictionary = survival_controller.get("inventory")
	ship_system.set("ship_cargo", {})
	inventory["stone"] = 12
	player.global_position = ship_root.to_global(Vector3(0.0, 1.15, 0.0))
	if bool(ship_system.call("transfer_cargo_to_ship", "stone", 1)):
		_fail("Cargo transfer was allowed away from the cargo hold terminal")
		return
	player.global_position = ship_root.to_global(Vector3(4.0, 1.15, 12.0))
	if not bool(ship_system.call("can_access_cargo_terminal")):
		_fail("Cargo terminal did not recognize the astronaut at the cargo hold station")
		return
	ship_system.set("cargo_capacity_tonnes", 0.01)
	if not bool(ship_system.call("transfer_cargo_to_ship", "stone", 4)):
		_fail("Cargo hold could not accept a valid backpack transfer")
		return
	if int(inventory.get("stone", 0)) != 8 or int(ship_system.call("get_cargo_manifest").get("stone", 0)) != 4:
		_fail("Cargo loading did not move items between backpack and ship manifest")
		return
	if not bool(ship_system.call("transfer_cargo_to_player", "stone", 2)):
		_fail("Cargo hold could not unload resources to the backpack")
		return
	if int(inventory.get("stone", 0)) != 10 or int(ship_system.call("get_cargo_manifest").get("stone", 0)) != 2:
		_fail("Cargo unloading did not restore the correct item counts")
		return
	ship_system.set("cargo_capacity_tonnes", 0.001)
	if bool(ship_system.call("transfer_cargo_to_ship", "stone", 10)):
		_fail("Cargo hold accepted a transfer beyond its mass capacity")
		return
	ship_system.set("cargo_capacity_tonnes", 250.0)
	var starting_credits := int(game.get("credits"))
	if not bool(game.call("accept_contract", "ore_survey_01")):
		_fail("Mission board could not accept an available resource delivery contract")
		return
	if bool(game.call("accept_contract", "ore_survey_01")):
		_fail("Mission board allowed the same contract to be accepted twice")
		return
	var contract_cargo: Dictionary = ship_system.call("get_cargo_manifest")
	contract_cargo["iron_ore"] = 5
	ship_system.set("ship_cargo", contract_cargo)
	player.global_position = ship_root.to_global(Vector3(0.0, 1.15, 0.0))
	if bool(game.call("deliver_contract", "ore_survey_01")):
		_fail("A resource delivery contract was completed away from the cargo terminal")
		return
	player.global_position = ship_root.to_global(Vector3(4.0, 1.15, 12.0))
	if not bool(game.call("deliver_contract", "ore_survey_01")):
		_fail("A valid resource delivery contract could not be completed at the cargo terminal")
		return
	if int(game.get("credits")) != starting_credits + 450 or int(ship_system.call("get_cargo_manifest").get("iron_ore", 0)) != 0:
		_fail("Contract delivery did not consume the shipment and award the correct credits")
		return
	if bool(game.call("accept_contract", "ore_survey_01")):
		_fail("A completed contract could be accepted again for duplicate rewards")
		return
	var saved_world: Dictionary = game.get("save_manager").call("load_world_data", String(game.get("world_id")))
	var saved_economy: Dictionary = saved_world.get("economy", {})
	if int(saved_economy.get("credits", 0)) != int(game.get("credits")) or not saved_economy.get("completed_contract_ids", []).has("ore_survey_01"):
		_fail("Credits and completed contract records were not persisted to the world save")
		return
	var credits_before_sale := int(game.get("credits"))
	if int(game.call("sell_cargo", "stone", 2)) != 6 or int(game.get("credits")) != credits_before_sale + 6:
		_fail("Cargo market did not sell the selected shipment at its listed unit price")
		return
	if int(ship_system.call("get_cargo_manifest").get("stone", 0)) != 0:
		_fail("Cargo market sale did not remove sold items from the ship manifest")
		return
	var credits_before_purchase := int(game.get("credits"))
	var purchase_cost := int(game.call("buy_cargo", "iron_ore", 2))
	if purchase_cost != 36 or int(game.get("credits")) != credits_before_purchase - 36 or int(ship_system.call("get_cargo_manifest").get("iron_ore", 0)) != 2:
		_fail("Cargo market purchase did not charge credits and add the requested shipment")
		return
	ship_system.set("cargo_capacity_tonnes", 0.0001)
	if int(game.call("buy_cargo", "iron_ore", 100)) != 0:
		_fail("Cargo market accepted a purchase beyond remaining hold capacity")
		return
	ship_system.set("cargo_capacity_tonnes", 250.0)
	var sale_save: Dictionary = game.get("save_manager").call("load_world_data", String(game.get("world_id")))
	if int(sale_save.get("economy", {}).get("credits", 0)) != int(game.get("credits")):
		_fail("Cargo market credits were not saved to the world economy")
		return
	var survey_credits := int(game.get("credits"))
	if not bool(game.call("accept_contract", "planetary_survey_04")):
		_fail("Mission board could not accept the planetary survey contract")
		return
	if bool(game.call("deliver_contract", "planetary_survey_04")):
		_fail("Survey contract completed without a new landmark discovery")
		return
	var discoveries: Array = game.get("discovered_landmarks")
	discoveries.append({"id": "smoke_test_landmark", "name": "Smoke Test Landmark", "type": "test", "x": 0.0, "z": 0.0})
	if not bool(game.call("deliver_contract", "planetary_survey_04")):
		_fail("Survey contract did not complete after discovering a new landmark")
		return
	if int(game.get("credits")) != survey_credits + 700:
		_fail("Survey contract did not award its configured credit reward")
		return
	var survey_save: Dictionary = game.get("save_manager").call("load_world_data", String(game.get("world_id")))
	if not survey_save.get("economy", {}).get("completed_contract_ids", []).has("planetary_survey_04"):
		_fail("Survey contract completion was not persisted")
		return
	var survey_report := String(game.call("scan_planetary_surface", 180.0))
	if not survey_report.contains("PLANETARY SURVEY") or not survey_report.contains("RESOURCE DEPOSITS"):
		_fail("Planetary survey scanner did not return a structured surface report")
		return

	var engineering_station: Node3D = ship_system.get("station_nodes").get("engineering") as Node3D
	player.global_position = ship_root.to_global(Vector3(0.0, 1.15, 0.0))
	if bool(game.call("purchase_ship_fuel", 50000.0)):
		_fail("Engineering refuel was allowed away from the engineering console")
		return
	player.global_position = engineering_station.global_position
	ship_system.set("fuel_kg", 700000.0)
	ship_system.call("save_ship")
	var fuel_before_service := float(ship_system.get("fuel_kg"))
	var credits_before_service := int(game.get("credits"))
	if not bool(game.call("purchase_ship_fuel", 50000.0)):
		_fail("Engineering console could not sell a valid fuel refill")
		return
	if float(ship_system.get("fuel_kg")) != fuel_before_service + 50000.0 or int(game.get("credits")) != credits_before_service - 50:
		_fail("Fuel service did not apply the correct fuel quantity and credit charge")
		return
	ship_system.set("hull_integrity", 80.0)
	ship_system.call("save_ship")
	credits_before_service = int(game.get("credits"))
	if not bool(game.call("purchase_hull_repair", 10.0)):
		_fail("Engineering console could not repair damaged hull integrity")
		return
	if float(ship_system.get("hull_integrity")) != 90.0 or int(game.get("credits")) != credits_before_service - 50:
		_fail("Hull repair did not apply the correct repair and credit charge")
		return
	var service_save: Dictionary = game.get("save_manager").call("load_world_data", String(game.get("world_id")))
	if int(service_save.get("economy", {}).get("credits", -1)) != int(game.get("credits")):
		_fail("Engineering service charges were not persisted with the world economy")
		return

	var fabricator: Node3D = ship_system.get("station_nodes").get("fabrication") as Node3D
	player.global_position = ship_root.to_global(Vector3(0.0, 1.15, 0.0))
	inventory["iron_ore"] = 120
	if not String(ship_system.call("upgrade_system", "engine")).contains("fabrication console"):
		_fail("Ship upgrade was allowed without visiting the fabrication console")
		return
	player.global_position = fabricator.global_position
	var upgrade_result := String(ship_system.call("upgrade_system", "engine"))
	if not upgrade_result.contains("upgrade installed") or int(ship_system.get("upgrade_levels").get("engine", 0)) != 1:
		_fail("Fabrication console failed to install a valid engine upgrade")
		return
	if int(inventory.get("iron_ore", 0)) != 0:
		_fail("Fabrication upgrade did not consume the required construction material")
		return
	inventory["iron_ore"] = 240
	if not String(ship_system.call("upgrade_system", "engine")).contains("upgrade installed") or int(ship_system.get("upgrade_levels").get("engine", 0)) != 2:
		_fail("Second engine upgrade did not require and consume the scaled material cost")
		return
	if int(inventory.get("iron_ore", 0)) != 0:
		_fail("Second engine upgrade did not consume 240 construction materials")
		return
	inventory["iron_ore"] = 360
	if not String(ship_system.call("upgrade_system", "engine")).contains("upgrade installed") or int(ship_system.get("upgrade_levels").get("engine", 0)) != 3:
		_fail("Third engine upgrade did not install at the maximum supported level")
		return
	inventory["iron_ore"] = 999
	var max_level_result := String(ship_system.call("upgrade_system", "engine"))
	if not max_level_result.contains("maximum level 3") or int(inventory.get("iron_ore", 0)) != 999:
		_fail("Engine upgrade exceeded the level cap or consumed materials after reaching maximum level")
		return

	game.call("_toggle_camera")
	if String(game.call("get_camera_mode")) != "FIRST PERSON" or camera.position.z >= 0.0:
		_fail("First-person camera mode did not activate")
		return
	game.call("_toggle_camera")
	var ship_camera := game.get("ship_external_camera") as Camera3D
	if String(game.call("get_camera_mode")) != "SHIP EXTERIOR" or ship_camera == null or not ship_camera.current:
		_fail("External ship camera mode did not activate")
		return
	game.call("_toggle_camera")
	if String(game.call("get_camera_mode")) != "THIRD PERSON" or not camera.current or camera.position.z <= 0.0:
		_fail("Third-person camera mode did not restore")
		return

	# Forward thrust must follow the ship's attitude: pitching the nose up should create climb acceleration.
	var saved_ship_position_for_flight: Vector3 = ship_root.global_position
	var saved_ship_rotation_for_flight: Vector3 = ship_root.rotation
	var saved_ship_velocity_for_flight: Vector3 = ship_system.get("velocity")
	ship_system.set_physics_process(false)
	ship_root.global_position = Vector3(0.0, 10.0, 0.0)
	ship_root.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	ship_system.set("velocity", Vector3.ZERO)
	ship_system.set("manual_forward", 1.0)
	ship_system.set("manual_vertical", 0.0)
	ship_system.set("autopilot_enabled", false)
	ship_system.set("orbit_hold_enabled", false)
	ship_system.set("engine_online", true)
	ship_system.call("_physics_process", 1.0)
	if String(ship_system.get("environment_mode")) != "air" or float(ship_system.get("velocity").y) <= 0.0:
		_fail("Pitching the ship upward did not convert forward thrust into atmospheric climb")
		return
	ship_system.set("manual_forward", 0.0)
	ship_system.set("manual_vertical", 0.0)
	# With engines online but no thrust input, atmospheric flight should retain momentum
	# and let atmospheric drag slow the ship gradually rather than stopping it instantly.
	ship_root.rotation = Vector3.ZERO
	ship_system.set("velocity", Vector3(12.0, 0.0, 0.0))
	ship_system.call("_physics_process", 1.0)
	if float(ship_system.get("velocity").x) < 11.0:
		_fail("Atmospheric coasting discarded too much horizontal momentum without a braking input")
		return
	# Retro-thrusters must slow the ship without requiring a turn-around maneuver.
	ship_system.set("manual_brake", 1.0)
	ship_system.call("_physics_process", 1.0)
	if float(ship_system.get("velocity").x) >= 11.0:
		_fail("Atmospheric retro-thrusters did not reduce forward momentum while braking")
		return
	ship_system.set("manual_brake", 0.0)
	# Landing safety evaluates descent and lateral drift independently: a gentle
	# vertical touchdown with excessive sideways speed must still be rejected.
	var saved_landing_state: String = String(ship_system.get("landing_state"))
	var saved_hull_integrity: float = float(ship_system.get("hull_integrity"))
	ship_system.set("landing_state", "AIRBORNE")
	ship_system.set("landing_gear_deployed", true)
	ship_system.set("hull_integrity", 100.0)
	var lateral_drift_result := String(ship_system.call("_resolve_touchdown", 3.0, 20.0))
	if lateral_drift_result != "HARD LANDING" or float(ship_system.get("hull_integrity")) >= 100.0:
		_fail("Landing safety ignored excessive lateral drift during a low-speed descent")
		return
	ship_system.set("landing_state", "AIRBORNE")
	ship_system.set("hull_integrity", 100.0)
	var safe_touchdown_result := String(ship_system.call("_resolve_touchdown", 3.0, 2.0))
	if safe_touchdown_result != "LANDED":
		_fail("Landing gear rejected a touchdown inside both vertical and lateral speed limits")
		return
	ship_system.set("landing_state", saved_landing_state)
	ship_system.set("hull_integrity", saved_hull_integrity)
	# Re-entry heating must rise with speed and density, cool at low speed, and damage only above the structural limit.
	var saved_thermal := float(ship_system.get("thermal_load"))
	var saved_peak_thermal := float(ship_system.get("peak_thermal_load"))
	var saved_thermal_hull := float(ship_system.get("hull_integrity"))
	ship_system.set("thermal_load", 0.0)
	ship_system.set("peak_thermal_load", 0.0)
	ship_system.call("_update_thermal_load", 1.0, 650.0, 1.0)
	var dense_heat := float(ship_system.get("thermal_load"))
	ship_system.set("thermal_load", 0.0)
	ship_system.call("_update_thermal_load", 1.0, 650.0, 0.1)
	var saved_shield_state := bool(ship_system.get("thermal_shield_deployed"))
	ship_system.set("thermal_shield_deployed", true)
	ship_system.set("thermal_load", 0.0)
	ship_system.call("_update_thermal_load", 1.0, 650.0, 1.0)
	var shielded_heat := float(ship_system.get("thermal_load"))
	ship_system.set("thermal_shield_deployed", false)
	if shielded_heat >= dense_heat:
		_fail("Deployed thermal shield did not reduce re-entry heating")
		return
	ship_system.set("thermal_shield_deployed", saved_shield_state)
	ship_system.set("thermal_load", 0.0)
	ship_system.call("_update_thermal_load", 1.0, 650.0, 0.1)
	if float(ship_system.get("thermal_load")) >= dense_heat:
		_fail("Atmospheric re-entry heating did not respond to air density")
		return
	ship_system.set("thermal_load", 120.0)
	ship_system.set("hull_integrity", 100.0)
	ship_system.call("_update_thermal_load", 1.0, 0.0, 0.0)
	if float(ship_system.get("hull_integrity")) >= 100.0:
		_fail("Overheated spacecraft did not suffer thermal hull damage")
		return
	ship_system.set("thermal_load", saved_thermal)
	ship_system.set("peak_thermal_load", saved_peak_thermal)
	ship_system.set("hull_integrity", saved_thermal_hull)
	# A banked ship moving through air should generate a lateral lift component.
	ship_root.rotation = Vector3(0.0, 0.0, 0.5)
	ship_system.set("velocity", Vector3(0.0, 0.0, -30.0))
	ship_system.call("_physics_process", 1.0)
	if absf(float(ship_system.get("velocity").x)) < 0.1:
		_fail("Banked atmospheric flight did not generate a lateral aerodynamic lift component")
		return
	ship_root.global_position = saved_ship_position_for_flight
	ship_root.rotation = saved_ship_rotation_for_flight
	ship_system.set("velocity", saved_ship_velocity_for_flight)
	ship_system.set_physics_process(true)

	print("TERRA GAMEPLAY SMOKE TEST PASSED: EVA astronaut, ship flight attitude, and first/third-person plus ship cameras are present.")
	quit(0)

func _count_meshes(node: Node) -> int:
	var count := 0
	if node is MeshInstance3D and node.mesh != null and node.mesh.get_surface_count() > 0:
		count += 1
	for child in node.get_children():
		count += _count_meshes(child)
	return count

func _fail(message: String) -> void:
	push_error("TERRA GAMEPLAY SMOKE TEST FAILED: " + message)
	quit(1)
