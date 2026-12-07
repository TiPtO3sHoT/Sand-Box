extends RefCounted
class_name TerraVoxelMesher
## Marching-tetrahedra surface extraction for editable density chunks.
## Produces flat-shaded, geology-colored local-space triangles.

const CORNER_OFFSETS := [
	Vector3i(0, 0, 0), Vector3i(1, 0, 0),
	Vector3i(1, 1, 0), Vector3i(0, 1, 0),
	Vector3i(0, 0, 1), Vector3i(1, 0, 1),
	Vector3i(1, 1, 1), Vector3i(0, 1, 1)
]
const TETRAHEDRA := [
	[0, 5, 1, 6], [0, 1, 2, 6], [0, 2, 3, 6],
	[0, 3, 7, 6], [0, 7, 4, 6], [0, 4, 5, 6]
]

func build_mesh(chunk: RefCounted) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if chunk == null or not bool(chunk.call("is_configured")):
		return mesh
	var cells := int(chunk.get("chunk_size"))
	var origin: Vector3 = chunk.call("get_origin")
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for z in range(1, cells + 1):
		for y in range(1, cells + 1):
			for x in range(1, cells + 1):
				var corner_positions: Array[Vector3] = []
				var corner_densities: Array[float] = []
				var corner_materials: Array[String] = []
				for offset in CORNER_OFFSETS:
					var sample := Vector3i(x + offset.x, y + offset.y, z + offset.z)
					corner_positions.append(Vector3(chunk.call("sample_position", sample)) - origin)
					corner_densities.append(float(chunk.call("get_density", sample)))
					corner_materials.append(String(chunk.call("get_material", sample)))
				for tetra in TETRAHEDRA:
					_polygonize_tetra(tetra, corner_positions, corner_densities, corner_materials, vertices, normals, colors)
	if vertices.is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _polygonize_tetra(tetra: Array, positions: Array[Vector3], densities: Array[float], materials: Array[String], vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray) -> void:
	var inside: Array[int] = []
	var outside: Array[int] = []
	var solid_center := Vector3.ZERO
	var empty_center := Vector3.ZERO
	var surface_material := "stone"
	var material_found := false
	for corner_value in tetra:
		var corner := int(corner_value)
		if densities[corner] > 0.0:
			inside.append(corner)
			solid_center += positions[corner]
			if not material_found and materials[corner] != "air":
				surface_material = materials[corner]
				material_found = true
		else:
			outside.append(corner)
			empty_center += positions[corner]
	if inside.is_empty() or outside.is_empty():
		return
	solid_center /= float(inside.size())
	empty_center /= float(outside.size())
	var surface_color := _material_color(surface_material)
	var outward_hint := empty_center - solid_center
	if inside.size() == 1:
		var a := _interpolate(inside[0], outside[0], positions, densities)
		var b := _interpolate(inside[0], outside[1], positions, densities)
		var c := _interpolate(inside[0], outside[2], positions, densities)
		_emit_triangle(a, b, c, outward_hint, surface_color, vertices, normals, colors)
	elif inside.size() == 3:
		var a := _interpolate(outside[0], inside[0], positions, densities)
		var b := _interpolate(outside[0], inside[1], positions, densities)
		var c := _interpolate(outside[0], inside[2], positions, densities)
		_emit_triangle(a, b, c, outward_hint, surface_color, vertices, normals, colors)
	else:
		var a := _interpolate(inside[0], outside[0], positions, densities)
		var b := _interpolate(inside[0], outside[1], positions, densities)
		var c := _interpolate(inside[1], outside[0], positions, densities)
		var d := _interpolate(inside[1], outside[1], positions, densities)
		_emit_triangle(a, b, c, outward_hint, surface_color, vertices, normals, colors)
		_emit_triangle(b, d, c, outward_hint, surface_color, vertices, normals, colors)

func _interpolate(a_index: int, b_index: int, positions: Array[Vector3], densities: Array[float]) -> Vector3:
	var a_density := densities[a_index]
	var b_density := densities[b_index]
	var denominator := a_density - b_density
	var weight := 0.5 if is_zero_approx(denominator) else clampf(a_density / denominator, 0.0, 1.0)
	return positions[a_index].lerp(positions[b_index], weight)

func _emit_triangle(a: Vector3, b: Vector3, c: Vector3, outward_hint: Vector3, surface_color: Color, vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray) -> void:
	var face_normal := (b - a).cross(c - a)
	if face_normal.length_squared() < 0.0000001:
		return
	if face_normal.dot(outward_hint) < 0.0:
		var swap := b
		b = c
		c = swap
		face_normal = -face_normal
	face_normal = face_normal.normalized()
	# Clockwise triangle order is required by Godot's static concave collision.
	# Explicit normals remain outward; the material is double-sided for rendering.
	vertices.append(a)
	vertices.append(c)
	vertices.append(b)
	normals.append(face_normal)
	normals.append(face_normal)
	normals.append(face_normal)
	colors.append(surface_color)
	colors.append(surface_color)
	colors.append(surface_color)

func _material_color(material_name: String) -> Color:
	match material_name:
		"soil":
			return Color(0.31, 0.23, 0.16)
		"iron_ore":
			return Color(0.48, 0.27, 0.19)
		"copper_ore":
			return Color(0.20, 0.39, 0.34)
		"crystal":
			return Color(0.24, 0.50, 0.65)
		"deep_rock":
			return Color(0.12, 0.15, 0.19)
		_:
			return Color(0.34, 0.37, 0.39)
