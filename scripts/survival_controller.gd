extends Node
## Short-range harvesting and the starter backpack.

signal inventory_changed(items: Dictionary, status: String)

var player: CharacterBody3D
var active_tool := "shovel"
var inventory: Dictionary = {
	"wood": 0, "stone": 0, "sand": 0, "clay": 0,
	"iron_ore": 0, "coal": 0, "gold_ore": 0, "crystal": 0
}
var tools: Array[String] = ["axe", "shovel", "map", "flashlight"]

func configure(follow_player: CharacterBody3D) -> void:
	player = follow_player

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
		inventory_changed.emit(inventory, "Nothing harvestable in reach.")
		return
	var target := hit.get("collider") as Node
	if target == null or not target.has_method("harvest"):
		inventory_changed.emit(inventory, "Aim at a resource deposit.")
		return
	var result: Dictionary = target.call("harvest", active_tool)
	if result.get("ok", false):
		var resource_name: String = result.get("resource", "")
		inventory[resource_name] = int(inventory.get(resource_name, 0)) + int(result.get("amount", 0))
	inventory_changed.emit(inventory, String(result.get("message", "Ready.")))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		interact()
