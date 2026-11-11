extends Node
## Approved costumes on the Knight's original skeleton and hand slots. Visuals only.
const P := preload("res://scripts/fx/art_parts.gd")
const PALETTE := preload("res://shaders/character_wardrobe.gdshader")
const COAT := Color("35383b")
const LEATHER := Color("37312b")
const IRON := Color("7b807c")
static var _coat_mesh: ArrayMesh
static var _pavise_texture: ImageTexture
var _wrapper: Node3D
var _actor: CharacterBody3D

func _process(_delta: float) -> void:
	if not is_instance_valid(_wrapper) or not is_instance_valid(_actor): return
	# The existing guard pose makes the already-active frontal block visible. No combat state changes.
	_wrapper.set_guard(_actor.state == _actor.State.ACTIVE)

static func apply(wrapper: Node3D, kind: StringName) -> void:
	if kind not in [&"duellist", &"pavisier"]: return
	var instance: Node = wrapper._instance
	if instance.has_meta("commission_wall_art"): return
	instance.set_meta("commission_wall_art", kind)
	var skeleton := instance.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null: return
	if kind == &"duellist": _duellist(wrapper, skeleton)
	else: _pavisier(wrapper, skeleton)

static func _duellist(wrapper: Node3D, skeleton: Skeleton3D) -> void:
	var instance: Node = wrapper._instance
	# Existing civilian sleeves and boots share the Knight's bones and rest proportions.
	var donor: Node = load("res://assets/characters/Mage.glb").instantiate()
	for suffix in ["Body", "ArmLeft", "ArmRight", "LegLeft", "LegRight"]:
		var target := instance.find_child("Knight_" + suffix, true, false) as MeshInstance3D
		var source := donor.find_child("Mage_" + suffix, true, false) as MeshInstance3D
		target.mesh = _tailored_body(source.mesh) if suffix == "Body" else source.mesh
		target.skin = source.skin
		var cloth := _palette(2, 0 if suffix == "Body" else (5 if suffix.begins_with("Arm") else 6))
		cloth.set_shader_parameter("cloth", COAT)
		cloth.set_shader_parameter("linen", COAT)
		cloth.set_shader_parameter("leather", COAT.darkened(0.12) if suffix == "Body" else LEATHER)
		cloth.set_shader_parameter("skin", LEATHER) # fitted dark gloves, not darkened skin
		cloth.set_shader_parameter("trim", COAT if suffix == "Body" else Color("686963"))
		target.material_override = cloth
	donor.free()
	# Keep the stock head's geometry, expression, UVs and skin weights. Only its palette is restored.
	var head := instance.find_child("Knight_Head", true, false) as MeshInstance3D
	var face := _palette(0, 1)
	face.set_shader_parameter("skin", Color("b49b86"))
	face.set_shader_parameter("hair", Color("51483f"))
	head.material_override = face
	for name in ["Knight_Helmet", "Knight_Cape", "Rectangle_Shield", "Round_Shield", "Spike_Shield"]:
		var hidden := instance.find_child(name, true, false) as Node3D
		if hidden: hidden.visible = false
	var chest := _anchor(skeleton, "chest", "DuellistLongCoat")
	# Open front and rear tails keep the existing walking and fencing poses unobstructed.
	for side in [-1.0, 1.0]:
		for front in [-1.0, 1.0]:
			_panel(chest, [Vector3(side*0.045,-0.18,front*0.36), Vector3(side*0.35,-0.18,front*0.30), Vector3(side*0.39,-0.73,front*0.31), Vector3(side*0.09,-0.76,front*0.39)], COAT, wrapper)
		_panel(chest, [Vector3(side*0.35,-0.18,-0.30), Vector3(side*0.35,-0.18,0.30), Vector3(side*0.39,-0.73,0.31), Vector3(side*0.39,-0.73,-0.31)], COAT.darkened(0.08), wrapper)
		# Standing collar, with a low front opening beneath the unchanged chin.
		_panel(chest, [Vector3(side*0.03,0.34,0.18), Vector3(side*0.22,0.37,0.12), Vector3(side*0.29,0.20,0.29), Vector3(side*0.07,0.15,0.35)], COAT.lightened(0.05), wrapper)
		_panel(chest, [Vector3(side*0.22,0.37,0.12), Vector3(side*0.21,0.36,-0.19), Vector3(side*0.30,0.20,-0.25), Vector3(side*0.29,0.20,0.29)], COAT, wrapper)
	for y in [0.10,-0.04,-0.18]:
		P.box(chest,Vector3(0.14,0.033,0.026),Vector3(0,y,0.385),Color("7b7c75"),wrapper._overlay)
	P.box(chest,Vector3(0.73,0.065,0.065),Vector3(0,-0.28,0.38),LEATHER,wrapper._overlay)
	P.box(chest,Vector3(0.12,0.10,0.025),Vector3(0,-0.28,0.425),Color("79796a"),wrapper._overlay)
	P.box(chest,Vector3(0.064,0.048,0.03),Vector3(0,-0.28,0.44),LEATHER,wrapper._overlay)
	var seal := P.cylinder(chest,0.072,0.028,Vector3(-0.20,0.15,0.345),Color("683d31"),wrapper._overlay)
	seal.rotation.x = PI/2
	for x in [-0.23,-0.18]:
		var ribbon := P.box(chest,Vector3(0.035,0.11,0.016),Vector3(x,0.06,0.34),Color("8f8063"),wrapper._overlay)
		ribbon.rotation.z = -0.12
	var old_sword := instance.find_child("1H_Sword",true,false) as MeshInstance3D
	var hand := Node3D.new()
	hand.name = "DuellistFencingBlade"
	hand.transform = old_sword.transform
	old_sword.get_parent().add_child(hand)
	old_sword.visible = false
	_fencing_blade(hand,wrapper._overlay)

static func _tailored_body(source: ArrayMesh) -> ArrayMesh:
	if _coat_mesh: return _coat_mesh
	_coat_mesh = ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		# Turn up the donor tunic at the waist; the fitted split tails replace its unbroken skirt.
		for i in vertices.size(): vertices[i].y = maxf(vertices[i].y,0.76)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		_coat_mesh.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays,[],{},source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		_coat_mesh.surface_set_material(surface,source.surface_get_material(surface))
	return _coat_mesh

static func _fencing_blade(hand: Node3D, overlay: Material) -> void:
	# Identical grip and tip reach to the former sword; only the broad blade profile changes.
	P.cylinder(hand,0.042,0.31,Vector3(0,-0.10,0),LEATHER,overlay)
	P.cylinder(hand,0.060,0.07,Vector3(0,-0.29,0),IRON,overlay)
	P.box(hand,Vector3(0.31,0.045,0.055),Vector3(0,0.075,0),IRON,overlay)
	var guard := P.ring(hand,0.13,Vector3(0,0.085,0.015),IRON.darkened(0.10),overlay)
	guard.scale = Vector3(1,0.7,1)
	# A low-poly diamond section catches a narrow edge, without becoming a wire at raid scale.
	var points := [Vector3(-0.040,0.12,0),Vector3(0,0.12,0.024),Vector3(0.040,0.12,0),Vector3(0,0.12,-0.024)]
	var tip := Vector3(0,1.409,0)
	for side in 4:
		var colour := IRON.lightened(0.16) if side < 2 else IRON.darkened(0.10)
		var edge_a: Vector3 = points[side]*Vector3(0.65,0,0.65)+Vector3(0,1.22,0)
		var edge_b: Vector3 = points[(side+1)%4]*Vector3(0.65,0,0.65)+Vector3(0,1.22,0)
		P.panel(hand,PackedVector3Array([points[side],points[(side+1)%4],edge_b,edge_a]),colour,overlay)
		P.panel(hand,PackedVector3Array([edge_a,edge_b,tip]),colour,overlay)

static func _pavisier(wrapper: Node3D, skeleton: Skeleton3D) -> void:
	var instance: Node = wrapper._instance
	var shield := instance.find_child("Rectangle_Shield",true,false) as MeshInstance3D
	var hand := Node3D.new()
	hand.name = "VarnPavise"
	hand.transform = shield.transform
	shield.get_parent().add_child(hand)
	shield.visible = false
	# Keep the stock sword, helmet and armour. Slate cloth separates this wall guard from a footman.
	var body := instance.find_child("Knight_Body",true,false) as MeshInstance3D
	var material := body.get_active_material(0).duplicate() as ShaderMaterial
	if material:
		material.set_shader_parameter("cloth",Color("555d59"))
		material.set_shader_parameter("linen",Color("626861"))
		body.material_override = material
	_build_pavise(hand,wrapper._overlay)
	var actor := wrapper.get_parent()
	while actor and not actor is CharacterBody3D: actor = actor.get_parent()
	if actor:
		var observer := new()
		observer.name = "PavisierGuardArt"
		observer._wrapper = wrapper
		observer._actor = actor
		instance.add_child(observer)

static func _build_pavise(parent: Node3D, overlay: Material) -> void:
	var front := StandardMaterial3D.new()
	front.albedo_texture = _painted_wood()
	front.roughness = 0.97
	front.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Each plank has thickness; the painted Varn mark is in the board surface, never a floating decal.
	for plank in 6:
		var x0 := -0.49+plank*0.1633+0.003
		var x1 := x0+0.1573
		var h0 := _shield_top(x0)
		var h1 := _shield_top(x1)
		var z0 := 0.10+0.10*(1-pow(x0/0.50,2))
		var z1 := 0.10+0.10*(1-pow(x1/0.50,2))
		var vertices := PackedVector3Array([Vector3(x0,-0.96,z0),Vector3(x1,-0.96,z1),Vector3(x1,h1,z1),Vector3(x0,h0,z0)])
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for index in [0,1,2,0,2,3]:
			var at := vertices[index]
			surface.set_uv(Vector2((at.x+0.50),1.0-(at.y+0.96)/2.16))
			surface.add_vertex(at)
		surface.generate_normals()
		var board := P.mesh(parent,surface.commit(),Vector3.ZERO,Color.WHITE,overlay)
		board.name = "PavisePaintedBoard"
		board.material_override = front
		P.panel(parent,PackedVector3Array([Vector3(x1,-0.96,z1-0.10),Vector3(x0,-0.96,z0-0.10),Vector3(x0,h0,z0-0.10),Vector3(x1,h1,z1-0.10)]),Color("514437"),overlay)
		for edge in [0,1]:
			var x := x0 if edge == 0 else x1
			var h := h0 if edge == 0 else h1
			var z := z0 if edge == 0 else z1
			P.box(parent,Vector3(0.01,h+0.96,0.10),Vector3(x,(h-0.96)*0.5,z-0.05),Color("4c4135"),overlay)
	for x in [-0.51,0.51]:
		P.box(parent,Vector3(0.065,1.98,0.13),Vector3(x,0.015,0.10),IRON.darkened(0.26),overlay)
	P.box(parent,Vector3(1.085,0.07,0.14),Vector3(0,-0.96,0.14),IRON.darkened(0.23),overlay)
	for i in 6:
		var x0 := -0.52+i*(1.04/6)
		var x1 := x0+1.04/6
		_bar(parent,Vector3(x0,_shield_top(x0),0.13),Vector3(x1,_shield_top(x1),0.13),0.038,IRON.darkened(0.22),overlay)
	for x in [-0.46,0.46]:
		for y in [-0.83,-0.28,0.31,0.86]:
			var rivet := P.cylinder(parent,0.027,0.035,Vector3(x,y,0.17),IRON.darkened(0.08),overlay)
			rivet.rotation.x = PI/2
	# The original slot stays at the shield's centre grip in every animation.
	for y in [-0.25,0.28]:
		P.box(parent,Vector3(0.82,0.065,0.06),Vector3(0,y,0.03),Color("514437"),overlay)
		P.box(parent,Vector3(0.27,0.07,0.10),Vector3(0,y,-0.035),LEATHER,overlay)
	_bar(parent,Vector3(0,-0.23,-0.10),Vector3(0,0.23,-0.10),0.04,LEATHER,overlay)

static func _shield_top(x: float) -> float:
	return 1.17-0.20*pow(clampf(absf(x)/0.52,0,1),2)

static func _painted_wood() -> ImageTexture:
	if _pavise_texture: return _pavise_texture
	var image := Image.create(128,256,false,Image.FORMAT_RGBA8)
	for y in 256:
		for x in 128:
			var at := Vector2(float(x)/127.0,float(y)/255.0)
			var wood := Color("3e4847").lightened(0.007*sin(x*1.71)+0.014*sin(x*0.23+y*0.025))
			var chevron := 0.32+absf(at.x-0.5)*0.70
			if absf(at.x-0.5)<0.31 and at.y>chevron and at.y<chevron+0.085: wood = Color("a39472")
			var grain := sin(x*23.7+floorf(y/23.0)*7.2)
			if grain>0.993 and sin(y*0.13+x)>0.50: wood = Color("655849")
			image.set_pixel(x,y,wood)
	_pavise_texture = ImageTexture.create_from_image(image)
	return _pavise_texture

static func _anchor(skeleton: Skeleton3D, bone: String, name: String) -> BoneAttachment3D:
	var anchor := BoneAttachment3D.new()
	anchor.name = name
	anchor.bone_name = bone
	skeleton.add_child(anchor)
	return anchor

static func _palette(family: int, part: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PALETTE
	material.set_shader_parameter("family",family)
	material.set_shader_parameter("part",part)
	return material

static func _panel(parent: Node3D,vertices: Array,colour: Color,wrapper: Node3D) -> void:
	P.panel(parent,PackedVector3Array(vertices),colour,wrapper._overlay)

static func _bar(parent: Node3D,from: Vector3,to: Vector3,radius: float,colour: Color,overlay: Material) -> void:
	var part := P.cylinder(parent,radius,(to-from).length(),(from+to)*0.5,colour,overlay)
	part.quaternion = Quaternion(Vector3.UP,(to-from).normalized())
