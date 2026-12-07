extends StaticBody3D
## Harvestable tree with stable procedural variation and distance-based visual LOD.

var scale_factor := 1.0
var depleted := false
var wood_amount := 4
var persistent_id := ""
var current_lod := -1
var detailed_trunk: MeshInstance3D
var detailed_crown: MeshInstance3D
var detailed_crown_lobe: MeshInstance3D
var distant_trunk: MeshInstance3D
var distant_crown: MeshInstance3D

func configure(tree_scale: float, object_id: String = "") -> void:
	scale_factor = tree_scale
	persistent_id = object_id
	set_meta("persistent_id", persistent_id)
	wood_amount = maxi(2, roundi(4.0 * scale_factor))

	# A tree's appearance is tied to its persistent world ID, so streaming a
	# chunk out and back in never changes that tree's silhouette or palette.
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(object_id.hash()) if not object_id.is_empty() else roundi(tree_scale * 100000.0)
	var trunk_height := rng.randf_range(3.35, 4.15)
	var trunk_top := rng.randf_range(0.12, 0.19)
	var trunk_bottom := rng.randf_range(0.20, 0.28)
	var crown_radius := rng.randf_range(1.35, 1.72)
	var crown_height := rng.randf_range(2.65, 3.25)
	var crown_y := trunk_height + rng.randf_range(0.05, 0.35)
	var crown_wide := rng.randf_range(0.88, 1.16)
	var crown_tall := rng.randf_range(0.92, 1.16)
	var foliage_palette := [
		Color(0.14, 0.29, 0.13),
		Color(0.17, 0.34, 0.15),
		Color(0.20, 0.37, 0.17),
		Color(0.23, 0.35, 0.14),
		Color(0.16, 0.32, 0.19)
	]
	var foliage_color: Color = foliage_palette[rng.randi_range(0, foliage_palette.size() - 1)]

	detailed_trunk = MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = trunk_top
	trunk_mesh.bottom_radius = trunk_bottom
	trunk_mesh.height = trunk_height
	trunk_mesh.radial_segments = 7
	detailed_trunk.mesh = trunk_mesh
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.30, 0.19, 0.11).lerp(Color(0.38, 0.25, 0.15), rng.randf() * 0.45)
	bark.roughness = 1.0
	detailed_trunk.material_override = bark
	detailed_trunk.position.y = trunk_height * 0.5 * scale_factor
	detailed_trunk.scale = Vector3.ONE * scale_factor
	add_child(detailed_trunk)

	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = foliage_color
	leaves.roughness = 1.0

	detailed_crown = MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = crown_radius
	crown_mesh.height = crown_height
	crown_mesh.radial_segments = 9
	crown_mesh.rings = 5
	detailed_crown.mesh = crown_mesh
	detailed_crown.material_override = leaves
	detailed_crown.position.y = crown_y * scale_factor
	detailed_crown.scale = Vector3(crown_wide, crown_tall, crown_wide) * scale_factor
	add_child(detailed_crown)

	# One smaller overlapping crown lobe breaks up the old single-ball outline.
	detailed_crown_lobe = MeshInstance3D.new()
	var lobe_mesh := SphereMesh.new()
	lobe_mesh.radius = crown_radius * rng.randf_range(0.56, 0.70)
	lobe_mesh.height = crown_height * rng.randf_range(0.58, 0.76)
	lobe_mesh.radial_segments = 8
	lobe_mesh.rings = 4
	detailed_crown_lobe.mesh = lobe_mesh
	var lobe_material := StandardMaterial3D.new()
	lobe_material.albedo_color = foliage_color.lerp(Color(0.27, 0.42, 0.19), rng.randf_range(-0.12, 0.18))
	lobe_material.roughness = 1.0
	detailed_crown_lobe.material_override = lobe_material
	detailed_crown_lobe.position = Vector3(
		rng.randf_range(-0.48, 0.48) * scale_factor,
		(crown_y + rng.randf_range(-0.35, 0.32)) * scale_factor,
		rng.randf_range(-0.48, 0.48) * scale_factor
	)
	detailed_crown_lobe.scale = Vector3(crown_wide, crown_tall, crown_wide) * scale_factor
	add_child(detailed_crown_lobe)

	# A single compact crown remains the inexpensive mid-distance representation.
	distant_trunk = MeshInstance3D.new()
	distant_trunk.name = "DistantTrunk"
	var distant_trunk_mesh := CylinderMesh.new()
	distant_trunk_mesh.top_radius = trunk_top * 1.25
	distant_trunk_mesh.bottom_radius = trunk_bottom
	distant_trunk_mesh.height = trunk_height * 0.96
	distant_trunk_mesh.radial_segments = 5
	distant_trunk.mesh = distant_trunk_mesh
	distant_trunk.material_override = bark
	distant_trunk.position.y = trunk_height * 0.48 * scale_factor
	distant_trunk.scale = Vector3.ONE * scale_factor
	add_child(distant_trunk)

	distant_crown = MeshInstance3D.new()
	distant_crown.name = "DistantCrown"
	var distant_crown_mesh := SphereMesh.new()
	distant_crown_mesh.radius = crown_radius * 0.96
	distant_crown_mesh.height = crown_height * 0.94
	distant_crown_mesh.radial_segments = 5
	distant_crown_mesh.rings = 3
	distant_crown.mesh = distant_crown_mesh
	distant_crown.material_override = leaves
	distant_crown.position.y = crown_y * 0.96 * scale_factor
	distant_crown.scale = Vector3(crown_wide, crown_tall, crown_wide) * scale_factor
	add_child(distant_crown)

	distant_trunk.visible = false
	distant_crown.visible = false
	current_lod = 0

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

func update_lod(distance_to_player: float) -> void:
	var next_lod := 0
	if distance_to_player > 92.0:
		next_lod = 2
	elif distance_to_player > 34.0:
		next_lod = 1
	if next_lod == current_lod:
		return
	current_lod = next_lod
	var show_detailed := current_lod == 0
	var show_distant := current_lod == 1
	detailed_trunk.visible = show_detailed
	detailed_crown.visible = show_detailed
	detailed_crown_lobe.visible = show_detailed
	distant_trunk.visible = show_distant
	distant_crown.visible = show_distant
