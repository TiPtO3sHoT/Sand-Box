extends Node3D
## Streams seeded terrain and stores both sculpt edits and harvested object IDs.

const CHUNK_SIZE := 64.0
const GRID_STEPS := 32
const HEIGHT_SCALE := 17.0
const SEA_LEVEL := -2.0
var VIEW_RADIUS := 1
const DIG_RADIUS := 2.8
const DIG_DEPTH := 1.35
const MAX_DIG_DEPTH := 6.0

var world_seed: int = 1
var voxel_planet_mode := false
var voxel_planet_streamer: Node3D
var voxel_planet_center := Vector3(0.0, -6000.0, 0.0)
var voxel_planet_model: RefCounted
var target: Node3D
var height_noise := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var moisture_noise := FastNoiseLite.new()
var temperature_noise := FastNoiseLite.new()
var erosion_noise := FastNoiseLite.new()
var geology_noise := FastNoiseLite.new()
var river_noise := FastNoiseLite.new()
var pond_cache: Dictionary = {}
var loaded_chunks: Dictionary = {}
var terrain_deltas: Dictionary = {}
var depleted_objects: Dictionary = {}
var paint_deltas: Dictionary = {}
var placed_objects: Array = []
var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
const MAX_UNDO_STEPS := 40
var grass_instance_budget := 86
var rock_instance_budget := 12
var tree_instance_budget := 11
var flower_instance_budget := 24
var fern_instance_budget := 14
var shrub_instance_budget := 7
var leaf_litter_instance_budget := 22
var moss_instance_budget := 14
var last_center := Vector2i(999999, 999999)
var lod_update_timer := 0.0
const VEGETATION_LOD_INTERVAL := 0.25

func configure(follow_target: Node3D, seed_value: int, saved_harvested: Array = [], saved_paint: Array = [], saved_objects: Array = []) -> void:
	target = follow_target
	world_seed = seed_value
	pond_cache.clear()
	depleted_objects.clear()
	for object_id in saved_harvested:
		depleted_objects[String(object_id)] = true
	paint_deltas.clear()
	for entry in saved_paint:
		if entry is Dictionary:
			paint_deltas[Vector2i(int(entry.get("x", 0)), int(entry.get("z", 0)))] = String(entry.get("color", ""))
	placed_objects = saved_objects.duplicate(true)
	undo_stack.clear()
	redo_stack.clear()
	height_noise.seed = world_seed
	height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	height_noise.frequency = 0.006
	height_noise.fractal_octaves = 5
	height_noise.fractal_gain = 0.48
	detail_noise.seed = world_seed + 101
	detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail_noise.frequency = 0.035
	detail_noise.fractal_octaves = 3
	moisture_noise.seed = world_seed + 202
	moisture_noise.frequency = 0.0035
	moisture_noise.fractal_octaves = 3
	temperature_noise.seed = world_seed + 303
	temperature_noise.frequency = 0.0018
	temperature_noise.fractal_octaves = 2
	erosion_noise.seed = world_seed + 404
	erosion_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	erosion_noise.frequency = 0.014
	erosion_noise.fractal_octaves = 3
	geology_noise.seed = world_seed + 606
	geology_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	geology_noise.frequency = 0.045
	geology_noise.fractal_octaves = 2
	river_noise.seed = world_seed + 505
	river_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	river_noise.frequency = 0.0014
	river_noise.fractal_octaves = 3
	_refresh_chunks()
	for object_data in placed_objects:
		if object_data is Dictionary:
			_spawn_placed_object(object_data)

func set_voxel_planet_mode(enabled: bool, streamer: Node3D = null, center: Vector3 = Vector3(0.0, -6000.0, 0.0)) -> void:
	voxel_planet_mode = enabled
	voxel_planet_streamer = streamer
	voxel_planet_center = center
	voxel_planet_model = streamer.get("planet_model") if is_instance_valid(streamer) else null
	for chunk in loaded_chunks.values():
		if is_instance_valid(chunk):
			var surface := chunk.get_node_or_null("TerrainSurface") as MeshInstance3D
			var body := chunk.get_node_or_null("TerrainBody") as StaticBody3D
			if is_instance_valid(surface):
				surface.visible = not voxel_planet_mode
			if is_instance_valid(body):
				body.collision_layer = 1 if not voxel_planet_mode else 0
				body.collision_mask = 1 if not voxel_planet_mode else 0

func get_river_center_x(world_z: float) -> float:
	var phase := float(world_seed) * 0.0003
	var broad_curve := (sin(world_z * 0.0024 + phase) - sin(phase)) * 72.0
	var meander := (river_noise.get_noise_2d(0.0, world_z) - river_noise.get_noise_2d(0.0, 0.0)) * 34.0
	return broad_curve + meander

func _get_pond_data(cell_x: int, cell_z: int) -> Dictionary:
	var cache_key := Vector2i(cell_x, cell_z)
	if pond_cache.has(cache_key):
		return pond_cache[cache_key]
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 9173) ^ (cell_x * 73856093) ^ (cell_z * 19349663))
	var center_x := float(cell_x) * 192.0 + rng.randf_range(32.0, 160.0)
	var center_z := float(cell_z) * 192.0 + rng.randf_range(32.0, 160.0)
	var radius := rng.randf_range(11.0, 18.0)
	var ridge := 1.0 - absf(erosion_noise.get_noise_2d(center_x, center_z))
	var center_height := height_noise.get_noise_2d(center_x, center_z) * HEIGHT_SCALE + detail_noise.get_noise_2d(center_x, center_z) * 2.0 + (ridge - 0.5) * 2.2
	if center_height < SEA_LEVEL + 3.0 or center_height > 9.5 or absf(center_x - get_river_center_x(center_z)) < 24.0:
		pond_cache[cache_key] = {}
		return {}
	var result := {
		"center_x": center_x,
		"center_z": center_z,
		"radius": radius,
		"water_level": center_height - 1.1
	}
	pond_cache[cache_key] = result
	if pond_cache.size() > 512:
		pond_cache.clear()
		pond_cache[cache_key] = result
	return result

func get_height_at(world_x: float, world_z: float) -> float:
	if voxel_planet_mode and is_instance_valid(voxel_planet_model):
		var local_x := world_x - voxel_planet_center.x
		var local_z := world_z - voxel_planet_center.z
		var horizontal_squared := local_x * local_x + local_z * local_z
		var base_radius := float(voxel_planet_model.get("planet_radius"))
		if horizontal_squared >= base_radius * base_radius:
			return voxel_planet_center.y
		var local_y := sqrt(maxf(base_radius * base_radius - horizontal_squared, 0.0))
		var direction := Vector3(local_x, local_y, local_z).normalized()
		var surface_point := direction * float(voxel_planet_model.call("surface_radius", direction)) + voxel_planet_center
		return surface_point.y
	var base_height := height_noise.get_noise_2d(world_x, world_z) * HEIGHT_SCALE + detail_noise.get_noise_2d(world_x, world_z) * 2.0
	var ridge := 1.0 - absf(erosion_noise.get_noise_2d(world_x, world_z))
	base_height += (ridge - 0.5) * 2.2
	var river_distance := absf(world_x - get_river_center_x(world_z))
	var river_influence := 1.0 - clampf(river_distance / 9.0, 0.0, 1.0)
	river_influence = river_influence * river_influence * (3.0 - 2.0 * river_influence)
	var final_height := lerpf(base_height, SEA_LEVEL + 0.08, river_influence)
	var cell_x := floori(world_x / 192.0)
	var cell_z := floori(world_z / 192.0)
	for pond_z in range(cell_z - 1, cell_z + 2):
		for pond_x in range(cell_x - 1, cell_x + 2):
			var pond := _get_pond_data(pond_x, pond_z)
			if pond.is_empty():
				continue
			var distance := Vector2(world_x - float(pond.center_x), world_z - float(pond.center_z)).length()
			var edge := 1.0 - clampf(distance / float(pond.radius), 0.0, 1.0)
			var influence := edge * edge * (3.0 - 2.0 * edge)
			if influence > 0.0:
				final_height = lerpf(final_height, float(pond.water_level) - 0.65, influence)
	return final_height

func set_quality_preset(preset: String) -> void:
	match preset.to_lower():
		"low":
			grass_instance_budget = 24
			rock_instance_budget = 4
			tree_instance_budget = 7
			flower_instance_budget = 10
			fern_instance_budget = 6
			shrub_instance_budget = 4
			leaf_litter_instance_budget = 12
			moss_instance_budget = 7
			# Keep only the current terrain tile resident on mobile-class hardware.
			VIEW_RADIUS = 0
		"high":
			grass_instance_budget = 86
			rock_instance_budget = 12
			tree_instance_budget = 11
			flower_instance_budget = 34
			fern_instance_budget = 22
			shrub_instance_budget = 10
			leaf_litter_instance_budget = 34
			moss_instance_budget = 22
			VIEW_RADIUS = 1
		_:
			grass_instance_budget = 54
			rock_instance_budget = 8
			tree_instance_budget = 9
			flower_instance_budget = 22
			fern_instance_budget = 14
			shrub_instance_budget = 7
			leaf_litter_instance_budget = 22
			moss_instance_budget = 14
			VIEW_RADIUS = 1
	var old_keys: Array = loaded_chunks.keys()
	for key in old_keys:
		loaded_chunks[key].queue_free()
	loaded_chunks.clear()
	last_center = Vector2i(999999, 999999)
	_refresh_chunks()

func _height_with_edits(world_x: float, world_z: float, grid_x: int, grid_z: int) -> float:
	return get_height_at(world_x, world_z) + float(terrain_deltas.get(Vector2i(grid_x, grid_z), 0.0))

func restore_terrain_deltas(entries: Array) -> void:
	terrain_deltas.clear()
	for entry in entries:
		if not entry is Dictionary:
			continue
		var grid_x := int(entry.get("x", 0))
		var grid_z := int(entry.get("z", 0))
		var delta := float(entry.get("delta", 0.0))
		if not is_zero_approx(delta):
			terrain_deltas[Vector2i(grid_x, grid_z)] = clampf(delta, -MAX_DIG_DEPTH, MAX_DIG_DEPTH)
	for key in loaded_chunks.keys():
		_rebuild_chunk_terrain(loaded_chunks[key], key.x, key.y)

func get_terrain_save_data() -> Array:
	var entries: Array = []
	for key in terrain_deltas.keys():
		entries.append({"x": key.x, "z": key.y, "delta": float(terrain_deltas[key])})
	return entries

func mark_object_depleted(object_id: String) -> void:
	if not object_id.is_empty():
		depleted_objects[object_id] = true

func is_object_depleted(object_id: String) -> bool:
	return depleted_objects.has(object_id)

func get_resource_nodes_near(world_position: Vector3, radius: float = 24.0) -> Array:
	var discoveries: Array = []
	for chunk in loaded_chunks.values():
		if not is_instance_valid(chunk):
			continue
		for child in chunk.get_children():
			if not child.has_meta("persistent_id"):
				continue
			var object_id := String(child.get_meta("persistent_id"))
			if object_id.is_empty() or depleted_objects.has(object_id):
				continue
			var distance := Vector2(child.global_position.x - world_position.x, child.global_position.z - world_position.z).length()
			if distance > radius:
				continue
			var resource_name := "wood" if child.name == "HarvestableTree" else String(child.get("resource_type"))
			discoveries.append({
				"id": object_id,
				"type": resource_name,
				"x": child.global_position.x,
				"z": child.global_position.z
			})
	return discoveries

func get_landmarks_near(world_position: Vector3, radius: float = 36.0) -> Array:
	var discoveries: Array = []
	for chunk in loaded_chunks.values():
		if not is_instance_valid(chunk):
			continue
		for child in chunk.get_children():
			if not child.has_meta("landmark_id"):
				continue
			var distance := Vector2(child.global_position.x - world_position.x, child.global_position.z - world_position.z).length()
			if distance > radius:
				continue
			discoveries.append({
				"id": String(child.get_meta("landmark_id")),
				"name": String(child.get_meta("landmark_name")),
				"type": String(child.get_meta("landmark_type")),
				"x": child.global_position.x,
				"z": child.global_position.z
			})
	return discoveries

func get_harvested_save_data() -> Array:
	var result: Array = []
	for object_id in depleted_objects.keys():
		result.append(String(object_id))
	result.sort()
	return result

func dig_at(world_position: Vector3, radius: float = DIG_RADIUS, depth: float = DIG_DEPTH, tool_name: String = "shovel") -> Dictionary:
	if voxel_planet_mode and is_instance_valid(voxel_planet_streamer):
		return voxel_planet_streamer.call("dig_at", world_position, radius, tool_name)
	if tool_name != "shovel" and tool_name != "pickaxe":
		return {"ok": false, "message": "Equip a shovel or pickaxe to mine terrain."}
	if tool_name == "pickaxe":
		radius = minf(radius, 2.0)
		depth = minf(depth, 0.72)
	var grid_step := CHUNK_SIZE / float(GRID_STEPS)
	var center_x := roundi(world_position.x / grid_step)
	var center_z := roundi(world_position.z / grid_step)
	var center_world_x := float(center_x) * grid_step
	var center_world_z := float(center_z) * grid_step
	var grid_radius := ceili(radius / grid_step)
	var before: Dictionary = {}
	var after: Dictionary = {}
	for gz in range(center_z - grid_radius, center_z + grid_radius + 1):
		for gx in range(center_x - grid_radius, center_x + grid_radius + 1):
			var dx := float(gx - center_x) * grid_step
			var dz := float(gz - center_z) * grid_step
			var distance := Vector2(dx, dz).length()
			if distance > radius:
				continue
			var falloff := 1.0 - (distance / radius)
			falloff = falloff * falloff * (3.0 - 2.0 * falloff)
			var key := Vector2i(gx, gz)
			var previous := float(terrain_deltas.get(key, 0.0))
			var next_delta := maxf(previous - depth * falloff, -MAX_DIG_DEPTH)
			if not is_equal_approx(previous, next_delta):
				var encoded := "%d:%d" % [gx, gz]
				before[encoded] = previous if terrain_deltas.has(key) else null
				after[encoded] = next_delta
				terrain_deltas[key] = next_delta
	if after.is_empty():
		return {"ok": false, "message": "That spot is already at the digging limit."}
	_push_edit("terrain", before, after)
	_rebuild_chunks_near(center_world_x, center_world_z, radius + grid_step)
	if tool_name == "shovel":
		return {"ok": true, "resource": "soil", "amount": 1, "message": "Collected a soil sample."}
	# Surface mineral seams are deterministic per world seed and location. This
	# gives the pickaxe a distinct mining loop without pretending the heightfield
	# already supports underground tunnels or caves.
	var seam := geology_noise.get_noise_2d(world_position.x * 1.7, world_position.z * 1.7)
	var resource := "stone"
	var amount := 2
	var message := "Mined rough stone."
	if seam > 0.86:
		resource = "gold_ore"
		amount = 1
		message = "Found a trace of gold in the exposed seam."
	elif seam > 0.68:
		resource = "iron_ore"
		amount = 1
		message = "Extracted iron ore from the exposed seam."
	elif seam < -0.86:
		resource = "crystal"
		amount = 1
		message = "Discovered a crystal deposit."
	elif seam < -0.68:
		resource = "copper_ore"
		amount = 1
		message = "Extracted copper ore from the exposed seam."
	return {"ok": true, "resource": resource, "amount": amount, "message": message}

func _rebuild_chunks_near(world_x: float, world_z: float, radius: float) -> void:
	for key in loaded_chunks.keys():
		var chunk_x: int = key.x
		var chunk_z: int = key.y
		var min_x := float(chunk_x) * CHUNK_SIZE
		var min_z := float(chunk_z) * CHUNK_SIZE
		var nearest_x := clampf(world_x, min_x, min_x + CHUNK_SIZE)
		var nearest_z := clampf(world_z, min_z, min_z + CHUNK_SIZE)
		if Vector2(nearest_x - world_x, nearest_z - world_z).length() <= radius:
			_rebuild_chunk_terrain(loaded_chunks[key], chunk_x, chunk_z)

func get_paint_save_data() -> Array:
	var result: Array = []
	for key in paint_deltas.keys():
		result.append({"x": key.x, "z": key.y, "color": String(paint_deltas[key])})
	return result

func get_placed_objects_save_data() -> Array:
	return placed_objects.duplicate(true)

func _push_edit(kind: String, before: Dictionary, after: Dictionary) -> void:
	if before.is_empty() and after.is_empty():
		return
	undo_stack.append({"kind": kind, "before": before, "after": after})
	if undo_stack.size() > MAX_UNDO_STEPS:
		undo_stack.pop_front()
	redo_stack.clear()

func _apply_edit_snapshot(kind: String, snapshot: Dictionary) -> void:
	for encoded_key in snapshot.keys():
		var value: Variant = snapshot[encoded_key]
		if kind == "placement":
			var object_id := String(encoded_key)
			if value == null:
				for index in range(placed_objects.size() - 1, -1, -1):
					if String(placed_objects[index].get("id", "")) == object_id:
						placed_objects.remove_at(index)
				var existing := get_node_or_null(NodePath(object_id))
				if existing:
					existing.queue_free()
			else:
				var object_data: Dictionary = value
				var found := false
				for index in range(placed_objects.size()):
					if String(placed_objects[index].get("id", "")) == object_id:
						placed_objects[index] = object_data
						found = true
				if not found:
					placed_objects.append(object_data)
					_spawn_placed_object(object_data)
			continue
		var parts := String(encoded_key).split(":")
		if parts.size() != 2:
			continue
		var key := Vector2i(int(parts[0]), int(parts[1]))
		if kind == "terrain":
			if value == null:
				terrain_deltas.erase(key)
			else:
				terrain_deltas[key] = float(value)
		elif kind == "paint":
			if value == null or String(value).is_empty():
				paint_deltas.erase(key)
			else:
				paint_deltas[key] = String(value)

func undo_edit() -> bool:
	if undo_stack.is_empty():
		return false
	var edit: Dictionary = undo_stack.pop_back()
	_apply_edit_snapshot(String(edit.kind), edit.before)
	redo_stack.append(edit)
	_rebuild_all_loaded_terrain()
	return true

func redo_edit() -> bool:
	if redo_stack.is_empty():
		return false
	var edit: Dictionary = redo_stack.pop_back()
	_apply_edit_snapshot(String(edit.kind), edit.after)
	undo_stack.append(edit)
	_rebuild_all_loaded_terrain()
	return true

func _rebuild_all_loaded_terrain() -> void:
	for key in loaded_chunks.keys():
		_rebuild_chunk_terrain(loaded_chunks[key], key.x, key.y)

func edit_terrain_at(world_position: Vector3, mode: String, radius: float = 3.0, strength: float = 0.8) -> Dictionary:
	if radius <= 0.1:
		return {"ok": false, "message": "Brush radius is too small."}
	var step := CHUNK_SIZE / float(GRID_STEPS)
	var cx := roundi(world_position.x / step)
	var cz := roundi(world_position.z / step)
	var grid_radius := ceili(radius / step)
	var center_height := get_height_at(float(cx) * step, float(cz) * step) + float(terrain_deltas.get(Vector2i(cx, cz), 0.0))
	var before: Dictionary = {}
	var after: Dictionary = {}
	for gz in range(cz - grid_radius, cz + grid_radius + 1):
		for gx in range(cx - grid_radius, cx + grid_radius + 1):
			var distance := Vector2(float(gx - cx) * step, float(gz - cz) * step).length()
			if distance > radius:
				continue
			var key := Vector2i(gx, gz)
			var old_delta := float(terrain_deltas.get(key, 0.0))
			var base_height := get_height_at(float(gx) * step, float(gz) * step)
			var current_height := base_height + old_delta
			var falloff := 1.0 - distance / radius
			falloff = falloff * falloff * (3.0 - 2.0 * falloff)
			var next_height := current_height
			match mode:
				"raise":
					next_height += strength * falloff
				"lower":
					next_height -= strength * falloff
				"flatten":
					next_height = lerpf(current_height, center_height, strength * falloff)
				"smooth":
					var neighbor_total := 0.0
					var neighbor_count := 0
					for oz in range(-1, 2):
						for ox in range(-1, 2):
							var neighbor_key := Vector2i(gx + ox, gz + oz)
							neighbor_total += get_height_at(float(gx + ox) * step, float(gz + oz) * step) + float(terrain_deltas.get(neighbor_key, 0.0))
							neighbor_count += 1
					next_height = lerpf(current_height, neighbor_total / float(neighbor_count), strength * falloff)
				_:
					return {"ok": false, "message": "Unknown terrain tool."}
			var next_delta := clampf(next_height - base_height, -MAX_DIG_DEPTH, MAX_DIG_DEPTH)
			if is_equal_approx(old_delta, next_delta):
				continue
			var encoded := "%d:%d" % [gx, gz]
			before[encoded] = old_delta if terrain_deltas.has(key) else null
			after[encoded] = next_delta
			terrain_deltas[key] = next_delta
	if after.is_empty():
		return {"ok": false, "message": "No terrain changes were made."}
	_push_edit("terrain", before, after)
	_rebuild_chunks_near(float(cx) * step, float(cz) * step, radius + step)
	return {"ok": true, "message": "Terrain %s applied." % mode}

func paint_at(world_position: Vector3, color: Color, radius: float = 3.0) -> Dictionary:
	var step := CHUNK_SIZE / float(GRID_STEPS)
	var cx := roundi(world_position.x / step)
	var cz := roundi(world_position.z / step)
	var grid_radius := ceili(radius / step)
	var before: Dictionary = {}
	var after: Dictionary = {}
	var encoded_color := color.to_html(true)
	for gz in range(cz - grid_radius, cz + grid_radius + 1):
		for gx in range(cx - grid_radius, cx + grid_radius + 1):
			var distance := Vector2(float(gx - cx) * step, float(gz - cz) * step).length()
			if distance > radius:
				continue
			var key := Vector2i(gx, gz)
			var encoded := "%d:%d" % [gx, gz]
			var old_value := String(paint_deltas.get(key, ""))
			if old_value == encoded_color:
				continue
			before[encoded] = old_value if paint_deltas.has(key) else null
			after[encoded] = encoded_color
			paint_deltas[key] = encoded_color
	if after.is_empty():
		return {"ok": false, "message": "That surface already has this material."}
	_push_edit("paint", before, after)
	_rebuild_chunks_near(float(cx) * step, float(cz) * step, radius + step)
	return {"ok": true, "message": "Surface material painted."}

func place_build_piece(world_position: Vector3, piece_type: String, piece_scale: float = 1.0) -> bool:
	if piece_type not in ["foundation", "wall", "pillar", "campfire"]:
		return false
	var data := {
		"id": "build_%d_%d" % [int(Time.get_unix_time_from_system()), randi_range(1000, 9999)],
		"type": piece_type,
		"position": [world_position.x, world_position.y, world_position.z],
		"scale": clampf(piece_scale, 0.5, 2.0)
	}
	placed_objects.append(data)
	_spawn_placed_object(data)
	_push_edit("placement", {String(data.id): null}, {String(data.id): data})
	return true

func _spawn_placed_object(data: Dictionary) -> void:
	var position_data: Variant = data.get("position", [])
	if not position_data is Array or position_data.size() != 3:
		return
	var kind := String(data.get("type", "foundation"))
	if kind not in ["foundation", "wall", "pillar", "campfire"]:
		return
	var scale_value := clampf(float(data.get("scale", 1.0)), 0.5, 2.0)
	var body := StaticBody3D.new()
	body.name = String(data.get("id", "BuildPiece"))
	if kind == "campfire":
		var log_material := StandardMaterial3D.new()
		log_material.albedo_color = Color(0.24, 0.13, 0.075)
		log_material.roughness = 0.96
		for index in range(3):
			var log_mesh := MeshInstance3D.new()
			var log_shape := BoxMesh.new()
			log_shape.size = Vector3(0.95, 0.13, 0.16)
			log_mesh.mesh = log_shape
			log_mesh.material_override = log_material
			log_mesh.position = Vector3(0.0, 0.12 + float(index % 2) * 0.12, 0.0)
			log_mesh.rotation.y = float(index) * PI / 3.0
			body.add_child(log_mesh)
		var flame := MeshInstance3D.new()
		var flame_mesh := SphereMesh.new()
		flame_mesh.radius = 0.22
		flame_mesh.height = 0.62
		flame.mesh = flame_mesh
		flame.position.y = 0.43
		flame.scale = Vector3(0.72, 1.4, 0.72)
		var flame_material := StandardMaterial3D.new()
		flame_material.albedo_color = Color(1.0, 0.34, 0.055)
		flame_material.emission_enabled = true
		flame_material.emission = Color(1.0, 0.16, 0.025)
		flame_material.emission_energy_multiplier = 2.4
		flame.material_override = flame_material
		body.add_child(flame)
		var light := OmniLight3D.new()
		light.position.y = 0.55
		light.light_color = Color(1.0, 0.55, 0.25)
		light.light_energy = 1.8
		light.omni_range = 9.0
		light.shadow_enabled = false
		body.add_child(light)
		var fire_collision := CollisionShape3D.new()
		var fire_shape := CylinderShape3D.new()
		fire_shape.radius = 0.62
		fire_shape.height = 0.3
		fire_collision.shape = fire_shape
		fire_collision.position.y = 0.15
		body.add_child(fire_collision)
		var fire_position := Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
		fire_position.y += 0.04
		body.position = fire_position
		add_child(body)
		return
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	match kind:
		"foundation":
			box.size = Vector3(3.0, 0.35, 3.0)
		"wall":
			box.size = Vector3(3.0, 2.4, 0.28)
		"pillar":
			box.size = Vector3(0.45, 2.4, 0.45)
	mesh_instance.mesh = box
	mesh_instance.scale = Vector3.ONE * scale_value
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.42, 0.38, 0.31) if kind == "foundation" else Color(0.56, 0.49, 0.38)
	material.roughness = 0.88
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size * scale_value
	collision.shape = shape
	body.add_child(collision)
	var world_position := Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
	if kind == "foundation":
		world_position.y += 0.18 * scale_value
	else:
		world_position.y += 1.2 * scale_value
	body.position = world_position
	add_child(body)

func _process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	var center := Vector2i(floori(target.global_position.x / CHUNK_SIZE), floori(target.global_position.z / CHUNK_SIZE))
	if center != last_center:
		_refresh_chunks()
	lod_update_timer += delta
	if lod_update_timer >= VEGETATION_LOD_INTERVAL:
		lod_update_timer = 0.0
		_update_tree_lod()

func _update_tree_lod() -> void:
	if not is_instance_valid(target):
		return
	var player_position := target.global_position
	for chunk in loaded_chunks.values():
		for child in chunk.get_children():
			if child.has_method("update_lod"):
				var distance: float = child.global_position.distance_to(player_position)
				child.call("update_lod", distance)

func _refresh_chunks() -> void:
	if not is_instance_valid(target):
		return
	var center := Vector2i(floori(target.global_position.x / CHUNK_SIZE), floori(target.global_position.z / CHUNK_SIZE))
	last_center = center
	var wanted: Dictionary = {}
	for z in range(center.y - VIEW_RADIUS, center.y + VIEW_RADIUS + 1):
		for x in range(center.x - VIEW_RADIUS, center.x + VIEW_RADIUS + 1):
			var key := Vector2i(x, z)
			wanted[key] = true
			if not loaded_chunks.has(key):
				var chunk: Node3D = await _create_chunk(x, z)
				add_child(chunk)
				loaded_chunks[key] = chunk
	var old_keys: Array = loaded_chunks.keys()
	for key in old_keys:
		if not wanted.has(key):
			loaded_chunks[key].queue_free()
			loaded_chunks.erase(key)

func _create_chunk(chunk_x: int, chunk_z: int) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [chunk_x, chunk_z]
	chunk.position = Vector3(chunk_x * CHUNK_SIZE, 0.0, chunk_z * CHUNK_SIZE)

	# Build the essential terrain first, then yield between expensive detail
	# groups. This keeps Android rendering and input responsive during startup.
	_rebuild_chunk_terrain(chunk, chunk_x, chunk_z)
	await get_tree().process_frame
	if not voxel_planet_mode:
		_add_chunk_water(chunk)
		_add_chunk_river(chunk, chunk_x, chunk_z)
		_add_chunk_lakes(chunk, chunk_x, chunk_z)
	await get_tree().process_frame
	_add_chunk_trees(chunk, chunk_x, chunk_z)
	_add_chunk_rocks(chunk, chunk_x, chunk_z)
	_add_resource_deposits(chunk, chunk_x, chunk_z)
	if not voxel_planet_mode:
		_add_underwater_deposits(chunk, chunk_x, chunk_z)
	await get_tree().process_frame
	if quality_level_is_low():
		return chunk
	_add_chunk_ground_cover(chunk, chunk_x, chunk_z)
	_add_chunk_wildflowers(chunk, chunk_x, chunk_z)
	_add_chunk_ferns(chunk, chunk_x, chunk_z)
	_add_chunk_shrubs(chunk, chunk_x, chunk_z)
	_add_chunk_leaf_litter(chunk, chunk_x, chunk_z)
	_add_chunk_moss(chunk, chunk_x, chunk_z)
	_add_chunk_mossy_stones(chunk, chunk_x, chunk_z)
	await get_tree().process_frame
	_add_chunk_landmarks(chunk, chunk_x, chunk_z)
	if not voxel_planet_mode:
		_add_underwater_landmarks(chunk, chunk_x, chunk_z)
	return chunk

func quality_level_is_low() -> bool:
	return grass_instance_budget <= 24

func _rebuild_chunk_terrain(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var old_surface := chunk.get_node_or_null("TerrainSurface")
	if old_surface:
		chunk.remove_child(old_surface)
		old_surface.free()
	var old_body := chunk.get_node_or_null("TerrainBody")
	if old_body:
		chunk.remove_child(old_body)
		old_body.free()
	if voxel_planet_mode:
		return
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var colors := PackedColorArray()
	var heights := PackedFloat32Array()
	for z in range(GRID_STEPS + 1):
		for x in range(GRID_STEPS + 1):
			var lx := float(x) / GRID_STEPS * CHUNK_SIZE
			var lz := float(z) / GRID_STEPS * CHUNK_SIZE
			var wx := chunk_x * CHUNK_SIZE + lx
			var wz := chunk_z * CHUNK_SIZE + lz
			var grid_x := chunk_x * GRID_STEPS + x
			var grid_z := chunk_z * GRID_STEPS + z
			var h := _height_with_edits(wx, wz, grid_x, grid_z)
			heights.append(h)
			vertices.append(Vector3(lx, h, lz))
	for z in range(GRID_STEPS + 1):
		for x in range(GRID_STEPS + 1):
			var index := z * (GRID_STEPS + 1) + x
			var left_index := z * (GRID_STEPS + 1) + maxi(x - 1, 0)
			var right_index := z * (GRID_STEPS + 1) + mini(x + 1, GRID_STEPS)
			var up_index := maxi(z - 1, 0) * (GRID_STEPS + 1) + x
			var down_index := mini(z + 1, GRID_STEPS) * (GRID_STEPS + 1) + x
			var horizontal_span := float(mini(x + 1, GRID_STEPS) - maxi(x - 1, 0)) * (CHUNK_SIZE / float(GRID_STEPS))
			var vertical_span := float(mini(z + 1, GRID_STEPS) - maxi(z - 1, 0)) * (CHUNK_SIZE / float(GRID_STEPS))
			var slope_x := absf(heights[right_index] - heights[left_index]) / maxf(horizontal_span, 0.001)
			var slope_z := absf(heights[down_index] - heights[up_index]) / maxf(vertical_span, 0.001)
			var slope := Vector2(slope_x, slope_z).length()
			var wx := chunk_x * CHUNK_SIZE + float(x) / GRID_STEPS * CHUNK_SIZE
			var wz := chunk_z * CHUNK_SIZE + float(z) / GRID_STEPS * CHUNK_SIZE
			var grid_x := chunk_x * GRID_STEPS + x
			var grid_z := chunk_z * GRID_STEPS + z
			colors.append(_terrain_color(heights[index], wx, wz, grid_x, grid_z, slope))
	for z in range(GRID_STEPS):
		for x in range(GRID_STEPS):
			var a := z * (GRID_STEPS + 1) + x
			var b := a + 1
			var c := a + GRID_STEPS + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := MeshInstance3D.new()
	surface.name = "TerrainSurface"
	surface.visible = not voxel_planet_mode
	surface.mesh = mesh
	var terrain_shader := Shader.new()
	terrain_shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float sea_level = 0.0;
varying vec3 world_position;
varying vec4 terrain_color;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	terrain_color = COLOR;
}
void fragment() {
	float depth = max(sea_level - world_position.y, 0.0);
	float underwater = 1.0 - smoothstep(0.0, 0.3, world_position.y - sea_level);
	float depth_fade = 1.0 - smoothstep(8.0, 34.0, depth);
	float caustic_a = sin((world_position.x + world_position.z) * 0.28 + TIME * 0.62);
	float caustic_b = cos((world_position.x - world_position.z) * 0.23 - TIME * 0.51);
	float caustic_pattern = pow(max(caustic_a * caustic_b, 0.0), 5.0);
	float shimmer = caustic_pattern * underwater * depth_fade;
	ALBEDO = terrain_color.rgb + vec3(0.045, 0.095, 0.105) * shimmer;
	ROUGHNESS = 0.96;
}
"""
	var terrain_material := ShaderMaterial.new()
	terrain_material.shader = terrain_shader
	terrain_material.set_shader_parameter("sea_level", SEA_LEVEL)
	surface.material_override = terrain_material
	chunk.add_child(surface)
	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	body.collision_layer = 1 if not voxel_planet_mode else 0
	body.collision_mask = 1 if not voxel_planet_mode else 0
	body.set_meta("terrain_chunk", true)
	var collision := CollisionShape3D.new()
	var collision_shape := ConcavePolygonShape3D.new()
	collision_shape.set_faces(mesh.get_faces())
	collision.shape = collision_shape
	body.add_child(collision)
	chunk.add_child(body)

func _terrain_color(height: float, world_x: float, world_z: float, grid_x: int = 2147483647, grid_z: int = 2147483647, slope: float = 0.0) -> Color:
	if grid_x != 2147483647:
		var painted := String(paint_deltas.get(Vector2i(grid_x, grid_z), ""))
		if not painted.is_empty():
			return Color.from_string(painted, Color(0.34, 0.43, 0.27))
	var moisture := moisture_noise.get_noise_2d(world_x, world_z)
	var temperature := temperature_noise.get_noise_2d(world_x, world_z) - maxf(height, 0.0) * 0.018
	if absf(world_x - get_river_center_x(world_z)) < 10.0 and height < SEA_LEVEL + 3.0:
		return Color(0.58, 0.52, 0.38)
	# Color submerged terrain by water depth so shallow shelves read as sandy teal
	# while deeper seabeds transition toward cooler, darker blue-green.
	if height < SEA_LEVEL:
		var depth := SEA_LEVEL - height
		var seabed_noise := detail_noise.get_noise_2d(world_x * 0.42 - 13.0, world_z * 0.42 + 41.0)
		var shallow_sand := Color(0.48, 0.57, 0.48)
		var shallow_teal := Color(0.20, 0.48, 0.48)
		var mid_water := Color(0.10, 0.31, 0.39)
		var deep_water := Color(0.055, 0.17, 0.25)
		var shallow_blend := smoothstep(0.0, 2.8, depth)
		var deep_blend := smoothstep(2.8, 13.0, depth)
		var seabed_color := shallow_sand.lerp(shallow_teal, shallow_blend)
		seabed_color = seabed_color.lerp(mid_water, deep_blend)
		seabed_color = seabed_color.lerp(deep_water, smoothstep(13.0, 32.0, depth))
		return seabed_color.lightened(maxf(seabed_noise, 0.0) * 0.035).darkened(maxf(-seabed_noise, 0.0) * 0.035)
	if height > 12.5 and temperature < 0.05:
		return Color(0.83, 0.86, 0.87)
	if slope > 0.48:
		var mineral_variation := geology_noise.get_noise_2d(world_x * 0.72, world_z * 0.72)
		var strata_variation := geology_noise.get_noise_2d(world_x * 1.9 + 37.0, world_z * 1.9 - 19.0)
		var layer_signal := sin((height + mineral_variation * 1.8 + strata_variation * 0.45) * 1.55)
		var layer_strength := clampf((slope - 0.48) / 0.77, 0.0, 1.0)
		layer_strength = layer_strength * layer_strength * (3.0 - 2.0 * layer_strength)
		var band := absf(layer_signal) > 0.78
		var rock_base := Color(0.39, 0.40, 0.39)
		if mineral_variation < -0.28:
			rock_base = Color(0.43, 0.34, 0.27)
		elif mineral_variation > 0.32:
			rock_base = Color(0.48, 0.45, 0.39)
		elif moisture > 0.22:
			rock_base = Color(0.31, 0.37, 0.35)
		var exposed_layer := rock_base.lightened(0.16) if band else rock_base.darkened(0.13)
		return rock_base.lerp(exposed_layer, layer_strength * 0.82)
	# Blend low coastal terrain from damp shoreline sand into the local inland biome.
	# The subtle seeded grain prevents a perfectly uniform band without adding geometry.
	if slope < 0.48 and height < SEA_LEVEL + 4.2:
		var inland_color := Color(0.36, 0.44, 0.28)
		if moisture < -0.30:
			inland_color = Color(0.64, 0.53, 0.32)
		elif moisture > 0.34:
			inland_color = Color(0.19, 0.36, 0.20)
		elif moisture > 0.12:
			inland_color = Color(0.28, 0.43, 0.25)
		var beach_noise := detail_noise.get_noise_2d(world_x * 1.8 + 71.0, world_z * 1.8 - 29.0)
		var dry_sand := Color(0.76, 0.68, 0.50).lightened(maxf(beach_noise, 0.0) * 0.045)
		var damp_sand := Color(0.53, 0.49, 0.39).darkened(maxf(-beach_noise, 0.0) * 0.035)
		var shore_height := clampf((height - SEA_LEVEL) / 4.2, 0.0, 1.0)
		var sand_tone := damp_sand.lerp(dry_sand, smoothstep(0.08, 0.72, shore_height))
		var beach_mask := 1.0 - smoothstep(1.15, 4.2, height - SEA_LEVEL)
		return inland_color.lerp(sand_tone, beach_mask)
	if height > 8.5:
		return Color(0.43, 0.44, 0.43)
	if height < SEA_LEVEL + 1.6:
		return Color(0.72, 0.63, 0.45)
	if moisture < -0.30:
		return Color(0.64, 0.53, 0.32)
	if moisture > 0.34:
		return Color(0.19, 0.36, 0.20)
	if moisture > 0.12:
		return Color(0.28, 0.43, 0.25)
	return Color(0.36, 0.44, 0.28)

func _add_chunk_ground_cover(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 11939) ^ (chunk_x * 73856093) ^ (chunk_z * 19349663))
	var blade := BoxMesh.new()
	blade.size = Vector3(0.075, 0.42, 0.055)
	var grass_material := StandardMaterial3D.new()
	grass_material.albedo_color = Color(0.27, 0.43, 0.19)
	grass_material.roughness = 1.0
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = blade
	var transforms: Array[Transform3D] = []
	for i in range(grass_instance_budget):
		var lx := rng.randf_range(1.0, CHUNK_SIZE - 1.0)
		var lz := rng.randf_range(1.0, CHUNK_SIZE - 1.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var height := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		var river_distance := absf(wx - get_river_center_x(wz))
		if height < SEA_LEVEL + 1.8 or height > 8.5 or moisture < -0.22 or river_distance < 8.5:
			continue
		var scale_value := rng.randf_range(0.55, 1.35)
		var rotation := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale_value, scale_value, scale_value))
		transforms.append(Transform3D(rotation, Vector3(lx, height + 0.18 * scale_value, lz)))
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
	var cover := MultiMeshInstance3D.new()
	cover.name = "GroundCover"
	cover.multimesh = multimesh
	cover.material_override = grass_material
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(cover)

func _add_chunk_wildflowers(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	## Sparse deterministic flower heads and stems; no collision or per-frame updates.
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 44021) ^ (chunk_x * 83492791) ^ (chunk_z * 297121507))
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.095
	head_mesh.height = 0.09
	head_mesh.radial_segments = 6
	head_mesh.rings = 3
	var head_material := StandardMaterial3D.new()
	head_material.albedo_color = Color(0.88, 0.68, 0.82)
	head_material.roughness = 0.88
	var stem_mesh := BoxMesh.new()
	stem_mesh.size = Vector3(0.025, 0.24, 0.025)
	var stem_material := StandardMaterial3D.new()
	stem_material.albedo_color = Color(0.20, 0.34, 0.15)
	stem_material.roughness = 1.0
	var head_transforms: Array[Transform3D] = []
	var stem_transforms: Array[Transform3D] = []
	for i in range(flower_instance_budget):
		var lx := rng.randf_range(2.0, CHUNK_SIZE - 2.0)
		var lz := rng.randf_range(2.0, CHUNK_SIZE - 2.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var height := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		var temperature := temperature_noise.get_noise_2d(wx, wz)
		var river_distance := absf(wx - get_river_center_x(wz))
		if height < SEA_LEVEL + 2.0 or height > 8.0 or moisture < -0.08 or temperature < -0.48 or river_distance < 8.0:
			continue
		var slope := absf(get_height_at(wx + 1.0, wz) - get_height_at(wx - 1.0, wz)) + absf(get_height_at(wx, wz + 1.0) - get_height_at(wx, wz - 1.0))
		if slope > 2.2:
			continue
		var flower_scale := rng.randf_range(0.72, 1.22)
		var rotation := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(flower_scale, flower_scale, flower_scale))
		stem_transforms.append(Transform3D(rotation, Vector3(lx, height + 0.12 * flower_scale, lz)))
		head_transforms.append(Transform3D(rotation, Vector3(lx, height + 0.25 * flower_scale, lz)))
	if head_transforms.is_empty():
		return
	var stems_mm := MultiMesh.new()
	stems_mm.transform_format = MultiMesh.TRANSFORM_3D
	stems_mm.mesh = stem_mesh
	stems_mm.instance_count = stem_transforms.size()
	for i in range(stem_transforms.size()):
		stems_mm.set_instance_transform(i, stem_transforms[i])
	var stems := MultiMeshInstance3D.new()
	stems.name = "WildflowerStems"
	stems.multimesh = stems_mm
	stems.material_override = stem_material
	stems.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(stems)
	var heads_mm := MultiMesh.new()
	heads_mm.transform_format = MultiMesh.TRANSFORM_3D
	heads_mm.mesh = head_mesh
	heads_mm.instance_count = head_transforms.size()
	for i in range(head_transforms.size()):
		heads_mm.set_instance_transform(i, head_transforms[i])
	var heads := MultiMeshInstance3D.new()
	heads.name = "WildflowerHeads"
	heads.multimesh = heads_mm
	heads.material_override = head_material
	heads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(heads)

func _add_chunk_ferns(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	## Fern-like understory plants use one MultiMesh batch per chunk.
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 62851) ^ (chunk_x * 83492791) ^ (chunk_z * 297121507))
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 0.5
	leaf_mesh.height = 1.0
	leaf_mesh.radial_segments = 6
	leaf_mesh.rings = 3
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color(0.16, 0.34, 0.18)
	leaf_material.roughness = 1.0
	var transforms: Array[Transform3D] = []
	for plant_index in range(fern_instance_budget):
		var lx := rng.randf_range(2.0, CHUNK_SIZE - 2.0)
		var lz := rng.randf_range(2.0, CHUNK_SIZE - 2.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var height := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		var temperature := temperature_noise.get_noise_2d(wx, wz)
		var river_distance := absf(wx - get_river_center_x(wz))
		if height < SEA_LEVEL + 2.0 or height > 7.5 or moisture < 0.02 or temperature < -0.40 or river_distance < 8.0:
			continue
		var slope := absf(get_height_at(wx + 1.0, wz) - get_height_at(wx - 1.0, wz)) + absf(get_height_at(wx, wz + 1.0) - get_height_at(wx, wz - 1.0))
		if slope > 1.8:
			continue
		var plant_scale := rng.randf_range(0.72, 1.18)
		var plant_angle := rng.randf_range(0.0, TAU)
		for frond in range(5):
			var angle := plant_angle + TAU * float(frond) / 5.0
			var length := rng.randf_range(0.34, 0.52) * plant_scale
			var tilt := rng.randf_range(0.28, 0.62)
			var basis := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, tilt)
			basis = basis.scaled(Vector3(0.20 * plant_scale, 0.055 * plant_scale, length))
			var offset := Vector3(cos(angle) * length * 0.34, 0.19 * plant_scale, sin(angle) * length * 0.34)
			transforms.append(Transform3D(basis, Vector3(lx, height, lz) + offset))
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = leaf_mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
	var ferns := MultiMeshInstance3D.new()
	ferns.name = "FernUnderstory"
	ferns.multimesh = multimesh
	ferns.material_override = leaf_material
	ferns.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(ferns)

func _add_chunk_shrubs(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	## Compact woodland shrubs are batched as three low-poly crowns per clump.
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 78233) ^ (chunk_x * 83492791) ^ (chunk_z * 297121507))
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 0.48
	crown_mesh.height = 0.72
	crown_mesh.radial_segments = 7
	crown_mesh.rings = 4
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color(0.12, 0.27, 0.12)
	leaf_material.roughness = 1.0
	var berry_material := StandardMaterial3D.new()
	berry_material.albedo_color = Color(0.34, 0.16, 0.23)
	berry_material.roughness = 0.9
	var crown_transforms: Array[Transform3D] = []
	var berry_transforms: Array[Transform3D] = []
	for shrub_index in range(shrub_instance_budget):
		var lx := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var lz := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var height := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		var temperature := temperature_noise.get_noise_2d(wx, wz)
		var river_distance := absf(wx - get_river_center_x(wz))
		if height < SEA_LEVEL + 2.0 or height > 8.0 or moisture < -0.04 or temperature < -0.48 or river_distance < 8.0:
			continue
		var slope := absf(get_height_at(wx + 1.0, wz) - get_height_at(wx - 1.0, wz)) + absf(get_height_at(wx, wz + 1.0) - get_height_at(wx, wz - 1.0))
		if slope > 2.0:
			continue
		var shrub_scale := rng.randf_range(0.75, 1.25)
		for lobe in range(3):
			var angle := TAU * float(lobe) / 3.0 + rng.randf_range(-0.22, 0.22)
			var radius := rng.randf_range(0.16, 0.27) * shrub_scale
			var lobe_scale := rng.randf_range(0.72, 1.0) * shrub_scale
			var basis := Basis(Vector3.UP, angle).scaled(Vector3(lobe_scale, lobe_scale * rng.randf_range(0.68, 0.9), lobe_scale))
			var offset := Vector3(cos(angle) * radius, 0.30 * shrub_scale, sin(angle) * radius)
			crown_transforms.append(Transform3D(basis, Vector3(lx, height, lz) + offset))
			if rng.randf() < 0.28:
				var berry_angle := rng.randf_range(0.0, TAU)
				var berry_offset := Vector3(cos(berry_angle) * 0.30, 0.25, sin(berry_angle) * 0.30)
				var berry_basis := Basis().scaled(Vector3.ONE * 0.10 * shrub_scale)
				berry_transforms.append(Transform3D(berry_basis, Vector3(lx, height, lz) + berry_offset))
	if crown_transforms.is_empty():
		return
	var crowns_mm := MultiMesh.new()
	crowns_mm.transform_format = MultiMesh.TRANSFORM_3D
	crowns_mm.mesh = crown_mesh
	crowns_mm.instance_count = crown_transforms.size()
	for i in range(crown_transforms.size()):
		crowns_mm.set_instance_transform(i, crown_transforms[i])
	var crowns := MultiMeshInstance3D.new()
	crowns.name = "WoodlandShrubs"
	crowns.multimesh = crowns_mm
	crowns.material_override = leaf_material
	crowns.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(crowns)
	if not berry_transforms.is_empty():
		var berry_mesh := SphereMesh.new()
		berry_mesh.radius = 0.5
		berry_mesh.height = 1.0
		berry_mesh.radial_segments = 5
		berry_mesh.rings = 3
		var berries_mm := MultiMesh.new()
		berries_mm.transform_format = MultiMesh.TRANSFORM_3D
		berries_mm.mesh = berry_mesh
		berries_mm.instance_count = berry_transforms.size()
		for i in range(berry_transforms.size()):
			berries_mm.set_instance_transform(i, berry_transforms[i])
		var berries := MultiMeshInstance3D.new()
		berries.name = "ShrubBerries"
		berries.multimesh = berries_mm
		berries.material_override = berry_material
		berries.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(berries)

func _add_chunk_leaf_litter(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	## Flat leaf fragments add subtle woodland floor variation in one chunk batch.
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 91457) ^ (chunk_x * 83492791) ^ (chunk_z * 297121507))
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 0.5
	leaf_mesh.height = 1.0
	leaf_mesh.radial_segments = 5
	leaf_mesh.rings = 3
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color(0.30, 0.22, 0.12)
	leaf_material.roughness = 1.0
	var dry_material := StandardMaterial3D.new()
	dry_material.albedo_color = Color(0.48, 0.36, 0.19)
	dry_material.roughness = 1.0
	var leaf_transforms: Array[Transform3D] = []
	var dry_transforms: Array[Transform3D] = []
	for leaf_index in range(leaf_litter_instance_budget):
		var lx := rng.randf_range(2.0, CHUNK_SIZE - 2.0)
		var lz := rng.randf_range(2.0, CHUNK_SIZE - 2.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var height := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		var temperature := temperature_noise.get_noise_2d(wx, wz)
		var river_distance := absf(wx - get_river_center_x(wz))
		if height < SEA_LEVEL + 2.0 or height > 8.5 or moisture < -0.12 or temperature < -0.48 or river_distance < 8.0:
			continue
		var slope := absf(get_height_at(wx + 1.0, wz) - get_height_at(wx - 1.0, wz)) + absf(get_height_at(wx, wz + 1.0) - get_height_at(wx, wz - 1.0))
		if slope > 1.8:
			continue
		var scale_value := rng.randf_range(0.55, 1.25)
		var angle := rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, angle).scaled(Vector3(0.16 * scale_value, 0.018 * scale_value, 0.075 * scale_value))
		var transform := Transform3D(basis, Vector3(lx, height + 0.025, lz))
		if rng.randf() < 0.68:
			leaf_transforms.append(transform)
		else:
			dry_transforms.append(transform)
	if leaf_transforms.is_empty() and dry_transforms.is_empty():
		return
	if not leaf_transforms.is_empty():
		var leaf_mm := MultiMesh.new()
		leaf_mm.transform_format = MultiMesh.TRANSFORM_3D
		leaf_mm.mesh = leaf_mesh
		leaf_mm.instance_count = leaf_transforms.size()
		for i in range(leaf_transforms.size()):
			leaf_mm.set_instance_transform(i, leaf_transforms[i])
		var leaves := MultiMeshInstance3D.new()
		leaves.name = "ForestLeafLitter"
		leaves.multimesh = leaf_mm
		leaves.material_override = leaf_material
		leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(leaves)
	if not dry_transforms.is_empty():
		var dry_mm := MultiMesh.new()
		dry_mm.transform_format = MultiMesh.TRANSFORM_3D
		dry_mm.mesh = leaf_mesh
		dry_mm.instance_count = dry_transforms.size()
		for i in range(dry_transforms.size()):
			dry_mm.set_instance_transform(i, dry_transforms[i])
		var dry_leaves := MultiMeshInstance3D.new()
		dry_leaves.name = "DryForestLeafLitter"
		dry_leaves.multimesh = dry_mm
		dry_leaves.material_override = dry_material
		dry_leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(dry_leaves)

func _add_chunk_moss(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	## Moisture-biased moss cushions add low-profile green variation to the forest floor.
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 105943) ^ (chunk_x * 83492791) ^ (chunk_z * 297121507))
	var moss_mesh := SphereMesh.new()
	moss_mesh.radius = 0.5
	moss_mesh.height = 1.0
	moss_mesh.radial_segments = 6
	moss_mesh.rings = 3
	var dark_material := StandardMaterial3D.new()
	dark_material.albedo_color = Color(0.12, 0.25, 0.13)
	dark_material.roughness = 1.0
	var light_material := StandardMaterial3D.new()
	light_material.albedo_color = Color(0.20, 0.32, 0.16)
	light_material.roughness = 1.0
	var dark_transforms: Array[Transform3D] = []
	var light_transforms: Array[Transform3D] = []
	for patch_index in range(moss_instance_budget):
		var lx := rng.randf_range(2.0, CHUNK_SIZE - 2.0)
		var lz := rng.randf_range(2.0, CHUNK_SIZE - 2.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var height := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		var temperature := temperature_noise.get_noise_2d(wx, wz)
		var river_distance := absf(wx - get_river_center_x(wz))
		if height < SEA_LEVEL + 2.0 or height > 8.0 or moisture < 0.08 or temperature < -0.48 or river_distance < 8.0:
			continue
		var slope := absf(get_height_at(wx + 1.0, wz) - get_height_at(wx - 1.0, wz)) + absf(get_height_at(wx, wz + 1.0) - get_height_at(wx, wz - 1.0))
		if slope > 1.7:
			continue
		var scale_value := rng.randf_range(0.65, 1.35)
		var angle := rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, angle).scaled(Vector3(0.34 * scale_value, 0.035 * scale_value, 0.23 * scale_value))
		var transform := Transform3D(basis, Vector3(lx, height + 0.035, lz))
		if rng.randf() < 0.55:
			dark_transforms.append(transform)
		else:
			light_transforms.append(transform)
	if dark_transforms.is_empty() and light_transforms.is_empty():
		return
	if not dark_transforms.is_empty():
		var dark_mm := MultiMesh.new()
		dark_mm.transform_format = MultiMesh.TRANSFORM_3D
		dark_mm.mesh = moss_mesh
		dark_mm.instance_count = dark_transforms.size()
		for i in range(dark_transforms.size()):
			dark_mm.set_instance_transform(i, dark_transforms[i])
		var dark_patches := MultiMeshInstance3D.new()
		dark_patches.name = "DarkMossPatches"
		dark_patches.multimesh = dark_mm
		dark_patches.material_override = dark_material
		dark_patches.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(dark_patches)
	if not light_transforms.is_empty():
		var light_mm := MultiMesh.new()
		light_mm.transform_format = MultiMesh.TRANSFORM_3D
		light_mm.mesh = moss_mesh
		light_mm.instance_count = light_transforms.size()
		for i in range(light_transforms.size()):
			light_mm.set_instance_transform(i, light_transforms[i])
		var light_patches := MultiMeshInstance3D.new()
		light_patches.name = "LightMossPatches"
		light_patches.multimesh = light_mm
		light_patches.material_override = light_material
		light_patches.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(light_patches)

func _add_chunk_mossy_stones(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	## Small moss-tinted stone clusters enrich damp woodland clearings.
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 119357) ^ (chunk_x * 83492791) ^ (chunk_z * 297121507))
	var stone_mesh := SphereMesh.new()
	stone_mesh.radius = 0.5
	stone_mesh.height = 0.82
	stone_mesh.radial_segments = 6
	stone_mesh.rings = 3
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.30, 0.34, 0.29)
	stone_material.roughness = 1.0
	var moss_material := StandardMaterial3D.new()
	moss_material.albedo_color = Color(0.16, 0.29, 0.15)
	moss_material.roughness = 1.0
	var stone_transforms: Array[Transform3D] = []
	var moss_transforms: Array[Transform3D] = []
	for cluster_index in range(5):
		var lx := rng.randf_range(4.0, CHUNK_SIZE - 4.0)
		var lz := rng.randf_range(4.0, CHUNK_SIZE - 4.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var height := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		var temperature := temperature_noise.get_noise_2d(wx, wz)
		var river_distance := absf(wx - get_river_center_x(wz))
		if height < SEA_LEVEL + 2.0 or height > 9.0 or moisture < 0.04 or temperature < -0.48 or river_distance < 9.0:
			continue
		var slope := absf(get_height_at(wx + 1.0, wz) - get_height_at(wx - 1.0, wz)) + absf(get_height_at(wx, wz + 1.0) - get_height_at(wx, wz - 1.0))
		if slope > 1.9:
			continue
		var cluster_scale := rng.randf_range(0.7, 1.2)
		var rock_count := rng.randi_range(2, 3)
		for rock_index in range(rock_count):
			var angle := rng.randf_range(0.0, TAU)
			var radius := rng.randf_range(0.12, 0.38) * cluster_scale
			var scale_value := rng.randf_range(0.22, 0.42) * cluster_scale
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale_value, scale_value * rng.randf_range(0.65, 0.95), scale_value))
			var offset := Vector3(cos(angle) * radius, scale_value * 0.28, sin(angle) * radius)
			stone_transforms.append(Transform3D(basis, Vector3(lx, height, lz) + offset))
			if rng.randf() < 0.65:
				var moss_scale := scale_value * rng.randf_range(0.35, 0.55)
				var moss_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(moss_scale, moss_scale * 0.16, moss_scale))
				var moss_offset := Vector3(cos(angle) * radius, scale_value * 0.55, sin(angle) * radius)
				moss_transforms.append(Transform3D(moss_basis, Vector3(lx, height, lz) + moss_offset))
	if stone_transforms.is_empty():
		return
	var stone_mm := MultiMesh.new()
	stone_mm.transform_format = MultiMesh.TRANSFORM_3D
	stone_mm.mesh = stone_mesh
	stone_mm.instance_count = stone_transforms.size()
	for i in range(stone_transforms.size()):
		stone_mm.set_instance_transform(i, stone_transforms[i])
	var stones := MultiMeshInstance3D.new()
	stones.name = "MossyStoneClusters"
	stones.multimesh = stone_mm
	stones.material_override = stone_material
	stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(stones)
	if not moss_transforms.is_empty():
		var moss_mm := MultiMesh.new()
		moss_mm.transform_format = MultiMesh.TRANSFORM_3D
		moss_mm.mesh = stone_mesh
		moss_mm.instance_count = moss_transforms.size()
		for i in range(moss_transforms.size()):
			moss_mm.set_instance_transform(i, moss_transforms[i])
		var moss := MultiMeshInstance3D.new()
		moss.name = "StoneMossAccents"
		moss.multimesh = moss_mm
		moss.material_override = moss_material
		moss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(moss)

func _add_chunk_rocks(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 2837) ^ (chunk_x * 83492791) ^ (chunk_z * 297121507))
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.48
	rock_mesh.height = 0.72
	rock_mesh.radial_segments = 7
	rock_mesh.rings = 4
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.39, 0.40, 0.38)
	rock_material.roughness = 0.96
	var transforms: Array[Transform3D] = []
	for i in range(rock_instance_budget):
		var lx := rng.randf_range(2.0, CHUNK_SIZE - 2.0)
		var lz := rng.randf_range(2.0, CHUNK_SIZE - 2.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var height := get_height_at(wx, wz)
		if height < SEA_LEVEL + 1.5:
			continue
		var scale_value := rng.randf_range(0.35, 1.15)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale_value, scale_value * rng.randf_range(0.7, 1.25), scale_value))
		transforms.append(Transform3D(basis, Vector3(lx, height + 0.12, lz)))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = rock_mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
	var rocks := MultiMeshInstance3D.new()
	rocks.name = "RockScatter"
	rocks.multimesh = multimesh
	rocks.material_override = rock_material
	rocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(rocks)

func _make_water_material(base_color: Color, ripple_strength: float = 1.0) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 water_tint : source_color = vec4(0.08, 0.30, 0.43, 0.86);
uniform float ripple_strength : hint_range(0.0, 1.5) = 1.0;
uniform float wave_speed = 0.55;
varying vec3 world_position;
void vertex() {
	vec3 world_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave_a = sin(world_vertex.x * 0.19 + TIME * wave_speed) * cos(world_vertex.z * 0.13 - TIME * wave_speed * 0.72);
	float wave_b = sin(world_vertex.x * 0.075 - world_vertex.z * 0.11 + TIME * wave_speed * 0.48);
	VERTEX.y += (wave_a * 0.018 + wave_b * 0.012) * ripple_strength;
	world_position = world_vertex;
}
void fragment() {
	float ripple_a = sin(world_position.x * 0.22 + TIME * wave_speed) * cos(world_position.z * 0.17 - TIME * wave_speed * 0.8);
	float ripple_b = sin((world_position.x + world_position.z) * 0.12 - TIME * wave_speed * 0.55);
	float ripple = (ripple_a * 0.5 + ripple_b * 0.5) * ripple_strength;
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	vec3 deep_color = water_tint.rgb * 0.72;
	vec3 surface_color = water_tint.rgb * 1.18;
	ALBEDO = mix(deep_color, surface_color, clamp(0.42 + ripple * 0.12 + fresnel * 0.24, 0.0, 1.0));
	ROUGHNESS = mix(0.24, 0.12, clamp(fresnel + ripple * 0.15, 0.0, 1.0));
	METALLIC = 0.04;
	SPECULAR = 0.55;
	ALPHA = water_tint.a;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("water_tint", base_color)
	material.set_shader_parameter("ripple_strength", ripple_strength)
	return material

func _append_foam_segment(vertices: PackedVector3Array, indices: PackedInt32Array, start: Vector3, finish: Vector3, width: float) -> void:
	var direction := Vector2(finish.x - start.x, finish.z - start.z)
	if direction.length_squared() < 0.0001:
		return
	var side := Vector3(-direction.y, 0.0, direction.x).normalized() * width * 0.5
	var first := vertices.size()
	vertices.append(start - side)
	vertices.append(start + side)
	vertices.append(finish - side)
	vertices.append(finish + side)
	indices.append_array(PackedInt32Array([first, first + 2, first + 1, first + 1, first + 2, first + 3]))

func _add_shore_foam_mesh(chunk: Node3D, vertices: PackedVector3Array, indices: PackedInt32Array, node_name: String) -> void:
	if vertices.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var foam_mesh := ArrayMesh.new()
	foam_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var foam := MeshInstance3D.new()
	foam.name = node_name
	foam.mesh = foam_mesh
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;
uniform vec4 foam_tint : source_color = vec4(0.78, 0.88, 0.86, 0.52);
uniform float flow_speed = 0.7;
varying vec3 foam_world_position;
void vertex() {
	foam_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float drift = sin(foam_world_position.x * 1.7 + foam_world_position.z * 0.8 + TIME * flow_speed);
	float fleck = smoothstep(-0.25, 0.75, drift);
	ALBEDO = foam_tint.rgb;
	ALPHA = foam_tint.a * (0.55 + fleck * 0.45);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	foam.material_override = material
	chunk.add_child(foam)

func _add_chunk_river(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var river_half_width := 5.5
	var river_surface := SEA_LEVEL + 0.28
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var foam_vertices := PackedVector3Array()
	var foam_indices := PackedInt32Array()
	var left_bank: Array[Vector3] = []
	var right_bank: Array[Vector3] = []
	var chunk_min_x := float(chunk_x) * CHUNK_SIZE
	var chunk_max_x := chunk_min_x + CHUNK_SIZE
	var intersects_chunk := false
	for step in range(GRID_STEPS + 1):
		var local_z := float(step) / float(GRID_STEPS) * CHUNK_SIZE
		var world_z := float(chunk_z) * CHUNK_SIZE + local_z
		var center_x := get_river_center_x(world_z)
		var river_left := center_x - river_half_width
		var river_right := center_x + river_half_width
		if river_right >= chunk_min_x and river_left <= chunk_max_x:
			intersects_chunk = true
		var left_x := clampf(river_left, chunk_min_x, chunk_max_x) - chunk_min_x
		var right_x := clampf(river_right, chunk_min_x, chunk_max_x) - chunk_min_x
		vertices.append(Vector3(left_x, river_surface, local_z))
		vertices.append(Vector3(right_x, river_surface, local_z))
		left_bank.append(Vector3(left_x, river_surface + 0.035, local_z))
		right_bank.append(Vector3(right_x, river_surface + 0.035, local_z))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	if not intersects_chunk:
		return
	for step in range(GRID_STEPS):
		var a := step * 2
		var b := a + 1
		var c := a + 2
		var d := a + 3
		indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var river_mesh := ArrayMesh.new()
	river_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var river := MeshInstance3D.new()
	river.name = "RiverSurface"
	river.mesh = river_mesh
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	river.material_override = _make_water_material(Color(0.06, 0.28, 0.40, 0.88), 1.25)
	chunk.add_child(river)
	for step in range(left_bank.size() - 1):
		_append_foam_segment(foam_vertices, foam_indices, left_bank[step], left_bank[step + 1], 0.42)
		_append_foam_segment(foam_vertices, foam_indices, right_bank[step], right_bank[step + 1], 0.42)
	_add_shore_foam_mesh(chunk, foam_vertices, foam_indices, "RiverShoreFoam")

func _add_chunk_lakes(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var chunk_min_x := float(chunk_x) * CHUNK_SIZE
	var chunk_min_z := float(chunk_z) * CHUNK_SIZE
	var chunk_max_x := chunk_min_x + CHUNK_SIZE
	var chunk_max_z := chunk_min_z + CHUNK_SIZE
	var first_cell_x := floori((chunk_min_x - 18.0) / 192.0)
	var last_cell_x := floori((chunk_max_x + 18.0) / 192.0)
	var first_cell_z := floori((chunk_min_z - 18.0) / 192.0)
	var last_cell_z := floori((chunk_max_z + 18.0) / 192.0)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var foam_vertices := PackedVector3Array()
	var foam_indices := PackedInt32Array()
	for pond_z in range(first_cell_z, last_cell_z + 1):
		for pond_x in range(first_cell_x, last_cell_x + 1):
			var pond := _get_pond_data(pond_x, pond_z)
			if pond.is_empty():
				continue
			var center_x := float(pond.center_x)
			var center_z := float(pond.center_z)
			var radius := float(pond.radius) - 1.0
			var water_level := float(pond.water_level)
			var foam_radius := radius + 0.35
			for segment in range(96):
				var angle_a := TAU * float(segment) / 96.0
				var angle_b := TAU * float(segment + 1) / 96.0
				var mid_angle := (angle_a + angle_b) * 0.5
				var mid_x := center_x + cos(mid_angle) * foam_radius
				var mid_z := center_z + sin(mid_angle) * foam_radius
				if mid_x < chunk_min_x or mid_x > chunk_max_x or mid_z < chunk_min_z or mid_z > chunk_max_z:
					continue
				var point_a := Vector3(center_x + cos(angle_a) * foam_radius - chunk_min_x, water_level + 0.035, center_z + sin(angle_a) * foam_radius - chunk_min_z)
				var point_b := Vector3(center_x + cos(angle_b) * foam_radius - chunk_min_x, water_level + 0.035, center_z + sin(angle_b) * foam_radius - chunk_min_z)
				_append_foam_segment(foam_vertices, foam_indices, point_a, point_b, 0.52)
			for grid_z in range(GRID_STEPS):
				for grid_x in range(GRID_STEPS):
					var local_x := float(grid_x) * 2.0
					var local_z := float(grid_z) * 2.0
					var world_x := chunk_min_x + local_x + 1.0
					var world_z := chunk_min_z + local_z + 1.0
					if Vector2(world_x - center_x, world_z - center_z).length() > radius:
						continue
					var first := vertices.size()
					vertices.append(Vector3(local_x, water_level, local_z))
					vertices.append(Vector3(local_x + 2.0, water_level, local_z))
					vertices.append(Vector3(local_x, water_level, local_z + 2.0))
					vertices.append(Vector3(local_x + 2.0, water_level, local_z + 2.0))
					normals.append(Vector3.UP)
					normals.append(Vector3.UP)
					normals.append(Vector3.UP)
					normals.append(Vector3.UP)
					indices.append_array(PackedInt32Array([first, first + 2, first + 1, first + 1, first + 2, first + 3]))
	if vertices.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var lake_mesh := ArrayMesh.new()
	lake_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var lake := MeshInstance3D.new()
	lake.name = "LakeSurfaces"
	lake.mesh = lake_mesh
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lake.material_override = _make_water_material(Color(0.08, 0.30, 0.43, 0.86), 0.72)
	chunk.add_child(lake)
	_add_shore_foam_mesh(chunk, foam_vertices, foam_indices, "PondShoreFoam")

func _add_chunk_water(chunk: Node3D) -> void:
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(CHUNK_SIZE, CHUNK_SIZE)
	var water := MeshInstance3D.new()
	water.name = "WaterSurface"
	water.mesh = water_mesh
	water.position = Vector3(CHUNK_SIZE * 0.5, SEA_LEVEL + 0.025, CHUNK_SIZE * 0.5)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.material_override = _make_water_material(Color(0.10, 0.34, 0.48, 0.78), 1.0)
	chunk.add_child(water)

	# Trace terrain crossings at sea level to place foam only where ocean meets land.
	var foam_vertices := PackedVector3Array()
	var foam_indices := PackedInt32Array()
	var chunk_x := int(roundi(chunk.position.x / CHUNK_SIZE))
	var chunk_z := int(roundi(chunk.position.z / CHUNK_SIZE))
	var chunk_world_x := float(chunk_x) * CHUNK_SIZE
	var chunk_world_z := float(chunk_z) * CHUNK_SIZE
	var step := CHUNK_SIZE / float(GRID_STEPS)
	for grid_z in range(GRID_STEPS):
		for grid_x in range(GRID_STEPS):
			var x0 := float(grid_x) * step
			var z0 := float(grid_z) * step
			var corners := [
				Vector2(x0, z0),
				Vector2(x0 + step, z0),
				Vector2(x0 + step, z0 + step),
				Vector2(x0, z0 + step)
			]
			var heights := [
				get_height_at(chunk_world_x + x0, chunk_world_z + z0),
				get_height_at(chunk_world_x + x0 + step, chunk_world_z + z0),
				get_height_at(chunk_world_x + x0 + step, chunk_world_z + z0 + step),
				get_height_at(chunk_world_x + x0, chunk_world_z + z0 + step)
			]
			var crossings: Array[Vector3] = []
			for edge in range(4):
				var next_edge := (edge + 1) % 4
				var h_a := float(heights[edge]) - SEA_LEVEL
				var h_b := float(heights[next_edge]) - SEA_LEVEL
				if h_a * h_b >= 0.0:
					continue
				var fraction := clampf(h_a / (h_a - h_b), 0.0, 1.0)
				var point: Vector2 = corners[edge].lerp(corners[next_edge], fraction)
				crossings.append(Vector3(point.x, SEA_LEVEL + 0.065, point.y))
			if crossings.size() == 2:
				_append_foam_segment(foam_vertices, foam_indices, crossings[0], crossings[1], 0.72)
			elif crossings.size() == 4:
				_append_foam_segment(foam_vertices, foam_indices, crossings[0], crossings[1], 0.58)
				_append_foam_segment(foam_vertices, foam_indices, crossings[2], crossings[3], 0.58)
	_add_shore_foam_mesh(chunk, foam_vertices, foam_indices, "OceanCoastalFoam")

func _add_underwater_landmarks(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	# A separate deterministic candidate grid keeps submerged ruins independent of land POIs.
	var min_x := chunk_x * CHUNK_SIZE
	var min_z := chunk_z * CHUNK_SIZE
	var first_cell_x := floori(float(min_x) / 256.0)
	var last_cell_x := floori(float(min_x + CHUNK_SIZE - 0.01) / 256.0)
	var first_cell_z := floori(float(min_z) / 256.0)
	var last_cell_z := floori(float(min_z + CHUNK_SIZE - 0.01) / 256.0)
	for cell_z in range(first_cell_z, last_cell_z + 1):
		for cell_x in range(first_cell_x, last_cell_x + 1):
			var rng := RandomNumberGenerator.new()
			rng.seed = abs((world_seed + 92741) ^ (cell_x * 83492791) ^ (cell_z * 297121507))
			var world_x := float(cell_x) * 256.0 + rng.randf_range(48.0, 208.0)
			var world_z := float(cell_z) * 256.0 + rng.randf_range(48.0, 208.0)
			if floori(world_x / CHUNK_SIZE) != chunk_x or floori(world_z / CHUNK_SIZE) != chunk_z:
				continue
			var height := get_height_at(world_x, world_z)
			if height > SEA_LEVEL - 2.5 or absf(world_x - get_river_center_x(world_z)) < 18.0:
				continue
			var ruin := Node3D.new()
			ruin.name = "SubmergedStoneRuin"
			ruin.set_meta("landmark_id", "landmark:submerged_ruin:%d:%d" % [cell_x, cell_z])
			ruin.set_meta("landmark_name", "Submerged Stone Ruins")
			ruin.set_meta("landmark_type", "submerged_ruin")
			_create_submerged_ruin(ruin, rng)
			ruin.position = Vector3(world_x - min_x, height, world_z - min_z)
			chunk.add_child(ruin)
			# Each ruin owns one deterministic, harvestable artifact cache.
			var treasure_id := "treasure:submerged_ruin:%d:%d" % [cell_x, cell_z]
			if not depleted_objects.has(treasure_id):
				var treasure_script := load("res://scripts/resource_node.gd")
				var cache := StaticBody3D.new()
				cache.name = "AncientArtifactCache"
				cache.set_script(treasure_script)
				var relic_types := ["relic_compass", "relic_urn", "relic_tablet"]
				var relic_type: String = relic_types[rng.randi_range(0, relic_types.size() - 1)]
				cache.name = "AncientRelicCache_" + relic_type
				cache.call("configure", relic_type, 1, "pickaxe", Color(0.92, 0.68, 0.22), 0.5, treasure_id)
				cache.position = Vector3(world_x - min_x + 1.8, height + 0.08, world_z - min_z + 0.7)
				chunk.add_child(cache)

func _create_submerged_ruin(ruin: Node3D, rng: RandomNumberGenerator) -> void:
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.22, 0.34, 0.34)
	stone_material.roughness = 0.96
	stone_material.metallic = 0.04
	# Broken corner pillars suggest a collapsed rectangular chamber.
	for i in range(4):
		var x := -2.4 if i < 2 else 2.4
		var z := -2.0 if i % 2 == 0 else 2.0
		var height := rng.randf_range(1.5, 2.8)
		var pillar := MeshInstance3D.new()
		var pillar_mesh := CylinderMesh.new()
		pillar_mesh.top_radius = rng.randf_range(0.28, 0.42)
		pillar_mesh.bottom_radius = 0.48
		pillar_mesh.height = height
		pillar_mesh.radial_segments = 7
		pillar.mesh = pillar_mesh
		pillar.material_override = stone_material
		pillar.position = Vector3(x, height * 0.5, z)
		pillar.rotation_degrees = Vector3(rng.randf_range(-5.0, 5.0), rng.randf_range(0.0, 360.0), rng.randf_range(-6.0, 6.0))
		ruin.add_child(pillar)
	# A fallen lintel and scattered stone blocks make the ruin readable from a distance.
	var lintel := MeshInstance3D.new()
	var lintel_mesh := BoxMesh.new()
	lintel_mesh.size = Vector3(3.2, 0.42, 0.62)
	lintel.mesh = lintel_mesh
	lintel.material_override = stone_material
	lintel.position = Vector3(0.8, 0.36, 0.1)
	lintel.rotation_degrees = Vector3(0.0, 18.0, 13.0)
	ruin.add_child(lintel)
	for i in range(5):
		var block := MeshInstance3D.new()
		var block_mesh := BoxMesh.new()
		block_mesh.size = Vector3(rng.randf_range(0.45, 0.9), rng.randf_range(0.25, 0.48), rng.randf_range(0.4, 0.8))
		block.mesh = block_mesh
		block.material_override = stone_material
		block.position = Vector3(rng.randf_range(-2.8, 2.8), block_mesh.size.y * 0.5, rng.randf_range(-2.4, 2.4))
		block.rotation.y = rng.randf_range(0.0, TAU)
		ruin.add_child(block)

func _add_chunk_landmarks(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	# One deterministic landmark candidate per 256 m world cell; only its owning chunk creates it.
	var min_x := chunk_x * CHUNK_SIZE
	var min_z := chunk_z * CHUNK_SIZE
	var first_cell_x := floori(float(min_x) / 256.0)
	var last_cell_x := floori(float(min_x + CHUNK_SIZE - 0.01) / 256.0)
	var first_cell_z := floori(float(min_z) / 256.0)
	var last_cell_z := floori(float(min_z + CHUNK_SIZE - 0.01) / 256.0)
	for cell_z in range(first_cell_z, last_cell_z + 1):
		for cell_x in range(first_cell_x, last_cell_x + 1):
			var rng := RandomNumberGenerator.new()
			rng.seed = abs((world_seed + 48271) ^ (cell_x * 73856093) ^ (cell_z * 19349663))
			var world_x := float(cell_x) * 256.0 + rng.randf_range(48.0, 208.0)
			var world_z := float(cell_z) * 256.0 + rng.randf_range(48.0, 208.0)
			if floori(world_x / CHUNK_SIZE) != chunk_x or floori(world_z / CHUNK_SIZE) != chunk_z:
				continue
			var height := get_height_at(world_x, world_z)
			if height < 2.5 or height > 12.5 or absf(world_x - get_river_center_x(world_z)) < 22.0:
				continue
			var landmark_kind := rng.randi_range(0, 2)
			var landmark := Node3D.new()
			var landmark_id := ""
			if landmark_kind == 0:
				landmark.name = "AncientStandingStones"
				landmark_id = "landmark:standing_stones:%d:%d" % [cell_x, cell_z]
				landmark.set_meta("landmark_name", "Ancient Standing Stones")
				landmark.set_meta("landmark_type", "standing_stones")
				_create_standing_stones(landmark, rng)
			elif landmark_kind == 1:
				landmark.name = "AbandonedCampsite"
				landmark_id = "landmark:abandoned_campsite:%d:%d" % [cell_x, cell_z]
				landmark.set_meta("landmark_name", "Abandoned Campsite")
				landmark.set_meta("landmark_type", "abandoned_campsite")
				_create_abandoned_campsite(landmark, rng)
			else:
				landmark.name = "MineralOutcrop"
				landmark_id = "landmark:mineral_outcrop:%d:%d" % [cell_x, cell_z]
				landmark.set_meta("landmark_name", "Mineral Outcrop")
				landmark.set_meta("landmark_type", "mineral_outcrop")
				_create_mineral_outcrop(landmark, rng)
			landmark.position = Vector3(world_x - min_x, height, world_z - min_z)
			landmark.set_meta("landmark_id", landmark_id)
			chunk.add_child(landmark)


func _create_standing_stones(landmark: Node3D, rng: RandomNumberGenerator) -> void:
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.39, 0.40, 0.37)
	stone_material.roughness = 0.94
	for stone_index in range(5):
		var angle := TAU * float(stone_index) / 5.0
		var radius := 3.0 if stone_index > 0 else 0.0
		var height := rng.randf_range(3.0, 4.8) if stone_index == 0 else rng.randf_range(2.0, 3.4)
		_add_landmark_rock(landmark, Vector3(cos(angle) * radius, height * 0.5, sin(angle) * radius), rng.randf_range(0.48, 0.72), rng.randf_range(0.62, 0.86), height, stone_material, rng)

func _create_abandoned_campsite(landmark: Node3D, rng: RandomNumberGenerator) -> void:
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.31, 0.32, 0.29)
	stone_material.roughness = 1.0
	for i in range(7):
		var angle := TAU * float(i) / 7.0
		_add_landmark_rock(landmark, Vector3(cos(angle) * 0.85, 0.16, sin(angle) * 0.85), 0.22, 0.30, 0.32, stone_material, rng)
	var ash := MeshInstance3D.new()
	var ash_mesh := CylinderMesh.new()
	ash_mesh.top_radius = 0.62
	ash_mesh.bottom_radius = 0.72
	ash_mesh.height = 0.06
	ash_mesh.radial_segments = 12
	ash.mesh = ash_mesh
	var ash_material := StandardMaterial3D.new()
	ash_material.albedo_color = Color(0.12, 0.11, 0.10)
	ash_material.roughness = 1.0
	ash.material_override = ash_material
	ash.position.y = 0.04
	landmark.add_child(ash)
	var log_material := StandardMaterial3D.new()
	log_material.albedo_color = Color(0.22, 0.13, 0.075)
	log_material.roughness = 1.0
	for i in range(2):
		var log_body := StaticBody3D.new()
		var log_mesh := MeshInstance3D.new()
		var log_shape := CylinderMesh.new()
		log_shape.top_radius = 0.13
		log_shape.bottom_radius = 0.16
		log_shape.height = 1.7
		log_shape.radial_segments = 7
		log_mesh.mesh = log_shape
		log_mesh.material_override = log_material
		log_body.position = Vector3(0.0, 0.22, 0.0)
		log_body.rotation_degrees = Vector3(90.0, 0.0, 35.0 + float(i) * 90.0)
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.16
		shape.height = 1.7
		collision.shape = shape
		log_body.add_child(collision)
		log_body.add_child(log_mesh)
		landmark.add_child(log_body)

func _create_mineral_outcrop(landmark: Node3D, rng: RandomNumberGenerator) -> void:
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.27, 0.30, 0.31)
	rock_material.roughness = 0.88
	for i in range(4):
		var angle := TAU * float(i) / 4.0
		var height := rng.randf_range(1.4, 2.8)
		var crystal_material := StandardMaterial3D.new()
		crystal_material.albedo_color = Color(0.30, 0.62, 0.72).lerp(Color(0.55, 0.43, 0.72), rng.randf())
		crystal_material.metallic = 0.18
		crystal_material.roughness = 0.28
		_add_landmark_rock(landmark, Vector3(cos(angle) * 1.0, height * 0.5, sin(angle) * 1.0), 0.20, 0.48, height, crystal_material, rng)
	_add_landmark_rock(landmark, Vector3(0.0, 0.48, 0.0), 0.72, 0.92, 0.96, rock_material, rng)

func _add_landmark_rock(parent: Node3D, rock_position: Vector3, top_radius: float, bottom_radius: float, rock_height: float, material: Material, rng: RandomNumberGenerator) -> void:
	var body := StaticBody3D.new()
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = rock_height
	mesh.radial_segments = 6
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	body.position = rock_position
	body.rotation_degrees = Vector3(rng.randf_range(-7.0, 7.0), rng.randf_range(0.0, 360.0), rng.randf_range(-8.0, 8.0))
	var collision := CollisionShape3D.new()
	var collision_shape := CylinderShape3D.new()
	collision_shape.radius = maxf(top_radius, bottom_radius)
	collision_shape.height = rock_height
	collision.shape = collision_shape
	body.add_child(collision)
	body.add_child(mesh_instance)
	parent.add_child(body)

func _add_chunk_trees(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(world_seed ^ (chunk_x * 73856093) ^ (chunk_z * 19349663))
	var tree_script := load("res://scripts/tree_node.gd")
	for i in range(tree_instance_budget):
		var lx := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var lz := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var h := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		var river_distance := absf(wx - get_river_center_x(wz))
		if h < SEA_LEVEL + 1.5 or h > 8.5 or moisture < -0.12 or river_distance < 8.5:
			continue
		var tree_scale := rng.randf_range(0.8, 1.25)
		var object_id := "tree:%d:%d:%d" % [chunk_x, chunk_z, i]
		if depleted_objects.has(object_id):
			continue
		var tree := StaticBody3D.new()
		tree.name = "HarvestableTree"
		tree.set_script(tree_script)
		tree.call("configure", tree_scale, object_id)
		tree.position = Vector3(lx, h, lz)
		chunk.add_child(tree)

func _add_underwater_deposits(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 18427) ^ (chunk_x * 73856093) ^ (chunk_z * 19349663))
	var resource_script := load("res://scripts/resource_node.gd")
	for i in range(2):
		var lx := rng.randf_range(5.0, CHUNK_SIZE - 5.0)
		var lz := rng.randf_range(5.0, CHUNK_SIZE - 5.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var h := get_height_at(wx, wz)
		if h > SEA_LEVEL - 1.25 or absf(wx - get_river_center_x(wz)) < 11.0:
			continue
		var roll := rng.randf()
		var kind := "sea_glass"
		var tool := "shovel"
		var tint := Color(0.22, 0.78, 0.82)
		var quantity := rng.randi_range(2, 4)
		var radius := rng.randf_range(0.30, 0.44)
		if h <= SEA_LEVEL - 8.0 and roll > 0.55:
			kind = "abyssal_crystal"
			tool = "pickaxe"
			tint = Color(0.42, 0.28, 0.88)
			quantity = 1
			radius = 0.34
		elif roll > 0.96:
			kind = "pearl"
			tool = "pickaxe"
			tint = Color(0.92, 0.88, 0.78)
			quantity = 1
			radius = 0.28
		elif roll > 0.78:
			kind = "copper_ore"
			tool = "pickaxe"
			tint = Color(0.63, 0.34, 0.20)
			quantity = rng.randi_range(2, 3)
			radius = rng.randf_range(0.38, 0.52)
		var object_id := "underwater:%d:%d:%d" % [chunk_x, chunk_z, i]
		if depleted_objects.has(object_id):
			continue
		var deposit := StaticBody3D.new()
		deposit.name = "UnderwaterDeposit_" + kind
		deposit.set_script(resource_script)
		deposit.call("configure", kind, quantity, tool, tint, radius, object_id)
		deposit.position = Vector3(lx, h, lz)
		chunk.add_child(deposit)

	# Sparse bioluminescent kelp grows on mid-depth seabeds.
	if rng.randf() > 0.68:
		var kelp_x := rng.randf_range(5.0, CHUNK_SIZE - 5.0)
		var kelp_z := rng.randf_range(5.0, CHUNK_SIZE - 5.0)
		var kelp_wx := chunk_x * CHUNK_SIZE + kelp_x
		var kelp_wz := chunk_z * CHUNK_SIZE + kelp_z
		var kelp_height := get_height_at(kelp_wx, kelp_wz)
		var kelp_depth := SEA_LEVEL - kelp_height
		if kelp_depth >= 4.0 and kelp_depth < 12.0 and absf(kelp_wx - get_river_center_x(kelp_wz)) >= 11.0:
			var kelp_id := "glow_kelp:%d:%d" % [chunk_x, chunk_z]
			if not depleted_objects.has(kelp_id):
				var kelp_node := StaticBody3D.new()
				kelp_node.name = "UnderwaterDeposit_glow_kelp"
				kelp_node.set_script(resource_script)
				kelp_node.call("configure", "glow_kelp", rng.randi_range(1, 2), "shovel", Color(0.18, 0.92, 0.78), 0.42, kelp_id)
				kelp_node.position = Vector3(kelp_x, kelp_height, kelp_z)
				chunk.add_child(kelp_node)

func _add_resource_deposits(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs((world_seed + 7331) ^ (chunk_x * 83492791) ^ (chunk_z * 297121507))
	var resource_script := load("res://scripts/resource_node.gd")
	for i in range(5):
		var lx := rng.randf_range(4.0, CHUNK_SIZE - 4.0)
		var lz := rng.randf_range(4.0, CHUNK_SIZE - 4.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var h := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		if absf(wx - get_river_center_x(wz)) < 7.0:
			continue
		var roll := rng.randf()
		var kind := "stone"
		var tool := "shovel"
		var tint := Color(0.48, 0.48, 0.46)
		var quantity := rng.randi_range(2, 5)
		var radius := rng.randf_range(0.42, 0.68)
		if h < SEA_LEVEL + 1.8:
			kind = "sand"
			tint = Color(0.76, 0.66, 0.46)
			quantity = rng.randi_range(3, 7)
		elif moisture > 0.25 and roll < 0.28:
			kind = "clay"
			tint = Color(0.55, 0.31, 0.22)
			quantity = rng.randi_range(2, 5)
		elif roll > 0.91:
			kind = "crystal"
			tool = "pickaxe"
			tint = Color(0.36, 0.78, 0.88)
			radius = 0.38
		elif roll > 0.82:
			kind = "gold_ore"
			tool = "pickaxe"
			tint = Color(0.88, 0.68, 0.20)
		elif roll > 0.69:
			kind = "iron_ore"
			tool = "pickaxe"
			tint = Color(0.53, 0.36, 0.29)
		elif roll > 0.57:
			kind = "coal"
			tool = "pickaxe"
			tint = Color(0.16, 0.17, 0.18)
		var object_id := "deposit:%d:%d:%d" % [chunk_x, chunk_z, i]
		if depleted_objects.has(object_id):
			continue
		var deposit := StaticBody3D.new()
		deposit.name = "Deposit_" + kind
		deposit.set_script(resource_script)
		deposit.call("configure", kind, quantity, tool, tint, radius, object_id)
		deposit.position = Vector3(lx, h, lz)
		chunk.add_child(deposit)
