extends Node3D
## Streams seeded terrain and stores both sculpt edits and harvested object IDs.

const CHUNK_SIZE := 64.0
const GRID_STEPS := 32
const HEIGHT_SCALE := 17.0
const SEA_LEVEL := -2.0
const VIEW_RADIUS := 1
const DIG_RADIUS := 2.8
const DIG_DEPTH := 1.35
const MAX_DIG_DEPTH := 6.0

var world_seed: int = 1
var target: Node3D
var height_noise := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var moisture_noise := FastNoiseLite.new()
var loaded_chunks: Dictionary = {}
var terrain_deltas: Dictionary = {}
var depleted_objects: Dictionary = {}
var last_center := Vector2i(999999, 999999)

func configure(follow_target: Node3D, seed_value: int, saved_harvested: Array = []) -> void:
	target = follow_target
	world_seed = seed_value
	depleted_objects.clear()
	for object_id in saved_harvested:
		depleted_objects[String(object_id)] = true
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
	_refresh_chunks()

func get_height_at(world_x: float, world_z: float) -> float:
	return height_noise.get_noise_2d(world_x, world_z) * HEIGHT_SCALE + detail_noise.get_noise_2d(world_x, world_z) * 2.0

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

func get_harvested_save_data() -> Array:
	var result: Array = []
	for object_id in depleted_objects.keys():
		result.append(String(object_id))
	result.sort()
	return result

func dig_at(world_position: Vector3, radius: float = DIG_RADIUS, depth: float = DIG_DEPTH) -> Dictionary:
	var grid_step := CHUNK_SIZE / float(GRID_STEPS)
	var center_x := roundi(world_position.x / grid_step)
	var center_z := roundi(world_position.z / grid_step)
	var center_world_x := float(center_x) * grid_step
	var center_world_z := float(center_z) * grid_step
	var grid_radius := ceili(radius / grid_step)
	var changed := false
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
				terrain_deltas[key] = next_delta
				changed = true
	if not changed:
		return {"ok": false, "message": "That spot is already at the digging limit."}
	_rebuild_chunks_near(center_world_x, center_world_z, radius + grid_step)
	return {"ok": true, "amount": 1, "message": "Dug the ground and collected a soil sample."}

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

func _process(_delta: float) -> void:
	if not is_instance_valid(target):
		return
	var center := Vector2i(floori(target.global_position.x / CHUNK_SIZE), floori(target.global_position.z / CHUNK_SIZE))
	if center != last_center:
		_refresh_chunks()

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
				var chunk := _create_chunk(x, z)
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
	_rebuild_chunk_terrain(chunk, chunk_x, chunk_z)
	_add_chunk_trees(chunk, chunk_x, chunk_z)
	_add_resource_deposits(chunk, chunk_x, chunk_z)
	return chunk

func _rebuild_chunk_terrain(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var old_surface := chunk.get_node_or_null("TerrainSurface")
	if old_surface:
		chunk.remove_child(old_surface)
		old_surface.free()
	var old_body := chunk.get_node_or_null("TerrainBody")
	if old_body:
		chunk.remove_child(old_body)
		old_body.free()
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var colors := PackedColorArray()
	for z in range(GRID_STEPS + 1):
		for x in range(GRID_STEPS + 1):
			var lx := float(x) / GRID_STEPS * CHUNK_SIZE
			var lz := float(z) / GRID_STEPS * CHUNK_SIZE
			var wx := chunk_x * CHUNK_SIZE + lx
			var wz := chunk_z * CHUNK_SIZE + lz
			var grid_x := chunk_x * GRID_STEPS + x
			var grid_z := chunk_z * GRID_STEPS + z
			var h := _height_with_edits(wx, wz, grid_x, grid_z)
			vertices.append(Vector3(lx, h, lz))
			colors.append(_terrain_color(h, wx, wz))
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
	surface.mesh = mesh
	var terrain_material := StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 0.96
	surface.material_override = terrain_material
	chunk.add_child(surface)
	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	body.set_meta("terrain_chunk", true)
	var collision := CollisionShape3D.new()
	var collision_shape := ConcavePolygonShape3D.new()
	collision_shape.set_faces(mesh.get_faces())
	collision.shape = collision_shape
	body.add_child(collision)
	chunk.add_child(body)

func _terrain_color(height: float, world_x: float, world_z: float) -> Color:
	var moisture := moisture_noise.get_noise_2d(world_x, world_z)
	if height < SEA_LEVEL + 1.2:
		return Color(0.66, 0.58, 0.40)
	if height > 9.0:
		return Color(0.48, 0.48, 0.45)
	if moisture < -0.28:
		return Color(0.62, 0.53, 0.34)
	if moisture > 0.30:
		return Color(0.22, 0.39, 0.22)
	return Color(0.34, 0.43, 0.27)

func _add_chunk_trees(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(world_seed ^ (chunk_x * 73856093) ^ (chunk_z * 19349663))
	var tree_script := load("res://scripts/tree_node.gd")
	for i in range(11):
		var lx := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var lz := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var h := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		if h < SEA_LEVEL + 1.5 or h > 8.5 or moisture < -0.12:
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
