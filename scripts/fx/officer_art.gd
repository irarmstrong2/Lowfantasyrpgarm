extends Node
## District costumes on the existing officer. Observes attacks only to show the right prop.
const PARTS := preload("res://scripts/fx/art_parts.gd")
const FACES := preload("res://scripts/fx/officer_faces.gd")
const IRON := Color("777d76")
const COAT := Color("626962")
const OCHRE := Color("9b804f")
const LEATHER := Color("554632")
const NAMES := {
	&"quays": "Strand", &"saltmarket": "Ferren", &"tanners_row": "Varga", &"shambles": "Sorn",
	&"weavers_steps": "Vane", &"candle_lane": "Dask", &"goldsmiths_walk": "Halm", &"bourse": "Corbel",
	&"lindenhall": "Aster", &"outer_ward": "Kask", &"treasury": "Vant", &"keep": "Haldt",
}
var wrapper: Node3D
var actor: CharacterBody3D
var district: StringName
var sword: MeshInstance3D
var secondary: Node3D
var stowed: Node3D
var _last_action := &""

static func apply(model: Node3D, owner_node: CharacterBody3D, id: StringName) -> void:
	if not NAMES.has(id) or owner_node.get("hunter") == true:
		return
	var art := new()
	art.name = "OfficerArt"
	art.wrapper = model
	art.actor = owner_node
	art.district = id
	model._instance.add_child(art)
	art._dress()

func _dress() -> void:
	var instance: Node = wrapper._instance
	var skeleton := instance.find_child("Skeleton3D", true, false) as Skeleton3D
	if not skeleton: return
	FACES.apply(instance, skeleton, district, wrapper._overlay)
	for name in ["Knight_Helmet", "Knight_Cape"]:
		var part := instance.find_child(name, true, false) as Node3D
		if part: part.visible = false
	sword = instance.find_child("2H_Sword", true, false) as MeshInstance3D
	# Retain the original sword's origin, scale and blade length, which match the shared attacks.
	_sword_fittings(sword)
	var chest := _anchor(skeleton, "chest", "OfficerCoat")
	var head := _anchor(skeleton, "head", "OfficerHeadwear")
	match district:
		&"tanners_row":
			var helmet := instance.find_child("Knight_Helmet", true, false) as Node3D
			helmet.visible = true
			helmet.scale = Vector3(1.07, 1.0, 1.06)
			helmet.position.y -= 0.055
			# The boy's regulation kit sits wide, without changing his skeleton or collision.
			for name in ["Knight_ArmLeft", "Knight_ArmRight"]:
				var arm := instance.find_child(name, true, false) as MeshInstance3D
				arm.material_overlay = wrapper._overlay
		&"shambles":
			_apron(chest)
			stowed = _anchor(skeleton, "hips", "OfficerStowedCleaver")
			stowed.position = Vector3(-0.41, 0.22, 0.04)
			stowed.rotation_degrees = Vector3(0, 0, 165)
			_cleaver(stowed)
			secondary = _hand(sword, "OfficerCleaver")
			_cleaver(secondary)
			secondary.visible = false
		&"outer_ward":
			_wall_shield(chest)
			_belt(chest)
		&"keep":
			var cape := instance.find_child("Knight_Cape", true, false) as MeshInstance3D
			cape.visible = true
			cape.material_override = PARTS.material(Color("2d3230"))
			cape.scale = Vector3(1.07, 1.05, 1.04)
			# A plain shoulder-fastened cloak, with no new coat obscuring his armor.
			_panel(chest, [Vector3(-0.40, 0.17, 0.12), Vector3(0.35, 0.14, 0.08), Vector3(0.31, -0.02, 0.37), Vector3(-0.39, 0.01, 0.30)], Color("303632"))
			_box(chest, Vector3(0.11, 0.10, 0.045), Vector3(-0.22, 0.02, 0.35), Color("8c7b58"))
		_:
			_coat(chest, district == &"saltmarket", district == &"lindenhall")
	match district:
		&"quays": _tally(chest)
		&"saltmarket":
			stowed = _anchor(skeleton, "chest", "OfficerStowedCrossbow")
			var bow := _crossbow(stowed)
			bow.position = Vector3(0.10, -0.09, -0.53)
			bow.rotation_degrees = Vector3(0, 0, -28)
			bow.scale = Vector3.ONE * 0.78
			var strap := _box(chest, Vector3(0.075, 0.66, 0.035), Vector3(0.03, 0.02, 0.41), LEATHER)
			strap.rotation.z = -0.63
			secondary = _hand(sword, "OfficerCrossbow")
			_crossbow(secondary, true)
			secondary.visible = false
		&"weavers_steps": _tailor(chest)
		&"candle_lane":
			_lantern(chest, Vector3(-0.43, -0.40, 0.13))
			for x in [0.31, 0.47]: _pot(chest, Vector3(x, -0.43, 0.19))
			secondary = _hand(sword, "OfficerTallowPot")
			_pot(secondary, Vector3(0, 0.04, 0))
			secondary.visible = false
			# Restrained wax drips where a chandler's working coat catches them.
			for i in 12:
				var x := 0.10 + 0.25 * sin(i * 2.3)
				var y := -0.17 - 0.039 * i
				_box(chest, Vector3(0.018 + 0.01 * (i % 3), 0.03 + 0.014 * (i % 2), 0.009), Vector3(x, y, 0.375), Color("b1a58c"))
		&"goldsmiths_walk": _ledger(chest, skeleton)
		&"bourse":
			for i in 4:
				_pouch(chest, Vector3(-0.36 + i * 0.24, -0.40 - 0.04 * (i % 2), 0.35), 0.8 + 0.12 * (i % 2))
		&"lindenhall": _helm(head)
		&"treasury":
			_keys(chest)
			_lantern(chest, Vector3(-0.42, -0.40, 0.17))
	set_process(secondary != null or district == &"candle_lane")

func _process(_delta: float) -> void:
	if not is_instance_valid(actor): return
	var action: StringName = actor.get("_action_name")
	var active: bool = actor.state == actor.State.ACTION
	var selected: bool = active and ((district == &"saltmarket" and action == &"shoot") or (district == &"shambles" and action == &"chop") or (district == &"candle_lane" and action == &"throw" and not actor.get("_ranged_done")))
	if is_instance_valid(secondary):
		secondary.visible = selected
		if is_instance_valid(stowed): stowed.visible = not selected
		sword.visible = not selected and not (active and action == &"throw")
	if active and action != _last_action and district == &"saltmarket" and action == &"shoot":
		# Visual pose only. The officer still releases its bolt on its existing gameplay timer.
		wrapper.play_action("2H_Ranged_Aiming", 1.5)
	if district == &"candle_lane":
		sword.visible = not (active and action == &"throw")
	if district == &"saltmarket" and _last_action == &"shoot" and not (active and action == &"shoot") and wrapper.current_action() == "2H_Ranged_Aiming":
		wrapper.stop_action()
	_last_action = action if active else &""

func _anchor(skeleton: Skeleton3D, bone: String, name: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	attachment.name = name
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	return attachment

func _hand(original: MeshInstance3D, name: String) -> Node3D:
	var hand := Node3D.new()
	hand.name = name
	hand.transform = original.transform
	original.get_parent().add_child(hand)
	return hand

func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	return PARTS.box(parent, size, at, colour, wrapper._overlay)

func _panel(parent: Node3D, points: Array, colour: Color) -> MeshInstance3D:
	return PARTS.panel(parent, PackedVector3Array(points), colour, wrapper._overlay)

func _bar(parent: Node3D, from: Vector3, to: Vector3, radius: float, colour: Color) -> MeshInstance3D:
	var direction := to - from
	var part := PARTS.cylinder(parent, radius, direction.length(), (from + to) * 0.5, colour, wrapper._overlay)
	part.quaternion = Quaternion(Vector3.UP, direction.normalized())
	return part

func _coat(chest: Node3D, salt := false, dress := false) -> void:
	var colour := COAT if district != &"treasury" else Color("74776c")
	for side in [-1.0, 1.0]:
		_panel(chest, [Vector3(side * 0.20, 0.29, 0.24), Vector3(side * 0.38, 0.16, 0.24), Vector3(side * 0.32, -0.27, 0.36), Vector3(side * 0.09, -0.27, 0.40)], colour)
		_panel(chest, [Vector3(side * 0.20, 0.29, 0.26), Vector3(side * 0.30, 0.13, 0.39), Vector3(side * 0.14, 0.06, 0.415)], colour.lightened(0.14))
		_panel(chest, [Vector3(side * 0.09, -0.26, 0.41), Vector3(side * 0.36, -0.26, 0.32), Vector3(side * 0.43, -0.65, 0.30), Vector3(side * 0.11, -0.68, 0.40)], colour)
		_panel(chest, [Vector3(side * 0.02, 0.23, -0.33), Vector3(side * 0.35, 0.15, -0.29), Vector3(side * 0.44, -0.65, -0.31), Vector3(side * 0.03, -0.67, -0.39)], colour)
		_panel(chest, [Vector3(side * 0.35, 0.10, -0.29), Vector3(side * 0.35, 0.10, 0.23), Vector3(side * 0.43, -0.65, 0.30), Vector3(side * 0.44, -0.65, -0.31)], colour.darkened(0.05))
		if dress:
			_bar(chest, Vector3(side * 0.12, -0.24, 0.42), Vector3(side * 0.14, -0.65, 0.40), 0.014, OCHRE)
		if salt:
			for i in 8:
				var x: float = side * (0.13 + i * 0.035)
				_box(chest, Vector3(0.035, 0.03 + (i % 3) * 0.015, 0.014), Vector3(x, -0.60 + 0.025 * sin(i * 4.0), 0.40 - (i * 0.012)), Color("b5b1a0"))
	_belt(chest)
	for y in [0.10, -0.03, -0.16]:
		for side in [-1.0, 1.0]:
			_box(chest, Vector3(0.035, 0.035, 0.02), Vector3(side * 0.13, y, 0.41), OCHRE)

func _belt(chest: Node3D) -> void:
	_box(chest, Vector3(0.76, 0.085, 0.065), Vector3(0, -0.28, 0.39), LEATHER)
	_box(chest, Vector3(0.14, 0.11, 0.035), Vector3(0, -0.28, 0.44), OCHRE)
	_box(chest, Vector3(0.08, 0.055, 0.038), Vector3(0, -0.28, 0.46), LEATHER)

func _tally(chest: Node3D) -> void:
	var board := Node3D.new()
	board.name = "StrandTallyBoard"
	board.position = Vector3(-0.39, -0.47, 0.21)
	board.rotation.z = -0.12
	chest.add_child(board)
	_box(board, Vector3(0.23, 0.28, 0.045), Vector3.ZERO, Color("89754c"))
	for row in 2:
		for i in 4:
			_bar(board, Vector3(-0.067 + i * 0.043, -0.075 + row * 0.12, 0.026), Vector3(-0.067 + i * 0.043, 0.005 + row * 0.12, 0.026), 0.005, LEATHER)
		_bar(board, Vector3(-0.08, -0.065 + row * 0.12, 0.028), Vector3(0.08, -0.005 + row * 0.12, 0.028), 0.005, LEATHER)
	PARTS.ring(board, 0.055, Vector3(0, 0.17, 0), OCHRE, wrapper._overlay).rotation.x = PI * 0.5

func _apron(chest: Node3D) -> void:
	_panel(chest, [Vector3(-0.26, 0.17, 0.36), Vector3(0.26, 0.17, 0.36), Vector3(0.30, -0.29, 0.41), Vector3(-0.30, -0.29, 0.41)], Color("584c3c"))
	_panel(chest, [Vector3(-0.30, -0.27, 0.42), Vector3(0.30, -0.27, 0.42), Vector3(0.38, -0.72, 0.35), Vector3(-0.38, -0.72, 0.35)], Color("584c3c"))
	for side in [-1.0, 1.0]:
		var strap := _box(chest, Vector3(0.065, 0.24, 0.04), Vector3(side * 0.22, 0.21, 0.35), LEATHER)
		strap.rotation.z = side * 0.18
	for i in 7:
		var x := 0.12 + 0.10 * sin(i * 2.1)
		var y := -0.42 - 0.033 * i
		_panel(chest, [Vector3(x - 0.045, y + 0.03, 0.413), Vector3(x + 0.05, y + 0.01, 0.413), Vector3(x + 0.02, y - 0.06, 0.413)], Color("563a30"))
	_belt(chest)

func _cleaver(parent: Node3D) -> void:
	_bar(parent, Vector3(0, -0.17, 0), Vector3(0, 0.28, 0), 0.055, LEATHER)
	_box(parent, Vector3(0.31, 0.49, 0.07), Vector3(0.10, 0.48, 0), IRON)
	_box(parent, Vector3(0.025, 0.46, 0.076), Vector3(0.26, 0.48, 0), IRON.lightened(0.15))
	for y in [-0.10, 0.08]:
		_box(parent, Vector3(0.02, 0.025, 0.115), Vector3(0, y, 0), OCHRE)

func _crossbow(parent: Node3D, held := false) -> MeshInstance3D:
	var donor: Node = load("res://assets/characters/Rogue.glb").instantiate()
	var source := donor.find_child("2H_Crossbow", true, false) as MeshInstance3D
	var bow := MeshInstance3D.new()
	bow.name = "FerrenCrossbow"
	bow.mesh = source.mesh
	bow.transform = source.transform if held else Transform3D.IDENTITY
	# The parent already carries the Knight hand-slot correction; Rogue's crossbow has its own.
	if held: parent.transform = Transform3D.IDENTITY
	bow.material_override = _gear_material(1)
	bow.material_overlay = wrapper._overlay
	parent.add_child(bow)
	donor.free()
	return bow

func _tailor(chest: Node3D) -> void:
	for side in [-1.0, 1.0]:
		var tape := _box(chest, Vector3(0.058, 0.56, 0.02), Vector3(side * 0.24, -0.02, 0.43), Color("bfb59b"))
		tape.rotation.z = side * 0.12
		for i in 9:
			_box(tape, Vector3(0.026, 0.007, 0.005), Vector3(0.01, -0.23 + i * 0.053, 0.013), LEATHER)
	var previous := Vector3(-0.22, 0.19, 0.42)
	for i in range(1, 9):
		var next := Vector3(-0.22 + i * 0.055, 0.19 - sin(PI * i / 8.0) * 0.18, 0.43)
		_bar(chest, previous, next, 0.022, Color("65362d"))
		previous = next

func _lantern(parent: Node3D, at: Vector3) -> void:
	var lamp := Node3D.new()
	lamp.name = "OfficerLantern"
	lamp.position = at
	parent.add_child(lamp)
	_box(lamp, Vector3(0.16, 0.22, 0.14), Vector3.ZERO, Color("9e7840"))
	for y in [-0.13, 0.13]: _box(lamp, Vector3(0.21, 0.045, 0.18), Vector3(0, y, 0), Color("514a38"))
	for x in [-0.08, 0.0, 0.08]: _box(lamp, Vector3(0.018, 0.22, 0.16), Vector3(x, 0, 0), Color("514a38"))
	PARTS.ring(lamp, 0.07, Vector3(0, 0.20, 0), IRON, wrapper._overlay).rotation.x = PI * 0.5

func _pot(parent: Node3D, at: Vector3) -> void:
	var pot := PARTS.cylinder(parent, 0.075, 0.16, at, Color("756046"), wrapper._overlay)
	pot.name = "TallowPot"
	PARTS.cylinder(pot, 0.045, 0.04, Vector3(0, 0.10, 0), LEATHER, wrapper._overlay)
	_box(pot, Vector3(0.04, 0.22, 0.17), Vector3(0, 0.015, 0), LEATHER.darkened(0.1))

func _ledger(chest: Node3D, skeleton: Skeleton3D) -> void:
	_box(chest, Vector3(0.26, 0.31, 0.10), Vector3(-0.40, -0.43, 0.17), Color("4f4433"))
	_box(chest, Vector3(0.22, 0.25, 0.04), Vector3(-0.40, -0.43, 0.23), Color("b2a385"))
	_box(chest, Vector3(0.27, 0.32, 0.025), Vector3(-0.40, -0.43, 0.26), LEATHER)
	for i in 5:
		var link := PARTS.ring(chest, 0.032, Vector3(-0.35 - i * 0.01, -0.22 - i * 0.035, 0.25), OCHRE, wrapper._overlay)
		link.rotation_degrees.x = 90 if i % 2 == 0 else 0
	for side in ["l", "r"]:
		var hand := _anchor(skeleton, "hand." + side, "OfficerSignetRings")
		for i in 3:
			_box(hand, Vector3(0.037, 0.035, 0.04), Vector3(-0.06 + i * 0.06, 0.08, 0.11), OCHRE)

func _pouch(parent: Node3D, at: Vector3, size: float) -> void:
	var pouch := _box(parent, Vector3(0.19, 0.20, 0.12) * size, at, LEATHER)
	_box(pouch, Vector3(0.20, 0.075, 0.14) * size, Vector3(0, 0.065 * size, 0.01), LEATHER.lightened(0.06))
	_box(pouch, Vector3(0.035, 0.035, 0.02), Vector3(0, 0.02, 0.085 * size), OCHRE)

func _keys(chest: Node3D) -> void:
	var ring := PARTS.ring(chest, 0.105, Vector3(0.33, -0.34, 0.38), IRON, wrapper._overlay)
	ring.rotation.x = PI * 0.5
	for i in 4:
		var x := 0.26 + i * 0.05
		_bar(chest, Vector3(x, -0.42, 0.38), Vector3(x + 0.025, -0.63 + (i % 2) * 0.04, 0.38), 0.016, IRON)
		_box(chest, Vector3(0.06, 0.045, 0.035), Vector3(x + 0.04, -0.62 + (i % 2) * 0.04, 0.38), IRON)

func _wall_shield(chest: Node3D) -> void:
	var shield := Node3D.new()
	shield.name = "KaskWallShield"
	shield.position = Vector3(0.09, -0.15, -0.47)
	shield.rotation_degrees.z = -8
	chest.add_child(shield)
	_box(shield, Vector3(0.83, 1.24, 0.09), Vector3.ZERO, Color("59615c"))
	for side in [-1.0, 1.0]:
		_box(shield, Vector3(0.06, 1.24, 0.12), Vector3(side * 0.40, 0, 0), IRON)
		_box(shield, Vector3(0.83, 0.065, 0.12), Vector3(0, side * 0.59, 0), IRON)
		for y in [-0.49, 0.49]: _box(shield, Vector3(0.045, 0.045, 0.14), Vector3(side * 0.35, y, 0), OCHRE)
	_box(shield, Vector3(0.10, 0.60, 0.015), Vector3(0, 0, -0.06), OCHRE.darkened(0.20))

func _helm(head: Node3D) -> void:
	# Use the original helmet shell, open the front lower rim to expose the old duellist's face.
	var helmet := wrapper._instance.find_child("Knight_Helmet", true, false) as MeshInstance3D
	helmet.visible = true
	var original := helmet.mesh as ArrayMesh
	var open_face := ArrayMesh.new()
	for surface in original.get_surface_count():
		var arrays := original.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, indices.size(), 3):
			var centre := (vertices[indices[i]] + vertices[indices[i + 1]] + vertices[indices[i + 2]]) / 3.0
			if centre.y < 0.50 and centre.z > 0.05: continue
			for j in 3: kept.append(indices[i + j])
		arrays[Mesh.ARRAY_INDEX] = kept
		open_face.add_surface_from_arrays(original.surface_get_primitive_type(surface), arrays)
		open_face.surface_set_material(surface, original.surface_get_material(surface))
	helmet.mesh = open_face
	helmet.scale = Vector3(0.88, 0.80, 0.92)
	helmet.position.y = 0.04
	var quill := _bar(head, Vector3(0.27, 0.87, -0.07), Vector3(0.34, 1.28, -0.13), 0.018, OCHRE)
	quill.name = "AsterPlume"
	_panel(head, [Vector3(0.29, 0.99, -0.11), Vector3(0.28, 1.26, -0.14), Vector3(0.38, 1.48, -0.17), Vector3(0.54, 1.52, -0.18), Vector3(0.50, 1.28, -0.16), Vector3(0.37, 1.06, -0.11)], Color("bdb59d"))

func _gear_material(family: int) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = preload("res://shaders/character_wardrobe.gdshader")
	result.set_shader_parameter("family", family)
	result.set_shader_parameter("part", 3)
	result.set_shader_parameter("steel", IRON)
	result.set_shader_parameter("leather", LEATHER)
	result.set_shader_parameter("trim", OCHRE)
	return result

func _sword_fittings(blade: MeshInstance3D) -> void:
	# Keep the stock blade and grip exactly registered with both hands. Add only hilt details.
	var colour := OCHRE if district in [&"goldsmiths_walk", &"lindenhall"] else IRON
	if district in [&"goldsmiths_walk", &"lindenhall", &"bourse"]:
		for side in [-1.0, 1.0]:
			var tip := _box(blade, Vector3(0.06, 0.09, 0.12), Vector3(side * 0.35, 0.20, 0), colour)
			tip.rotation.z = side * 0.2
	if district == &"bourse":
		var ring := PARTS.ring(blade, 0.14, Vector3(0, 0.15, 0.15), IRON, wrapper._overlay)
		ring.rotation.x = PI * 0.5
