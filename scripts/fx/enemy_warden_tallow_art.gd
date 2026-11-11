extends Node
## Approved dock official and Tallow runner costumes on the original KayKit rigs.
## Observes the runner's throw only to hide the held jug and dress its flying visual.
const PARTS := preload("res://scripts/fx/art_parts.gd")
const WARDROBE := preload("res://scripts/fx/character_wardrobe.gd")
const OIL := Color("575544")
const CLOTH := Color("655c49")
const IRON := Color("73756b")
const RUNNER_HAIR := Color("36241e")
const RUNNER_CAP := Color("42443b")
static var enabled := true # Review baseline only; normal play leaves this enabled.
static var _apron_texture: Texture2D
static var _runner_head_mesh: Mesh
static var _runner_head_skin: Skin
static var _runner_head_material: ShaderMaterial
var wrapper: Node3D
var actor: CharacterBody3D
var kind: StringName
var held: Node3D
var _grip_basis := Basis.IDENTITY

static func apply(model: Node3D, owner_node: CharacterBody3D, id: StringName) -> void:
	if not enabled or id not in [&"warden", &"tallow_lad"] or model._instance.get_node_or_null("WardenTallowArt"):
		return
	var art := new()
	art.name = "WardenTallowArt"
	art.wrapper = model
	art.actor = owner_node
	art.kind = id
	model._instance.add_child(art)
	art._dress()

func _dress() -> void:
	var instance: Node = wrapper._instance
	var skeleton := instance.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null: return
	# Re-dye the kit's existing clothing palette. The runner's head variant is fitted below.
	for mesh: MeshInstance3D in instance.find_children("*", "MeshInstance3D", true, false):
		if String(mesh.get_parent().name).begins_with("handslot"): continue
		if kind == &"tallow_lad" and "Head" in mesh.name: continue
		var material := ShaderMaterial.new()
		material.shader = WARDROBE.SHADER
		material.set_shader_parameter("family", 3 if kind == &"warden" else 1)
		var part := 0
		if "Head" in mesh.name: part = 1
		elif "Cape" in mesh.name: part = 2
		elif "Arm" in mesh.name: part = 5
		elif "Leg" in mesh.name: part = 6
		elif "Hat" in mesh.name: part = 7
		material.set_shader_parameter("part", part)
		material.set_shader_parameter("cloth", OIL if kind == &"warden" else Color("4e4940"))
		material.set_shader_parameter("steel", Color("4c4b42"))
		material.set_shader_parameter("linen", Color("7b725c"))
		material.set_shader_parameter("leather", Color("484338"))
		material.set_shader_parameter("trim", Color("69634e"))
		material.set_shader_parameter("hair", Color("5c5145"))
		material.set_shader_parameter("skin", Color("b49b86"))
		if kind == &"warden" and part == 5:
			material.set_shader_parameter("skin", OIL)
		mesh.material_override = material
	var chest := _anchor(skeleton, "chest", "WardenOilskin" if kind == &"warden" else "TallowApron")
	if kind == &"warden":
		for name in ["Barbarian_Cape", "Barbarian_Hat"]:
			var old := instance.find_child(name, true, false) as Node3D
			if old: old.visible = false
		_oilskin(chest)
		_souwester(_anchor(skeleton, "head", "WardenSouwester"))
		var axe := instance.find_child("2H_Axe", true, false) as MeshInstance3D
		held = _replace(axe, "WardenBoathook")
		_boathook(held)
		_grip_basis = held.basis
		held.basis = _grip_basis * Basis(Vector3.BACK, -PI*0.5)
		set_process(true)
	else:
		_tallow_head(instance,skeleton)
		_flatcap(_anchor(skeleton,"head","TallowFlatCap"))
		_apron(chest)
		_sack(chest)
		var pot := instance.find_child("Throwable", true, false) as MeshInstance3D
		held = _replace(pot, "TallowHeldJug")
		# The stock throwable's long axis points out of the fist; the jug's neck points up.
		var jug := Node3D.new()
		jug.name = "TallowJugShape"
		held.add_child(jug)
		jug.rotation.z = -PI*0.5
		_jug(jug, wrapper._overlay)
		set_process(true)

func _tallow_head(instance:Node,skeleton:Skeleton3D)->void:
	var head:=instance.find_child("Rogue_Head",true,false) as MeshInstance3D
	if head==null:return
	if _runner_head_mesh==null:
		# The kit's plain-browed head replaces the Rogue's long hair and earring.
		# A lower crown and the existing lip vertices give this young runner a close crop
		# and closed mouth. All edits live on a private mesh; the shared Knight stays intact.
		var donor:Node3D=load("res://assets/characters/Knight.glb").instantiate()
		var source:=donor.find_child("Knight_Head",true,false) as MeshInstance3D
		var donor_skeleton:=donor.find_child("Skeleton3D",true,false) as Skeleton3D
		_runner_head_mesh=_cropped_runner_mesh(source.mesh)
		_runner_head_skin=source.skin.duplicate()
		for bind in _runner_head_skin.get_bind_count():
			var bone_name:=_runner_head_skin.get_bind_name(bind)
			if bone_name==&"":bone_name=donor_skeleton.get_bone_name(_runner_head_skin.get_bind_bone(bind))
			var target_bone:=skeleton.find_bone(bone_name)
			assert(target_bone>=0,"The runner keeps the existing Rogue rig's named bones")
			_runner_head_skin.set_bind_bone(bind,target_bone)
		_runner_head_material=ShaderMaterial.new()
		# Existing face shader shades stubble directly on the private head surface.
		_runner_head_material.shader=load("res://shaders/officer_face.gdshader")
		_runner_head_material.set_shader_parameter("skin",Color("b49b86"))
		_runner_head_material.set_shader_parameter("hair",RUNNER_HAIR)
		_runner_head_material.set_shader_parameter("beard",0.55)
		donor.free()
	head.mesh=_runner_head_mesh
	head.skin=_runner_head_skin
	head.material_override=_runner_head_material
	head.set_meta("tallow_head_variant","runner_flatcap_stubble")

static func _cropped_runner_mesh(source:ArrayMesh)->ArrayMesh:
	var result:=ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays:=source.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var coordinates:=PackedVector2Array()
		var colours:=PackedColorArray()
		for index in vertices.size():
			var point:=vertices[index]
			if point.y>2.02:point.y=2.02+(point.y-2.02)*0.42
			# Recess only the covered hair crown beneath the fitted cap; face/skull stay intact.
			if floori(uv[index].x*8.0)==1 and point.y>1.90:
				point.x*=0.92
				point.z=(point.z+0.025)*0.84-0.025
				point.y=1.90+(point.y-1.90)*0.58
			# Flatten the original smiling lip's arc, retaining its depth and two lips.
			if absf(point.x)<0.21 and point.y>1.37 and point.y<1.435 and point.z>0.35:
				if point.y<1.40:
					point.y=1.409
					point.z-=0.009
				else:point.y=1.425 if absf(point.x)<0.15 else 1.416
			vertices[index]=point
			coordinates.append(Vector2(point.x,point.y))
			colours.append(Color((point.z+0.49)/1.03,0.0,0.0))
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_TEX_UV2]=coordinates
		arrays[Mesh.ARRAY_COLOR]=colours
		result.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays)
		result.surface_set_material(surface,source.surface_get_material(surface))
	return result

func _flatcap(parent:Node3D)->void:
	# One fitted faceted crown and a short sewn peak; the existing crop stays underneath.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 12:
		var a:=TAU*index/12.0
		var b:=TAU*(index+1)/12.0
		var lower_a:=Vector3(sin(a)*0.52,0.70,cos(a)*0.45-0.025)
		var lower_b:=Vector3(sin(b)*0.52,0.70,cos(b)*0.45-0.025)
		var middle_a:=Vector3(sin(a)*0.54,0.83,cos(a)*0.50+0.015)
		var middle_b:=Vector3(sin(b)*0.54,0.83,cos(b)*0.50+0.015)
		var top_a:=Vector3(sin(a)*0.34,0.99-0.04*cos(a),cos(a)*0.30-0.055)
		var top_b:=Vector3(sin(b)*0.34,0.99-0.04*cos(b),cos(b)*0.30-0.055)
		for point in [lower_a,middle_b,lower_b,lower_a,middle_a,middle_b,middle_a,top_b,middle_b,middle_a,top_a,top_b,top_a,Vector3(0,1.045,-0.08),top_b]:surface.add_vertex(point)
	surface.generate_normals()
	PARTS.mesh(parent,surface.commit(),Vector3.ZERO,RUNNER_CAP,wrapper._overlay)
	_panel(parent,[Vector3(-0.41,0.705,0.30),Vector3(-0.37,0.68,0.58),Vector3(-0.22,0.665,0.69),Vector3(0.22,0.665,0.69),Vector3(0.37,0.68,0.58),Vector3(0.41,0.705,0.30)],RUNNER_CAP.darkened(0.10))

func _process(delta: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(held): return
	if kind == &"warden":
		if actor.state == actor.State.DEAD: return
		# Carry upright in the original one-hand idle. The two-hand stab takes its original
		# hand orientation during the existing wind-up; only the cosmetic pole turns.
		var angle := 0.0 if actor.state == actor.State.ACTION else -PI*0.5
		var target := _grip_basis * Basis(Vector3.BACK, angle)
		held.basis = held.basis.slerp(target, clampf(delta*18.0,0.0,1.0)) if delta>0.0 else target
		return
	var throwing: bool = actor.get("_action_name") == &"throw" and actor.state == actor.State.ACTION
	held.visible = not (throwing and actor.get("_thrown") == true)
	var flight: Node3D = actor.get("pot")
	if is_instance_valid(flight) and flight.get("flying") == true:
		var visual: Node3D = flight.get("_pot")
		if is_instance_valid(visual) and not visual.has_meta("tallow_jug"):
			visual.set_meta("tallow_jug", true)
			for child in visual.get_children():
				if child is Node3D: child.visible = false
			var jug := Node3D.new()
			jug.name = "TallowFlyingJug"
			visual.add_child(jug)
			jug.scale = Vector3.ONE * 1.8
			_jug(jug, null)

func _anchor(skeleton: Skeleton3D, bone: String, label: String) -> BoneAttachment3D:
	var result := BoneAttachment3D.new()
	result.name = label
	result.bone_name = bone
	skeleton.add_child(result)
	return result

func _replace(original: MeshInstance3D, label: String) -> Node3D:
	var result := Node3D.new()
	result.name = label
	result.transform = original.transform
	original.get_parent().add_child(result)
	original.visible = false
	return result

func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	return PARTS.box(parent, size, at, colour, wrapper._overlay)

func _panel(parent: Node3D, points: Array, colour: Color) -> MeshInstance3D:
	return PARTS.panel(parent, PackedVector3Array(points), colour, wrapper._overlay)

func _bar(parent: Node3D, a: Vector3, b: Vector3, radius: float, colour: Color) -> MeshInstance3D:
	var result := PARTS.cylinder(parent, radius, a.distance_to(b), (a+b)*0.5, colour, wrapper._overlay)
	result.quaternion = Quaternion(Vector3.UP, (b-a).normalized())
	return result

func _oilskin(parent: Node3D) -> void:
	# An uninterrupted coat around the old torso, with a split front and short storm cape.
	for i in 12:
		var a := TAU*i/12.0
		var b := TAU*(i+1)/12.0
		_panel(parent, [Vector3(sin(a)*0.51,0.22,cos(a)*0.38), Vector3(sin(b)*0.51,0.22,cos(b)*0.38), Vector3(sin(b)*0.52,-0.35,cos(b)*0.41), Vector3(sin(a)*0.52,-0.35,cos(a)*0.41)], OIL.lightened(0.025*(i%3)))
		if i not in [0,11]:
			_panel(parent, [Vector3(sin(a)*0.52,-0.34,cos(a)*0.41), Vector3(sin(b)*0.52,-0.34,cos(b)*0.41), Vector3(sin(b)*0.61,-0.65,cos(b)*0.46), Vector3(sin(a)*0.61,-0.65,cos(a)*0.46)], OIL)
		_panel(parent, [Vector3(sin(a)*0.23,0.36,cos(a)*0.23), Vector3(sin(b)*0.23,0.36,cos(b)*0.23), Vector3(sin(b)*0.65,0.03,cos(b)*0.46), Vector3(sin(a)*0.65,0.03,cos(a)*0.46)], OIL.lightened(0.05))
	for side in [-1.0,1.0]:
		_panel(parent,[Vector3(side*0.025,-0.34,0.43),Vector3(side*0.30,-0.34,0.40),Vector3(side*0.36,-0.65,0.44),Vector3(side*0.045,-0.65,0.48)],OIL)
		_box(parent,Vector3(0.24,0.20,0.045),Vector3(side*0.32,-0.48,0.435),OIL.darkened(0.11))
		_box(parent,Vector3(0.26,0.065,0.06),Vector3(side*0.32,-0.40,0.45),OIL.lightened(0.05))
	for y in [0.12,-0.08,-0.27]:
		_box(parent,Vector3(0.18,0.035,0.035),Vector3(0,y,0.43),Color("9b8b66"))
	_box(parent,Vector3(1.01,0.085,0.07),Vector3(0,-0.36,0.43),Color("403c32"))
	_box(parent,Vector3(0.14,0.105,0.035),Vector3(0,-0.36,0.48),Color("877d59"))

func _souwester(parent: Node3D) -> void:
	# Sloping waterproof brim: longer at the nape, not a round wizard's brim.
	for i in 12:
		var a := TAU*i/12.0
		var b := TAU*(i+1)/12.0
		var outer_a := Vector3(sin(a)*0.72,0.68+0.07*cos(a),cos(a)*(0.73 if cos(a)<0 else 0.62))
		var outer_b := Vector3(sin(b)*0.72,0.68+0.07*cos(b),cos(b)*(0.73 if cos(b)<0 else 0.62))
		_panel(parent,[Vector3(sin(a)*0.49,0.86,cos(a)*0.45),Vector3(sin(b)*0.49,0.86,cos(b)*0.45),outer_b,outer_a],OIL.lightened(0.03*(i%3)))
		_panel(parent,[Vector3(sin(a)*0.49,0.86,cos(a)*0.45),Vector3(sin(b)*0.49,0.86,cos(b)*0.45),Vector3(sin(b)*0.40,1.10,cos(b)*0.39),Vector3(sin(a)*0.40,1.10,cos(a)*0.39)],OIL.lightened(0.06))
	PARTS.cylinder(parent,0.40,0.02,Vector3(0,1.105,0),OIL.lightened(0.04),wrapper._overlay)

func _boathook(parent: Node3D) -> void:
	_bar(parent,Vector3(0,-0.78,0),Vector3(0,1.53,0),0.051,Color("6a5238"))
	_bar(parent,Vector3(0,1.31,0),Vector3(0,1.57,0),0.073,IRON)
	var curve := [Vector3(0,1.56,0),Vector3(-0.015,1.79,0),Vector3(-0.12,1.92,0),Vector3(-0.27,1.90,0),Vector3(-0.38,1.76,0),Vector3(-0.39,1.59,0)]
	for i in curve.size()-1: _bar(parent,curve[i],curve[i+1],0.048,IRON)
	var spike := CylinderMesh.new()
	spike.top_radius=0.0
	spike.bottom_radius=0.065
	spike.height=0.29
	spike.radial_segments=6
	var point := PARTS.mesh(parent,spike,Vector3(0.13,1.59,0),IRON,wrapper._overlay)
	point.rotation.z=-PI*0.5
	for y in [-0.73,-0.06,0.06]: _bar(parent,Vector3(0,y-0.035,0),Vector3(0,y+0.035,0),0.059,Color("484338"))

func _apron(parent: Node3D) -> void:
	_grease_panel(parent,[Vector3(-0.24,0.23,0.34),Vector3(0.24,0.23,0.34),Vector3(0.34,-0.29,0.42),Vector3(-0.34,-0.29,0.42)])
	_grease_panel(parent,[Vector3(-0.35,-0.27,0.43),Vector3(0.35,-0.27,0.43),Vector3(0.47,-0.60,0.40),Vector3(0.11,-0.64,0.47),Vector3(-0.46,-0.60,0.40)])
	for side in [-1.0,1.0]:
		_box(parent,Vector3(0.07,0.26,0.035),Vector3(side*0.23,0.22,0.35),CLOTH.lightened(0.13))
		_panel(parent,[Vector3(side*0.35,-0.27,0.43),Vector3(side*0.40,-0.27,-0.21),Vector3(side*0.50,-0.58,-0.23),Vector3(side*0.47,-0.60,0.40)],CLOTH.darkened(0.035))
	_box(parent,Vector3(0.79,0.05,0.045),Vector3(0,-0.28,0.46),Color("8e8165"))
	_box(parent,Vector3(0.76,0.05,0.045),Vector3(0,-0.28,-0.31),Color("8e8165"))
	for side in [-1.0,1.0]:
		var tie:=_box(parent,Vector3(0.035,0.25,0.025),Vector3(side*0.075,-0.41,-0.33),Color("8e8165"))
		tie.rotation.z=side*0.32

func _grease_panel(parent:Node3D,points:Array)->void:
	# Pigment is part of the apron material; no extra polygons float above the cloth.
	if _apron_texture==null:_apron_texture=_make_grease_texture()
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,points.size()-1):
		for index in [0,i,i+1]:
			var vertex:Vector3=points[index]
			tool.set_uv(Vector2(vertex.x+0.5,(0.30-vertex.y)/1.0))
			tool.add_vertex(vertex)
	tool.generate_normals()
	var panel:=PARTS.mesh(parent,tool.commit(),Vector3.ZERO,CLOTH,wrapper._overlay)
	panel.material_override=panel.material_override.duplicate()
	panel.material_override.albedo_texture=_apron_texture
	panel.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED

static func _make_grease_texture()->Texture2D:
	var pixels:=Image.create(64,64,false,Image.FORMAT_RGBA8)
	pixels.fill(Color.WHITE)
	for y in 64:
		for x in 64:
			var p:=Vector2(x/63.0,y/63.0)
			for i in 8:
				var center:=Vector2(0.5+sin(i*7.1)*0.25,0.18+i*0.095)
				var d:=(p-center)/Vector2(0.055+0.018*(i%3),0.048+0.01*(i%2))
				if d.length()<0.8+0.2*sin(atan2(d.y,d.x)*3.0+i):
					pixels.set_pixel(x,y,Color(0.82,0.80,0.75) if i%2==0 else Color(0.9,0.88,0.83))
	return ImageTexture.create_from_image(pixels)

func _sack(parent: Node3D) -> void:
	var sack := Node3D.new()
	sack.name="TallowPotSack"
	sack.position=Vector3(0.53,-0.45,0.10)
	parent.add_child(sack)
	var sphere:=SphereMesh.new()
	sphere.radius=0.29
	sphere.height=0.53
	sphere.radial_segments=8
	sphere.rings=4
	PARTS.mesh(sack,sphere,Vector3.ZERO,Color("797058"),wrapper._overlay)
	for i in 2:
		var pot:=Node3D.new()
		sack.add_child(pot)
		pot.position=Vector3(-0.10+i*0.19,0.18,0)
		pot.scale=Vector3.ONE*0.58
		_jug(pot,wrapper._overlay,false)
	_bar(parent,Vector3(0.41,-0.27,0.20),Vector3(0.55,-0.47,0.30),0.025,Color("9b8b67"))

static func _jug(parent: Node3D, overlay: Material, sealed:=true) -> void:
	var body:=SphereMesh.new()
	body.radius=0.22
	body.height=0.42
	body.radial_segments=10
	body.rings=5
	PARTS.mesh(parent,body,Vector3(0,0.07,0),Color("805438"),overlay)
	PARTS.cylinder(parent,0.095,0.13,Vector3(0,0.29,0),Color("956445"),overlay)
	PARTS.cylinder(parent,0.11,0.045,Vector3(0,0.34,0),Color("6b452f"),overlay)
	if sealed:
		PARTS.cylinder(parent,0.12,0.055,Vector3(0,0.37,0),Color("b5a483"),overlay)
		PARTS.panel(parent,PackedVector3Array([Vector3(-0.095,0.37,0.055),Vector3(0.09,0.36,0.09),Vector3(0.12,0.21,0.13),Vector3(0.025,0.23,0.13)]),Color("9a8a6d"),overlay)
	else:
		PARTS.cylinder(parent,0.072,0.048,Vector3(0,0.345,0),Color("302b24"),overlay)
