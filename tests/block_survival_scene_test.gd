extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/block_survival.tscn") as PackedScene
	if packed == null:
		_fail("Could not load the block survival entry scene.")
		return
	var game := packed.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var player := game.get("player") as CharacterBody3D
	if player == null or not is_instance_valid(player):
		_fail("The world did not create a player.")
		return
	var camera := game.get("camera") as Camera3D
	if camera == null or not is_instance_valid(camera) or camera.get_parent() != player or not camera.is_inside_tree():
		_fail("The player camera is missing or detached from the player.")
		return
	var blocks: Dictionary = game.get("blocks")
	if blocks.size() < 1000:
		_fail("Procedural terrain did not generate enough block data: " + str(blocks.size()))
		return
	var chunks: Dictionary = game.get("chunks")
	if chunks.size() != 25:
		_fail("Expected the bounded 5x5 starter chunk area, got " + str(chunks.size()))
		return
	var visible_meshes := 0
	var collision_chunks := 0
	for chunk_variant in chunks.values():
		var chunk: Node = chunk_variant as Node
		if not is_instance_valid(chunk):
			continue
		if chunk.has_meta("generated_face_count") and int(chunk.get_meta("generated_face_count")) > 0:
			visible_meshes += 1
		var body: Node = chunk.get_child(1) if chunk.get_child_count() > 1 else null
		if body is StaticBody3D and body.get_child_count() > 0:
			var shape := body.get_child(0) as CollisionShape3D
			if shape != null and shape.shape != null:
				collision_chunks += 1
	if visible_meshes < 20:
		_fail("Generated chunks do not contain visible terrain meshes.")
		return
	if collision_chunks < 20:
		_fail("Generated terrain is missing chunk-level collision.")
		return
	var mobs: Array = game.get("mobs")
	if mobs.size() < 4:
		_fail("The survival world did not spawn hostile creatures.")
		return
	var brute_count := 0
	for mob_variant in mobs:
		if String((mob_variant as CharacterBody3D).get_meta("mob_type", "")) == "spore_brute":
			brute_count += 1
	if brute_count != 2:
		_fail("The hostile roster did not include two spore brutes.")
		return

	var animals: Array = game.get("animals")
	if animals.size() != 6:
		_fail("The survival world did not spawn six seeded passive animals.")
		return
	var hare_count := 0
	for animal_variant in animals:
		if String((animal_variant as CharacterBody3D).get_meta("animal_type", "")) == "field_hare":
			hare_count += 1
	if hare_count != 2:
		_fail("The passive wildlife roster did not include two field hares.")
		return
	var first_animal := animals[0] as CharacterBody3D
	if first_animal == null or not first_animal.has_meta("animal_id"):
		_fail("Passive wildlife is missing its persistent identity.")
		return
	game.call("_damage_creature", first_animal)
	game.call("_damage_creature", first_animal)
	game.call("_damage_creature", first_animal)
	if int(game.get("inventory").get(16, 0)) != 2 or animals.size() != 5:
		_fail("Hunting a grazer did not award meat and remove the animal.")
		return
	if not game.get("defeated_animals").has("grazer_0"):
		_fail("Defeated wildlife was not recorded for persistent world saves.")
		return

	# Walk three chunks from the origin and verify the world streams a fresh
	# bounded ring instead of ending at the original 5x5 starter area.
	player.global_position = Vector3(48.0, float(game.call("_terrain_height", 48, 0)) + 3.0, 0.0)
	for frame in range(45):
		await process_frame
	if chunks.size() != 25 or not chunks.has(Vector2i(3, 0)) or chunks.has(Vector2i(-2, 0)):
		_fail("Chunk streaming did not maintain the 5x5 ring around the player.")
		return
	if not blocks.has(Vector3i(48, int(game.call("_terrain_height", 48, 0)), 0)):
		_fail("A streamed chunk did not regenerate deterministic terrain data.")
		return
	if not game.has_method("_craft_recipe") or not game.has_method("_eat_food") or not game.has_method("_attack_target"):
		_fail("Crafting, food, or combat systems are missing.")
		return
	var inventory: Dictionary = game.get("inventory")
	inventory[6] = 1
	game.call("_craft_recipe", 1)
	if int(inventory.get(11, 0)) != 4 or int(inventory.get(6, 0)) != 0:
		_fail("The wood-to-planks crafting recipe did not consume and produce the right items.")
		return
	inventory[3] = 3
	inventory[12] = 2
	game.call("_craft_recipe", 3)
	if int(inventory.get(13, 0)) != 1 or int(inventory.get(3, 0)) != 0 or int(inventory.get(12, 0)) != 0:
		_fail("The stone pickaxe recipe did not consume materials and produce a tool.")
		return

	if int(game.get("tool_durability").get(13, 0)) != 40:
		_fail("The stone pickaxe did not start with 40 durability.")
		return
	inventory[18] = 13
	inventory[12] = 3
	game.call("_craft_recipe", 8)
	game.call("_craft_recipe", 9)
	game.call("_craft_recipe", 10)
	if int(inventory.get(25, 0)) != 1 or int(inventory.get(26, 0)) != 1 or int(inventory.get(27, 0)) != 1:
		_fail("Iron pickaxe, sword, and armor recipes did not craft the expected equipment.")
		return
	if int(game.get("tool_durability").get(25, 0)) != 120 or int(game.get("tool_durability").get(26, 0)) != 80:
		_fail("Iron tools did not receive their intended durability.")
		return
	var test_mob := mobs[0] as CharacterBody3D
	test_mob.set_meta("health", 3)
	game.call("_damage_creature", test_mob)
	if int(test_mob.get_meta("health")) != 1 or int(game.get("tool_durability").get(26, 0)) != 79:
		_fail("The iron sword did not deal two damage and consume one durability.")
		return
	game.call("_damage_creature", test_mob)
	if mobs.has(test_mob) or int(inventory.get(15, 0)) < 1:
		_fail("The iron sword could not defeat a three-health hostile creature in two hits.")
		return
	var hare_target: CharacterBody3D
	for animal_variant in animals:
		var candidate := animal_variant as CharacterBody3D
		if String(candidate.get_meta("animal_type", "")) == "field_hare":
			hare_target = candidate
			break
	if hare_target == null:
		_fail("Could not find a field hare for the harvest-yield test.")
		return
	var meat_before_hare := int(inventory.get(16, 0))
	game.call("_damage_creature", hare_target)
	if animals.has(hare_target) or int(inventory.get(16, 0)) != meat_before_hare + 1 or not game.get("defeated_animals").has("hare_4"):
		_fail("A field hare did not provide its distinct meat yield and persistent defeat ID.")
		return
	var brute_target: CharacterBody3D
	for mob_variant in mobs:
		var candidate := mob_variant as CharacterBody3D
		if String(candidate.get_meta("mob_type", "")) == "spore_brute":
			brute_target = candidate
			break
	if brute_target == null or int(brute_target.get_meta("health")) != 5:
		_fail("Spore brute did not spawn with its tougher health pool.")
		return
	game.call("_damage_creature", brute_target)
	game.call("_damage_creature", brute_target)
	if int(brute_target.get_meta("health")) != 1:
		_fail("Iron sword damage was not applied correctly to the spore brute.")
		return
	game.call("_damage_creature", brute_target)
	if mobs.has(brute_target) or int(inventory.get(28, 0)) != 1 or not game.get("defeated_mobs").has("hostile_2"):
		_fail("Defeating a spore brute did not award a spore core and persist its ID.")
		return
	inventory[28] = 2
	inventory[10] = 1
	inventory[14] = 1
	game.call("_craft_recipe", 12)
	if int(inventory.get(29, 0)) != 1 or int(inventory.get(28, 0)) != 0 or int(inventory.get(10, 0)) != 0 or int(inventory.get(14, 0)) != 0:
		_fail("Two spore cores, one crystal, and one torch did not craft a spore lantern.")
		return
	var lantern_position := Vector3i(48, 31, 0)
	if not bool(game.call("_place_block_at", lantern_position, 29)):
		_fail("The crafted spore lantern could not be placed in the streamed world.")
		return
	var lantern_chunk: Node = game.get("chunks").get(Vector2i(3, 0))
	if lantern_chunk == null or lantern_chunk.find_child("SporeLanternGlow", true, false) == null:
		_fail("A placed spore lantern did not create its local green glow light.")
		return
	inventory[4] = 1
	inventory[7] = 1
	if not bool(game.call("_smelt_item", 4, 30)):
		_fail("The furnace could not smelt sand into glass using coal.")
		return
	if int(inventory.get(4, 0)) != 0 or int(inventory.get(7, 0)) != 0 or int(inventory.get(30, 0)) != 1:
		_fail("Glass smelting did not consume one sand and one coal.")
		return
	if not bool(game.call("_place_block_at", Vector3i(49, 31, 0), 30)):
		_fail("A smelted glass block could not be placed as a window.")
		return
	var glass_material := game.call("_get_block_material", 30) as StandardMaterial3D
	if glass_material == null or glass_material.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA or glass_material.albedo_color.a >= 0.8:
		_fail("The placed glass block material was not configured for transparency.")
		return
	inventory[11] = 10
	inventory[12] = 2
	game.call("_craft_recipe", 14)
	if int(inventory.get(31, 0)) != 1 or int(inventory.get(11, 0)) != 4:
		_fail("The wooden door recipe did not consume six planks and create one door.")
		return
	var blocked_door_position := Vector3i(53, 31, 0)
	blocks[blocked_door_position + Vector3i.UP] = 1
	var door_count_before_blocked_place := int(inventory.get(31, 0))
	if bool(game.call("_place_block_at", blocked_door_position, 31)) or int(inventory.get(31, 0)) != door_count_before_blocked_place:
		_fail("A door placed under an occupied upper cell was not rejected without consuming the item.")
		return
	blocks.erase(blocked_door_position + Vector3i.UP)
	var door_position := Vector3i(50, 31, 0)
	if not bool(game.call("_place_block_at", door_position, 31)) or int(blocks.get(door_position + Vector3i.UP, 0)) != 31:
		_fail("A wooden door did not place its paired upper half.")
		return
	if not bool(game.call("_toggle_structure_at", door_position + Vector3i.UP)) or not bool(game.get("structure_open_states").get("50,31,0", false)):
		_fail("Interacting with the upper door half did not open the complete door.")
		return
	var open_door_vertex: Vector3 = game.call("_structure_vertex", 31, door_position, Vector3(1, 0, 0))
	if open_door_vertex.z < 1.0:
		_fail("An opened wooden door did not swing clear of its closed panel position.")
		return
	if not bool(game.call("_toggle_structure_at", door_position)) or bool(game.get("structure_open_states").get("50,31,0", true)):
		_fail("The wooden door could not be closed again from its lower half.")
		return
	game.call("_craft_recipe", 15)
	if int(inventory.get(32, 0)) != 1 or int(inventory.get(11, 0)) != 0 or int(inventory.get(12, 0)) != 0:
		_fail("The wooden gate recipe did not consume four planks and two sticks.")
		return
	var gate_position := Vector3i(52, 31, 0)
	if not bool(game.call("_place_block_at", gate_position, 32)):
		_fail("The wooden gate could not be placed.")
		return
	if not bool(game.call("_toggle_structure_at", gate_position)) or not bool(game.get("structure_open_states").get("52,31,0", false)):
		_fail("The wooden gate could not be opened.")
		return
	if not bool(game.call("_toggle_structure_at", gate_position)) or bool(game.get("structure_open_states").get("52,31,0", true)):
		_fail("The wooden gate could not be closed.")
		return
	game.set("health", 20.0)
	game.call("_apply_incoming_damage", 2.0)
	if float(game.get("health")) != 18.0:
		_fail("Unarmored incoming damage was not applied at full strength.")
		return
	game.set("health", 20.0)
	game.call("_toggle_iron_armor")
	var mitigated_damage: float = float(game.call("_apply_incoming_damage", 2.0))
	if not bool(game.get("iron_armor_equipped")) or mitigated_damage != 1.0 or float(game.get("health")) != 19.0:
		_fail("Equipped iron armor did not reduce incoming damage by 50 percent.")
		return
	game.call("_toggle_iron_armor")
	if bool(game.get("iron_armor_equipped")):
		_fail("Iron armor could not be unequipped.")
		return
	game.call("_use_tool_durability", 25)
	if int(game.get("tool_durability").get(25, 0)) != 119:
		_fail("Using the iron pickaxe did not consume one durability.")
		return
	inventory[7] = 1
	inventory[12] = 1
	game.call("_craft_recipe", 4)
	if int(inventory.get(14, 0)) != 4:
		_fail("The torch recipe did not produce four torches.")
		return
	# Isolate the fruit check from the meat gathered in the hunting test.
	inventory[16] = 0
	inventory[15] = 1
	game.set("hunger", 10.0)
	game.call("_eat_food")
	if int(inventory.get(15, 0)) != 0 or float(game.get("hunger")) <= 10.0:
		_fail("Eating food did not restore hunger.")
		return
	inventory[16] = 2
	game.set("hunger", 10.0)
	game.call("_eat_food")
	if int(inventory.get(16, 0)) != 1 or float(game.get("hunger")) < 17.0:
		_fail("Eating gathered meat did not restore hunger.")
		return

	inventory[3] = 8
	game.call("_craft_recipe", 5)
	if int(inventory.get(17, 0)) != 1 or int(inventory.get(3, 0)) != 0:
		_fail("The furnace recipe did not consume eight stone and produce a furnace.")
		return
	inventory[7] = 1
	if not bool(game.call("_smelt_item", 16, 19)):
		_fail("The furnace could not smelt raw meat using coal.")
		return
	if int(inventory.get(16, 0)) != 0 or int(inventory.get(19, 0)) != 1 or int(inventory.get(7, 0)) != 0:
		_fail("Smelting did not consume one raw meat and one coal to produce cooked meat.")
		return
	game.set("hunger", 5.0)
	game.call("_eat_food")
	if int(inventory.get(19, 0)) != 0 or float(game.get("hunger")) < 15.0:
		_fail("Cooked meat did not restore the expected hunger.")
		return

	# Find a clear grass block, till it, and grow two harvest cycles.
	var farm_spot := Vector3i.ZERO
	var found_farm_spot := false
	for position_variant in blocks.keys():
		var candidate: Vector3i = position_variant
		if int(blocks.get(candidate, 0)) == 1 and not blocks.has(candidate + Vector3i.UP):
			farm_spot = candidate
			found_farm_spot = true
			break
	if not found_farm_spot or not bool(game.call("_till_block", farm_spot)):
		_fail("Could not prepare a grass block as farmland.")
		return
	inventory[21] = 1
	if not bool(game.call("_plant_seed", farm_spot)):
		_fail("Could not plant a seed in prepared farmland.")
		return
	var crop_position := farm_spot + Vector3i.UP
	var crop_key: String = String(game.call("_coord_key", crop_position))
	game.call("_advance_crop_growth", 30.0)
	if int(blocks.get(crop_position, 0)) != 22 or not game.get("crop_growth").has(crop_key):
		_fail("A planted crop did not retain its growing stage and timer.")
		return
	game.call("_advance_crop_growth", 30.0)
	if int(blocks.get(crop_position, 0)) != 23:
		_fail("Wheat did not reach its mature stage after 60 seconds of growth.")
		return
	if not bool(game.call("_harvest_crop", crop_position)):
		_fail("Mature wheat could not be harvested.")
		return
	if int(inventory.get(22, 0)) != 2 or int(inventory.get(21, 0)) != 1:
		_fail("Mature wheat did not yield two wheat and one seed.")
		return
	if not bool(game.call("_plant_seed", farm_spot)):
		_fail("Could not replant the harvested farmland.")
		return
	game.call("_advance_crop_growth", 60.0)
	if not bool(game.call("_harvest_crop", crop_position)) or int(inventory.get(22, 0)) != 4:
		_fail("A second crop cycle did not produce another wheat harvest.")
		return
	game.call("_craft_recipe", 6)
	if int(inventory.get(23, 0)) != 1 or int(inventory.get(22, 0)) != 1:
		_fail("Three wheat did not craft one bread.")
		return
	game.set("hunger", 5.0)
	game.call("_eat_food")
	if int(inventory.get(23, 0)) != 0 or float(game.get("hunger")) < 13.0:
		_fail("Bread did not restore the expected hunger.")
		return
	if not bool(game.call("_plant_seed", farm_spot)):
		_fail("Could not plant a final crop for save-persistence testing.")
		return
	game.call("_advance_crop_growth", 30.0)
	game.call("_save_world")
	var crop_save_file := FileAccess.open("user://block_world.json", FileAccess.READ)
	var crop_saved_data: Variant = JSON.parse_string(crop_save_file.get_as_text()) if crop_save_file != null else null
	if crop_save_file != null:
		crop_save_file.close()
	if not crop_saved_data is Dictionary or not crop_saved_data.get("crop_growth", {}).has(crop_key):
		_fail("The save file did not preserve an in-progress crop timer.")
		return
	if not bool(game.call("_harvest_crop", crop_position)):
		_fail("Could not clear the test crop before chest placement.")
		return
	inventory[11] = 8
	game.call("_craft_recipe", 7)
	if int(inventory.get(24, 0)) != 1:
		_fail("Eight planks did not craft one storage chest.")
		return
	if not bool(game.call("_place_block_at", crop_position, 24)):
		_fail("Could not place the crafted storage chest.")
		return
	if not bool(game.call("_open_chest_at", crop_position)):
		_fail("Could not open the placed storage chest.")
		return
	var chest_key: String = String(game.call("_coord_key", crop_position))
	inventory[3] = 12
	inventory[22] = 1
	inventory[7] = 3
	if not bool(game.call("_store_all_in_chest")):
		_fail("Could not store backpack items in the chest.")
		return
	var chest_contents: Dictionary = game.get("chest_storage").get(chest_key, {})
	if int(inventory.get(3, 0)) != 0 or int(chest_contents.get(3, 0)) != 12 or int(chest_contents.get(22, 0)) != 1:
		_fail("Chest storage did not transfer item counts out of the backpack.")
		return
	if not bool(game.call("_take_all_from_chest")) or int(inventory.get(3, 0)) != 12 or int(inventory.get(22, 0)) != 1:
		_fail("Chest withdrawal did not restore stored item counts.")
		return
	inventory[3] = 5
	if not bool(game.call("_store_all_in_chest")):
		_fail("Could not store items for chest persistence validation.")
		return
	if game.find_child("ChestPanel", true, false) == null:
		_fail("The chest storage interface is missing.")
		return
	if game.find_child("Hotbar",true,false) == null:
		_fail("The visible hotbar is missing.")
		return
	if game.find_child("OceanSurface",true,false) == null:
		_fail("The generated world is missing its water surface.")
		return
	game.call("_save_world")
	if not FileAccess.file_exists("user://block_world.json"):
		_fail("The survival world did not write a save file.")
		return
	var save_file := FileAccess.open("user://block_world.json",FileAccess.READ)
	var saved_data: Variant = JSON.parse_string(save_file.get_as_text()) if save_file != null else null
	if save_file != null: save_file.close()
	if not saved_data is Dictionary or not saved_data.has("seed") or not saved_data.has("inventory") or not saved_data.has("player") or not saved_data.has("health") or not saved_data.has("hunger") or not saved_data.has("defeated_animals") or not saved_data.has("crop_growth"):
		_fail("The save file is missing required world, player, survival, wildlife, or crop state.")
		return
	if not saved_data.inventory.has("17") or not saved_data.inventory.has("18") or not saved_data.inventory.has("19") or not saved_data.inventory.has("20"):
		_fail("The save file did not preserve the furnace and smelting inventory slots.")
		return
	if not saved_data.has("tool_durability") or int(saved_data.tool_durability.get("25", 0)) != 119 or int(saved_data.tool_durability.get("26", 0)) != 74:
		_fail("The save file did not preserve iron tool durability.")
		return
	if not saved_data.has("iron_armor_equipped") or bool(saved_data.iron_armor_equipped):
		_fail("The save file did not preserve the armor equipment state.")
		return
	if int(saved_data.edits.get("48,31,0", 0)) != 29:
		_fail("The placed spore lantern was not retained in the world edit save.")
		return
	if int(saved_data.edits.get("49,31,0", 0)) != 30 or not saved_data.inventory.has("30"):
		_fail("The placed glass window or glass inventory slot was not retained in the world save.")
		return
	if int(saved_data.edits.get("50,31,0", 0)) != 31 or int(saved_data.edits.get("50,32,0", 0)) != 31 or int(saved_data.edits.get("52,31,0", 0)) != 32:
		_fail("Placed door and gate blocks were not retained in the world save.")
		return
	if bool(saved_data.structure_open_states.get("50,31,0", true)) or bool(saved_data.structure_open_states.get("52,31,0", true)):
		_fail("Closed door and gate states were not retained in the world save.")
		return
	if not saved_data.has("chest_storage") or not saved_data.chest_storage.has(chest_key):
		_fail("The save file did not preserve placed chest contents.")
		return
	if int(saved_data.chest_storage[chest_key].get("3", 0)) != 5:
		_fail("The save file did not preserve stored chest item quantities.")
		return
	if not saved_data.has("defeated_mobs") or not saved_data.defeated_mobs.has("hostile_0") or not saved_data.defeated_mobs.has("hostile_2"):
		_fail("The save file did not preserve defeated hostile creature IDs.")
		return
	if not saved_data.defeated_animals.has("grazer_0") or not saved_data.defeated_animals.has("hare_4"):
		_fail("The save file did not preserve defeated wildlife.")
		return
	for action in ["move_forward","move_back","move_left","move_right","jump","sprint"]:
		if not InputMap.has_action(action):
			_fail("Missing player input mapping: " + action)
			return
	print("BLOCK SURVIVAL SMOKE TEST PASSED: player, camera, generated terrain, chunk collision, controls, hostile variants, spore brute drops, craftable glowing spore lanterns, smelted transparent glass windows, functional paired doors and gates, passive grazers, field hares, hunting, meat, furnace smelting, cooked food, crop growth, harvesting, bread crafting, chest storage, iron tools, weapon combat, armor mitigation, equipment durability, hotbar, ocean, and persistent saves.")
	quit(0)

func _fail(message: String) -> void:
	push_error("BLOCK SURVIVAL SMOKE TEST FAILED: " + message)
	quit(1)
