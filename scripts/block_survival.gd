extends Node3D
## Lightweight, self-contained block-survival starter for Android (Godot 4.3).
## Terrain is generated from a world seed; player edits are saved sparsely.

const CHUNK := 16
const WORLD_RADIUS := 2
const STREAM_RADIUS := 2
const WORLD_HEIGHT := 28
const WATER_LEVEL := 5.0
const SAVE_PATH := "user://block_world.json"
const FACE_DIRS := [Vector3i(1,0,0), Vector3i(-1,0,0), Vector3i(0,1,0), Vector3i(0,-1,0), Vector3i(0,0,1), Vector3i(0,0,-1)]
const FACE_VERTS := [
	[Vector3(1,0,0),Vector3(1,1,0),Vector3(1,1,1),Vector3(1,0,1)],
	[Vector3(0,0,1),Vector3(0,1,1),Vector3(0,1,0),Vector3(0,0,0)],
	[Vector3(0,1,1),Vector3(1,1,1),Vector3(1,1,0),Vector3(0,1,0)],
	[Vector3(0,0,0),Vector3(1,0,0),Vector3(1,0,1),Vector3(0,0,1)],
	[Vector3(1,0,1),Vector3(1,1,1),Vector3(0,1,1),Vector3(0,0,1)],
	[Vector3(0,0,0),Vector3(0,1,0),Vector3(1,1,0),Vector3(1,0,0)]
]
const BLOCK_COLORS := {
	1: Color(0.28,0.66,0.23), 2: Color(0.39,0.25,0.15),
	3: Color(0.43,0.45,0.47), 4: Color(0.72,0.62,0.39),
	5: Color(0.17,0.48,0.18), 6: Color(0.48,0.31,0.18),
	7: Color(0.12,0.12,0.13), 8: Color(0.72,0.43,0.25),
	9: Color(0.83,0.69,0.28), 10: Color(0.25,0.85,0.95),
	11: Color(0.63,0.43,0.25), 14: Color(1.0,0.72,0.25), 17: Color(0.27,0.29,0.31), 21: Color(0.31,0.24,0.14), 22: Color(0.32,0.72,0.24), 23: Color(0.88,0.72,0.25), 24: Color(0.48,0.30,0.16), 25: Color(0.56,0.58,0.61), 26: Color(0.78,0.82,0.88), 27: Color(0.42,0.48,0.55), 29: Color(0.18,0.82,0.67), 30: Color(0.58,0.84,0.91), 31: Color(0.39,0.22,0.12), 32: Color(0.54,0.34,0.18)
}
const BLOCK_NAMES := {1:"Grass",2:"Dirt",3:"Stone",4:"Sand",5:"Leaves",6:"Wood",7:"Coal Ore",8:"Iron Ore",9:"Gold Ore",10:"Crystal Ore",11:"Planks",14:"Torch",17:"Furnace",21:"Farmland",22:"Wheat Crop",23:"Mature Wheat",24:"Chest",25:"Iron Pickaxe",26:"Iron Sword",27:"Iron Armor",28:"Spore Core",29:"Spore Lantern",30:"Glass",31:"Wooden Door",32:"Wooden Gate"}
const ITEM_NAMES := {1:"Grass",2:"Dirt",3:"Stone",4:"Sand",5:"Leaves",6:"Wood",7:"Coal Ore",8:"Iron Ore",9:"Gold Ore",10:"Crystal Ore",11:"Planks",12:"Sticks",13:"Stone Pickaxe",14:"Torches",15:"Fruit",16:"Raw Meat",17:"Furnace",18:"Iron Ingot",19:"Cooked Meat",20:"Gold Ingot",21:"Seeds",22:"Wheat",23:"Bread",24:"Chest",25:"Iron Pickaxe",26:"Iron Sword",27:"Iron Armor",29:"Spore Lantern",30:"Glass",31:"Wooden Door",32:"Wooden Gate"}

var world_seed := 0
var blocks: Dictionary = {}
var chunks: Dictionary = {}
var edits: Dictionary = {}
var inventory := {1: 24, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0, 8: 0, 9: 0, 10: 0, 11: 0, 12: 0, 13: 0, 14: 0, 15: 0, 16: 0, 17: 0, 18: 0, 19: 0, 20: 0, 21: 0, 22: 0, 23: 0, 24: 0, 25: 0, 26: 0, 27: 0, 28: 0, 29: 0, 30: 0, 31: 0, 32: 0}
var selected_block := 1
var saved_player_position := Vector3.ZERO
var last_saved_player_position := Vector3.ZERO
var terrain_noise := FastNoiseLite.new()
var cave_noise := FastNoiseLite.new()
var biome_noise := FastNoiseLite.new()
var ore_noise := FastNoiseLite.new()
var player: CharacterBody3D
var camera: Camera3D
var hud: Label
var info_label: Label
var hotbar_buttons: Dictionary = {}
var crafting_panel: PanelContainer
var inventory_panel: PanelContainer
var inventory_label: Label
var crafting_status: Label
var chest_panel: PanelContainer
var chest_status: Label
var health := 20.0
var hunger := 20.0
var survival_timer := 0.0
var mob_attack_cooldown := 0.0
var mobs: Array[CharacterBody3D] = []
var animals: Array[CharacterBody3D] = []
var defeated_animals: Dictionary = {}
var defeated_mobs: Dictionary = {}
var crop_growth: Dictionary = {}
var chest_storage: Dictionary = {}
var structure_open_states: Dictionary = {}
var active_chest_key := ""
var tool_durability: Dictionary = {}
var iron_armor_equipped := false
var gear_button: Button
var touch_move := Vector2.ZERO
var move_origin := Vector2.ZERO
var look_finger := -1
var move_finger := -1
var last_look := Vector2.ZERO
var look_sensitivity := 0.0035
var pitch := 0.0
var day_clock := 0.25
var save_dirty := false
var save_elapsed := 0.0
var sun: DirectionalLight3D
var world_environment: WorldEnvironment
var stream_center := Vector2i.ZERO
var stream_queue: Array[Vector2i] = []
var block_materials: Dictionary = {}

func _ready() -> void:
	_setup_input()
	world_seed = int(Time.get_unix_time_from_system()) % 2000000000
	terrain_noise.frequency = 0.035
	terrain_noise.fractal_octaves = 4
	cave_noise.frequency = 0.12
	biome_noise.frequency = 0.012
	ore_noise.frequency = 0.19
	_load_world()
	terrain_noise.seed = world_seed
	cave_noise.seed = world_seed + 771
	biome_noise.seed = world_seed + 1771
	ore_noise.seed = world_seed + 2771
	_generate_terrain()
	_build_water()
	_build_environment()
	_build_player()
	_build_hud()
	_spawn_mobs()
	_spawn_animals()
	_update_hud()

func _process(delta: float) -> void:
	day_clock = fposmod(day_clock + delta / 360.0, 1.0)
	if is_instance_valid(sun):
		sun.rotation.x = lerp(-1.2, 1.2, day_clock)
		sun.light_energy = 0.25 + 0.9 * maxf(0.0, sin(day_clock * TAU))
	survival_timer += delta
	if survival_timer >= 45.0:
		survival_timer = 0.0
		hunger = maxf(0.0, hunger - 1.0)
		if hunger <= 0.0:
			health = maxf(0.0, health - 1.0)
		_update_hud()
	if mob_attack_cooldown > 0.0:
		mob_attack_cooldown -= delta
	_process_chunk_streaming()
	_advance_crop_growth(delta)
	if save_dirty:
		save_elapsed += delta
		if save_elapsed > 1.5:
			_save_world()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var input_dir := Vector2.ZERO
	if Input.is_action_pressed("move_forward"): input_dir.y -= 1.0
	if Input.is_action_pressed("move_back"): input_dir.y += 1.0
	if Input.is_action_pressed("move_left"): input_dir.x -= 1.0
	if Input.is_action_pressed("move_right"): input_dir.x += 1.0
	input_dir += touch_move
	input_dir = input_dir.limit_length(1.0)
	var basis := camera.global_basis
	var forward := -basis.z
	var right := basis.x
	var direction := (right * input_dir.x + forward * -input_dir.y)
	direction.y = 0.0
	direction = direction.normalized()
	var swimming := player.global_position.y < WATER_LEVEL
	var speed := 3.2 if swimming else 7.0 if Input.is_action_pressed("sprint") else 4.8
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	if swimming:
		player.velocity.y = move_toward(player.velocity.y,0.0,3.5*delta)
		if Input.is_action_just_pressed("jump"): player.velocity.y = 4.2
	elif not player.is_on_floor():
		player.velocity.y -= 20.0 * delta
	elif Input.is_action_just_pressed("jump"):
		player.velocity.y = 7.0
	player.move_and_slide()
	_update_mobs(delta)
	_update_animals(delta)
	if health <= 0.0:
		player.global_position = Vector3(0,_terrain_height(0,0)+3.0,0)
		player.velocity = Vector3.ZERO
		health = 20.0
		hunger = 10.0
		_update_hud()
	if player.global_position.distance_to(last_saved_player_position) >= 1.5:
		_mark_save()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative)
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.45 and move_finger == -1:
				move_finger = event.index
				move_origin = event.position
				touch_move = Vector2.ZERO
			elif look_finger == -1:
				look_finger = event.index
				last_look = event.position
		else:
			if event.index == move_finger:
				move_finger = -1
				touch_move = Vector2.ZERO
			if event.index == look_finger:
				look_finger = -1
	if event is InputEventScreenDrag:
		if event.index == move_finger:
			touch_move = ((event.position - move_origin) / 62.0).limit_length(1.0)
		elif event.index == look_finger:
			_rotate_camera(event.relative)

func _setup_input() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("sprint", KEY_SHIFT)

func _add_key_action(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action): InputMap.add_action(action)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = keycode
	InputMap.action_add_event(action,key_event)

func _rotate_camera(relative: Vector2) -> void:
	if not is_instance_valid(player): return
	player.rotate_y(-relative.x * look_sensitivity)
	pitch = clampf(pitch - relative.y * look_sensitivity, -1.45, 1.45)
	camera.rotation.x = pitch

func _generate_terrain() -> void:
	# Spawn the initial chunk window around the saved player location, not
	# around world origin, so distant saves never begin over empty space.
	var initial_center := Vector2i(
		floori(saved_player_position.x / float(CHUNK)),
		floori(saved_player_position.z / float(CHUNK))
	)
	for cx in range(initial_center.x - WORLD_RADIUS, initial_center.x + WORLD_RADIUS + 1):
		for cz in range(initial_center.y - WORLD_RADIUS, initial_center.y + WORLD_RADIUS + 1):
			var coord := Vector2i(cx, cz)
			_generate_chunk_data(coord)
			_build_chunk(coord)
	stream_center = initial_center
	stream_queue.clear()

func _process_chunk_streaming() -> void:
	if not is_instance_valid(player):
		return
	var center := Vector2i(floori(player.global_position.x / float(CHUNK)), floori(player.global_position.z / float(CHUNK)))
	if center != stream_center:
		stream_center = center
		stream_queue.clear()
		var unload: Array[Vector2i] = []
		for coord_variant in chunks.keys():
			var coord: Vector2i = coord_variant
			if abs(coord.x - center.x) > STREAM_RADIUS or abs(coord.y - center.y) > STREAM_RADIUS:
				unload.append(coord)
		for coord in unload:
			var old: Node = chunks.get(coord)
			if is_instance_valid(old):
				old.queue_free()
			chunks.erase(coord)
			_evict_chunk_blocks(coord)
		for cx in range(center.x - STREAM_RADIUS, center.x + STREAM_RADIUS + 1):
			for cz in range(center.y - STREAM_RADIUS, center.y + STREAM_RADIUS + 1):
				var coord := Vector2i(cx, cz)
				if not chunks.has(coord):
					stream_queue.append(coord)
		stream_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return a.distance_squared_to(center) < b.distance_squared_to(center)
		)
	if not stream_queue.is_empty():
		var next_coord: Vector2i = stream_queue.pop_front()
		if not chunks.has(next_coord):
			_generate_chunk_data(next_coord)
			_build_chunk(next_coord)

func _evict_chunk_blocks(coord: Vector2i) -> void:
	var min_x := coord.x * CHUNK
	var min_z := coord.y * CHUNK
	var remove_keys: Array[Vector3i] = []
	for position_variant in blocks.keys():
		var position: Vector3i = position_variant
		if position.x >= min_x and position.x < min_x + CHUNK and position.z >= min_z and position.z < min_z + CHUNK:
			remove_keys.append(position)
	for position in remove_keys:
		blocks.erase(position)

func _generate_chunk_data(coord: Vector2i) -> void:
	var min_x := coord.x * CHUNK
	var min_z := coord.y * CHUNK
	var max_x := min_x + CHUNK
	var max_z := min_z + CHUNK
	for x in range(min_x, max_x):
		for z in range(min_z, max_z):
			var height := _terrain_height(x, z)
			for y in range(height + 1):
				var block_id := 3
				if y == height:
					block_id = 1
				elif y >= height - 3:
					block_id = 2
				if height < 5 and y >= height - 1:
					block_id = 4
				if biome_noise.get_noise_2d(x, z) < -0.25 and y >= height - 2:
					block_id = 4
				if y > 3 and y < height - 4 and cave_noise.get_noise_3d(x, y, z) > 0.48:
					continue
				if y < height - 3:
					var ore := ore_noise.get_noise_3d(x, y, z)
					if ore > 0.78:
						block_id = 10 if y < 5 else 9 if y < 9 else 8 if y < 14 else 7 if ore > 0.86 else 3
				blocks[Vector3i(x, y, z)] = block_id
	# Trees use a world-anchored seven-block grid. Neighboring chunks evaluate
	# nearby tree roots too, but only write leaves/trunks owned by this chunk.
	for tree_x in range(min_x - 2, max_x + 2):
		if posmod(tree_x + 29, 7) != 0:
			continue
		for tree_z in range(min_z - 2, max_z + 2):
			if posmod(tree_z + 29, 7) != 0:
				continue
			if biome_noise.get_noise_2d(tree_x, tree_z) < -0.25:
				continue
			if absf(terrain_noise.get_noise_2d(tree_x + 191, tree_z - 83)) < 0.55:
				continue
			var tree_y := _terrain_height(tree_x, tree_z) + 1
			for trunk in range(4):
				var trunk_pos := Vector3i(tree_x, tree_y + trunk, tree_z)
				if trunk_pos.x >= min_x and trunk_pos.x < max_x and trunk_pos.z >= min_z and trunk_pos.z < max_z:
					blocks[trunk_pos] = 6
			for ox in range(-2, 3):
				for oz in range(-2, 3):
					for oy in range(2, 5):
						if abs(ox) + abs(oz) + abs(oy - 3) > 4:
							continue
						var leaf_pos := Vector3i(tree_x + ox, tree_y + oy, tree_z + oz)
						if leaf_pos.x < min_x or leaf_pos.x >= max_x or leaf_pos.z < min_z or leaf_pos.z >= max_z:
							continue
						if not blocks.has(leaf_pos):
							blocks[leaf_pos] = 5
	# Sparse player edits override the deterministic generated terrain on reload.
	for edit_key in edits.keys():
		var edit_pos := _parse_coord(String(edit_key))
		if edit_pos.x < min_x or edit_pos.x >= max_x or edit_pos.z < min_z or edit_pos.z >= max_z:
			continue
		var edit_value := int(edits[edit_key])
		if edit_value <= 0:
			blocks.erase(edit_pos)
		else:
			blocks[edit_pos] = edit_value

func _terrain_height(x: int, z: int) -> int:
	var broad := biome_noise.get_noise_2d(x, z)
	var detail := terrain_noise.get_noise_2d(x, z)
	var amplitude := 5.0 if broad < -0.25 else 11.0 if broad > 0.3 else 7.0
	return clampi(8 + int(round(detail * amplitude + broad * 5.0)), 3, WORLD_HEIGHT - 2)

func _add_trees() -> void:
	for x in range(-WORLD_RADIUS * CHUNK + 3, (WORLD_RADIUS + 1) * CHUNK - 3, 7):
		for z in range(-WORLD_RADIUS * CHUNK + 3, (WORLD_RADIUS + 1) * CHUNK - 3, 7):
			if biome_noise.get_noise_2d(x,z) < -0.25: continue
			if absf(terrain_noise.get_noise_2d(x + 191,z - 83)) < 0.55: continue
			var y := _terrain_height(x,z) + 1
			for trunk in range(4): blocks[Vector3i(x,y+trunk,z)] = 6
			for ox in range(-2,3):
				for oz in range(-2,3):
					for oy in range(2,5):
						if abs(ox)+abs(oz)+abs(oy-3) <= 4:
							var p := Vector3i(x+ox,y+oy,z+oz)
							if not blocks.has(p): blocks[p] = 5

func _build_chunk(coord: Vector2i) -> void:
	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [coord.x,coord.y]
	root.position = Vector3(coord.x*CHUNK,0,coord.y*CHUNK)
	add_child(root)
	chunks[coord] = root
	var vertices_by_id := {}
	var normals_by_id := {}
	var colors_by_id := {}
	var uvs_by_id := {}
	var indices_by_id := {}
	var generated_face_count := 0
	var lantern_positions: Array[Vector3] = []
	for x in range(CHUNK):
		for z in range(CHUNK):
			for y in range(WORLD_HEIGHT + 6):
				var p := Vector3i(coord.x*CHUNK+x,y,coord.y*CHUNK+z)
				if not blocks.has(p): continue
				var block_id := int(blocks[p])
				if block_id == 29:
					lantern_positions.append(Vector3(x + 0.5, y + 0.55, z + 0.5))
				for face in range(6):
					if blocks.has(p + FACE_DIRS[face]): continue
					if not vertices_by_id.has(block_id):
						vertices_by_id[block_id] = PackedVector3Array()
						normals_by_id[block_id] = PackedVector3Array()
						colors_by_id[block_id] = PackedColorArray()
						uvs_by_id[block_id] = PackedVector2Array()
						indices_by_id[block_id] = PackedInt32Array()
					var verts: PackedVector3Array = vertices_by_id[block_id]
					var base := verts.size()
					var face_points: Array = FACE_VERTS[face]
					for v in face_points:
						var shaped_vertex := _structure_vertex(block_id, p, v)
						verts.append(Vector3(x,y,z) + shaped_vertex)
					vertices_by_id[block_id] = verts
					var n := Vector3(FACE_DIRS[face])
					var ns: PackedVector3Array = normals_by_id[block_id]
					var cs: PackedColorArray = colors_by_id[block_id]
					var uvs: PackedVector2Array = uvs_by_id[block_id]
					var face_shade := 1.12 if face == 2 else 0.58 if face == 3 else 0.88
					var variation := 0.94 + float(posmod(p.x * 31 + p.y * 17 + p.z * 13 + block_id * 7, 17)) / 16.0 * 0.12
					var source_color: Color = BLOCK_COLORS[block_id]
					var face_color := Color(
						clampf(source_color.r * face_shade * variation, 0.0, 1.0),
						clampf(source_color.g * face_shade * variation, 0.0, 1.0),
						clampf(source_color.b * face_shade * variation, 0.0, 1.0),
						1.0
					)
					var face_uvs := [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]
					for k in range(4):
						ns.append(n)
						cs.append(face_color)
						uvs.append(face_uvs[k])
					normals_by_id[block_id] = ns
					colors_by_id[block_id] = cs
					uvs_by_id[block_id] = uvs
					var inds: PackedInt32Array = indices_by_id[block_id]
					inds.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
					generated_face_count += 1
					indices_by_id[block_id] = inds
	var mesh := ArrayMesh.new()
	var rendering_available := DisplayServer.get_name() != "headless" and DisplayServer.get_name() != "dummy"
	for id in vertices_by_id.keys():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices_by_id[id]
		arrays[Mesh.ARRAY_NORMAL] = normals_by_id[id]
		arrays[Mesh.ARRAY_COLOR] = colors_by_id[id]
		arrays[Mesh.ARRAY_TEX_UV] = uvs_by_id[id]
		arrays[Mesh.ARRAY_INDEX] = indices_by_id[id]
		if rendering_available:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _get_block_material(int(id)))
	var visual := MeshInstance3D.new()
	if rendering_available:
		visual.mesh = mesh
	visual.set_meta("generated_face_count",generated_face_count)
	root.set_meta("generated_face_count",generated_face_count)
	root.add_child(visual)
	for local_position in lantern_positions:
		var glow := OmniLight3D.new()
		glow.name = "SporeLanternGlow"
		glow.position = local_position
		glow.light_color = Color(0.22, 1.0, 0.72)
		glow.light_energy = 1.35
		glow.omni_range = 7.0
		glow.shadow_enabled = false
		root.add_child(glow)
	if not vertices_by_id.is_empty():
		var collision_faces := PackedVector3Array()
		for id in vertices_by_id.keys():
			var face_vertices: PackedVector3Array = vertices_by_id[id]
			var face_indices: PackedInt32Array = indices_by_id[id]
			for index in range(0,face_indices.size(),3):
				collision_faces.append(face_vertices[face_indices[index]])
				collision_faces.append(face_vertices[face_indices[index+1]])
				collision_faces.append(face_vertices[face_indices[index+2]])
		var body := StaticBody3D.new()
		body.set_meta("chunk_coord",coord)
		root.add_child(body)
		var shape := CollisionShape3D.new()
		var collision := ConcavePolygonShape3D.new()
		collision.set_faces(collision_faces)
		shape.shape = collision
		body.add_child(shape)

## Create a small, nearest-filtered procedural pixel texture once per block type.
## Vertex colors provide block identity and face lighting; this texture adds
## subtle pixel-scale surface variation without external copyrighted assets.
func _get_block_material(block_id: int) -> StandardMaterial3D:
	if block_materials.has(block_id):
		return block_materials[block_id] as StandardMaterial3D
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		for x in range(16):
			var pattern := posmod(x * 73 + y * 151 + block_id * 199 + x * y * 17, 29)
			var brightness := 0.82 + float(pattern) / 28.0 * 0.28
			if block_id == 5 and pattern % 4 == 0:
				brightness *= 0.78
			elif block_id == 6 and x % 4 == 0:
				brightness *= 0.76
			elif block_id >= 7 and block_id <= 10 and pattern % 7 == 0:
				brightness = 1.18
			var pixel := Color(brightness, brightness, brightness, 0.38 if block_id == 30 else 1.0)
			image.set_pixel(x, y, pixel)
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.vertex_color_use_as_albedo = true
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.roughness = 0.96
	if block_id == 30:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(0.66, 0.91, 1.0, 0.42)
		material.roughness = 0.12
		material.metallic = 0.08
	block_materials[block_id] = material
	return material

func _build_water() -> void:
	var surface := MeshInstance3D.new()
	surface.name = "OceanSurface"
	var plane := PlaneMesh.new()
	plane.size = Vector2(180,180)
	surface.mesh = plane
	surface.position.y = WATER_LEVEL
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.08,0.34,0.58,0.52)
	material.roughness = 0.18
	material.metallic = 0.12
	surface.material_override = material
	add_child(surface)

func _build_environment() -> void:
	world_environment = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12,0.32,0.62)
	sky_mat.sky_horizon_color = Color(0.63,0.76,0.91)
	sky_mat.ground_bottom_color = Color(0.12,0.13,0.15)
	sky_mat.ground_horizon_color = Color(0.45,0.52,0.58)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = env
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-30,0)
	sun.shadow_enabled = true
	add_child(sun)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	var spawn_y := _terrain_height(0,0) + 3.0
	player.position = saved_player_position if saved_player_position.length_squared() > 0.01 else Vector3(0,spawn_y,0)
	last_saved_player_position = player.position
	add_child(player)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.8
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	player.add_child(collider)
	camera = Camera3D.new()
	camera.position = Vector3(0,1.55,0)
	camera.current = true
	camera.fov = 78.0
	player.add_child(camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var cross := Label.new()
	cross.text = "+"
	cross.add_theme_font_size_override("font_size",32)
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.anchor_left = 0.5
	cross.anchor_right = 0.5
	cross.anchor_top = 0.5
	cross.anchor_bottom = 0.5
	cross.offset_left = -16
	cross.offset_right = 16
	cross.offset_top = -22
	cross.offset_bottom = 22
	layer.add_child(cross)
	hud = Label.new()
	hud.position = Vector2(18,14)
	hud.add_theme_font_size_override("font_size",18)
	hud.add_theme_color_override("font_color",Color.WHITE)
	layer.add_child(hud)
	info_label = Label.new()
	info_label.position = Vector2(18,48)
	info_label.add_theme_font_size_override("font_size",14)
	info_label.add_theme_color_override("font_color",Color.WHITE)
	layer.add_child(info_label)
	var hotbar := HBoxContainer.new()
	hotbar.name = "Hotbar"
	hotbar.anchor_left = 0.5
	hotbar.anchor_right = 0.5
	hotbar.anchor_top = 1.0
	hotbar.anchor_bottom = 1.0
	hotbar.offset_left = -222
	hotbar.offset_right = 222
	hotbar.offset_top = -66
	hotbar.offset_bottom = -8
	hotbar.add_theme_constant_override("separation", 4)
	layer.add_child(hotbar)
	for id in [1, 2, 3, 4, 5, 6]:
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(70, 54)
		slot.toggle_mode = true
		slot.add_theme_font_size_override("font_size", 12)
		slot.pressed.connect(_select_block.bind(id))
		hotbar.add_child(slot)
		hotbar_buttons[id] = slot
	var jump := _make_button(layer,"JUMP",Vector2(-112,-150),Vector2(96,58))
	jump.button_down.connect(func(): Input.action_press("jump"))
	jump.button_up.connect(func(): Input.action_release("jump"))
	var mine := _make_button(layer,"MINE",Vector2(-112,-82),Vector2(96,58))
	mine.pressed.connect(_mine_block)
	var attack := _make_button(layer,"ATTACK",Vector2(-112,-218),Vector2(96,58))
	attack.pressed.connect(_attack_target)
	var bag := _make_button(layer,"BAG",Vector2(-220,-218),Vector2(96,58))
	bag.pressed.connect(_toggle_inventory)
	_build_inventory_panel(layer)
	var craft := _make_button(layer,"CRAFT",Vector2(-328,-82),Vector2(96,58))
	craft.pressed.connect(_toggle_crafting)
	var eat := _make_button(layer,"EAT",Vector2(-328,-150),Vector2(96,58))
	eat.pressed.connect(_eat_food)
	var smelt := _make_button(layer,"SMELT",Vector2(-328,-218),Vector2(96,58))
	smelt.pressed.connect(_smelt_in_furnace)
	var farm := _make_button(layer,"FARM",Vector2(-112,-286),Vector2(96,58))
	farm.pressed.connect(_farm_action)
	var chest := _make_button(layer,"CHEST",Vector2(-220,-286),Vector2(96,58))
	chest.pressed.connect(_interact_chest)
	var interact := _make_button(layer,"OPEN / CLOSE",Vector2(-328,-286),Vector2(112,58))
	interact.pressed.connect(_toggle_structure_at_aim)
	_build_crafting_panel(layer)
	_build_chest_panel(layer)
	var place := _make_button(layer,"PLACE",Vector2(-220,-82),Vector2(96,58))
	place.pressed.connect(_place_block)
	var select := _make_button(layer,"BLOCK",Vector2(18,-82),Vector2(96,58))
	select.pressed.connect(_cycle_block)
	var sprint_btn := _make_button(layer,"RUN",Vector2(-220,-150),Vector2(96,58))
	sprint_btn.button_down.connect(func(): Input.action_press("sprint"))
	sprint_btn.button_up.connect(func(): Input.action_release("sprint"))

func _make_button(parent: Node, caption: String, offset: Vector2, size: Vector2) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = size
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = offset.x
	b.offset_right = offset.x + size.x
	b.offset_top = offset.y
	b.offset_bottom = offset.y + size.y
	b.add_theme_font_size_override("font_size",16)
	parent.add_child(b)
	return b

func _mine_block() -> void:
	var hit := _raycast_block()
	if hit.is_empty(): return
	var p: Vector3i = hit.position
	var id := int(blocks.get(p,0))
	if id <= 0: return
	if id == 22 or id == 23:
		_harvest_crop(p)
		return
	if id == 24:
		_recover_chest_contents(p)
	if id == 31:
		var door_base := p if int(blocks.get(p + Vector3i.DOWN, 0)) != 31 else p + Vector3i.DOWN
		var door_top := door_base + Vector3i.UP
		blocks.erase(door_base)
		blocks.erase(door_top)
		edits[_coord_key(door_base)] = 0
		edits[_coord_key(door_top)] = 0
		structure_open_states.erase(_coord_key(door_base))
		inventory[31] = int(inventory.get(31, 0)) + 1
		_rebuild_chunk_at(door_base)
		_rebuild_chunk_at(door_top)
		_mark_save()
		_update_hud()
		return
	if id == 32:
		structure_open_states.erase(_coord_key(p))
	if id >= 7 and id <= 10:
		var pickaxe_id := _best_pickaxe()
		if pickaxe_id <= 0:
			info_label.text = "Craft a stone pickaxe before mining ore."
			return
		_use_tool_durability(pickaxe_id)
	blocks.erase(p)
	var drop_id := id
	if id == 5 and randf() < 0.12: drop_id = 15
	if id == 1 and randf() < 0.25:
		inventory[21] = int(inventory.get(21, 0)) + 1
	inventory[drop_id] = int(inventory.get(drop_id,0)) + 1
	edits[_coord_key(p)] = 0
	_rebuild_chunk_at(p)
	_mark_save()
	_update_hud()

func _place_block() -> void:
	var hit := _raycast_block()
	if hit.is_empty():
		return
	var normal: Vector3 = hit.normal
	var position := Vector3i(
		roundi(hit.position.x + normal.x * 0.51),
		roundi(hit.position.y + normal.y * 0.51),
		roundi(hit.position.z + normal.z * 0.51)
	)
	if player.global_position.distance_to(Vector3(position) + Vector3.ONE * 0.5) < 1.4:
		return
	_place_block_at(position, selected_block)

func _structure_vertex(block_id: int, block_position: Vector3i, vertex: Vector3) -> Vector3:
	if block_id != 31 and block_id != 32:
		return vertex
	var shaped := vertex
	if block_id == 31:
		shaped.x = lerpf(0.08, 0.92, vertex.x)
		shaped.z = lerpf(0.43, 0.57, vertex.z)
	else:
		shaped.x = lerpf(0.05, 0.95, vertex.x)
		shaped.y = lerpf(0.0, 0.82, vertex.y)
		shaped.z = lerpf(0.40, 0.60, vertex.z)
	var state_position := block_position
	if block_id == 31 and int(blocks.get(block_position + Vector3i.DOWN, 0)) == 31:
		state_position = block_position + Vector3i.DOWN
	var is_open := bool(structure_open_states.get(_coord_key(state_position), false))
	if is_open:
		var hinge_x := 0.08 if block_id == 31 else 0.05
		var dx := shaped.x - hinge_x
		var dz := shaped.z - 0.5
		shaped.x = hinge_x - dz
		shaped.z = 0.5 + dx
	return shaped

func _toggle_structure_at_aim() -> bool:
	var hit := _raycast_block()
	if hit.is_empty():
		info_label.text = "Aim at a wooden door or gate."
		return false
	return _toggle_structure_at(hit.position)

func _toggle_structure_at(position: Vector3i) -> bool:
	var id := int(blocks.get(position, 0))
	if id != 31 and id != 32:
		return false
	var base := position if id == 32 or int(blocks.get(position + Vector3i.DOWN, 0)) != 31 else position + Vector3i.DOWN
	var key := _coord_key(base)
	structure_open_states[key] = not bool(structure_open_states.get(key, false))
	_rebuild_chunk_at(base)
	if id == 31:
		_rebuild_chunk_at(base + Vector3i.UP)
	info_label.text = "Door opened." if bool(structure_open_states[key]) else "Door closed."
	_mark_save()
	return true

func _place_block_at(position: Vector3i, block_id: int) -> bool:
	if blocks.has(position) or int(inventory.get(block_id, 0)) <= 0:
		return false
	if block_id == 31 and (blocks.has(position + Vector3i.UP) or position.y + 1 >= WORLD_HEIGHT + 6):
		return false
	blocks[position] = block_id
	inventory[block_id] = int(inventory[block_id]) - 1
	var key := _coord_key(position)
	edits[key] = block_id
	if block_id == 24:
		chest_storage[key] = {}
	if block_id == 31:
		blocks[position + Vector3i.UP] = 31
		edits[_coord_key(position + Vector3i.UP)] = 31
		structure_open_states[key] = false
	elif block_id == 32:
		structure_open_states[key] = false
	_rebuild_chunk_at(position)
	_mark_save()
	_update_hud()
	return true


func _recover_chest_contents(position: Vector3i) -> void:
	var key := _coord_key(position)
	var contents: Variant = chest_storage.get(key, {})
	if contents is Dictionary:
		for item_key in contents.keys():
			var item_id := int(item_key)
			inventory[item_id] = int(inventory.get(item_id, 0)) + int(contents[item_key])
	chest_storage.erase(key)
	if active_chest_key == key:
		active_chest_key = ""
		if is_instance_valid(chest_panel):
			chest_panel.hide()

func _interact_chest() -> void:
	var hit := _raycast_block()
	if hit.is_empty() or not _open_chest_at(hit.position):
		info_label.text = "Aim at a placed chest to open its storage."

func _open_chest_at(position: Vector3i) -> bool:
	if int(blocks.get(position, 0)) != 24:
		return false
	active_chest_key = _coord_key(position)
	if not chest_storage.has(active_chest_key):
		chest_storage[active_chest_key] = {}
	if is_instance_valid(chest_panel):
		chest_panel.show()
	_update_chest_status()
	return true

func _store_all_in_chest() -> bool:
	if active_chest_key.is_empty() or not chest_storage.has(active_chest_key):
		return false
	var contents: Dictionary = chest_storage[active_chest_key]
	var moved := 0
	for item_key in inventory.keys():
		var item_id := int(item_key)
		if item_id == 24:
			continue
		var amount := int(inventory.get(item_id, 0))
		if amount <= 0:
			continue
		contents[item_id] = int(contents.get(item_id, 0)) + amount
		inventory[item_id] = 0
		moved += amount
	chest_storage[active_chest_key] = contents
	chest_status.text = "Stored %d items." % moved
	_mark_save()
	_update_hud()
	return moved > 0

func _take_all_from_chest() -> bool:
	if active_chest_key.is_empty() or not chest_storage.has(active_chest_key):
		return false
	var contents: Dictionary = chest_storage[active_chest_key]
	var moved := 0
	for item_key in contents.keys():
		var item_id := int(item_key)
		var amount := int(contents[item_key])
		inventory[item_id] = int(inventory.get(item_id, 0)) + amount
		moved += amount
	contents.clear()
	chest_storage[active_chest_key] = contents
	chest_status.text = "Retrieved %d items." % moved
	_mark_save()
	_update_hud()
	return moved > 0

func _update_chest_status() -> void:
	if not is_instance_valid(chest_status):
		return
	if active_chest_key.is_empty():
		chest_status.text = "Select a placed chest."
		return
	var contents: Dictionary = chest_storage.get(active_chest_key, {})
	var total := 0
	for amount in contents.values():
		total += int(amount)
	chest_status.text = "%d item units stored." % total

func _build_chest_panel(parent: Node) -> void:
	chest_panel = PanelContainer.new()
	chest_panel.name = "ChestPanel"
	chest_panel.anchor_left = 0.5
	chest_panel.anchor_right = 0.5
	chest_panel.anchor_top = 0.5
	chest_panel.anchor_bottom = 0.5
	chest_panel.offset_left = -190
	chest_panel.offset_right = 190
	chest_panel.offset_top = -130
	chest_panel.offset_bottom = 130
	parent.add_child(chest_panel)
	var column := VBoxContainer.new()
	chest_panel.add_child(column)
	var heading := Label.new()
	heading.text = "STORAGE CHEST"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	chest_status = Label.new()
	chest_status.text = "Select a placed chest."
	chest_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(chest_status)
	var store_button := Button.new()
	store_button.text = "STORE ALL ITEMS"
	store_button.pressed.connect(_store_all_in_chest)
	column.add_child(store_button)
	var take_button := Button.new()
	take_button.text = "TAKE ALL ITEMS"
	take_button.pressed.connect(_take_all_from_chest)
	column.add_child(take_button)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(func(): chest_panel.hide())
	column.add_child(close_button)
	chest_panel.hide()


func _raycast_block() -> Dictionary:
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin,origin - camera.global_basis.z*6.0)
	query.collide_with_areas = false
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty(): return {}
	var body: Object = result.get("collider")
	if not is_instance_valid(body) or not body.has_meta("chunk_coord"): return {}
	var point: Vector3 = result.position - result.normal*0.002
	return {"position":Vector3i(floori(point.x),floori(point.y),floori(point.z)),"normal":result.normal}

func _rebuild_chunk_at(p: Vector3i) -> void:
	var c := Vector2i(floori(float(p.x)/CHUNK),floori(float(p.z)/CHUNK))
	_rebuild_one_chunk(c)
	var local_x := posmod(p.x,CHUNK)
	var local_z := posmod(p.z,CHUNK)
	if local_x == 0: _rebuild_one_chunk(c+Vector2i(-1,0))
	if local_x == CHUNK-1: _rebuild_one_chunk(c+Vector2i(1,0))
	if local_z == 0: _rebuild_one_chunk(c+Vector2i(0,-1))
	if local_z == CHUNK-1: _rebuild_one_chunk(c+Vector2i(0,1))

func _rebuild_one_chunk(c: Vector2i) -> void:
	if not chunks.has(c): return
	var old: Node = chunks[c]
	if is_instance_valid(old): old.queue_free()
	chunks.erase(c)
	_build_chunk(c)

func _select_block(id: int) -> void:
	if not BLOCK_NAMES.has(id):
		return
	selected_block = id
	_update_hud()

func _cycle_block() -> void:
	var ids := [1,2,3,4,5,6,7,8,9,10,11,14,17,24,29,30,31,32]
	var start := ids.find(selected_block)
	selected_block = ids[(start+1)%ids.size()]
	_update_hud()

func _update_hud() -> void:
	if not is_instance_valid(hud): return
	hud.text = "BLOCK SURVIVAL   |   Seed %d" % world_seed
	var active_pickaxe := _best_pickaxe()
	var pickaxe_uses := int(tool_durability.get(active_pickaxe, 0)) if active_pickaxe > 0 else 0
	var armor_text := "ARMOR" if iron_armor_equipped else "NO ARMOR"
	info_label.text = "HP %.0f/20  Food %.0f/20  |  %s x%d  |  %s %d  |  %s" % [health,hunger,BLOCK_NAMES[selected_block],int(inventory.get(selected_block,0)),ITEM_NAMES.get(active_pickaxe,"No Pickaxe"),pickaxe_uses,armor_text]
	for id in hotbar_buttons.keys():
		var slot: Button = hotbar_buttons[id]
		slot.text = "%s\\n%d" % [BLOCK_NAMES[id], int(inventory.get(id, 0))]
		slot.button_pressed = int(id) == selected_block
	_update_inventory_panel()
	_update_chest_status()
	_update_gear_status()

func _mark_save() -> void:
	save_dirty = true
	save_elapsed = 0.0

func _save_world() -> void:
	var data := {"seed":world_seed,"edits":edits,"inventory":inventory,"day":day_clock,"health":health,"hunger":hunger,"player":[player.position.x,player.position.y,player.position.z] if is_instance_valid(player) else [0,12,0],"defeated_animals":defeated_animals.keys(),"defeated_mobs":defeated_mobs.keys(),"structure_open_states":structure_open_states,"crop_growth":crop_growth,"chest_storage":chest_storage,"tool_durability":tool_durability,"iron_armor_equipped":iron_armor_equipped}
	var file := FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()
		save_dirty = false
		save_elapsed = 0.0
		if is_instance_valid(player):
			last_saved_player_position = player.global_position

func _load_world() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var file := FileAccess.open(SAVE_PATH,FileAccess.READ)
	if file == null: return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary: return
	world_seed = int(parsed.get("seed",world_seed))
	var saved_position: Variant = parsed.get("player", [])
	if saved_position is Array and saved_position.size() == 3:
		saved_player_position = Vector3(float(saved_position[0]),float(saved_position[1]),float(saved_position[2]))
	var saved_edits: Variant = parsed.get("edits",{})
	if saved_edits is Dictionary: edits = saved_edits
	var saved_inventory: Variant = parsed.get("inventory",{})
	if saved_inventory is Dictionary:
		for key in saved_inventory.keys(): inventory[int(key)] = int(saved_inventory[key])
	if int(inventory.get(13, 0)) > 0 and not tool_durability.has(13): tool_durability[13] = 40
	if int(inventory.get(25, 0)) > 0 and not tool_durability.has(25): tool_durability[25] = 120
	if int(inventory.get(26, 0)) > 0 and not tool_durability.has(26): tool_durability[26] = 80
	if iron_armor_equipped and int(inventory.get(27, 0)) <= 0: iron_armor_equipped = false
	var saved_durability: Variant = parsed.get("tool_durability", {})
	if saved_durability is Dictionary:
		for tool_key in saved_durability.keys():
			tool_durability[int(tool_key)] = int(saved_durability[tool_key])
	iron_armor_equipped = bool(parsed.get("iron_armor_equipped", false))
	var saved_chests: Variant = parsed.get("chest_storage", {})
	if saved_chests is Dictionary:
		for chest_key_variant in saved_chests.keys():
			var raw_contents: Variant = saved_chests[chest_key_variant]
			if not raw_contents is Dictionary:
				continue
			var contents: Dictionary = {}
			for item_key in raw_contents.keys():
				contents[int(item_key)] = int(raw_contents[item_key])
			chest_storage[String(chest_key_variant)] = contents
	var saved_crops: Variant = parsed.get("crop_growth", {})
	if saved_crops is Dictionary:
		crop_growth = saved_crops.duplicate(true)
	var saved_structures: Variant = parsed.get("structure_open_states", {})
	if saved_structures is Dictionary:
		structure_open_states = saved_structures.duplicate(true)
	var saved_hostiles: Variant = parsed.get("defeated_mobs", [])
	if saved_hostiles is Array:
		for mob_id in saved_hostiles:
			defeated_mobs[String(mob_id)] = true
	var saved_defeated: Variant = parsed.get("defeated_animals", [])
	if saved_defeated is Array:
		for animal_id in saved_defeated:
			defeated_animals[String(animal_id)] = true
	day_clock = float(parsed.get("day",0.25))
	health = clampf(float(parsed.get("health",20.0)),0.0,20.0)
	hunger = clampf(float(parsed.get("hunger",20.0)),0.0,20.0)



func _build_inventory_panel(parent: Node) -> void:
	inventory_panel = PanelContainer.new()
	inventory_panel.name = "InventoryPanel"
	inventory_panel.anchor_left = 0.5
	inventory_panel.anchor_right = 0.5
	inventory_panel.anchor_top = 0.5
	inventory_panel.anchor_bottom = 0.5
	inventory_panel.offset_left = -205
	inventory_panel.offset_right = 205
	inventory_panel.offset_top = -170
	inventory_panel.offset_bottom = 170
	parent.add_child(inventory_panel)
	var column := VBoxContainer.new()
	inventory_panel.add_child(column)
	var heading := Label.new()
	heading.text = "BACKPACK"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	gear_button = Button.new()
	gear_button.text = "EQUIP IRON ARMOR"
	gear_button.pressed.connect(_toggle_iron_armor)
	column.add_child(gear_button)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 220)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	inventory_label = Label.new()
	inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(inventory_label)
	var close := Button.new()
	close.text = "CLOSE"
	close.pressed.connect(func(): inventory_panel.hide())
	column.add_child(close)
	inventory_panel.hide()

func _toggle_inventory() -> void:
	inventory_panel.visible = not inventory_panel.visible
	_update_inventory_panel()

func _update_inventory_panel() -> void:
	if not is_instance_valid(inventory_label): return
	var lines := []
	for id in range(1,30):
		var label := String(ITEM_NAMES.get(id,"Unknown"))
		lines.append("%s: %d" % [label,int(inventory.get(id,0))])
	inventory_label.text = "\n".join(lines)

func _build_crafting_panel(parent: Node) -> void:
	crafting_panel = PanelContainer.new()
	crafting_panel.name = "CraftingPanel"
	crafting_panel.anchor_left = 0.5
	crafting_panel.anchor_right = 0.5
	crafting_panel.anchor_top = 0.5
	crafting_panel.anchor_bottom = 0.5
	crafting_panel.offset_left = -190
	crafting_panel.offset_right = 190
	crafting_panel.offset_top = -180
	crafting_panel.offset_bottom = 180
	parent.add_child(crafting_panel)
	var column := VBoxContainer.new()
	crafting_panel.add_child(column)
	var heading := Label.new()
	heading.text = "CRAFTING"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	crafting_status = Label.new()
	crafting_status.text = "Turn wood into materials and tools."
	crafting_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(crafting_status)
	var recipes := [
		["4 PLANKS  |  1 WOOD", 1],
		["4 STICKS  |  2 PLANKS", 2],
		["STONE PICKAXE  |  3 STONE + 2 STICKS", 3],
		["4 TORCHES  |  1 COAL + 1 STICK", 4],
		["FURNACE  |  8 STONE", 5],
		["BREAD  |  3 WHEAT", 6],
		["CHEST  |  8 PLANKS", 7],
		["IRON PICKAXE  |  3 INGOTS + 2 STICKS", 8],
		["IRON SWORD  |  2 INGOTS + 1 STICK", 9],
		["IRON ARMOR  |  8 INGOTS", 10],
		["SPORE LANTERN  |  2 CORES + CRYSTAL + TORCH", 12],
		["WOODEN DOOR  |  6 PLANKS", 14],
		["WOODEN GATE  |  4 PLANKS + 2 STICKS", 15]
	]
	var glass_hint := Label.new()
	glass_hint.text = "WINDOW GLASS: SMELT 1 SAND + 1 COAL IN A FURNACE"
	glass_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(glass_hint)
	for recipe in recipes:
		var button := Button.new()
		button.text = recipe[0]
		button.pressed.connect(_craft_recipe.bind(int(recipe[1])))
		column.add_child(button)
	var close := Button.new()
	close.text = "CLOSE"
	close.pressed.connect(func(): crafting_panel.hide())
	column.add_child(close)
	crafting_panel.hide()

func _toggle_crafting() -> void:
	crafting_panel.visible = not crafting_panel.visible
	if crafting_panel.visible:
		_update_crafting_status()

func _update_crafting_status() -> void:
	if is_instance_valid(crafting_status):
		crafting_status.text = "Wood %d | Planks %d | Sticks %d | Stone %d | Coal %d" % [int(inventory.get(6,0)),int(inventory.get(11,0)),int(inventory.get(12,0)),int(inventory.get(3,0)),int(inventory.get(7,0))]

func _craft_recipe(recipe: int) -> void:
	match recipe:
		1:
			if int(inventory.get(6,0)) < 1: crafting_status.text = "Need 1 wood."; return
			inventory[6] = int(inventory[6])-1
			inventory[11] = int(inventory.get(11,0))+4
		2:
			if int(inventory.get(11,0)) < 2: crafting_status.text = "Need 2 planks."; return
			inventory[11] = int(inventory[11])-2
			inventory[12] = int(inventory.get(12,0))+4
		3:
			if int(inventory.get(3,0)) < 3 or int(inventory.get(12,0)) < 2: crafting_status.text = "Need 3 stone and 2 sticks."; return
			inventory[3] = int(inventory[3])-3
			inventory[12] = int(inventory[12])-2
			inventory[13] = int(inventory.get(13,0))+1
			tool_durability[13] = 40
		4:
			if int(inventory.get(7,0)) < 1 or int(inventory.get(12,0)) < 1: crafting_status.text = "Need 1 coal and 1 stick."; return
			inventory[7] = int(inventory[7])-1
			inventory[12] = int(inventory[12])-1
			inventory[14] = int(inventory.get(14,0))+4
		5:
			if int(inventory.get(3, 0)) < 8: crafting_status.text = "Need 8 stone to build a furnace."; return
			inventory[3] = int(inventory[3]) - 8
			inventory[17] = int(inventory.get(17, 0)) + 1
		6:
			if int(inventory.get(22, 0)) < 3: crafting_status.text = "Need 3 wheat to bake bread."; return
			inventory[22] = int(inventory[22]) - 3
			inventory[23] = int(inventory.get(23, 0)) + 1
		7:
			if int(inventory.get(11, 0)) < 8: crafting_status.text = "Need 8 planks to craft a chest."; return
			inventory[11] = int(inventory[11]) - 8
			inventory[24] = int(inventory.get(24, 0)) + 1
		8:
			if int(inventory.get(18, 0)) < 3 or int(inventory.get(12, 0)) < 2: crafting_status.text = "Need 3 iron ingots and 2 sticks."; return
			inventory[18] = int(inventory[18]) - 3
			inventory[12] = int(inventory[12]) - 2
			inventory[25] = int(inventory.get(25, 0)) + 1
			tool_durability[25] = 120
		9:
			if int(inventory.get(18, 0)) < 2 or int(inventory.get(12, 0)) < 1: crafting_status.text = "Need 2 iron ingots and 1 stick."; return
			inventory[18] = int(inventory[18]) - 2
			inventory[12] = int(inventory[12]) - 1
			inventory[26] = int(inventory.get(26, 0)) + 1
			tool_durability[26] = 80
		10:
			if int(inventory.get(18, 0)) < 8: crafting_status.text = "Need 8 iron ingots."; return
			inventory[18] = int(inventory[18]) - 8
			inventory[27] = int(inventory.get(27, 0)) + 1
		12:
			if int(inventory.get(28, 0)) < 2 or int(inventory.get(10, 0)) < 1 or int(inventory.get(14, 0)) < 1: crafting_status.text = "Need 2 spore cores, 1 crystal ore, and 1 torch."; return
			inventory[28] = int(inventory[28]) - 2
			inventory[10] = int(inventory[10]) - 1
			inventory[14] = int(inventory[14]) - 1
			inventory[29] = int(inventory.get(29, 0)) + 1
		14:
			if int(inventory.get(11, 0)) < 6: crafting_status.text = "Need 6 planks to craft a wooden door."; return
			inventory[11] = int(inventory[11]) - 6
			inventory[31] = int(inventory.get(31, 0)) + 1
		15:
			if int(inventory.get(11, 0)) < 4 or int(inventory.get(12, 0)) < 2: crafting_status.text = "Need 4 planks and 2 sticks to craft a wooden gate."; return
			inventory[11] = int(inventory[11]) - 4
			inventory[12] = int(inventory[12]) - 2
			inventory[32] = int(inventory.get(32, 0)) + 1
	_update_crafting_status()
	_mark_save()
	_update_hud()

func _eat_food() -> void:
	if int(inventory.get(19, 0)) > 0:
		inventory[19] = int(inventory[19]) - 1
		hunger = minf(20.0, hunger + 10.0)
		health = minf(20.0, health + 4.0)
	elif int(inventory.get(23, 0)) > 0:
		inventory[23] = int(inventory[23]) - 1
		hunger = minf(20.0, hunger + 8.0)
		health = minf(20.0, health + 2.0)
	elif int(inventory.get(16, 0)) > 0:
		inventory[16] = int(inventory[16]) - 1
		hunger = minf(20.0, hunger + 7.0)
		health = minf(20.0, health + 2.0)
	elif int(inventory.get(15, 0)) > 0:
		inventory[15] = int(inventory[15]) - 1
		hunger = minf(20.0, hunger + 5.0)
		health = minf(20.0, health + 1.0)
	else:
		info_label.text = "No food. Gather fruit or hunt meadow grazers for meat."
		return
	_mark_save()
	_update_hud()




func _harvest_crop(position: Vector3i) -> bool:
	var crop_id := int(blocks.get(position, 0))
	if crop_id != 22 and crop_id != 23:
		return false
	if crop_id == 23:
		inventory[22] = int(inventory.get(22, 0)) + 2
		inventory[21] = int(inventory.get(21, 0)) + 1
		info_label.text = "Harvested mature wheat: 2 wheat and 1 seed."
	else:
		inventory[21] = int(inventory.get(21, 0)) + 1
		info_label.text = "Young crop replanted as one seed."
	blocks.erase(position)
	var key := _coord_key(position)
	edits[key] = 0
	crop_growth.erase(key)
	_rebuild_chunk_at(position)
	_mark_save()
	_update_hud()
	return true


func _farm_action() -> void:
	var hit := _raycast_block()
	if hit.is_empty():
		info_label.text = "Aim at grass or dirt to till soil, or at farmland to plant seeds."
		return
	var position: Vector3i = hit.position
	var block_id := int(blocks.get(position, 0))
	if block_id == 1 or block_id == 2:
		_till_block(position)
	elif block_id == 21:
		_plant_seed(position)
	else:
		info_label.text = "Farming works on grass, dirt, and prepared farmland."

func _till_block(position: Vector3i) -> bool:
	var block_id := int(blocks.get(position, 0))
	if block_id != 1 and block_id != 2:
		return false
	blocks[position] = 21
	edits[_coord_key(position)] = 21
	_rebuild_chunk_at(position)
	_mark_save()
	_update_hud()
	info_label.text = "Soil prepared. Plant a seed in the farmland."
	return true

func _plant_seed(farmland_position: Vector3i) -> bool:
	if int(blocks.get(farmland_position, 0)) != 21:
		return false
	if int(inventory.get(21, 0)) <= 0:
		info_label.text = "You need seeds. Break grass blocks to find them."
		return false
	var crop_position := farmland_position + Vector3i.UP
	if blocks.has(crop_position):
		info_label.text = "There is no room to plant above this farmland."
		return false
	blocks[crop_position] = 22
	edits[_coord_key(crop_position)] = 22
	inventory[21] = int(inventory[21]) - 1
	crop_growth[_coord_key(crop_position)] = 0.0
	_rebuild_chunk_at(crop_position)
	_mark_save()
	_update_hud()
	info_label.text = "Wheat planted. Give it time to grow."
	return true

func _advance_crop_growth(delta: float) -> void:
	if crop_growth.is_empty():
		return
	var ready_to_harvest: Array[Vector3i] = []
	for key_variant in crop_growth.keys():
		var key := String(key_variant)
		var position := _parse_coord(key)
		# The loaded block dictionary is evicted with distant chunks. Sparse
		# edit state is authoritative so crops keep their timers while unloaded.
		if int(edits.get(key, -1)) != 22:
			crop_growth.erase(key)
			continue
		crop_growth[key] = float(crop_growth[key]) + delta
		if float(crop_growth[key]) >= 60.0:
			ready_to_harvest.append(position)
	for position in ready_to_harvest:
		var key := _coord_key(position)
		blocks[position] = 23
		edits[key] = 23
		crop_growth.erase(key)
		_rebuild_chunk_at(position)
		_mark_save()


func _smelt_in_furnace() -> void:
	var hit := _raycast_block()
	if hit.is_empty() or int(blocks.get(hit.position, 0)) != 17:
		info_label.text = "Aim at a placed furnace to smelt items."
		return
	if int(inventory.get(16, 0)) > 0:
		_smelt_item(16, 19)
	elif int(inventory.get(8, 0)) > 0:
		_smelt_item(8, 18)
	elif int(inventory.get(9, 0)) > 0:
		_smelt_item(9, 20)
	elif int(inventory.get(4, 0)) > 0:
		_smelt_item(4, 30)
	else:
		info_label.text = "Furnace needs raw meat, sand, iron ore, or gold ore."

func _smelt_item(input_id: int, output_id: int) -> bool:
	if int(inventory.get(input_id, 0)) <= 0:
		info_label.text = "Not enough material to smelt."
		return false
	if int(inventory.get(7, 0)) <= 0:
		info_label.text = "The furnace needs coal for fuel."
		return false
	inventory[input_id] = int(inventory[input_id]) - 1
	inventory[7] = int(inventory[7]) - 1
	inventory[output_id] = int(inventory.get(output_id, 0)) + 1
	var output_name := String(ITEM_NAMES.get(output_id, "item")).to_lower()
	info_label.text = "Furnace produced 1 %s." % output_name
	_mark_save()
	_update_hud()
	return true

func _spawn_mobs() -> void:
	for i in range(6):
		var mob_id := "hostile_%d" % i
		if defeated_mobs.has(mob_id):
			continue
		var is_brute := i % 3 == 2
		var x := -22 + i * 11
		var z := 12 if i % 2 == 0 else -12
		var y := _terrain_height(x,z)+1.2
		var mob := CharacterBody3D.new()
		mob.name = "SporeBrute_%d" % i if is_brute else "CaveCrawler_%d" % i
		mob.position = Vector3(x,y,z)
		mob.set_meta("health",5 if is_brute else 3)
		mob.set_meta("mob_id", mob_id)
		mob.set_meta("mob_type", "spore_brute" if is_brute else "cave_crawler")
		mob.set_meta("attack_timer", 0.0)
		var shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.60 if is_brute else 0.42
		capsule.height = 1.25 if is_brute else 0.9
		shape.shape = capsule
		mob.add_child(shape)
		var visual := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.12,1.05,1.12) if is_brute else Vector3(0.78,0.78,0.78)
		visual.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.30,0.08,0.12) if is_brute else Color(0.38,0.12,0.52)
		material.roughness = 0.82
		visual.material_override = material
		visual.position.y = 0.52 if is_brute else 0.42
		mob.add_child(visual)
		add_child(mob)
		mobs.append(mob)

func _update_mobs(delta: float) -> void:
	for mob in mobs:
		if not is_instance_valid(mob):
			continue
		var is_brute := String(mob.get_meta("mob_type", "cave_crawler")) == "spore_brute"
		var offset := player.global_position - mob.global_position
		var distance := offset.length()
		var detection_range := 14.0 if is_brute else 18.0
		var move_speed := 1.55 if is_brute else 2.1
		if distance < detection_range and distance > 1.25:
			var direction := offset.normalized()
			mob.velocity.x = direction.x * move_speed
			mob.velocity.z = direction.z * move_speed
			mob.look_at(Vector3(player.global_position.x,mob.global_position.y,player.global_position.z),Vector3.UP)
		else:
			mob.velocity.x = move_toward(mob.velocity.x,0.0,4.0*delta)
			mob.velocity.z = move_toward(mob.velocity.z,0.0,4.0*delta)
		if not mob.is_on_floor():
			mob.velocity.y -= 18.0*delta
		mob.move_and_slide()
		var attack_timer := maxf(0.0, float(mob.get_meta("attack_timer", 0.0)) - delta)
		if distance < (1.55 if is_brute else 1.35) and attack_timer <= 0.0:
			_apply_incoming_damage(2.0 if is_brute else 1.0)
			mob.set_meta("attack_timer", 1.8 if is_brute else 1.2)

func _attack_target() -> void:
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin,origin-camera.global_basis.z*3.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var target: Object = hit.get("collider")
	if not is_instance_valid(target) or not target is CharacterBody3D or not target.has_meta("health"):
		return
	_damage_creature(target)

func _damage_creature(target: CharacterBody3D) -> void:
	if not is_instance_valid(target) or not target.has_meta("health"):
		return
	var weapon_id := 26 if _tool_is_usable(26) else 0
	var damage := 2 if weapon_id == 26 else 1
	if weapon_id > 0:
		_use_tool_durability(weapon_id)
	var hp := int(target.get_meta("health")) - damage
	if hp <= 0:
		if target.has_meta("animal_id"):
			var animal_id := String(target.get_meta("animal_id"))
			defeated_animals[animal_id] = true
			animals.erase(target)
			var meat_yield := 1 if String(target.get_meta("animal_type", "meadow_grazer")) == "field_hare" else 2
			inventory[16] = int(inventory.get(16, 0)) + meat_yield
		else:
			mobs.erase(target)
			var mob_id := String(target.get_meta("mob_id", ""))
			if not mob_id.is_empty():
				defeated_mobs[mob_id] = true
			if String(target.get_meta("mob_type", "cave_crawler")) == "spore_brute":
				inventory[28] = int(inventory.get(28, 0)) + 1
			else:
				inventory[15] = int(inventory.get(15, 0)) + 1
		target.queue_free()
	else:
		target.set_meta("health", hp)
	_mark_save()
	_update_hud()


func _tool_is_usable(item_id: int) -> bool:
	return int(inventory.get(item_id, 0)) > 0 and int(tool_durability.get(item_id, 0)) > 0

func _best_pickaxe() -> int:
	if _tool_is_usable(25):
		return 25
	if _tool_is_usable(13):
		return 13
	return 0

func _use_tool_durability(item_id: int) -> void:
	if not _tool_is_usable(item_id):
		return
	tool_durability[item_id] = int(tool_durability[item_id]) - 1
	if int(tool_durability[item_id]) <= 0:
		inventory[item_id] = max(0, int(inventory.get(item_id, 0)) - 1)
		tool_durability.erase(item_id)
		info_label.text = "%s broke!" % ITEM_NAMES.get(item_id, "Tool")
	_mark_save()
	_update_hud()

func _apply_incoming_damage(amount: float) -> float:
	var actual_damage := amount * (0.5 if iron_armor_equipped else 1.0)
	health = maxf(0.0, health - actual_damage)
	_mark_save()
	_update_hud()
	return actual_damage

func _toggle_iron_armor() -> void:
	if int(inventory.get(27, 0)) <= 0 and not iron_armor_equipped:
		info_label.text = "Craft iron armor before equipping it."
		return
	iron_armor_equipped = not iron_armor_equipped
	_update_gear_status()
	_mark_save()
	_update_hud()

func _update_gear_status() -> void:
	if not is_instance_valid(gear_button):
		return
	gear_button.text = "UNEQUIP IRON ARMOR" if iron_armor_equipped else "EQUIP IRON ARMOR"


func _spawn_animals() -> void:
	# Seeded, world-stable spawn points keep wildlife consistent between loads.
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 918273
	# Four meadow grazers and two faster field hares share seeded home ranges.
	for i in range(6):
		var is_hare := i >= 4
		var animal_id := "hare_%d" % i if is_hare else "grazer_%d" % i
		if defeated_animals.has(animal_id) or (is_hare and defeated_animals.has("grazer_%d" % i)):
			continue
		var x := 25 + i * 9
		var z := -22 if i % 2 == 0 else 22
		z += rng.randi_range(-4, 4)
		var animal := CharacterBody3D.new()
		animal.name = "FieldHare_%d" % i if is_hare else "MeadowGrazer_%d" % i
		animal.position = Vector3(x, _terrain_height(x, z) + 1.0, z)
		animal.set_meta("health", 2 if is_hare else 3)
		animal.set_meta("animal_id", animal_id)
		animal.set_meta("animal_type", "field_hare" if is_hare else "meadow_grazer")
		animal.set_meta("wander_timer", rng.randf_range(0.5, 3.0))
		animal.set_meta("wander_target", animal.position)
		var shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.27 if is_hare else 0.38
		capsule.height = 0.72 if is_hare else 1.0
		shape.shape = capsule
		animal.add_child(shape)
		var body_material := StandardMaterial3D.new()
		body_material.albedo_color = Color(0.68, 0.55, 0.38) if is_hare else Color(0.48, 0.34, 0.20)
		var head_material := StandardMaterial3D.new()
		head_material.albedo_color = Color(0.82, 0.72, 0.57) if is_hare else Color(0.58, 0.43, 0.27)
		var body := MeshInstance3D.new()
		var body_mesh := BoxMesh.new()
		body_mesh.size = Vector3(0.66, 0.40, 0.42) if is_hare else Vector3(1.0, 0.58, 0.58)
		body.mesh = body_mesh
		body.material_override = body_material
		body.position.y = 0.30 if is_hare else 0.42
		animal.add_child(body)
		var head := MeshInstance3D.new()
		var head_mesh := BoxMesh.new()
		head_mesh.size = Vector3(0.30, 0.32, 0.30) if is_hare else Vector3(0.42, 0.42, 0.42)
		head.mesh = head_mesh
		head.material_override = head_material
		head.position = Vector3(0.37, 0.45, 0.0) if is_hare else Vector3(0.53, 0.62, 0.0)
		animal.add_child(head)
		for leg_index in range(4):
			var leg := MeshInstance3D.new()
			var leg_mesh := BoxMesh.new()
			leg_mesh.size = Vector3(0.12, 0.28, 0.12) if is_hare else Vector3(0.16, 0.42, 0.16)
			leg.mesh = leg_mesh
			leg.material_override = body_material
			leg.position = Vector3(-0.20 if leg_index < 2 else 0.20, 0.13, -0.14 if leg_index % 2 == 0 else 0.14) if is_hare else Vector3(-0.28 if leg_index < 2 else 0.28, 0.18, -0.19 if leg_index % 2 == 0 else 0.19)
			animal.add_child(leg)
		if is_hare:
			for ear_index in range(2):
				var ear := MeshInstance3D.new()
				var ear_mesh := BoxMesh.new()
				ear_mesh.size = Vector3(0.09, 0.34, 0.08)
				ear.mesh = ear_mesh
				ear.material_override = head_material
				ear.position = Vector3(0.43, 0.78, -0.10 if ear_index == 0 else 0.10)
				animal.add_child(ear)
		add_child(animal)
		animals.append(animal)

func _update_animals(delta: float) -> void:
	for animal in animals:
		if not is_instance_valid(animal):
			continue
		var offset := animal.global_position - player.global_position
		var distance := offset.length()
		var direction := Vector3.ZERO
		var speed := 0.0
		var is_hare := String(animal.get_meta("animal_type", "meadow_grazer")) == "field_hare"
		if distance < (9.0 if is_hare else 7.0) and distance > 0.1:
			direction = offset.normalized()
			speed = 4.2 if is_hare else 3.0
		else:
			var timer := float(animal.get_meta("wander_timer", 0.0)) - delta
			var target: Vector3 = animal.get_meta("wander_target", animal.global_position)
			if timer <= 0.0 or animal.global_position.distance_to(target) < 1.2:
				var angle := randf() * TAU
				var radius := randf_range(3.0, 9.0)
				var next_x := roundi(animal.global_position.x + cos(angle) * radius)
				var next_z := roundi(animal.global_position.z + sin(angle) * radius)
				target = Vector3(next_x, _terrain_height(next_x, next_z) + 1.0, next_z)
				timer = randf_range(2.0, 5.0)
			animal.set_meta("wander_target", target)
			animal.set_meta("wander_timer", timer)
			if distance < 32.0 and animal.global_position.distance_to(target) > 1.2:
				direction = (target - animal.global_position).normalized()
				direction.y = 0.0
				speed = 1.7 if is_hare else 1.15
		if speed > 0.0:
			animal.velocity.x = direction.x * speed
			animal.velocity.z = direction.z * speed
			var facing := Vector3(animal.velocity.x, 0.0, animal.velocity.z)
			if facing.length_squared() > 0.01:
				animal.look_at(animal.global_position + facing, Vector3.UP)
		else:
			animal.velocity.x = move_toward(animal.velocity.x, 0.0, 3.0 * delta)
			animal.velocity.z = move_toward(animal.velocity.z, 0.0, 3.0 * delta)
		if not animal.is_on_floor():
			animal.velocity.y -= 18.0 * delta
		animal.move_and_slide()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if save_dirty: _save_world()

func _coord_key(p: Vector3i) -> String:
	return "%d,%d,%d" % [p.x,p.y,p.z]

func _parse_coord(value: String) -> Vector3i:
	var parts := value.split(",")
	if parts.size() != 3: return Vector3i.ZERO
	return Vector3i(int(parts[0]),int(parts[1]),int(parts[2]))
