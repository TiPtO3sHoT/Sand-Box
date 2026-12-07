extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/block_survival.tscn") as PackedScene
	if packed == null:
		_fail("Could not load the block survival entry scene.")
		return
	var game := packed.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var player := game.get("player") as CharacterBody3D
	if player == null or not is_instance_valid(player):
		_fail("The world did not create a player.")
		return
	var camera := player.get_node_or_null("Camera3D") as Camera3D
	if camera == null or not camera.enabled or not camera.is_inside_tree():
		_fail("The player camera is missing, disabled, or detached from the player.")
		return
	var blocks: Dictionary = game.get("blocks")
	if blocks.size() < 1000:
		_fail("Procedural terrain did not generate enough block data: " + str(blocks.size()))
		return
	var chunks: Dictionary = game.get("chunks")
	if chunks.size() != 25:
		_fail("Expected the bounded 5x5 starter chunk area, got " + str(chunks.size()))
		return
	var visible_meshes := 0
	var collision_chunks := 0
	for chunk_variant in chunks.values():
		var chunk: Node = chunk_variant as Node
		if not is_instance_valid(chunk):
			continue
		var visual := chunk.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if visual != null and visual.mesh != null and visual.mesh.get_surface_count() > 0:
			visible_meshes += 1
		var body: Node = chunk.get_child(1) if chunk.get_child_count() > 1 else null
		if body is StaticBody3D and body.get_child_count() > 0:
			var shape := body.get_child(0) as CollisionShape3D
			if shape != null and shape.shape != null:
				collision_chunks += 1
	if visible_meshes < 20:
		_fail("Generated chunks do not contain visible terrain meshes.")
		return
	if collision_chunks < 20:
		_fail("Generated terrain is missing chunk-level collision.")
		return
	for action in ["move_forward","move_back","move_left","move_right","jump","sprint"]:
		if not InputMap.has_action(action):
			_fail("Missing player input mapping: " + action)
			return
	print("BLOCK SURVIVAL SMOKE TEST PASSED: player, camera, seeded terrain, visible chunk meshes, collision, and controls.")
	quit(0)

func _fail(message: String) -> void:
	push_error("BLOCK SURVIVAL SMOKE TEST FAILED: " + message)
	quit(1)
