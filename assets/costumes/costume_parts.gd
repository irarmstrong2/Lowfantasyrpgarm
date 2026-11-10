extends Node3D
## Add the approved kit to the existing KayKit mesh and skeleton after wardrobe setup.
func _ready() -> void:
	_dress.call_deferred()

func _dress() -> void:
	var wrapper := get_parent()
	if wrapper == null or wrapper.model == null:
		return
	var kind: String = wrapper.model.resource_path.get_base_dir().get_file()
	match kind:
		"shieldman":
			var shield := find_child("Rectangle_Shield", true, false) as MeshInstance3D
			if shield:
				shield.scale = Vector3(1.15, 1.52, 1.0)
		"butcher":
			for name in ["1H_Axe", "1H_Axe_Offhand"]:
				var axe := find_child(name, true, false) as MeshInstance3D
				if axe:
					_cleaver(axe)
		"clerk":
			var chest := find_child("chest", true, false) as Node3D
			if chest:
				_box(chest, Vector3(0.10, 0.21, 0.08), Vector3(-0.26, -0.10, 0.43), Color("ae9562"))
				_box(chest, Vector3(0.035, 0.23, 0.035), Vector3(-0.26, 0.10, 0.42), Color("4e4538"))
		"skirmisher":
			var knife := find_child("Knife", true, false) as MeshInstance3D
			if knife:
				knife.scale = Vector3(1.05, 1.45, 1.0)
		"oddo":
			var axe := find_child("2H_Axe", true, false) as MeshInstance3D
			if axe:
				_bill(axe)
		"ravel":
			var wand := find_child("1H_Wand", true, false) as MeshInstance3D
			if wand:
				_saw(wand)
			var head := find_child("Mage_Head", true, false) as MeshInstance3D
			if head:
				var donor: Node = load("res://assets/characters/Barbarian.glb").instantiate()
				var donor_head := donor.find_child("Barbarian_Head", true, false) as MeshInstance3D
				if donor_head:
					head.mesh = donor_head.mesh
					head.skin = donor_head.skin
					var portrait_material := ShaderMaterial.new()
					portrait_material.shader = load("res://shaders/character_wardrobe.gdshader")
					portrait_material.set_shader_parameter("family", 0)
					portrait_material.set_shader_parameter("part", 1)
					portrait_material.set_shader_parameter("skin", Color("b49b86"))
					portrait_material.set_shader_parameter("hair", Color("aaa99b"))
					head.set_surface_override_material(0, portrait_material)
				donor.free()
			var head_bone := find_child("head", true, false) as Node3D
			if head_bone:
				for x in [-0.20, 0.20]:
					var ring := TorusMesh.new()
					ring.inner_radius = 0.11
					ring.outer_radius = 0.14
					var lens := MeshInstance3D.new()
					lens.mesh = ring
					lens.material_override = _material(Color("4a4133"))
					lens.position = Vector3(x, 0.43, 0.51)
					lens.rotation_degrees.x = 90.0
					head_bone.add_child(lens)
				_box(head_bone, Vector3(0.15, 0.035, 0.035), Vector3(0, 0.43, 0.52), Color("4a4133"))
			var chest := find_child("chest", true, false) as Node3D
			if chest:
				for x in [-0.26, -0.09, 0.08, 0.25]:
					_box(chest, Vector3(0.12, 0.20, 0.10), Vector3(x, -0.40, 0.36), Color("575c4d"))
					_box(chest, Vector3(0.06, 0.04, 0.06), Vector3(x, -0.28, 0.36), Color("96846c"))

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	return mat

func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material(color)
	node.position = at
	parent.add_child(node)
	return node

func _shaft(parent: MeshInstance3D, length: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.055
	mesh.bottom_radius = 0.055
	mesh.height = length
	parent.mesh = mesh
	parent.material_override = _material(Color("594431"))

func _cleaver(axe: MeshInstance3D) -> void:
	_shaft(axe, 0.55)
	var blade := _box(axe, Vector3(0.53, 0.48, 0.09), Vector3(-0.21, 0.39, 0), Color("777773"))
	if axe.name == "1H_Axe":
		blade.rotation_degrees.y = 90.0

func _bill(axe: MeshInstance3D) -> void:
	_shaft(axe, 2.0)
	_box(axe, Vector3(0.52, 0.30, 0.10), Vector3(-0.24, 0.77, 0), Color("777970"))
	var hook := _box(axe, Vector3(0.40, 0.09, 0.10), Vector3(0.23, 0.67, 0), Color("777970"))
	hook.rotation_degrees.z = -24.0
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.085
	spike.height = 0.38
	var point := MeshInstance3D.new()
	point.mesh = spike
	point.material_override = _material(Color("85877e"))
	point.position = Vector3(0, 1.16, 0)
	axe.add_child(point)

func _saw(wand: MeshInstance3D) -> void:
	_shaft(wand, 0.36)
	_box(wand, Vector3(0.20, 0.58, 0.07), Vector3(0.10, 0.40, 0), Color("8a8980"))
	for y in [0.18, 0.30, 0.42, 0.54, 0.66]:
		var tooth := _box(wand, Vector3(0.07, 0.08, 0.07), Vector3(0.23, y, 0), Color("777770"))
		tooth.rotation_degrees.z = 35
