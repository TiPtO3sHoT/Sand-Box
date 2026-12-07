extends Node3D
class_name TerraVoxelChunk
## Scene-level wrapper joining editable voxel data, render mesh, and static collision.

var chunk_data: RefCounted
var mesh_instance: MeshInstance3D
var collision_body: StaticBody3D
var collision_shape: CollisionShape3D
var collision_enabled := true
var last_rebuild_vertex_count := 0

func configure(model: RefCounted, coordinate: Vector3i, cells: int = 16, voxel_size: float = 1.0, enable_collision: bool = true) -> bool:
	if model == null:
		return false
	var data_script := load("res://scripts/terra_voxel_chunk_data.gd") as Script
	if data_script == null:
		return false
	chunk_data = data_script.new() as RefCounted
	if not bool(chunk_data.call("configure", model, coordinate, cells, voxel_size)):
		chunk_data = null
		return false
	position = chunk_data.call("get_origin")
	collision_enabled = enable_collision
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "VoxelTerrainMesh"
	add_child(mesh_instance)
	if collision_enabled:
		collision_body = StaticBody3D.new()
		collision_body.name = "VoxelTerrainCollision"
		collision_body.set_meta("terrain_chunk", true)
		add_child(collision_body)
		collision_shape = CollisionShape3D.new()
		collision_shape.name = "VoxelTerrainShape"
		collision_body.add_child(collision_shape)
	return rebuild_geometry()

func is_configured() -> bool:
	return chunk_data != null and bool(chunk_data.call("is_configured"))

func apply_sphere_edit(center_planet_local: Vector3, radius: float, operation: String, material_name: String = "stone") -> Dictionary:
	if not is_configured():
		return {"ok": false, "changed": 0, "message": "Voxel chunk is not configured."}
	var changed := int(chunk_data.call("apply_sphere_edit", center_planet_local, radius, operation, material_name))
	if changed <= 0:
		return {"ok": false, "changed": 0, "message": "No voxel samples changed."}
	if not rebuild_geometry():
		return {"ok": false, "changed": changed, "message": "Voxel data changed but geometry rebuild failed."}
	return {"ok": true, "changed": changed, "message": "Voxel terrain updated."}

func rebuild_geometry() -> bool:
	if not is_configured() or not is_instance_valid(mesh_instance):
		return false
	var mesher_script := load("res://scripts/terra_voxel_mesher.gd") as Script
	if mesher_script == null:
		return false
	var mesher := mesher_script.new() as RefCounted
	var mesh: ArrayMesh = mesher.call("build_mesh", chunk_data)
	mesh_instance.mesh = mesh
	last_rebuild_vertex_count = 0
	if mesh.get_surface_count() > 0:
		var arrays: Array = mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		last_rebuild_vertex_count = vertices.size()
	if collision_enabled and is_instance_valid(collision_shape):
		if mesh.get_surface_count() > 0:
			var collision_mesh := mesh.create_trimesh_shape() as ConcavePolygonShape3D
			# Planet caves expose the inside of a solid shell while surface
			# explorers approach the outside. Accept either face orientation.
			collision_mesh.backface_collision_enabled = true
			collision_shape.shape = collision_mesh
		else:
			collision_shape.shape = null
	return true

func get_save_data() -> Dictionary:
	if not is_configured():
		return {}
	return {
		"coordinate": [int(chunk_data.get("chunk_coordinate").x), int(chunk_data.get("chunk_coordinate").y), int(chunk_data.get("chunk_coordinate").z)],
		"chunk_size": int(chunk_data.get("chunk_size")),
		"cell_size": float(chunk_data.get("cell_size")),
		"edits": chunk_data.call("get_edit_save_data")
	}

func restore_save_data(data: Dictionary) -> bool:
	if not is_configured() or data.is_empty():
		return false
	var coordinate: Variant = data.get("coordinate", [])
	if not coordinate is Array or coordinate.size() != 3:
		return false
	var expected: Vector3i = chunk_data.get("chunk_coordinate")
	if int(coordinate[0]) != expected.x or int(coordinate[1]) != expected.y or int(coordinate[2]) != expected.z:
		return false
	if int(data.get("chunk_size", -1)) != int(chunk_data.get("chunk_size")):
		return false
	var edits: Variant = data.get("edits", [])
	if not edits is Array or not bool(chunk_data.call("restore_edit_save_data", edits)):
		return false
	return rebuild_geometry()
