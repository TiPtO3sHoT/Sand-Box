extends Node
## Short-range harvesting, terrain digging, and the starter backpack.

signal inventory_changed(items: Dictionary, status: String)

var player: CharacterBody3D
var world: Node3D
var active_tool := "shovel"
var held_torch: Node3D
var held_flashlight: SpotLight3D
var held_abyssal_lantern: OmniLight3D
var held_glow_kelp_flare: Node3D
var inventory: Dictionary = {
	"wood": 0, "stone": 0, "sand": 0, "clay": 0, "soil": 0,
	"iron_ore": 0, "coal": 0, "gold_ore": 0, "crystal": 0,
	"copper_ore": 0, "sea_glass": 0, "pearl": 0, "abyssal_crystal": 0, "glow_kelp": 0, "ancient_artifact": 0,
	"relic_compass": 0, "relic_urn": 0, "relic_tablet": 0,
	"diving_suit": 0, "diving_suit_equipped": 0, "swim_fins": 0, "swim_fins_equipped": 0,
	"abyssal_rebreather": 0, "abyssal_rebreather_equipped": 0, "abyssal_lantern": 0, "glow_kelp_flare": 0, "oxygen_capsule": 0,
	"wood_plank": 0, "stone_brick": 0, "campfire_kit": 0, "torch": 0, "flashlight": 0
}
var storage: Dictionary = {}
var tools: Array[String] = ["axe", "shovel", "pickaxe", "map", "flashlight"]

const CRAFTING_RECIPES: Dictionary = {
	"wood_plank": {"name": "Wood Planks", "output": 4, "cost": {"wood": 2}, "description": "Cut timber into useful building pieces."},
	"stone_brick": {"name": "Stone Bricks", "output": 2, "cost": {"stone": 3}, "description": "Shape rough stone into sturdy blocks."},
	"campfire_kit": {"name": "Campfire Kit", "output": 1, "cost": {"wood": 4, "stone": 6}, "description": "A portable kit for a future campfire placement system."},
	"torch": {"name": "Torches", "output": 3, "cost": {"wood": 1, "coal": 1}, "description": "Portable flame light."},
	"flashlight": {"name": "Flashlight", "output": 1, "cost": {"wood": 2, "iron_ore": 3, "crystal": 1}, "description": "A focused rechargeable-style beam; no battery drain yet."},
	"diving_suit": {"name": "Reinforced Diving Suit", "output": 1, "cost": {"sea_glass": 4, "copper_ore": 3, "pearl": 1}, "description": "A pressure-resistant suit. Equip it for 10 extra seconds of underwater oxygen."},
	"swim_fins": {"name": "Reinforced Swim Fins", "output": 1, "cost": {"sea_glass": 3, "copper_ore": 2, "pearl": 1}, "description": "Equip these fins to swim 50% faster underwater."},
	"abyssal_rebreather": {"name": "Abyssal Rebreather", "output": 1, "cost": {"abyssal_crystal": 2, "copper_ore": 2, "sea_glass": 2}, "description": "A crystal-powered breathing regulator. Equip it for 15 extra seconds of underwater oxygen."},
	"abyssal_lantern": {"name": "Abyssal Lantern", "output": 1, "cost": {"abyssal_crystal": 1, "sea_glass": 2, "copper_ore": 1}, "description": "A cool crystal-powered light that follows your view and illuminates dark underwater spaces."},
	"glow_kelp_flare": {"name": "Glow Kelp Flare", "output": 2, "cost": {"glow_kelp": 2, "sea_glass": 1}, "description": "A reusable bioluminescent hand light with a soft teal glow for nearby underwater visibility."},
	"oxygen_capsule": {"name": "Oxygen Capsule", "output": 2, "cost": {"glow_kelp": 1, "sea_glass": 2, "copper_ore": 1}, "description": "A compact emergency oxygen charge. Use underwater to restore up to 20 seconds of air."}
}

func get_crafting_recipes() -> Dictionary:
	return CRAFTING_RECIPES.duplicate(true)

func craft_item(recipe_id: String) -> bool:
	if not CRAFTING_RECIPES.has(recipe_id):
		inventory_changed.emit(inventory, "Unknown crafting recipe.")
		return false
	var recipe: Dictionary = CRAFTING_RECIPES[recipe_id]
	var costs: Dictionary = recipe.get("cost", {})
	for material in costs.keys():
		var required := int(costs[material])
		if int(inventory.get(material, 0)) < required:
			inventory_changed.emit(inventory, "Not enough %s. Need %d." % [String(material).replace("_", " "), required])
			return false
	for material in costs.keys():
		inventory[material] = int(inventory.get(material, 0)) - int(costs[material])
	inventory[recipe_id] = int(inventory.get(recipe_id, 0)) + int(recipe.get("output", 1))
	inventory_changed.emit(inventory, "Crafted %s ×%d." % [String(recipe.get("name", recipe_id)), int(recipe.get("output", 1))])
	return true



func toggle_diving_suit() -> bool:
	if int(inventory.get("diving_suit_equipped", 0)) > 0:
		inventory["diving_suit_equipped"] = 0
		inventory_changed.emit(inventory, "Diving suit unequipped.")
		return true
	if int(inventory.get("diving_suit", 0)) < 1:
		inventory_changed.emit(inventory, "Craft a reinforced diving suit first.")
		return false
	inventory["diving_suit_equipped"] = 1
	inventory_changed.emit(inventory, "Reinforced diving suit equipped. +10 seconds maximum oxygen.")
	return true


func toggle_abyssal_rebreather() -> bool:
	if int(inventory.get("abyssal_rebreather_equipped", 0)) > 0:
		inventory["abyssal_rebreather_equipped"] = 0
		inventory_changed.emit(inventory, "Abyssal Rebreather unequipped.")
		return true
	if int(inventory.get("abyssal_rebreather", 0)) < 1:
		inventory_changed.emit(inventory, "Craft an Abyssal Rebreather first.")
		return false
	inventory["abyssal_rebreather_equipped"] = 1
	inventory_changed.emit(inventory, "Abyssal Rebreather equipped. +15 seconds maximum oxygen.")
	return true


func toggle_swim_fins() -> bool:
	if int(inventory.get("swim_fins_equipped", 0)) > 0:
		inventory["swim_fins_equipped"] = 0
		inventory_changed.emit(inventory, "Swim fins unequipped.")
		return true
	if int(inventory.get("swim_fins", 0)) < 1:
		inventory_changed.emit(inventory, "Craft reinforced swim fins first.")
		return false
	inventory["swim_fins_equipped"] = 1
	inventory_changed.emit(inventory, "Reinforced swim fins equipped. Underwater swim speed increased by 50%.")
	return true


func toggle_torch() -> bool:
	if is_instance_valid(held_torch):
		held_torch.queue_free()
		held_torch = null
		inventory_changed.emit(inventory, "Torch put away.")
		return true
	if int(inventory.get("torch", 0)) < 1:
		inventory_changed.emit(inventory, "You need a crafted torch.")
		return false
	var camera: Camera3D
	if is_instance_valid(player):
		camera = player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if camera == null:
		return false
	inventory["torch"] = int(inventory.get("torch", 0)) - 1
	held_torch = Node3D.new()
	held_torch.name = "HeldTorch"
	var handle := MeshInstance3D.new()
	var handle_mesh := CylinderMesh.new()
	handle_mesh.top_radius = 0.045
	handle_mesh.bottom_radius = 0.065
	handle_mesh.height = 0.42
	handle.mesh = handle_mesh
	var wood_material := StandardMaterial3D.new()
	wood_material.albedo_color = Color(0.28, 0.16, 0.09)
	handle.material_override = wood_material
	handle.position = Vector3(0.32, -0.34, -0.52)
	handle.rotation_degrees.z = -18.0
	held_torch.add_child(handle)
	var flame := MeshInstance3D.new()
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.075
	flame_mesh.height = 0.22
	flame.mesh = flame_mesh
	var flame_material := StandardMaterial3D.new()
	flame_material.albedo_color = Color(1.0, 0.48, 0.12)
	flame_material.emission_enabled = true
	flame_material.emission = Color(1.0, 0.24, 0.035)
	flame_material.emission_energy_multiplier = 2.0
	flame.material_override = flame_material
	flame.position = Vector3(0.32, -0.09, -0.52)
	held_torch.add_child(flame)
	var light := OmniLight3D.new()
	light.position = Vector3(0.32, -0.12, -0.52)
	light.light_color = Color(1.0, 0.66, 0.34)
	light.light_energy = 1.45
	light.omni_range = 11.0
	light.shadow_enabled = false
	held_torch.add_child(light)
	camera.add_child(held_torch)
	inventory_changed.emit(inventory, "Torch equipped. Light follows your view.")
	return true

func toggle_flashlight() -> bool:
	if is_instance_valid(held_flashlight):
		held_flashlight.queue_free()
		held_flashlight = null
		inventory_changed.emit(inventory, "Flashlight switched off.")
		return true
	if int(inventory.get("flashlight", 0)) < 1:
		inventory_changed.emit(inventory, "Craft a flashlight first.")
		return false
	if not is_instance_valid(player):
		return false
	var camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if camera == null:
		return false
	var beam := SpotLight3D.new()
	beam.name = "HeldFlashlight"
	beam.position = Vector3(0.0, -0.08, -0.22)
	beam.rotation = Vector3.ZERO
	beam.light_color = Color(0.88, 0.94, 1.0)
	beam.light_energy = 2.2
	beam.spot_range = 24.0
	beam.spot_angle = 34.0
	beam.spot_attenuation = 1.35
	beam.shadow_enabled = false
	camera.add_child(beam)
	held_flashlight = beam
	inventory_changed.emit(inventory, "Flashlight on. Focused beam follows your view.")
	return true

func is_abyssal_lantern_active() -> bool:
	return is_instance_valid(held_abyssal_lantern)


func toggle_abyssal_lantern() -> bool:
	if is_instance_valid(held_abyssal_lantern):
		held_abyssal_lantern.queue_free()
		held_abyssal_lantern = null
		inventory_changed.emit(inventory, "Abyssal Lantern switched off.")
		return true
	if int(inventory.get("abyssal_lantern", 0)) < 1:
		inventory_changed.emit(inventory, "Craft an Abyssal Lantern first.")
		return false
	if not is_instance_valid(player):
		return false
	var camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if camera == null:
		return false
	held_abyssal_lantern = OmniLight3D.new()
	held_abyssal_lantern.name = "HeldAbyssalLantern"
	held_abyssal_lantern.position = Vector3(0.0, -0.12, -0.2)
	held_abyssal_lantern.light_color = Color(0.30, 0.88, 1.0)
	held_abyssal_lantern.light_energy = 1.8
	held_abyssal_lantern.omni_range = 18.0
	held_abyssal_lantern.omni_attenuation = 1.15
	held_abyssal_lantern.shadow_enabled = false
	camera.add_child(held_abyssal_lantern)
	inventory_changed.emit(inventory, "Abyssal Lantern on. Cool crystal light follows your view.")
	return true


func is_glow_kelp_flare_active() -> bool:
	return is_instance_valid(held_glow_kelp_flare)


func toggle_glow_kelp_flare() -> bool:
	if is_instance_valid(held_glow_kelp_flare):
		held_glow_kelp_flare.queue_free()
		held_glow_kelp_flare = null
		inventory_changed.emit(inventory, "Glow Kelp Flare switched off.")
		return true
	if int(inventory.get("glow_kelp_flare", 0)) < 1:
		inventory_changed.emit(inventory, "Craft a Glow Kelp Flare first.")
		return false
	if not is_instance_valid(player):
		return false
	var camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if camera == null:
		return false
	var flare := Node3D.new()
	flare.name = "HeldGlowKelpFlare"
	var bulb := MeshInstance3D.new()
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.085
	bulb_mesh.height = 0.17
	bulb.mesh = bulb_mesh
	var glow_material := StandardMaterial3D.new()
	glow_material.albedo_color = Color(0.12, 0.88, 0.72)
	glow_material.emission_enabled = true
	glow_material.emission = Color(0.08, 1.0, 0.72)
	glow_material.emission_energy_multiplier = 2.2
	bulb.material_override = glow_material
	bulb.position = Vector3(0.32, -0.22, -0.52)
	flare.add_child(bulb)
	var light := OmniLight3D.new()
	light.position = Vector3(0.32, -0.22, -0.52)
	light.light_color = Color(0.22, 1.0, 0.78)
	light.light_energy = 1.1
	light.omni_range = 9.0
	light.omni_attenuation = 1.35
	light.shadow_enabled = false
	flare.add_child(light)
	camera.add_child(flare)
	held_glow_kelp_flare = flare
	inventory_changed.emit(inventory, "Glow Kelp Flare on. Soft teal light follows your view.")
	return true


func place_campfire() -> bool:
	if int(inventory.get("campfire_kit", 0)) < 1:
		inventory_changed.emit(inventory, "You need a crafted campfire kit.")
		return false
	if not is_instance_valid(player) or not is_instance_valid(world):
		return false
	var camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if camera == null:
		return false
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_transform.basis.z * 10.0)
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		inventory_changed.emit(inventory, "Aim at nearby ground to place a campfire.")
		return false
	var collider := hit.get("collider") as Node
	if collider == null or not collider.has_meta("terrain_chunk"):
		inventory_changed.emit(inventory, "Campfires can only be placed on natural terrain.")
		return false
	if bool(world.call("place_build_piece", hit.get("position"), "campfire")):
		inventory["campfire_kit"] = int(inventory.get("campfire_kit", 0)) - 1
		inventory_changed.emit(inventory, "Campfire placed. It will remain in this saved world.")
		return true
	inventory_changed.emit(inventory, "Could not place the campfire here.")
	return false

func configure(follow_player: CharacterBody3D) -> void:
	player = follow_player

func configure_world(world_node: Node3D) -> void:
	world = world_node

func restore_inventory(saved_inventory: Dictionary) -> void:
	for item in inventory.keys():
		inventory[item] = maxi(0, int(saved_inventory.get(item, 0)))
	inventory_changed.emit(inventory, "Loaded saved backpack.")


func restore_storage(saved_storage: Dictionary) -> void:
	storage.clear()
	for item in saved_storage.keys():
		var amount := maxi(0, int(saved_storage[item]))
		if amount > 0 and inventory.has(item) and not String(item).ends_with("_equipped"):
			storage[String(item)] = amount


func transfer_to_storage(item_id: String, amount: int = 1) -> bool:
	var available := int(inventory.get(item_id, 0))
	var transfer_amount := mini(amount, available)
	if amount < 1 or transfer_amount < 1 or not inventory.has(item_id) or item_id.ends_with("_equipped"):
		inventory_changed.emit(inventory, "That item cannot be stored in that quantity.")
		return false
	inventory[item_id] = available - transfer_amount
	storage[item_id] = int(storage.get(item_id, 0)) + transfer_amount
	inventory_changed.emit(inventory, "Stored %s ×%d." % [item_id.replace("_", " "), transfer_amount])
	return true


func transfer_from_storage(item_id: String, amount: int = 1) -> bool:
	var available := int(storage.get(item_id, 0))
	var transfer_amount := mini(amount, available)
	if amount < 1 or transfer_amount < 1 or not inventory.has(item_id) or item_id.ends_with("_equipped"):
		inventory_changed.emit(inventory, "That stored item is unavailable.")
		return false
	storage[item_id] = available - transfer_amount
	if int(storage[item_id]) <= 0:
		storage.erase(item_id)
	inventory[item_id] = int(inventory.get(item_id, 0)) + transfer_amount
	inventory_changed.emit(inventory, "Retrieved %s ×%d." % [item_id.replace("_", " "), transfer_amount])
	return true

func set_tool(tool_name: String) -> void:
	if tool_name == "axe" or tool_name == "shovel" or tool_name == "pickaxe":
		active_tool = tool_name
		inventory_changed.emit(inventory, "Equipped " + tool_name + ".")

func interact() -> void:
	if not is_instance_valid(player):
		return
	var camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if camera == null:
		return
	var origin := camera.global_position
	var direction := -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 5.0)
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		inventory_changed.emit(inventory, "Nothing in reach.")
		return
	var target_node := hit.get("collider") as Node
	if target_node == null:
		return
	if (active_tool == "shovel" or active_tool == "pickaxe") and target_node.has_meta("terrain_chunk") and is_instance_valid(world):
		var dig_result: Dictionary = world.call("dig_at", hit.get("position"), 2.8, 1.35, active_tool)
		_apply_mining_result(dig_result, hit.get("position"))
		return
	if not target_node.has_method("harvest"):
		inventory_changed.emit(inventory, "Aim at terrain or a harvestable resource.")
		return
	var result: Dictionary = target_node.call("harvest", active_tool)
	if result.get("ok", false):
		var resource_name: String = result.get("resource", "")
		_play_impact(hit.get("position"), resource_name)
		inventory[resource_name] = int(inventory.get(resource_name, 0)) + int(result.get("amount", 0))
		if is_instance_valid(world) and target_node.has_meta("persistent_id"):
			world.call("mark_object_depleted", String(target_node.get_meta("persistent_id")))
	inventory_changed.emit(inventory, String(result.get("message", "Ready.")))

func _apply_mining_result(result: Dictionary, world_position: Vector3) -> void:
	if result.get("ok", false):
		var mined_resource := String(result.get("resource", "soil"))
		var amount := maxi(0, int(result.get("amount", 0)))
		if not mined_resource.is_empty() and amount > 0:
			inventory[mined_resource] = int(inventory.get(mined_resource, 0)) + amount
			_play_impact(world_position, mined_resource)
	inventory_changed.emit(inventory, String(result.get("message", "Ready.")))

func _play_impact(world_position: Vector3, material_kind: String) -> void:
	if not is_instance_valid(player):
		return
	var main_node := player.get_parent()
	if main_node == null:
		return
	var feedback := main_node.get_node_or_null("ImpactFeedback")
	if is_instance_valid(feedback) and feedback.has_method("play_impact"):
		feedback.call("play_impact", world_position, material_kind)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		interact()
