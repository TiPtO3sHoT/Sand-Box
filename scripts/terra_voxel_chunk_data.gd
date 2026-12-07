extends RefCounted
class_name TerraVoxelChunkData
## CPU-side voxel samples for one Cartesian planet-local chunk.
## Render meshing, collision generation, and streaming are intentionally separate systems.

const MATERIAL_IDS := {
	"air": 0,
	"soil": 1,
	"stone": 2,
	"iron_ore": 3,
	"copper_ore": 4,
	"crystal": 5,
	"deep_rock": 6
}
const MATERIAL_NAMES := ["air", "soil", "stone", "iron_ore", "copper_ore", "crystal", "deep_rock"]
const MAX_RESTORED_EDITS := 12000
const MAX_ABS_DENSITY := 1000000.0

var chunk_coordinate := Vector3i.ZERO
var chunk_size: int = 16
var cell_size: float = 1.0
var sample_count: int = 19
var densities := PackedFloat32Array()
var material_ids := PackedByteArray()
var _edits: Dictionary = {}
var _configured := false

func configure(model: RefCounted, coordinate: Vector3i, cells: int = 16, voxel_size: float = 1.0) -> bool:
	if model == null or cells < 2 or cells > 32 or voxel_size <= 0.0:
		return false
	chunk_coordinate = coordinate
	chunk_size = cells
	cell_size = voxel_size
	sample_count = chunk_size + 3
	var total := sample_count * sample_count * sample_count
	densities.resize(total)
	material_ids.resize(total)
	_edits.clear()
	var origin := Vector3(
		float(chunk_coordinate.x * chunk_size) * cell_size,
		float(chunk_coordinate.y * chunk_size) * cell_size,
		float(chunk_coordinate.z * chunk_size) * cell_size
	)
	for z in range(sample_count):
		for y in range(sample_count):
			for x in range(sample_count):
				var local_position := Vector3(float(x - 1), float(y - 1), float(z - 1)) * cell_size
				var planet_position := origin + local_position
				var index := _index(x, y, z)
				var density := float(model.call("sample_density", planet_position))
				densities[index] = density
				material_ids[index] = _material_id(String(model.call("sample_material", planet_position))) if density > 0.0 else 0
	_configured = true
	return true

func is_configured() -> bool:
	return _configured

func get_origin() -> Vector3:
	return Vector3(
		float(chunk_coordinate.x * chunk_size) * cell_size,
		float(chunk_coordinate.y * chunk_size) * cell_size,
		float(chunk_coordinate.z * chunk_size) * cell_size
	)

func _index(x: int, y: int, z: int) -> int:
	return x + sample_count * (y + sample_count * z)

func _is_valid_sample(sample: Vector3i) -> bool:
	return sample.x >= 0 and sample.y >= 0 and sample.z >= 0 and sample.x < sample_count and sample.y < sample_count and sample.z < sample_count

func get_density(sample: Vector3i) -> float:
	if not _configured or not _is_valid_sample(sample):
		return -MAX_ABS_DENSITY
	return float(densities[_index(sample.x, sample.y, sample.z)])

func get_material(sample: Vector3i) -> String:
	if not _configured or not _is_valid_sample(sample):
		return "air"
	var material_id := int(material_ids[_index(sample.x, sample.y, sample.z)])
	return MATERIAL_NAMES[material_id] if material_id >= 0 and material_id < MATERIAL_NAMES.size() else "air"

func sample_position(sample: Vector3i) -> Vector3:
	var origin := Vector3(
		float(chunk_coordinate.x * chunk_size) * cell_size,
		float(chunk_coordinate.y * chunk_size) * cell_size,
		float(chunk_coordinate.z * chunk_size) * cell_size
	)
	return origin + Vector3(float(sample.x - 1), float(sample.y - 1), float(sample.z - 1)) * cell_size

func apply_sphere_edit(center: Vector3, radius: float, operation: String, material_name: String = "stone") -> int:
	if not _configured or radius <= 0.0 or radius > float(chunk_size) * cell_size * 4.0:
		return 0
	if operation != "remove" and operation != "add":
		return 0
	var material_id := _material_id(material_name)
	if operation == "add" and material_id == 0:
		return 0
	var changed := 0
	for z in range(sample_count):
		for y in range(sample_count):
			for x in range(sample_count):
				var sample := Vector3i(x, y, z)
				var distance := sample_position(sample).distance_to(center)
				if distance > radius:
					continue
				var index := _index(x, y, z)
				var old_density := float(densities[index])
				var brush_density := distance - radius if operation == "remove" else radius - distance
				var new_density := minf(old_density, brush_density) if operation == "remove" else maxf(old_density, brush_density)
				if is_equal_approx(old_density, new_density) and (operation != "add" or int(material_ids[index]) == material_id):
					continue
				densities[index] = new_density
				material_ids[index] = 0 if new_density <= 0.0 else (material_id if operation == "add" else material_ids[index])
				_edits[index] = {"density": new_density, "material_id": int(material_ids[index])}
				changed += 1
	return changed

func get_edit_save_data() -> Array:
	var indices: Array = _edits.keys()
	indices.sort()
	var result: Array = []
	for index_value in indices:
		var index := int(index_value)
		var edit: Dictionary = _edits[index]
		result.append({
			"index": index,
			"density": float(edit.get("density", 0.0)),
			"material_id": int(edit.get("material_id", 0))
		})
	return result

func restore_edit_save_data(entries: Array) -> bool:
	if not _configured or entries.size() > MAX_RESTORED_EDITS:
		return false
	var restored: Dictionary = {}
	for entry in entries:
		if not entry is Dictionary:
			return false
		var index := int(entry.get("index", -1))
		var density := float(entry.get("density", 0.0))
		var material_id := int(entry.get("material_id", -1))
		if index < 0 or index >= densities.size():
			return false
		if not is_finite(density) or absf(density) > MAX_ABS_DENSITY:
			return false
		if material_id < 0 or material_id >= MATERIAL_NAMES.size():
			return false
		restored[index] = {"density": density, "material_id": material_id}
	for index_value in restored.keys():
		var index := int(index_value)
		var edit: Dictionary = restored[index]
		densities[index] = float(edit.density)
		material_ids[index] = int(edit.material_id)
	_edits = restored
	return true

func _material_id(material_name: String) -> int:
	return int(MATERIAL_IDS.get(material_name, 0))
