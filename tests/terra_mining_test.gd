extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var shovel_world := _make_world(74219)
	var pickaxe_world := _make_world(74219)
	var repeat_pickaxe_world := _make_world(74219)
	var origin := Vector3(12.0, 0.0, -8.0)

	var shovel_result: Dictionary = shovel_world.call("dig_at", origin, 2.8, 1.35, "shovel")
	if not shovel_result.get("ok", false) or String(shovel_result.get("resource", "")) != "soil":
		_fail("Shovel must excavate terrain and yield soil.")
		return

	var pickaxe_result: Dictionary = pickaxe_world.call("dig_at", origin, 2.8, 1.35, "pickaxe")
	var repeated_result: Dictionary = repeat_pickaxe_world.call("dig_at", origin, 2.8, 1.35, "pickaxe")
	if not pickaxe_result.get("ok", false):
		_fail("Pickaxe must excavate terrain.")
		return
	if String(pickaxe_result.get("resource", "")) != String(repeated_result.get("resource", "")):
		_fail("Mineral yield must be deterministic for the same seed and location.")
		return
	if int(pickaxe_result.get("amount", 0)) < 1:
		_fail("Pickaxe must return a positive resource yield.")
		return
	if not ["stone", "iron_ore", "copper_ore", "gold_ore", "crystal"].has(String(pickaxe_result.get("resource", ""))):
		_fail("Pickaxe returned an unsupported mineral resource.")
		return

	var shovel_deltas: Dictionary = shovel_world.get("terrain_deltas")
	var pickaxe_deltas: Dictionary = pickaxe_world.get("terrain_deltas")
	var shovel_total := _total_excavation(shovel_deltas)
	var pickaxe_total := _total_excavation(pickaxe_deltas)
	if shovel_total <= pickaxe_total:
		_fail("Shovel should excavate more terrain than the narrower, shallower pickaxe.")
		return
	if pickaxe_world.call("get_terrain_save_data").is_empty():
		_fail("Pickaxe terrain edits must be represented in world save data.")
		return

	var invalid_world := _make_world(74219)
	var invalid_result: Dictionary = invalid_world.call("dig_at", origin, 2.8, 1.35, "scanner")
	if invalid_result.get("ok", false) or not invalid_world.get("terrain_deltas").is_empty():
		_fail("An invalid mining tool must not modify terrain.")
		return

	shovel_world.queue_free()
	pickaxe_world.queue_free()
	repeat_pickaxe_world.queue_free()
	invalid_world.queue_free()
	print("TERRA MINING TEST PASSED: tool yields, deterministic geology, excavation profiles, save data, and invalid-tool rejection.")
	quit(0)

func _make_world(seed_value: int) -> Node3D:
	var world_script := load("res://scripts/world_streamer.gd") as Script
	var world := world_script.new() as Node3D
	root.add_child(world)
	world.set("world_seed", seed_value)
	var geology := world.get("geology_noise") as FastNoiseLite
	geology.seed = seed_value + 606
	geology.noise_type = FastNoiseLite.TYPE_SIMPLEX
	geology.frequency = 0.045
	geology.fractal_octaves = 2
	return world

func _total_excavation(deltas: Dictionary) -> float:
	var total := 0.0
	for value in deltas.values():
		total += absf(float(value))
	return total

func _fail(message: String) -> void:
	push_error("TERRA MINING TEST FAILED: " + message)
	quit(1)
