extends StaticBody3D
## Procedural resource deposit with a stable ID for save persistence.

var resource_type: String = "stone"
var amount: int = 3
var required_tool: String = "shovel"
var depleted := false
var persistent_id := ""

func configure(kind: String, quantity: int, tool: String, tint: Color, radius: float, object_id: String = "") -> void:
	resource_type = kind
	amount = quantity
	required_tool = tool
	persistent_id = object_id
	set_meta("persistent_id", persistent_id)
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.7
	mesh.radial_segments = 9
	mesh.rings = 5
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.92
	mesh_instance.material_override = material
	mesh_instance.position.y = radius * 0.55
	mesh_instance.scale = Vector3(1.0, 0.72, 1.0)
	add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	collision.shape = shape
	collision.position.y = radius * 0.55
	add_child(collision)

func harvest(tool: String) -> Dictionary:
	if depleted:
		return {"ok": false, "message": "This deposit is depleted."}
	if tool != required_tool:
		var needed := "a pickaxe" if required_tool == "pickaxe" else "the " + required_tool
		return {"ok": false, "message": "This deposit needs " + needed + "."}
	var gathered := amount
	depleted = true
	queue_free()
	return {"ok": true, "resource": resource_type, "amount": gathered, "message": "Collected %d %s." % [gathered, resource_type]}
