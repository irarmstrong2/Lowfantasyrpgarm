extends RefCounted
## Reusable visual dressing. No collision, navigation, interaction or reward logic.
const P := preload("res://scripts/fx/art_parts.gd")
const WOOD := Color("574535")
const IRON := Color("454b47")
const PAPER := Color("aca083")
static var _matte_materials := {}

static func kit(parent: Node3D, asset: String, at: Vector3, scale := 0.75, turn := 0.0) -> Node3D:
	var prop: Node3D = load("res://assets/" + asset).instantiate()
	prop.position = at
	prop.scale = Vector3.ONE * scale
	prop.rotation.y = turn
	for mesh in prop.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface) as BaseMaterial3D
			if source == null: continue
			if not _matte_materials.has(source):
				var matte := source.duplicate() as BaseMaterial3D
				matte.roughness = 0.96
				matte.metallic *= 0.25
				matte.albedo_color *= Color(0.78,0.75,0.69)
				_matte_materials[source] = matte
			mesh.set_surface_override_material(surface,_matte_materials[source])
	parent.add_child(prop)
	return prop

static func bar(parent: Node3D, from: Vector3, to: Vector3, radius: float, colour: Color) -> MeshInstance3D:
	var part := P.cylinder(parent, radius, from.distance_to(to), (from + to) * 0.5, colour)
	part.quaternion = Quaternion(Vector3.UP, (to-from).normalized())
	return part

static func book(parent: Node3D, at: Vector3, colour := Color("45463c"), scale := 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.scale = Vector3.ONE * scale
	parent.add_child(root)
	P.box(root,Vector3(0.42,0.095,0.55),Vector3(0,0.06,0),PAPER)
	for y in [0.0,0.12]: P.box(root,Vector3(0.46,0.025,0.59),Vector3(0,y,0),colour)
	P.box(root,Vector3(0.06,0.12,0.60),Vector3(-0.21,0.06,0),colour)
	P.box(root,Vector3(0.30,0.012,0.07),Vector3(0,0.139,-0.12),Color("807051"))
	return root

static func bottle(parent: Node3D, at: Vector3, colour := Color("414d40")) -> void:
	P.cylinder(parent,0.075,0.19,at+Vector3(0,0.10,0),colour)
	P.cylinder(parent,0.036,0.11,at+Vector3(0,0.24,0),colour)
	P.cylinder(parent,0.04,0.04,at+Vector3(0,0.30,0),WOOD)

static func chart(parent: Node3D, at: Vector3, scale := 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.scale = Vector3.ONE * scale
	parent.add_child(root)
	P.box(root,Vector3(1.30,0.018,0.92),Vector3.ZERO,PAPER)
	var ink := Color("4e5144")
	for row in 3:
		for col in 4:
			var cell := P.box(root,Vector3(0.19,0.004,0.15),Vector3(-0.44+col*0.28,0.012,-0.29+row*0.27),ink)
			cell.rotation.y = (col-row)*0.08
	for i in 4:
		var river := P.box(root,Vector3(0.08,0.004,0.31),Vector3(-0.52+i*0.28,0.015,-0.32+i*0.20),Color("6f7a74"))
		river.rotation.y = -0.8
	return root

static func residue(parent: Node3D, at: Vector3, size: Vector2, colour: Color) -> MeshInstance3D:
	# `at` is the actual surface height; the small offset only prevents z-fighting.
	var plane := PlaneMesh.new()
	plane.size = size
	var mark := MeshInstance3D.new()
	mark.mesh = plane
	mark.position = at + Vector3(0,0.016,0)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/work_residue.gdshader")
	material.set_shader_parameter("residue",colour)
	mark.material_override = material
	parent.add_child(mark)
	return mark

static func pot(parent: Node3D, at: Vector3, radius := 0.26) -> void:
	P.cylinder(parent,radius,0.32,at+Vector3(0,0.18,0),IRON)
	P.cylinder(parent,radius*0.87,0.018,at+Vector3(0,0.35,0),Color("535950"))
	P.ring(parent,radius*1.04,at+Vector3(0,0.36,0),IRON)
	for side in [-1.0,1.0]:
		var handle := P.ring(parent,radius*0.27,at+Vector3(side*radius,0.25,0),IRON)
		handle.rotation.x = PI/2

static func ember(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var coal := P.box(parent,size,at,Color("9b4324"))
	coal.material_override = coal.material_override.duplicate()
	coal.material_override.emission_enabled = true
	coal.material_override.emission = Color("c65d27")
	coal.material_override.emission_energy_multiplier = 1.4
	var light := OmniLight3D.new()
	light.position = at + Vector3(0,0.45,0)
	light.light_color = Color("ff934b")
	light.light_energy = 1.2
	light.omni_range = 4.5
	parent.add_child(light)
