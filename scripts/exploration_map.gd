extends Control
## Lightweight live local-area map. North is up; the player remains centered.

var world: Node3D
var player: Node3D
var markers: Array = []
var resource_markers: Array = []
var landmark_markers: Array = []
var explored: Dictionary = {}
var main_node: Node
var refresh_elapsed := 0.0
const GRID_CELLS := 31
const METERS_PER_CELL := 5.0
const MAP_RADIUS := GRID_CELLS * METERS_PER_CELL * 0.5

func configure(world_node: Node3D, player_node: Node3D, saved_markers: Array = [], explored_cells: Array = [], owner_node: Node = null) -> void:
	world = world_node
	main_node = owner_node
	player = player_node
	markers = saved_markers.duplicate(true)
	set_explored_cells(explored_cells)
	queue_redraw()

func set_markers(saved_markers: Array) -> void:
	markers = saved_markers.duplicate(true)
	queue_redraw()

func set_resource_markers(saved_resources: Array) -> void:
	resource_markers = saved_resources.duplicate(true)
	queue_redraw()

func set_landmark_markers(saved_landmarks: Array) -> void:
	landmark_markers = saved_landmarks.duplicate(true)
	queue_redraw()

func set_explored_cells(cells: Array) -> void:
	explored.clear()
	for cell_key in cells:
		explored[String(cell_key)] = true
	queue_redraw()

func _process(delta: float) -> void:
	refresh_elapsed += delta
	if refresh_elapsed >= 0.75:
		refresh_elapsed = 0.0
		queue_redraw()

func _draw() -> void:
	if is_instance_valid(main_node):
		explored.clear()
		for cell_key in main_node.call("get_explored_cells"):
			explored[String(cell_key)] = true
		resource_markers = main_node.call("get_discovered_resources")
		landmark_markers = main_node.call("get_discovered_landmarks")
	var side := minf(size.x, size.y)
	if side <= 0.0 or not is_instance_valid(world) or not is_instance_valid(player):
		return
	var origin := Vector2((size.x - side) * 0.5, (size.y - side) * 0.5)
	var cell_size := side / float(GRID_CELLS)
	var center_x := player.global_position.x
	var center_z := player.global_position.z
	for grid_z in range(GRID_CELLS):
		for grid_x in range(GRID_CELLS):
			var sample_x := center_x + (float(grid_x) - float(GRID_CELLS) * 0.5) * METERS_PER_CELL
			var sample_z := center_z + (float(grid_z) - float(GRID_CELLS) * 0.5) * METERS_PER_CELL
			var elevation := float(world.call("get_height_at", sample_x, sample_z))
			var color := _terrain_color(sample_x, sample_z, elevation)
			var discovery_key := "%d:%d" % [floori(sample_x / 16.0), floori(sample_z / 16.0)]
			if not explored.has(discovery_key):
				color = Color(0.025, 0.035, 0.04)
			draw_rect(Rect2(origin.x + float(grid_x) * cell_size, origin.y + float(grid_z) * cell_size, cell_size + 0.5, cell_size + 0.5), color)
	draw_rect(Rect2(origin, Vector2(side, side)), Color(0.78, 0.84, 0.78), false, 2.0)
	var center := origin + Vector2(side * 0.5, side * 0.5)
	var forward := -player.global_transform.basis.z
	var heading := Vector2(forward.x, forward.z).normalized()
	draw_line(center, center + heading * (cell_size * 2.2), Color(1.0, 0.92, 0.55), 3.0)
	for marker_index in range(markers.size()):
		var marker: Dictionary = markers[marker_index]
		var offset_x := (float(marker.get("x", center_x)) - center_x) / METERS_PER_CELL * cell_size
		var offset_z := (float(marker.get("z", center_z)) - center_z) / METERS_PER_CELL * cell_size
		var marker_point := center + Vector2(offset_x, offset_z)
		if marker_point.x < origin.x or marker_point.x > origin.x + side or marker_point.y < origin.y or marker_point.y > origin.y + side:
			continue
		draw_circle(marker_point, cell_size * 0.85, Color(1.0, 0.68, 0.22))
		draw_string(ThemeDB.fallback_font, marker_point + Vector2(5.0, -5.0), str(marker_index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.08, 0.08, 0.08))
	for resource in resource_markers:
		if not resource is Dictionary:
			continue
		var resource_x := float(resource.get("x", center_x))
		var resource_z := float(resource.get("z", center_z))
		var resource_offset := Vector2(resource_x - center_x, resource_z - center_z) / METERS_PER_CELL * cell_size
		var resource_point := center + resource_offset
		if resource_point.x < origin.x or resource_point.x > origin.x + side or resource_point.y < origin.y or resource_point.y > origin.y + side:
			continue
		var resource_type := String(resource.get("type", "resource"))
		var resource_color := _resource_color(resource_type)
		draw_circle(resource_point, cell_size * 0.78, resource_color)
		draw_arc(resource_point, cell_size * 0.9, 0.0, TAU, 16, Color(0.04, 0.06, 0.05), 1.2)
	for landmark in landmark_markers:
		if not landmark is Dictionary:
			continue
		var landmark_x := float(landmark.get("x", center_x))
		var landmark_z := float(landmark.get("z", center_z))
		var discovery_key := "%d:%d" % [floori(landmark_x / 16.0), floori(landmark_z / 16.0)]
		if not explored.has(discovery_key):
			continue
		var landmark_offset := Vector2(landmark_x - center_x, landmark_z - center_z) / METERS_PER_CELL * cell_size
		var landmark_point := center + landmark_offset
		if landmark_point.x < origin.x or landmark_point.x > origin.x + side or landmark_point.y < origin.y or landmark_point.y > origin.y + side:
			continue
		draw_circle(landmark_point, cell_size * 1.05, Color(0.95, 0.78, 0.35))
		draw_string(ThemeDB.fallback_font, landmark_point + Vector2(-4.0, 5.0), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.10, 0.08, 0.03))
	var nearest: Dictionary = {}
	if is_instance_valid(main_node):
		nearest = main_node.call("get_nearest_waypoint")
	if not nearest.is_empty():
		var dx := float(nearest.get("x", center_x)) - center_x
		var dz := float(nearest.get("z", center_z)) - center_z
		var target_offset := Vector2(dx, dz) / METERS_PER_CELL * cell_size
		var target_direction := target_offset.normalized()
		var max_radius := side * 0.43
		var target_point := center + target_offset
		if target_offset.length() > max_radius:
			target_point = center + target_direction * max_radius
		draw_line(center, target_point, Color(1.0, 0.78, 0.24), 2.5)
		draw_circle(target_point, cell_size * 1.0, Color(1.0, 0.72, 0.18))
		var nav_text := "NEAREST: %s  •  %.0f m  •  %s %.0f°" % [
			String(nearest.get("name", "Waypoint")),
			float(nearest.get("distance", 0.0)),
			String(nearest.get("direction", "N")),
			float(nearest.get("bearing", 0.0))
		]
		draw_rect(Rect2(origin + Vector2(4.0, 24.0), Vector2(side - 8.0, 24.0)), Color(0.015, 0.025, 0.025, 0.82))
		draw_string(ThemeDB.fallback_font, origin + Vector2(9.0, 41.0), nav_text, HORIZONTAL_ALIGNMENT_LEFT, side - 18.0, 12, Color(1.0, 0.92, 0.67))
	draw_circle(center, cell_size * 0.72, Color(0.95, 0.95, 0.86))
	draw_arc(center, cell_size * 0.95, 0.0, TAU, 24, Color(0.08, 0.12, 0.1), 2.0)
	draw_string(ThemeDB.fallback_font, origin + Vector2(8.0, 18.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.97, 0.9))
	draw_string(ThemeDB.fallback_font, origin + Vector2(8.0, side - 10.0), "X %.1f m   Z %.1f m" % [center_x, center_z], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.98, 0.98, 0.92))

func _resource_color(resource_type: String) -> Color:
	match resource_type:
		"wood":
			return Color(0.48, 0.82, 0.32)
		"sand", "clay":
			return Color(0.82, 0.68, 0.38)
		"crystal":
			return Color(0.35, 0.86, 1.0)
		"ancient_artifact", "relic_compass", "relic_urn", "relic_tablet":
			return Color(1.0, 0.78, 0.22)
		"gold_ore":
			return Color(1.0, 0.78, 0.18)
		"iron_ore":
			return Color(0.75, 0.48, 0.36)
		"coal":
			return Color(0.55, 0.58, 0.62)
		_:
			return Color(0.78, 0.78, 0.72)

func _terrain_color(world_x: float, world_z: float, elevation: float) -> Color:
	var river_x := float(world.call("get_river_center_x", world_z))
	if absf(world_x - river_x) < 7.5:
		return Color(0.16, 0.38, 0.54)
	if elevation <= -1.7:
		return Color(0.18, 0.43, 0.59)
	if elevation < 0.8:
		return Color(0.68, 0.61, 0.42)
	if elevation > 11.0:
		return Color(0.72, 0.75, 0.73)
	if elevation > 6.5:
		return Color(0.42, 0.43, 0.36)
	if elevation > 2.5:
		return Color(0.36, 0.48, 0.34)
	return Color(0.43, 0.53, 0.34)
