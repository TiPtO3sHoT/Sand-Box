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
	if resource_type in ["ancient_artifact", "relic_compass", "relic_urn", "relic_tablet"]:
		_build_treasure_chest(tint)
		return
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

func _build_treasure_chest(tint: Color) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.24, 0.13, 0.065)
	wood.roughness = 0.88
	var trim := StandardMaterial3D.new()
	trim.albedo_color = tint
	trim.metallic = 0.62
	trim.roughness = 0.34
	trim.emission_enabled = true
	trim.emission = tint * 0.22
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(0.92, 0.48, 0.62)
	base.mesh = base_mesh
	base.material_override = wood
	base.position.y = 0.27
	add_child(base)
	var lid := MeshInstance3D.new()
	var lid_mesh := BoxMesh.new()
	lid_mesh.size = Vector3(0.98, 0.18, 0.68)
	lid.mesh = lid_mesh
	lid.material_override = wood
	lid.position.y = 0.59
	add_child(lid)
	for band_x in [-0.29, 0.29]:
		var band := MeshInstance3D.new()
		var band_mesh := BoxMesh.new()
		band_mesh.size = Vector3(0.09, 0.56, 0.70)
		band.mesh = band_mesh
		band.material_override = trim
		band.position = Vector3(band_x, 0.34, 0.0)
		add_child(band)
	var lock := MeshInstance3D.new()
	var lock_mesh := BoxMesh.new()
	lock_mesh.size = Vector3(0.16, 0.18, 0.08)
	lock.mesh = lock_mesh
	lock.material_override = trim
	lock.position = Vector3(0.0, 0.43, -0.35)
	add_child(lock)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.08, 0.82, 0.82)
	collision.shape = shape
	collision.position.y = 0.38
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
