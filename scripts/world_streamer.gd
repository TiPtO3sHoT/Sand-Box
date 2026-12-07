extends Node3D
## Streams a small ring of procedural terrain chunks around the player.
## Detail and chunk radius are intentionally conservative for mobile hardware.

const CHUNK_SIZE := 64.0
const GRID_STEPS := 24
const HEIGHT_SCALE := 17.0
const SEA_LEVEL := -2.0
const VIEW_RADIUS := 1

var world_seed: int = 1
var target: Node3D
var height_noise := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var moisture_noise := FastNoiseLite.new()
var loaded_chunks: Dictionary = {}
var last_center := Vector2i(999999, 999999)
var trunk_multimesh: MultiMesh
var canopy_multimesh: MultiMesh

func configure(follow_target: Node3D, seed_value: int) -> void:
	target = follow_target
	world_seed = seed_value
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
	_build_tree_meshes()
	_refresh_chunks()

func get_height_at(world_x: float, world_z: float) -> float:
	return height_noise.get_noise_2d(world_x, world_z) * HEIGHT_SCALE + detail_noise.get_noise_2d(world_x, world_z) * 2.0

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
			var old_chunk: Node3D = loaded_chunks[key]
			old_chunk.queue_free()
			loaded_chunks.erase(key)

func _create_chunk(chunk_x: int, chunk_z: int) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [chunk_x, chunk_z]
	chunk.position = Vector3(chunk_x * CHUNK_SIZE, 0.0, chunk_z * CHUNK_SIZE)
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var colors := PackedColorArray()
	for z in range(GRID_STEPS + 1):
		for x in range(GRID_STEPS + 1):
			var lx := float(x) / GRID_STEPS * CHUNK_SIZE
			var lz := float(z) / GRID_STEPS * CHUNK_SIZE
			var wx := chunk_x * CHUNK_SIZE + lx
			var wz := chunk_z * CHUNK_SIZE + lz
			var h := get_height_at(wx, wz)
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
	surface.mesh = mesh
	var terrain_material := StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 0.96
	surface.material_override = terrain_material
	chunk.add_child(surface)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var collision_shape := ConcavePolygonShape3D.new()
	collision_shape.set_faces(mesh.get_faces())
	collision.shape = collision_shape
	body.add_child(collision)
	chunk.add_child(body)
	_add_chunk_trees(chunk, chunk_x, chunk_z)
	_add_resource_deposits(chunk, chunk_x, chunk_z)
	return chunk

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

func _build_tree_meshes() -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.19
	trunk.height = 2.8
	trunk.radial_segments = 6
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.27, 0.16, 0.09)
	trunk_mat.roughness = 1.0
	trunk.material = trunk_mat
	trunk_multimesh = MultiMesh.new()
	trunk_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	trunk_multimesh.mesh = trunk
	var canopy := SphereMesh.new()
	canopy.radius = 1.25
	canopy.height = 2.5
	canopy.radial_segments = 7
	canopy.rings = 4
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.16, 0.31, 0.13)
	leaf_mat.roughness = 1.0
	canopy.material = leaf_mat
	canopy_multimesh = MultiMesh.new()
	canopy_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	canopy_multimesh.mesh = canopy

func _add_chunk_trees(chunk: Node3D, chunk_x: int, chunk_z: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(world_seed ^ (chunk_x * 73856093) ^ (chunk_z * 19349663))
	var tree_transforms: Array[Transform3D] = []
	var canopy_transforms: Array[Transform3D] = []
	for i in range(11):
		var lx := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var lz := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var wx := chunk_x * CHUNK_SIZE + lx
		var wz := chunk_z * CHUNK_SIZE + lz
		var h := get_height_at(wx, wz)
		var moisture := moisture_noise.get_noise_2d(wx, wz)
		if h < SEA_LEVEL + 1.5 or h > 8.5 or moisture < -0.12:
			continue
		var scale := rng.randf_range(0.72, 1.35)
		var trunk_basis := Basis().scaled(Vector3(scale, scale, scale))
		var crown_basis := Basis().scaled(Vector3(scale, scale, scale))
		tree_transforms.append(Transform3D(trunk_basis, Vector3(lx, h + 1.4 * scale, lz)))
		canopy_transforms.append(Transform3D(crown_basis, Vector3(lx, h + 3.0 * scale, lz)))
	if tree_transforms.is_empty():
		return
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_multimesh.mesh
	trunks.instance_count = tree_transforms.size()
	for i in range(tree_transforms.size()):
		trunks.set_instance_transform(i, tree_transforms[i])
	var trunk_instance := MultiMeshInstance3D.new()
	trunk_instance.multimesh = trunks
	chunk.add_child(trunk_instance)
	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.mesh = canopy_multimesh.mesh
	crowns.instance_count = canopy_transforms.size()
	for i in range(canopy_transforms.size()):
		crowns.set_instance_transform(i, canopy_transforms[i])
	var canopy_instance := MultiMeshInstance3D.new()
	canopy_instance.multimesh = crowns
	chunk.add_child(canopy_instance)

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
		var deposit := StaticBody3D.new()
		deposit.name = "Deposit_" + kind
		deposit.set_script(resource_script)
		deposit.call("configure", kind, quantity, tool, tint, radius)
		deposit.position = Vector3(lx, h, lz)
		chunk.add_child(deposit)
