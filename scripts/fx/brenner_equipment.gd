extends RefCounted
## Equipment fitted to the existing animated Knight rig; no gameplay shapes are changed.

const IRON := Color("53534e")
const LEATHER := Color("655448")
const WOOD := Color("63503b")
const FITTED_SHADER := preload("res://shaders/brenner_fitted_armor.gdshader")
const CASTOFFS := preload("res://scripts/fx/brenner_castoffs.gd")
const LEATHERS := preload("res://scripts/fx/brenner_leathers.gd")
static var _blades := {}
static var _capes := {}


static func mantle(cape: MeshInstance3D, tier: int) -> void:
	if not cape.has_meta("brenner_original_mantle"):
		cape.set_meta("brenner_original_mantle", cape.mesh)
	var original := cape.get_meta("brenner_original_mantle") as ArrayMesh
	if original == null:
		return
	if tier < 2:
		cape.mesh = original
		return
	var key := [original, tier]
	if not _capes.has(key):
		var copy := ArrayMesh.new()
		for surface in original.get_surface_count():
			var arrays := original.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in vertices.size():
				var vertex := vertices[i]
				if vertex.y < -0.83:
					# Irregular notches along the existing hem, keeping all original skin weights.
					var edge := smoothstep(0.83, 1.08, -vertex.y)
					var notch := 0.5 + 0.5 * cos(vertex.x * 25.0 + 0.7)
					vertex.y += edge * notch * (0.15 if tier == 2 else 0.25)
				vertices[i] = vertex
			arrays[Mesh.ARRAY_VERTEX] = vertices
			copy.add_surface_from_arrays(original.surface_get_primitive_type(surface), arrays, [], {}, original.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			copy.surface_set_material(surface, original.surface_get_material(surface))
		_capes[key] = copy
	cape.mesh = _capes[key]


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


static func apply(instance: Node, tier: int, armor_id: StringName = &"jack", overlay: Material = null) -> void:
	LEATHERS.clear(instance)
	var skeleton := instance.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	# Trophy anchors follow the actual bones, including when a weapon or shield moves.
	for bone in ["spine", "upperarm.l", "upperarm.r", "wrist.r"]:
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
	if armor_id == &"leathers":
		for arm in ["upperarm.l", "upperarm.r"]:
			var old_shoulder := _anchor(skeleton, arm).get_node_or_null("BrennerShoulder")
			if old_shoulder: old_shoulder.free()
		LEATHERS.apply(instance, tier, overlay)
		# Light armour uses the plain round shield, never the plate line's spikes and badge.
		_dress_shield(instance, 1)
		return
	CASTOFFS.apply(instance, tier)
	if tier >= 2 and armor_id != &"leathers":
		_fitted_armor(parts, tier, overlay)
	# Later shoulder pieces follow their arms instead of hanging rigidly from the chest.
	for side in [-1.0, 1.0]:
		var bone_name := "upperarm.r" if side < 0.0 else "upperarm.l"
		var arm := _anchor(skeleton, bone_name)
		if arm == null:
			continue
		var old_shoulder := arm.get_node_or_null("BrennerShoulder")
		if old_shoulder:
			old_shoulder.free()
		if tier >= 2:
			var shoulder_root := Node3D.new()
			shoulder_root.name = "BrennerShoulder"
			arm.add_child(shoulder_root)
			var arm_rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone_name))
			var chest_rest := skeleton.get_bone_global_rest(skeleton.find_bone("chest"))
			shoulder_root.transform = arm_rest.affine_inverse() * chest_rest
			_late_shoulder(shoulder_root, side, tier)
	if tier >= 1:
		for side in [-1.0, 1.0]:
			if tier >= 2:
				continue
			if tier == 1 and side > 0.0:
				continue
			var shoulder := _pauldron(parts, Vector3(0.35 + tier * 0.09, 0.20 + tier * 0.03, 0.48), Vector3(side * 0.44, 0.17, 0))
			shoulder.rotation.z = -side * 0.24
			for i in tier:
				var spike := _spike(parts, 0.20 + 0.09 * tier, 0.07, Vector3(side * (0.54 + i * 0.075), 0.32, -0.12 + i * 0.11), IRON)
				spike.rotation.z = -side * 0.28
	if tier >= 3:
		_leather_skirt(parts)
		# A thin cord sits against the collar and terminates in the old noose loop.
		_cord(parts, Vector3(-0.19, 0.22, 0.29), Vector3(0.01, 0.10, 0.39))
		_cord(parts, Vector3(0.19, 0.22, 0.29), Vector3(0.01, 0.10, 0.39))
		_ring(parts, 0.055, Vector3(0.01, 0.045, 0.39), Vector3(PI * 0.5, 0, 0), Color("81705a"))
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


static func _fitted_armor(parent: Node3D, tier: int, overlay: Material) -> void:
	# Reuse the existing item meshes on the existing chest bone. The imported FBX contains
	# its own conversion transform; these dimensions fit the KayKit torso in all poses.
	var path := "res://assets/items/armor_metal.fbx" if tier == 2 else "res://assets/items/armor_metal2.fbx"
	var armor: Node3D = load(path).instantiate()
	armor.name = "BrennerFittedArmor"
	armor.scale = Vector3(0.55, 0.60, 1.15)
	armor.position = Vector3(0.0, -0.06, 0.13)
	var material := ShaderMaterial.new()
	material.shader = FITTED_SHADER
	material.set_shader_parameter("mail_look", tier == 2)
	for mesh: MeshInstance3D in armor.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
		mesh.material_overlay = overlay
	parent.add_child(armor)


static func _dress_shield(instance: Node, tier: int) -> void:
	for shield_name in ["Round_Shield", "Badge_Shield"]:
		var shield := instance.find_child(shield_name, true, false) as MeshInstance3D
		if shield == null:
			continue
		if shield_name == "Round_Shield":
			if not shield.has_meta("brenner_shield_rendering"):
				shield.set_meta("brenner_shield_rendering",[shield.layers,shield.cast_shadow,shield.gi_mode])
			var original: Array = shield.get_meta("brenner_shield_rendering")
			# Hide only the kit's circular geometry. The node remains the hand-slot and
			# trophy anchor, so its plank and trophy children keep their own visibility.
			shield.layers = 0 if tier==0 else original[0]
			shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if tier==0 else original[1]
			shield.gi_mode = GeometryInstance3D.GI_MODE_DISABLED if tier==0 else original[2]
		var old := shield.get_node_or_null("BrennerShieldDetail")
		if old:
			old.free()
		var detail := Node3D.new()
		detail.name = "BrennerShieldDetail"
		shield.add_child(detail)
		if tier == 0 and shield_name == "Round_Shield":
			door_plank(detail)
			for plank: MeshInstance3D in detail.find_children("*","MeshInstance3D",true,false):
				plank.material_overlay = shield.material_overlay
		elif tier >= 2:
			for x in [-0.27, 0.27]:
				var spike := _spike(detail, 0.16 + tier * 0.025, 0.05, Vector3(x, 0.18, 0.20), IRON)
				spike.rotation.x = PI * 0.5
			for y in [-0.25, 0.0, 0.25]:
				var edge := _spike(detail, 0.17 + tier * 0.035, 0.055, Vector3(0.43, y, 0.03), IRON)
				edge.rotation.z = -PI * 0.5
			if tier >= 3 and shield_name == "Badge_Shield":
				# A scratched gallows mark on the shield, kept separate from trophies.
				var chalk := Color("837b6d")
				_box(detail, Vector3(0.035, 0.40, 0.012), Vector3(-0.10, 0.03, 0.18), chalk)
				_box(detail, Vector3(0.22, 0.035, 0.012), Vector3(-0.005, 0.22, 0.18), chalk)
				_box(detail, Vector3(0.025, 0.11, 0.012), Vector3(0.09, 0.15, 0.18), chalk)


## The approved stage-zero boards, shared by the shield and the breakout pickup.
static func door_plank(parent: Node3D) -> void:
	for x in [-0.25, 0.0, 0.25]:
		_box(parent, Vector3(0.24, 0.90, 0.08), Vector3(x, 0.0, 0.22), WOOD)
	_box(parent, Vector3(0.72, 0.08, 0.09), Vector3(0, 0.15, 0.27), IRON)


static func _leather_skirt(parent: Node3D) -> void:
	# Two individually cut panels follow the belt and leave the legs readable.
	for side in [-1.0, 1.0]:
		var left := 0.035 if side > 0.0 else -0.27
		var right := 0.27 if side > 0.0 else -0.035
		var vertices := PackedVector3Array([
			Vector3(left, -0.26, 0.36), Vector3(right, -0.26, 0.36),
			Vector3(left - 0.02, -0.52, 0.34), Vector3((left + right) * 0.5, -0.58, 0.34),
			Vector3(right + 0.02, -0.53, 0.34)])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 3, 0, 3, 1, 1, 3, 4])
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var panel := MeshInstance3D.new()
		panel.mesh = mesh
		var material := _material(LEATHER)
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		panel.material_override = material
		parent.add_child(panel)


static func _material(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.95
	return material


static func _late_shoulder(parent: Node3D, side: float, tier: int) -> void:
	# The executioner's captured plate is deliberately mismatched and top-heavy.
	var large := tier == 3 and side < 0.0
	var shoulder := _pauldron(parent, Vector3(0.66 if large else 0.48 + 0.04 * (tier - 2), 0.24 if large else 0.18, 0.50 if large else 0.42), Vector3(side * 0.47, 0.18, 0))
	shoulder.rotation.z = -side * 0.22
	var rim := _pauldron(parent, Vector3(0.48 if large else 0.32, 0.12 if large else 0.09, 0.46 if large else 0.40), Vector3(side * 0.49, 0.10, 0))
	rim.rotation.z = -side * 0.22
	for i in (3 if large else 1):
		var spike := _spike(parent, 0.28 + 0.035 * i if large else 0.16, 0.055 if large else 0.04, Vector3(side * (0.51 + 0.05 * i), 0.31, -0.10 + i * 0.10), IRON)
		spike.rotation.z = -side * (0.20 + 0.08 * i)


static func _cord(parent: Node3D, from: Vector3, to: Vector3) -> void:
	var delta := to - from
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.014
	mesh.bottom_radius = 0.014
	mesh.height = delta.length()
	mesh.radial_segments = 6
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material(Color("81705a"))
	part.position = (from + to) * 0.5
	part.quaternion = Quaternion(Vector3.UP, delta.normalized())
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


static func _ring(parent: Node3D, radius: float, at: Vector3, turn: Vector3, colour := IRON) -> void:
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
	parent.add_child(part)
