extends Node3D
class_name TerraVoxelStreamer
## Bounded, incremental Cartesian chunk streamer around a spherical planet surface.
## Planet-local coordinates remain stable; this node's transform is the planet origin.

const DEFAULT_CHUNK_CELLS := 16
const DEFAULT_VOXEL_SIZE := 8.0
const DEFAULT_STREAM_RADIUS := 1
const DEFAULT_MAX_CHUNKS := 64

var target: Node3D
var planet_model: RefCounted
var chunk_cells := DEFAULT_CHUNK_CELLS
var voxel_size := DEFAULT_VOXEL_SIZE
var stream_radius := DEFAULT_STREAM_RADIUS
var max_loaded_chunks := DEFAULT_MAX_CHUNKS
var chunks_per_frame := 1
var update_interval := 0.35
var _update_elapsed := 0.0
var _chunk_nodes: Dictionary = {}
var _desired: Dictionary = {}
var _generation_queue: Array[Vector3i] = []
var _chunk_script: Script
var _terrain_material: StandardMaterial3D
var _last_center := Vector3i(2147483647, 2147483647, 2147483647)
var _generated_total := 0
var _unloaded_total := 0
var _last_error := ""

func configure(follow_target: Node3D, seed_value: int, radius: float = 6000.0, cells: int = DEFAULT_CHUNK_CELLS, cell_world_size: float = DEFAULT_VOXEL_SIZE, load_radius: int = DEFAULT_STREAM_RADIUS, chunk_budget: int = DEFAULT_MAX_CHUNKS) -> bool:
	if not is_instance_valid(follow_target) or cells < 4 or cells > 24 or cell_world_size <= 0.0 or load_radius < 0 or load_radius > 2 or chunk_budget < 1:
		_last_error = "Invalid voxel streamer configuration."
		return false
	_chunk_script = load("res://scripts/terra_voxel_chunk.gd") as Script
	var model_script := load("res://scripts/terra_voxel_planet_model.gd") as Script
	if _chunk_script == null or model_script == null:
		_last_error = "Voxel chunk or planet model script is missing."
		return false
	target = follow_target
	chunk_cells = cells
	voxel_size = cell_world_size
	stream_radius = load_radius
	max_loaded_chunks = chunk_budget
	planet_model = model_script.new() as RefCounted
	planet_model.call("configure", seed_value, radius)
	_terrain_material = StandardMaterial3D.new()
	_terrain_material.albedo_color = Color(0.31, 0.34, 0.32)
	_terrain_material.roughness = 0.94
	_terrain_material.metallic = 0.04
	_update_elapsed = update_interval
	_refresh_desired_chunks()
	return true

func _process(delta: float) -> void:
	if not is_instance_valid(target) or planet_model == null:
		return
	_update_elapsed += delta
	var center := _target_chunk_coordinate()
	if center != _last_center or _update_elapsed >= update_interval:
		_update_elapsed = 0.0
		if center != _last_center:
			_refresh_desired_chunks()
	_process_generation_queue()

func _target_chunk_coordinate() -> Vector3i:
	var local_target := to_local(target.global_position)
	var extent := float(chunk_cells) * voxel_size
	return Vector3i(
		floori(local_target.x / extent),
		floori(local_target.y / extent),
		floori(local_target.z / extent)
	)

func _refresh_desired_chunks() -> void:
	var center := _target_chunk_coordinate()
	_last_center = center
	_desired.clear()
	var candidates: Array[Dictionary] = []
	for z in range(center.z - stream_radius, center.z + stream_radius + 1):
		for y in range(center.y - stream_radius, center.y + stream_radius + 1):
			for x in range(center.x - stream_radius, center.x + stream_radius + 1):
				var coordinate := Vector3i(x, y, z)
				var key := _key(coordinate)
				_desired[key] = true
				var offset := Vector3(coordinate - center)
				candidates.append({"coordinate": coordinate, "distance": offset.length_squared()})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.distance) < float(b.distance)
	)
	_generation_queue.clear()
	for candidate in candidates:
		var coordinate: Vector3i = candidate.coordinate
		var key := _key(coordinate)
		if _chunk_nodes.has(key):
			continue
		if _generation_queue.size() + _chunk_nodes.size() >= max_loaded_chunks:
			continue
		_generation_queue.append(coordinate)
	for key_variant in _chunk_nodes.keys():
		var key := String(key_variant)
		if not _desired.has(key):
			var node: Node = _chunk_nodes[key]
			if is_instance_valid(node):
				node.queue_free()
			_chunk_nodes.erase(key)
			_unloaded_total += 1

func _process_generation_queue() -> void:
	var generated_this_frame := 0
	while generated_this_frame < chunks_per_frame and not _generation_queue.is_empty():
		var coordinate: Vector3i = _generation_queue.pop_front()
		var key := _key(coordinate)
		if _chunk_nodes.has(key) or not _desired.has(key):
			continue
		if _chunk_nodes.size() >= max_loaded_chunks:
			break
		var chunk := _chunk_script.new() as Node3D
		chunk.name = "VoxelChunk_%d_%d_%d" % [coordinate.x, coordinate.y, coordinate.z]
		add_child(chunk)
		if not bool(chunk.call("configure", planet_model, coordinate, chunk_cells, voxel_size, true)):
			chunk.queue_free()
			_last_error = "Could not build voxel chunk " + key
			continue
		var mesh_instance := chunk.get("mesh_instance") as MeshInstance3D
		if is_instance_valid(mesh_instance):
			mesh_instance.material_override = _terrain_material
		_chunk_nodes[key] = chunk
		_generated_total += 1
		generated_this_frame += 1

func _key(coordinate: Vector3i) -> String:
	return "%d:%d:%d" % [coordinate.x, coordinate.y, coordinate.z]

func get_stream_stats() -> Dictionary:
	return {
		"loaded_chunks": _chunk_nodes.size(),
		"queued_chunks": _generation_queue.size(),
		"generated_total": _generated_total,
		"unloaded_total": _unloaded_total,
		"last_error": _last_error,
		"center_chunk": [ _last_center.x, _last_center.y, _last_center.z ]
	}

func get_chunk(coordinate: Vector3i) -> Node3D:
	var value: Variant = _chunk_nodes.get(_key(coordinate))
	return value as Node3D if is_instance_valid(value) else null

func get_all_chunk_coordinates() -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for value in _chunk_nodes.values():
		if is_instance_valid(value):
			result.append(value.get("chunk_data").get("chunk_coordinate"))
	return result

func set_stream_profile(load_radius: int, per_frame: int, maximum_chunks: int) -> bool:
	if load_radius < 0 or load_radius > 2 or per_frame < 1 or per_frame > 4 or maximum_chunks < 1 or maximum_chunks > 125:
		return false
	stream_radius = load_radius
	chunks_per_frame = per_frame
	max_loaded_chunks = maximum_chunks
	_refresh_desired_chunks()
	return true

func clear_streamed_chunks() -> void:
	for node in _chunk_nodes.values():
		if is_instance_valid(node):
			node.queue_free()
	_chunk_nodes.clear()
	_generation_queue.clear()
	_desired.clear()
	_last_center = Vector3i(2147483647, 2147483647, 2147483647)
