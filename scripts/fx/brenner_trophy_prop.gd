extends Node3D
## Small equipment details, fitted at the anchor named by brenner_trophies.gd.

@export var trophy_id: StringName
const IRON := Color("595a53")
const BRASS := Color("89754f")
const ROPE := Color("86745b")
const RED := Color("783c39")


func _ready() -> void:
	match trophy_id:
		&"quays": # brass whistle at the throat
			_cylinder(Vector3(0, 0.02, 0.40), 0.025, 0.11, BRASS)
			_box(Vector3(0.015, 0.12, 0.015), Vector3(0, 0.12, 0.39), ROPE)
		&"saltmarket": # two stamped lead salt tags
			for x in [0.24, 0.30]:
				_box(Vector3(0.045, 0.10, 0.018), Vector3(x, 0.0, 0.36), IRON)
		&"tanners_row": # braided shoulder-knot nailed to shield
			_ring(Vector3(0.0, 0.18, 0.15), 0.075, ROPE)
		&"shambles": # butcher's hook, hung from a leather belt loop
			# The loop bridges the hook to the belt without moving it into the plate skirt.
			var loop := _box(Vector3(0.19, 0.035, 0.035), Vector3(-0.245, 0.075, 0.39), ROPE)
			loop.name = "SornBeltLoop"
			loop.rotation.z = 0.12
			_box(Vector3(0.035, 0.18, 0.025), Vector3(-0.32, -0.025, 0.39), IRON)
			var hook := _box(Vector3(0.14, 0.035, 0.025), Vector3(-0.27, -0.13, 0.39), IRON)
			hook.rotation.z = 0.35
			_box(Vector3(0.035, 0.09, 0.025), Vector3(-0.21, -0.085, 0.39), IRON)
		&"weavers_steps": # red officer's cord on sword arm
			_ring(Vector3(-0.12, 0, 0), 0.12, RED, Vector3(0, 0, PI * 0.5))
		&"candle_lane":
			_cylinder(Vector3(-0.18, -0.16, 0.15), 0.07, 0.035, RED, Vector3(PI * 0.5, 0, 0))
		&"goldsmiths_walk":
			_ring(Vector3(0.09, 0.17, 0.42), 0.045, BRASS)
		&"bourse":
			_box(Vector3(0.095, 0.075, 0.025), Vector3(-0.17, 0.0, 0.36), Color("716653"))
		&"lindenhall": # snapped plume on shield rim
			var feather := _box(Vector3(0.08, 0.30, 0.025), Vector3(0.37, 0.30, 0.22), Color("272a2b"))
			feather.rotation.z = -0.35
		&"outer_ward":
			_ring(Vector3(0.0, 0.24, 0.0), 0.23, IRON, Vector3.ZERO)
		&"keep": # Haldt's broken black pommel, nailed low on the shield
			_cylinder(Vector3(0.17, -0.16, 0.15), 0.075, 0.032, Color("303334"), Vector3(PI * 0.5, 0, 0))
			var break_mark := _box(Vector3(0.018, 0.12, 0.012), Vector3(0.17, -0.16, 0.174), IRON)
			break_mark.rotation.z = -0.45
			_cylinder(Vector3(0.17, -0.16, 0.184), 0.012, 0.012, BRASS, Vector3(PI * 0.5, 0, 0))
		&"treasury":
			_ring(Vector3(0.34, -0.06, 0.38), 0.065, IRON)
			for x in [0.29, 0.35, 0.41]:
				_box(Vector3(0.025, 0.13, 0.025), Vector3(x, -0.14, 0.39), IRON)


func _material(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	return material


func _box(size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material(colour)
	part.position = at
	add_child(part)
	return part


func _cylinder(at: Vector3, radius: float, height: float, colour: Color, turn := Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material(colour)
	part.position = at
	part.rotation = turn
	add_child(part)


func _ring(at: Vector3, radius: float, colour: Color, turn := Vector3(PI * 0.5, 0, 0)) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.65
	mesh.outer_radius = radius
	mesh.rings = 8
	mesh.ring_segments = 6
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material(colour)
	part.position = at
	part.rotation = turn
	add_child(part)
