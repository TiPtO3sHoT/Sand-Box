extends StaticBody3D
## Harvestable tree with a stable procedural ID saved by its world.

var scale_factor := 1.0
var depleted := false
var wood_amount := 4
var persistent_id := ""

func configure(tree_scale: float, object_id: String = "") -> void:
	scale_factor = tree_scale
	persistent_id = object_id
	set_meta("persistent_id", persistent_id)
	wood_amount = maxi(2, roundi(4.0 * scale_factor))
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.15
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 3.8
	trunk_mesh.radial_segments = 7
	trunk.mesh = trunk_mesh
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.30, 0.19, 0.11)
	bark.roughness = 1.0
	trunk.material_override = bark
	trunk.position.y = 1.9 * scale_factor
	trunk.scale = Vector3.ONE * scale_factor
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.55
	crown_mesh.height = 3.0
	crown_mesh.radial_segments = 9
	crown_mesh.rings = 5
	crown.mesh = crown_mesh
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.17, 0.34, 0.15)
	leaves.roughness = 1.0
	crown.material_override = leaves
	crown.position.y = 4.0 * scale_factor
	crown.scale = Vector3(1.0, 1.05, 1.0) * scale_factor
	add_child(crown)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 1.05 * scale_factor
	shape.height = 5.1 * scale_factor
	collision.shape = shape
	collision.position.y = 2.55 * scale_factor
	add_child(collision)

func harvest(tool: String) -> Dictionary:
	if depleted:
		return {"ok": false, "message": "This tree has already been harvested."}
	if tool != "axe":
		return {"ok": false, "message": "Equip the axe to harvest wood."}
	depleted = true
	queue_free()
	return {"ok": true, "resource": "wood", "amount": wood_amount, "message": "Collected %d wood." % wood_amount}
