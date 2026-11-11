extends RefCounted
## The Commission hunter's costume on the original Knight skeleton and animations.
const PARTS := preload("res://scripts/fx/art_parts.gd")
const CLOTHES := preload("res://shaders/morrow_clothes.gdshader")
const COAT := Color("333632")
const LEATHER := Color("554432")
const IRON := Color("66675e")

static func apply(wrapper: Node3D, marks: int) -> void:
	var instance: Node = wrapper._instance
	var skeleton := instance.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	marks = clampi(marks, 0, 3)
	# Reuse the existing sleeved civilian parts on the same bone names and weights.
	var donor: Node = load("res://assets/characters/Mage.glb").instantiate()
	for suffix in ["Body", "ArmLeft", "ArmRight", "LegLeft", "LegRight"]:
		var target := instance.find_child("Knight_" + suffix, true, false) as MeshInstance3D
		var source := donor.find_child("Mage_" + suffix, true, false) as MeshInstance3D
		if target and source:
			target.mesh = source.mesh
			target.skin = source.skin
			var cloth := ShaderMaterial.new()
			cloth.shader = CLOTHES
			cloth.set_shader_parameter("marks", marks)
			cloth.set_shader_parameter("skin_visible", suffix.begins_with("Arm"))
			cloth.set_shader_parameter("torn_coat", suffix == "Body" and marks >= 3)
			target.material_override = cloth
	donor.free()
	for name in ["Knight_Helmet", "Knight_Cape", "2H_Sword"]:
		var hidden := instance.find_child(name, true, false) as Node3D
		if hidden:
			hidden.visible = false
	var blade := instance.find_child("1H_Sword", true, false) as MeshInstance3D
	if blade:
		blade.visible = true
		blade.scale = Vector3(0.70, 0.62, 0.75)
		blade.material_override = PARTS.material(IRON)
	var head := instance.find_child("Knight_Head", true, false) as MeshInstance3D
	if head:
		_head(head, marks)
	var hat := _anchor(skeleton, "head", "MorrowHat")
	PARTS.cylinder(hat, 0.70, 0.055, Vector3(0, 0.92, -0.03), Color("3f372e"), wrapper._overlay)
	PARTS.cylinder(hat, 0.48, 0.33, Vector3(0, 1.09, -0.03), Color("433a30"), wrapper._overlay)
	PARTS.cylinder(hat, 0.486, 0.065, Vector3(0, 0.98, -0.03), Color("302c28"), wrapper._overlay)
	var chest := _anchor(skeleton, "chest", "MorrowCoat")
	# Two lapels, a plain strap, paper-filled satchel, and a split front to free the legs.
	for side in [-1.0, 1.0]:
		PARTS.panel(chest, PackedVector3Array([Vector3(side * 0.23, 0.28, 0.29), Vector3(side * 0.31, 0.11, 0.37), Vector3(side * 0.05, -0.04, 0.39)]), COAT.lightened(0.10), wrapper._overlay)
	var strap := PARTS.box(chest, Vector3(0.075, 0.67, 0.04), Vector3(0, -0.02, 0.40), LEATHER, wrapper._overlay)
	strap.rotation.z = -0.72
	PARTS.box(chest, Vector3(0.30, 0.30, 0.14), Vector3(0.37, -0.30, 0.20), LEATHER, wrapper._overlay)
	PARTS.box(chest, Vector3(0.24, 0.20, 0.02), Vector3(0.37, -0.12, 0.20), Color("b6a88a"), wrapper._overlay)
	PARTS.box(chest, Vector3(0.31, 0.11, 0.15), Vector3(0.37, -0.24, 0.22), LEATHER.darkened(0.1), wrapper._overlay)
	for side in [-1.0, 1.0]:
		var x: float = side * 0.22
		# Tear the exposed outer tail; the satchel concealed the old damage on the other side.
		var torn: bool = marks >= 3 and side < 0
		var hem: float = -0.32 if torn else -0.67
		var tail := PARTS.panel(chest, PackedVector3Array([Vector3(side * 0.05, -0.29, 0.35), Vector3(side * 0.39, -0.27, 0.26), Vector3(side * 0.43, hem, 0.27), Vector3(x, hem - (0.10 if torn else 0.015), 0.36), Vector3(side * 0.06, -0.54 if torn else -0.63, 0.37)]), COAT, wrapper._overlay)
		tail.name = "MorrowTornTail" if torn else "MorrowCoatTail"
		PARTS.panel(chest, PackedVector3Array([Vector3(side * 0.02, -0.27, -0.33), Vector3(side * 0.39, -0.27, -0.27), Vector3(side * 0.43, hem, -0.29), Vector3(side * 0.035, -0.51 if torn else -0.64, -0.37)]), COAT, wrapper._overlay)
	if marks >= 1:
		# The sword hand stays visible beside the body; the satchel hid the old left cuff.
		var wrist := _anchor(skeleton, "hand.r", "MorrowBandage")
		for i in 4:
			var wrap := PARTS.cylinder(wrist, 0.16, 0.073, Vector3(0, -0.095+i*0.065, 0), Color("b4aa8d") if i % 2 == 0 else Color("968d73"), wrapper._overlay)
			wrap.rotation.z = -0.08 if i % 2 == 0 else 0.08
		PARTS.box(wrist, Vector3(0.025,0.13,0.075), Vector3(-0.16,-0.11,0.015), Color("b4aa8d"), wrapper._overlay)
	if marks >= 2:
		var brace := _anchor(skeleton, "lowerleg.r", "MorrowBrace")
		# Paired splints and a knee hinge read as a brace, not another boot buckle.
		for x in [-0.13,0.13]:
			PARTS.box(brace, Vector3(0.065, 0.38, 0.07), Vector3(x, 0.005, -0.245), IRON.lightened(0.16), wrapper._overlay)
		for y in [-0.12,0.02,0.15]:
			PARTS.box(brace, Vector3(0.32, 0.055, 0.32), Vector3(0,y,0), LEATHER.lightened(0.12), wrapper._overlay)
			PARTS.box(brace, Vector3(0.32,0.055,0.045),Vector3(0,y,-0.23),LEATHER.lightened(0.12),wrapper._overlay)
		var hinge := PARTS.cylinder(brace,0.075,0.04,Vector3(-0.13,-0.15,-0.29),IRON.lightened(0.28),wrapper._overlay)
		hinge.rotation.x = PI*0.5

static func _anchor(skeleton: Skeleton3D, bone: String, name: String) -> BoneAttachment3D:
	var anchor := BoneAttachment3D.new()
	anchor.name = name
	anchor.bone_name = bone
	skeleton.add_child(anchor)
	return anchor

static func _head(head: MeshInstance3D, marks: int) -> void:
	var source := head.mesh as ArrayMesh
	var copy := ArrayMesh.new()
	var bounds := source.get_aabb()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var coordinates := PackedVector2Array()
		var colours := PackedColorArray()
		for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			coordinates.append(Vector2(vertex.x, vertex.y))
			colours.append(Color((vertex.z - bounds.position.z) / bounds.size.z, 0, 0))
		arrays[Mesh.ARRAY_TEX_UV2] = coordinates
		arrays[Mesh.ARRAY_COLOR] = colours
		copy.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays)
	head.mesh = copy
	var material := ShaderMaterial.new()
	material.shader = CLOTHES
	material.set_shader_parameter("head", true)
	material.set_shader_parameter("marks", marks)
	head.material_override = material
