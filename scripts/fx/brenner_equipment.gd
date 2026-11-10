extends RefCounted
## Equipment fitted to the existing animated Knight rig; no gameplay shapes are changed.

const IRON := Color("666a65")
const LEATHER := Color("4b3730")
const RED := Color("633632")
const WOOD := Color("63503b")
static var _blades := {}


static func blade(sword: MeshInstance3D, tier: int) -> void:
	if not sword.has_meta("brenner_original_blade"):
		sword.set_meta("brenner_original_blade", sword.mesh)
	var original := sword.get_meta("brenner_original_blade") as ArrayMesh
	if original == null:
		return
	tier = clampi(tier, 0, 3)
	var key := [original, tier]
	if not _blades.has(key):
		var copy := ArrayMesh.new()
		for surface in original.get_surface_count():
			var arrays := original.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in vertices.size():
				var vertex := vertices[i]
				var blade_part := smoothstep(0.15, 0.45, vertex.y)
				var width: float = [0.84, 1.0, 0.95, 1.0 + 0.62 * smoothstep(0.35, 0.95, vertex.y)][tier]
				vertex.x *= lerpf(1.0, width, blade_part)
				vertices[i] = vertex
			arrays[Mesh.ARRAY_VERTEX] = vertices
			copy.add_surface_from_arrays(original.surface_get_primitive_type(surface), arrays)
			copy.surface_set_material(surface, original.surface_get_material(surface))
		_blades[key] = copy
	sword.mesh = _blades[key]


static func apply(instance: Node, tier: int) -> void:
	var skeleton := instance.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	# Trophy anchors follow the actual bones, including when a weapon or shield moves.
	for bone in ["spine", "upperarm.r", "wrist.r"]:
		_anchor(skeleton, bone)
	var wrist := _anchor(skeleton, "wrist.r")
	if wrist:
		var old_shackle := wrist.get_node_or_null("BrennerShackle")
		if old_shackle:
			old_shackle.free()
		if tier == 0:
			var shackle := Node3D.new()
			shackle.name = "BrennerShackle"
			wrist.add_child(shackle)
			_ring(shackle, 0.10, Vector3.ZERO, Vector3(0, 0, PI * 0.5))
			_ring(shackle, 0.065, Vector3(-0.09, -0.07, 0), Vector3(PI * 0.5, 0, 0))
	var chest := instance.find_child("chest", true, false) as Node3D
	if chest == null:
		return
	var old := chest.get_node_or_null("BrennerEquipment")
	if old:
		old.free()
	var parts := Node3D.new()
	parts.name = "BrennerEquipment"
	chest.add_child(parts)
	if tier >= 1:
		for side in [-1.0, 1.0]:
			if tier == 1 and side > 0.0:
				continue
			var shoulder := _pauldron(parts, Vector3(0.35 + tier * 0.09, 0.20 + tier * 0.03, 0.48), Vector3(side * 0.44, 0.17, 0))
			shoulder.rotation.z = -side * 0.24
			for i in tier:
				var spike := _spike(parts, 0.20 + 0.09 * tier, 0.07, Vector3(side * (0.54 + i * 0.075), 0.32, -0.12 + i * 0.11), IRON)
				spike.rotation.z = -side * 0.28
	if tier >= 2:
		_box(parts, Vector3(0.54, 0.08, 0.055), Vector3(0.0, -0.20, 0.37), RED)
		_apron(parts)
	if tier >= 3:
		for side in [-1.0, 1.0]:
			var plate := _box(parts, Vector3(0.20, 0.48, 0.08), Vector3(side * 0.30, -0.35, 0.34), IRON)
			plate.rotation.z = side * 0.12
		# A short length of rope across his collar, kept clear of the face.
		var rope := _box(parts, Vector3(0.46, 0.065, 0.07), Vector3(0.0, 0.25, 0.31), Color("81705a"))
		rope.rotation.z = -0.16
		_ring(parts, 0.085, Vector3(0.0, 0.11, 0.38), Vector3(PI * 0.5, 0, 0))
	_dress_shield(instance, tier)


static func _anchor(skeleton: Skeleton3D, bone: String) -> Node3D:
	var found := skeleton.find_child(bone.replace(".", "_"), true, false) as Node3D
	if found:
		return found
	if skeleton.find_bone(bone) < 0:
		return null
	var attachment := BoneAttachment3D.new()
	attachment.name = bone
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	return attachment


static func _dress_shield(instance: Node, tier: int) -> void:
	for shield_name in ["Round_Shield", "Badge_Shield"]:
		var shield := instance.find_child(shield_name, true, false) as MeshInstance3D
		if shield == null:
			continue
		var old := shield.get_node_or_null("BrennerShieldDetail")
		if old:
			old.free()
		var detail := Node3D.new()
		detail.name = "BrennerShieldDetail"
		shield.add_child(detail)
		if tier == 0 and shield_name == "Round_Shield":
			for x in [-0.25, 0.0, 0.25]:
				_box(detail, Vector3(0.24, 0.90, 0.08), Vector3(x, 0.0, 0.22), WOOD)
			_box(detail, Vector3(0.72, 0.08, 0.09), Vector3(0, 0.15, 0.27), IRON)
		elif tier >= 2:
			for x in [-0.27, 0.27]:
				var spike := _spike(detail, 0.16 + tier * 0.025, 0.05, Vector3(x, 0.18, 0.20), IRON)
				spike.rotation.x = PI * 0.5
			for y in [-0.25, 0.0, 0.25]:
				var edge := _spike(detail, 0.17 + tier * 0.035, 0.055, Vector3(0.43, y, 0.03), IRON)
				edge.rotation.z = -PI * 0.5


static func _material(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.95
	return material


static func _apron(parent: Node3D) -> void:
	# A tapered leather panel follows the body instead of a rectangular block.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-0.19, -0.22, 0.37), Vector3(0.19, -0.22, 0.37),
		Vector3(-0.25, -0.62, 0.35), Vector3(0.25, -0.62, 0.35)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 1, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := _material(LEATHER)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var part := MeshInstance3D.new()
	part.name = "LeatherApron"
	part.mesh = mesh
	part.material_override = material
	parent.add_child(part)


static func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material(colour)
	part.position = at
	parent.add_child(part)
	return part


static func _pauldron(parent: Node3D, size: Vector3, at: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.scale = size
	part.position = at
	part.material_override = _material(IRON)
	parent.add_child(part)
	return part


static func _spike(parent: Node3D, length: float, radius: float, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 5
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material(colour)
	part.position = at
	parent.add_child(part)
	return part


static func _ring(parent: Node3D, radius: float, at: Vector3, turn: Vector3) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.65
	mesh.outer_radius = radius
	mesh.rings = 8
	mesh.ring_segments = 6
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material(IRON)
	part.position = at
	part.rotation = turn
	parent.add_child(part)
