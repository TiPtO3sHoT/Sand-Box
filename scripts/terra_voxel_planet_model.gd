extends RefCounted
class_name TerraVoxelPlanetModel
## Deterministic planet-local density and geology sampler.
## This is a data foundation only; it does not yet generate meshes or collision.

const FACE_POS_X := 0
const FACE_NEG_X := 1
const FACE_POS_Y := 2
const FACE_NEG_Y := 3
const FACE_POS_Z := 4
const FACE_NEG_Z := 5

const MATERIAL_AIR := "air"
const MATERIAL_SOIL := "soil"
const MATERIAL_STONE := "stone"
const MATERIAL_IRON := "iron_ore"
const MATERIAL_COPPER := "copper_ore"
const MATERIAL_CRYSTAL := "crystal"
const MATERIAL_DEEP_ROCK := "deep_rock"

var planet_seed: int = 1
var planet_radius: float = 6000.0
var terrain_amplitude: float = 85.0
var max_cave_depth: float = 1800.0
var cave_threshold: float = 0.52

var _surface_noise := FastNoiseLite.new()
var _cave_noise := FastNoiseLite.new()
var _geology_noise := FastNoiseLite.new()

func configure(seed_value: int, radius: float = 6000.0) -> void:
	planet_seed = seed_value
	planet_radius = maxf(100.0, radius)
	_surface_noise.seed = planet_seed + 1103
	_surface_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_surface_noise.frequency = 0.00042
	_surface_noise.fractal_octaves = 4
	_surface_noise.fractal_gain = 0.48
	_cave_noise.seed = planet_seed + 2207
	_cave_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_cave_noise.frequency = 0.012
	_cave_noise.fractal_octaves = 3
	_cave_noise.fractal_gain = 0.52
	_geology_noise.seed = planet_seed + 3301
	_geology_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_geology_noise.frequency = 0.0045
	_geology_noise.fractal_octaves = 2

func cube_face_to_direction(face: int, u: float, v: float) -> Vector3:
	# Each face uses the same cube-space edge coordinates. Normalization makes
	# shared edge/corner samples identical when adjacent faces use matching axes.
	var cube_point := Vector3.ZERO
	match face:
		FACE_POS_X:
			cube_point = Vector3(1.0, v, -u)
		FACE_NEG_X:
			cube_point = Vector3(-1.0, v, u)
		FACE_POS_Y:
			cube_point = Vector3(u, 1.0, -v)
		FACE_NEG_Y:
			cube_point = Vector3(u, -1.0, v)
		FACE_POS_Z:
			cube_point = Vector3(u, v, 1.0)
		FACE_NEG_Z:
			cube_point = Vector3(-u, v, -1.0)
		_:
			return Vector3.ZERO
	return cube_point.normalized()

func surface_radius(direction: Vector3) -> float:
	if direction.length_squared() < 0.000001:
		return planet_radius
	var unit_direction := direction.normalized()
	var broad := _surface_noise.get_noise_3d(unit_direction.x * planet_radius, unit_direction.y * planet_radius, unit_direction.z * planet_radius)
	return planet_radius + broad * terrain_amplitude

func sample_density(planet_position: Vector3) -> float:
	var distance := planet_position.length()
	if distance < 0.000001:
		return planet_radius
	var direction := planet_position / distance
	var shell_density := surface_radius(direction) - distance
	var depth := planet_radius - distance
	if shell_density <= 0.0 or depth <= 0.0 or depth > max_cave_depth:
		return shell_density
	var cave_value := _cave_noise.get_noise_3d(planet_position.x, planet_position.y, planet_position.z)
	if cave_value > cave_threshold:
		# Negative values represent empty space. A continuous scalar field
		# creates an excavatable cave volume rather than a surface decal.
		return minf(shell_density, (cave_threshold - cave_value) * 24.0)
	return shell_density

func sample_material(planet_position: Vector3) -> String:
	var density := sample_density(planet_position)
	if density <= 0.0:
		return MATERIAL_AIR
	var distance := planet_position.length()
	var depth := maxf(0.0, planet_radius - distance)
	if depth < 5.0:
		return MATERIAL_SOIL
	if depth > 1400.0:
		return MATERIAL_DEEP_ROCK
	var ore_value := _geology_noise.get_noise_3d(planet_position.x, planet_position.y, planet_position.z)
	if ore_value > 0.68 and depth > 180.0:
		return MATERIAL_CRYSTAL
	if ore_value > 0.38 and depth > 70.0:
		return MATERIAL_IRON
	if ore_value < -0.42 and depth > 45.0:
		return MATERIAL_COPPER
	return MATERIAL_STONE

func sample(planet_position: Vector3) -> Dictionary:
	var density := sample_density(planet_position)
	var distance := planet_position.length()
	return {
		"density": density,
		"solid": density > 0.0,
		"material": sample_material(planet_position),
		"depth": maxf(0.0, planet_radius - distance)
	}
