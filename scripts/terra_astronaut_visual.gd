extends Node3D
## Low-poly EVA suit assembled from mobile-friendly primitives.

var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var suit_time := 0.0
var walk_blend := 0.0

const SUIT := Color(0.76, 0.82, 0.86)
const SHADE := Color(0.22, 0.31, 0.39)
const ACCENT := Color(0.12, 0.72, 0.78)
const VISOR := Color(0.025, 0.10, 0.16)

func _ready() -> void:
	_capsule(self, "PressureSuitTorso", 0.32, 1.0, Vector3(0, 1.02, 0), SUIT)
	_sphere(self, "Helmet", Vector3(0, 1.78, 0), Vector3(0.68, 0.68, 0.68), SUIT)
	_sphere(self, "Visor", Vector3(0, 1.79, -0.285), Vector3(0.49, 0.39, 0.13), VISOR)
	_sphere(self, "VisorGlint", Vector3(-0.105, 1.91, -0.35), Vector3(0.07, 0.035, 0.018), Color(0.45, 0.86, 0.96))
	_box(self, "HelmetComms", Vector3(0.12, 0.16, 0.12), Vector3(0.34, 1.77, 0), ACCENT)
	_box(self, "LifeSupportPack", Vector3(0.48, 0.72, 0.25), Vector3(0, 1.12, 0.29), SHADE)
	_box(self, "PackTop", Vector3(0.34, 0.12, 0.28), Vector3(0, 1.53, 0.29), ACCENT)
	_box(self, "ChestControl", Vector3(0.34, 0.25, 0.08), Vector3(0, 1.18, -0.305), SHADE)
	_box(self, "ChestDisplay", Vector3(0.18, 0.075, 0.025), Vector3(0, 1.20, -0.352), ACCENT)
	_box(self, "WaistSeal", Vector3(0.57, 0.17, 0.42), Vector3(0, 0.58, 0), SHADE)
	left_arm = _make_limb("LeftArm", Vector3(-0.43, 1.34, 0), true)
	right_arm = _make_limb("RightArm", Vector3(0.43, 1.34, 0), true)
	left_leg = _make_limb("LeftLeg", Vector3(-0.19, 0.52, 0), false)
	right_leg = _make_limb("RightLeg", Vector3(0.19, 0.52, 0), false)
	_sphere(self, "LeftShoulderMark", Vector3(-0.43, 1.38, -0.03), Vector3(0.24, 0.23, 0.25), ACCENT)
	_sphere(self, "RightShoulderMark", Vector3(0.43, 1.38, -0.03), Vector3(0.24, 0.23, 0.25), ACCENT)

func _mat(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.12 if tint == ACCENT else 0.06
	material.roughness = 0.7
	return material

func _part(parent: Node3D, node_name: String, mesh: PrimitiveMesh, at: Vector3, tint: Color, dimensions: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = at
	instance.scale = dimensions
	instance.material_override = _mat(tint)
	parent.add_child(instance)
	return instance

func _capsule(parent: Node3D, node_name: String, radius: float, height: float, at: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 3
	return _part(parent, node_name, mesh, at, tint)

func _sphere(parent: Node3D, node_name: String, at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return _part(parent, node_name, mesh, at, tint, dimensions)

func _box(parent: Node3D, node_name: String, dimensions: Vector3, at: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _part(parent, node_name, mesh, at, tint)

func _make_limb(limb_name: String, at: Vector3, arm: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = limb_name
	pivot.position = at
	add_child(pivot)
	if arm:
		_capsule(pivot, "Upper", 0.145, 0.53, Vector3(0, -0.25, 0), SUIT)
		_sphere(pivot, "Joint", Vector3(0, -0.51, 0), Vector3(0.27, 0.24, 0.27), SHADE)
		_capsule(pivot, "Forearm", 0.13, 0.48, Vector3(0, -0.76, 0), SUIT)
		_sphere(pivot, "Glove", Vector3(0, -1.0, -0.015), Vector3(0.23, 0.22, 0.23), SHADE)
	else:
		_capsule(pivot, "Thigh", 0.18, 0.56, Vector3(0, -0.27, 0), SUIT)
		_sphere(pivot, "Knee", Vector3(0, -0.53, -0.015), Vector3(0.29, 0.24, 0.29), SHADE)
		_capsule(pivot, "Shin", 0.145, 0.48, Vector3(0, -0.77, 0), SUIT)
		_box(pivot, "Boot", Vector3(0.31, 0.19, 0.43), Vector3(0, -1.0, -0.075), SHADE)
	return pivot

func _process(delta: float) -> void:
	suit_time += delta
	var body := get_parent() as CharacterBody3D
	if body == null:
		return
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	walk_blend = move_toward(walk_blend, 1.0 if speed > 0.35 else 0.0, delta * 4.0)
	var stride := sin(suit_time * 8.5) * 0.48 * walk_blend
	left_leg.rotation.x = stride
	right_leg.rotation.x = -stride
	left_arm.rotation.x = -stride * 0.72
	right_arm.rotation.x = stride * 0.72
	position.y = sin(suit_time * 17.0) * 0.018 * walk_blend
