extends Node3D
class_name TerraVoxelStreamer
## Bounded, incremental Cartesian chunk streamer around a spherical planet surface.
## Planet-local coordinates remain stable; this node's transform is the planet origin.

const DEFAULT_CHUNK_CELLS := 16
const DEFAULT_VOXEL_SIZE := 2.0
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
var _saved_chunk_edits: Dictionary = {}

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
	planet_model.set("terrain_amplitude", 26.0)
	_terrain_material = StandardMaterial3D.new()
	_terrain_material.albedo_color = Color.WHITE
	_terrain_material.vertex_color_use_as_albedo = true
	_terrain_material.roughness = 0.94
	_terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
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
	# Release out-of-range chunks before filling the queue so a full cache can
	# always make room after the player crosses a chunk boundary.
	for key_variant in _chunk_nodes.keys():
		var key := String(key_variant)
		if not _desired.has(key):
			var node: Node = _chunk_nodes[key]
			if is_instance_valid(node):
				var saved: Dictionary = node.call("get_save_data")
				var edits: Array = saved.get("edits", [])
				if not edits.is_empty():
					_saved_chunk_edits[key] = saved
				node.queue_free()
			_chunk_nodes.erase(key)
			_unloaded_total += 1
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
		var saved_data: Variant = _saved_chunk_edits.get(key)
		if saved_data is Dictionary and not bool(chunk.call("restore_save_data", saved_data)):
			_last_error = "Could not restore voxel edits for chunk " + key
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
	for key_variant in _chunk_nodes.keys():
		var key := String(key_variant)
		var node: Node = _chunk_nodes[key]
		if is_instance_valid(node):
			var saved: Dictionary = node.call("get_save_data")
			var edits: Array = saved.get("edits", [])
			if not edits.is_empty():
				_saved_chunk_edits[key] = saved
			node.queue_free()
	_chunk_nodes.clear()
	_generation_queue.clear()
	_desired.clear()
	_last_center = Vector3i(2147483647, 2147483647, 2147483647)

func dig_at(world_position: Vector3, radius: float, tool_name: String) -> Dictionary:
	if tool_name != "shovel" and tool_name != "pickaxe":
		return {"ok": false, "message": "Equip a shovel or pickaxe to mine voxel terrain."}
	var planet_local := to_local(world_position)
	var radial := planet_local.normalized() if planet_local.length_squared() > 0.0001 else Vector3.UP
	var material_position := planet_local - radial * 1.5
	var material := String(planet_model.call("sample_material", material_position))
	if material == "air":
		material = String(planet_model.call("sample_material", planet_local - radial * 3.0))
	if tool_name == "shovel" and material != "soil":
		return {"ok": false, "message": "The shovel can only remove loose soil. Equip the pickaxe for rock."}
	if tool_name == "pickaxe" and material == "soil":
		return {"ok": false, "message": "Loose soil is better handled with the shovel."}
	var brush_radius := minf(radius, 2.8) if tool_name == "shovel" else minf(radius, 2.0)
	var changed := 0
	for chunk in _chunk_nodes.values():
		if not is_instance_valid(chunk):
			continue
		var result: Dictionary = chunk.call("apply_sphere_edit", planet_local, brush_radius, "remove")
		if bool(result.get("ok", false)):
			changed += int(result.get("changed", 0))
	if changed <= 0:
		return {"ok": false, "message": "No solid voxel material was removed. Move closer to the terrain and try again."}
	var resource := material
	var amount := 1
	var message := "Collected a soil sample."
	if tool_name == "pickaxe":
		amount = 2
		message = "Mined rough stone."
		if material in ["iron_ore", "copper_ore", "crystal"]:
			amount = 1
			message = "Extracted " + material.replace("_", " ") + "."
		elif material == "deep_rock":
			resource = "stone"
			message = "Fractured dense deep rock."
	return {"ok": true, "resource": resource, "amount": amount, "changed_samples": changed, "message": message}

func get_chunk_save_data() -> Array:
	var records: Dictionary = _saved_chunk_edits.duplicate(true)
	for key_variant in _chunk_nodes.keys():
		var key := String(key_variant)
		var node: Node = _chunk_nodes[key]
		if not is_instance_valid(node):
			continue
		var data: Dictionary = node.call("get_save_data")
		var edits: Array = data.get("edits", [])
		if edits.is_empty():
			records.erase(key)
		else:
			records[key] = data
	var result: Array = []
	for key in records.keys():
		result.append(records[key])
	return result

func restore_chunk_save_data(entries: Array) -> bool:
	if entries.size() > 12000:
		return false
	var restored: Dictionary = {}
	for entry in entries:
		if not entry is Dictionary:
			return false
		var coordinates: Variant = entry.get("coordinate", [])
		if not coordinates is Array or coordinates.size() != 3:
			return false
		var coordinate := Vector3i(int(coordinates[0]), int(coordinates[1]), int(coordinates[2]))
		if int(entry.get("chunk_size", -1)) != chunk_cells or not is_equal_approx(float(entry.get("cell_size", -1.0)), voxel_size):
			return false
		var key := _key(coordinate)
		if restored.has(key):
			return false
		restored[key] = entry.duplicate(true)
	_saved_chunk_edits = restored
	for key_variant in _chunk_nodes.keys():
		var key := String(key_variant)
		if restored.has(key):
			var node: Node = _chunk_nodes[key]
			if is_instance_valid(node) and not bool(node.call("restore_save_data", restored[key])):
				return false
	return true

