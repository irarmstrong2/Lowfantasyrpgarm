extends Node3D
## Dressing on the existing raid interactables; rewards, collision and event timing stay theirs.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const PRISONER_RELEASE := preload("res://scripts/fx/prisoner_release_art.gd")
const CART_SMOKE := preload("res://scripts/fx/cart_smoke_art.gd")
const GALLOWS := preload("res://scripts/fx/rebellion_gallows_art.gd")
const INFORMER := preload("res://scripts/fx/rebellion_informer_art.gd")
const STORES := preload("res://scripts/fx/rebellion_stores_art.gd")
const RACKS := preload("res://scripts/fx/rebellion_racks_art.gd")
const TOWNSFOLK := preload("res://scripts/fx/townsfolk_art.gd")
const STREET_GIBBET := preload("res://scripts/fx/street_gibbet_art.gd")
const UPRISING_MARKS := preload("res://scripts/fx/uprising_marks_art.gd")
const QUAYS_CELLS := preload("res://scripts/fx/quays_cells_art.gd")
const QUAYS_DOORS := preload("res://scripts/fx/quays_doors_art.gd")
const WOOD := Color("594432")
const IRON := Color("565b54")
const ROPE := Color("9b8967")
var dressed := false
var _raid: Node3D
var _bell: Node3D
var _rope: Node3D
var _cut: Node3D
var _last_cut := false
var _floor_heights := {}

func _ready() -> void:
	set_process(false)
	_begin.call_deferred()

func _begin() -> void:
	_raid = get_parent()
	while is_instance_valid(_raid) and not _raid.nav_ready:
		await get_tree().process_frame
	if not is_instance_valid(_raid): return
	dress()
	var landmarks := _raid.get_node_or_null("DistrictLandmarkArt")
	while is_instance_valid(_raid) and is_instance_valid(landmarks) and not landmarks.finished:
		await get_tree().process_frame
	if is_instance_valid(_raid):
		QUAYS_CELLS.dress(_raid)
		QUAYS_DOORS.dress(_raid)

func dress() -> void:
	if dressed: return
	dressed = true
	var world: Dictionary = _raid.world
	GALLOWS.dress(_raid.rebel_job)
	INFORMER.dress(_raid.rebel_job)
	STORES.dress(_raid.rebel_job,_floor_y)
	RACKS.dress(_raid.rebel_job)
	STREET_GIBBET.dress(world.get("street",{}).get("gibbet"))
	for person in world.get("street",{}).get("townsfolk",[]):
		TOWNSFOLK.dress(person,int(DistrictData.get_district(_raid.district).get("tier",1)))
	if is_instance_valid(world.get("board")): _board(world.board)
	if is_instance_valid(world.get("satchel")): _satchel(world.satchel)
	for crate in world.get("crates",[]):
		if is_instance_valid(crate): _crate(crate)
	for fixture in world.get("street",{}).get("dressing",[]):
		UPRISING_MARKS.dress(fixture)
		if is_instance_valid(fixture) and fixture is StaticBody3D and String(fixture.name).contains("EdictBoard"):
			_edict_board(fixture)
		elif is_instance_valid(fixture) and fixture is StaticBody3D and String(fixture.name).contains("BurnedCart"):
			_burned_cart(fixture)
	if not is_instance_valid(_raid.events) or not is_instance_valid(_raid.events.thing): return
	match _raid.events.kind:
		"bell", "cut": _alarm(_raid.events.thing)
		"prisoner": _prisoner(_raid.events.thing)

func _burned_cart(body: Node3D) -> void:
	if body.has_node("WorldCartSmoke"): return
	var smoke := CART_SMOKE.new()
	smoke.name = "WorldCartSmoke"
	# The inherited offset adds 0.44m, placing smoke on the exposed, tilted bed.
	smoke.position = Vector3(-0.28,0.245,-0.15)
	body.add_child(smoke)

func _process(_delta: float) -> void:
	if not is_instance_valid(_bell) or not is_instance_valid(_raid.events):
		set_process(false)
		return
	var cut: bool = _raid.events.kind == "cut"
	if cut != _last_cut:
		_rope.visible = not cut
		_cut.visible = cut
		_last_cut = cut
	_bell.rotation.z = sin(Time.get_ticks_msec()*0.012)*0.085 if _raid.events.bell_left > 0 and not cut else 0.0

func _root(parent: Node3D, name: String) -> Node3D:
	var part := Node3D.new()
	part.name = name
	parent.add_child(part)
	return part

func _hide_placeholder(parent: Node3D) -> void:
	for child in parent.get_children():
		if child is MeshInstance3D or (child is Node3D and child.scene_file_path.begins_with("res://assets/")):
			child.visible = false

func _edict_board(body:Node3D)->void:
	if body.has_node("WorldNoticeArt"):return
	_board(body)
	# Fit the approved frame to this existing 1.6 m collider, retaining the original heading.
	body.get_node("WorldNoticeArt").scale.x=1.6/1.61
	for heading:Label3D in body.find_children("*","Label3D",true,false):
		heading.position=Vector3(0,1.94,0.125)
		heading.pixel_size=0.0026

func _board(body: Node3D) -> void:
	_hide_placeholder(body)
	var art := _root(body,"WorldNoticeArt")
	for x in [-0.7,0.7]:
		P.box(art,Vector3(0.14,2.0,0.14),Vector3(x,1.0,0),WOOD)
		for y in [0.99,1.91]: _stud(art,Vector3(x,y,0.10),0.035)
	for i in 5:
		var at := Vector3(0,1.06+i*0.18,-0.005)
		P.box(art,Vector3(1.42,0.165,0.075),at,WOOD.darkened(0.10 if i%2 else 0.04))
	for y in [0.95,1.94]: P.box(art,Vector3(1.61,0.10,0.11),Vector3(0,y,0.035),WOOD)
	# One dominant sealed order, with old scraps beneath it and chalk below.
	P.box(art,Vector3(0.35,0.49,0.006),Vector3(-0.40,1.42,0.04),Color("857760"))
	P.panel(art,PackedVector3Array([Vector3(-0.38,1.83,0.055),Vector3(0.39,1.82,0.055),Vector3(0.38,1.20,0.055),Vector3(0.22,1.23,0.055),Vector3(0.06,1.19,0.055),Vector3(-0.12,1.22,0.055),Vector3(-0.37,1.20,0.055)]),A.PAPER)
	for x in [-0.32,0.32]: _stud(art,Vector3(x,1.77,0.065),0.018)
	for i in 4:
		P.box(art,Vector3(0.50-(0.10 if i==3 else 0),0.025,0.005),Vector3(-0.025,1.58-i*0.075,0.064),Color("514837"))
	for side in [-1.0,1.0]:
		var wing := P.box(art,Vector3(0.11,0.035,0.008),Vector3(side*0.048,1.70,0.065),Color("514837"))
		wing.rotation.z = side*0.65
	P.box(art,Vector3(0.035,0.075,0.008),Vector3(0,1.68,0.065),Color("514837"))
	_seal(art,Vector3(0.25,1.29,0.077),0.065)
	for x in [-0.38,-0.31,-0.24,-0.17,0.10,0.17,0.24]:
		var chalk := P.box(art,Vector3(0.013,0.09,0.008),Vector3(x,1.08,0.047),Color("b2a78e"))
		chalk.rotation.z = -0.08
	var slash := P.box(art,Vector3(0.27,0.012,0.008),Vector3(-0.28,1.08,0.05),Color("b2a78e"))
	slash.rotation.z = 0.23
	for side in [-1.0,1.0]:
		P.panel(art,PackedVector3Array([Vector3(side*0.62,1.92,0.095),Vector3(side*0.44,1.95,0.095),Vector3(side*0.48,1.92,0.095)]),WOOD.lightened(0.13))

func _stud(parent: Node3D, at: Vector3, radius: float) -> void:
	var nail := P.cylinder(parent,radius,0.012,at,IRON)
	nail.rotation.x = PI/2

func _seal(parent: Node3D, at: Vector3, radius: float) -> void:
	for side in [-1.0,1.0]:
		var ribbon := P.box(parent,Vector3(radius*0.50,radius*1.8,0.009),at+Vector3(side*radius*0.25,-radius*1.0,-0.004),Color("60332c"))
		ribbon.rotation.z = side*0.13
	var seal := P.cylinder(parent,radius,0.02,at,Color("78392e"))
	seal.rotation.x = PI/2
	var stamp := P.ring(parent,radius*0.65,at+Vector3(0,0,0.014),Color("985345"))
	stamp.rotation.x = PI/2

func _satchel(body: Node3D) -> void:
	_hide_placeholder(body)
	var art := _root(body,"WorldSatchelArt")
	art.position.y = _floor_y(body)-0.12
	art.rotation.y = 0.28
	var leather := Color("55402d")
	P.box(art,Vector3(0.75,0.35,0.43),Vector3(0,0.30,0),leather)
	P.panel(art,PackedVector3Array([Vector3(-0.40,0.49,0.23),Vector3(0.40,0.49,0.23),Vector3(0.38,0.33,0.25),Vector3(0.27,0.30,0.25),Vector3(-0.32,0.31,0.25),Vector3(-0.40,0.36,0.25)]),leather.lightened(0.06))
	for x in [-0.23,0.23]:
		P.box(art,Vector3(0.065,0.28,0.018),Vector3(x,0.28,0.24),leather.darkened(0.20))
		for y in [-0.045,0.045]: P.box(art,Vector3(0.11,0.016,0.025),Vector3(x,0.30+y,0.265),IRON)
		for side in [-1.0,1.0]: P.box(art,Vector3(0.016,0.10,0.025),Vector3(x+side*0.048,0.30,0.265),IRON)
	var strap := PackedVector3Array([Vector3(-0.39,0.37,-0.11),Vector3(-0.48,0.52,0.02),Vector3(-0.34,0.68,0.12),Vector3(0.05,0.72,0.17),Vector3(0.39,0.57,0.13),Vector3(0.39,0.37,-0.09)])
	for i in strap.size()-1:
		var segment := P.box(art,Vector3(0.055,strap[i].distance_to(strap[i+1]),0.025),(strap[i]+strap[i+1])*0.5,leather.darkened(0.12))
		segment.quaternion = Quaternion(Vector3.UP,(strap[i+1]-strap[i]).normalized())
	var letter := _root(art,"CourierLetter")
	letter.position = Vector3(0.20,0.49,-0.015)
	letter.rotation.z = -0.22
	P.box(letter,Vector3(0.31,0.24,0.014),Vector3.ZERO,A.PAPER)
	P.panel(letter,PackedVector3Array([Vector3(-0.15,0.11,0.011),Vector3(0.15,0.11,0.011),Vector3(0,-0.035,0.013)]),A.PAPER.darkened(0.12))
	_seal(letter,Vector3(0,-0.03,0.024),0.035)
	for side in [-1.0,1.0]:
		P.panel(art,PackedVector3Array([Vector3(side*0.37,0.46,0.255),Vector3(side*0.23,0.45,0.255),Vector3(side*0.29,0.42,0.255)]),leather.lightened(0.16))
	var pool := A.residue(body,Vector3(0.37,_floor_y(body),0.28),Vector2(2.8,1.9),Color(0.14,0.012,0.008,0.98))
	pool.material_override.set_shader_parameter("blood_pool",true)
	var drop := A.residue(body,Vector3(1.25,_floor_y(body)+0.001,0.65),Vector2(0.55,0.30),Color(0.13,0.010,0.008,0.95))
	drop.material_override.set_shader_parameter("blood_pool",true)

func _crate(body: Node3D) -> void:
	var crate := body.get_node_or_null("Crate") as Node3D
	if crate == null: return
	var bounds := AABB()
	var found := false
	for mesh: MeshInstance3D in crate.find_children("*","MeshInstance3D",true,false):
		var box: AABB = (crate.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
		bounds = bounds.merge(box) if found else box
		found = true
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as BaseMaterial3D
			if material:
				var matte := material.duplicate() as BaseMaterial3D
				matte.roughness = 0.98
				matte.albedo_color *= Color(0.78,0.75,0.69)
				mesh.set_surface_override_material(surface,matte)
	if not found: return
	var detail := _root(crate,"WorldCrateWear")
	var front := bounds.end.z+0.007
	var middle := bounds.get_center()
	for i in 3:
		var line := P.box(detail,Vector3(bounds.size.x*0.54,0.014,0.008),Vector3(middle.x-0.08+i*0.035,middle.y-0.18+i*0.17,front),WOOD.darkened(0.40))
		line.rotation.z = 0.03*(i-1)
	for x in [-0.16,0.16]:
		P.box(detail,Vector3(0.023,0.27,0.012),Vector3(middle.x+x,middle.y,front+0.01),Color("b4a27c"))
		for side in [-1.0,1.0]:
			var arrow := P.box(detail,Vector3(0.023,0.12,0.012),Vector3(middle.x+x+side*0.033,middle.y+0.10,front+0.012),Color("b4a27c"))
			arrow.rotation.z = side*0.65
	var rope_x: float = middle.x-bounds.size.x*0.30
	A.bar(detail,Vector3(rope_x,bounds.position.y+0.05,front+0.025),Vector3(rope_x,bounds.end.y+0.025,front+0.025),0.025,ROPE.darkened(0.15))
	A.bar(detail,Vector3(rope_x,bounds.end.y+0.025,front+0.025),Vector3(rope_x,bounds.end.y+0.025,bounds.position.z),0.025,ROPE.darkened(0.15))
	var broken := _root(body,"WorldCrateSplinters")
	broken.position.y = _floor_y(body)-0.12
	broken.visible = body.spent
	for i in 5:
		var board := P.box(broken,Vector3(0.11,0.045,0.61-i*0.05),Vector3(-0.32+i*0.15,0.145+i*0.005,-0.12+(i%2)*0.23),WOOD.darkened(0.10*(i%2)))
		board.rotation.y = -0.8+i*0.47
	body.used.connect(func(_used: Node3D) -> void: broken.visible = true)

func _alarm(body: Node3D) -> void:
	_hide_placeholder(body)
	var art := _root(body,"WorldBellArt")
	P.box(art,Vector3(0.18,2.8,0.18),Vector3(0,1.4,0),WOOD)
	P.box(art,Vector3(0.91,0.14,0.16),Vector3(0.40,2.70,0),WOOD)
	var brace := P.box(art,Vector3(0.10,0.71,0.11),Vector3(0.24,2.39,0),WOOD.darkened(0.12))
	brace.rotation.z = -0.68
	for y in [2.13,2.68]: _stud(art,Vector3(0,y,0.106),0.035)
	_bell = _root(art,"BellSwing")
	_bell.position = Vector3(0.75,2.61,0)
	_bell_shell(_bell)
	A.bar(_bell,Vector3(0,-0.06,0),Vector3(0,-0.44,0),0.032,IRON.darkened(0.25))
	P.cylinder(_bell,0.069,0.10,Vector3(0,-0.43,0),IRON.lightened(0.15))
	for x in [-0.035,0.035]: A.bar(art,Vector3(0.75+x,2.77,-0.075),Vector3(0.75+x,2.59,0.075),0.025,ROPE)
	_rope = _root(art,"IntactRope")
	A.bar(_rope,Vector3(0.75,0.60,0),Vector3(0.75,2.18,0),0.025,ROPE)
	for i in 3: P.ring(_rope,0.052,Vector3(0.75,0.63+i*0.025,0),ROPE)
	_cut = _root(art,"CutRope")
	A.bar(_cut,Vector3(0.75,1.88,0),Vector3(0.75,2.18,0),0.025,ROPE)
	for i in 3:
		var coil := P.ring(_cut,0.15+i*0.035,Vector3(0.67,_floor_y(body)+0.03+i*0.008,0.12),ROPE)
		coil.scale = Vector3(1.3,0.23,1)
	_last_cut = _raid.events.kind == "cut"
	_rope.visible = not _last_cut
	_cut.visible = _last_cut
	set_process(true)

func _bell_shell(parent: Node3D) -> void:
	var profile := [Vector2(0.105,-0.04),Vector2(0.145,-0.10),Vector2(0.19,-0.24),Vector2(0.28,-0.38),Vector2(0.30,-0.40),Vector2(0.25,-0.40),Vector2(0.235,-0.36),Vector2(0.145,-0.23),Vector2(0.105,-0.11)]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in profile.size()-1:
		for segment in 12:
			var a := TAU*segment/12.0
			var b := TAU*(segment+1)/12.0
			var p: Vector2 = profile[ring]
			var q: Vector2 = profile[ring+1]
			var corners := [Vector3(sin(a)*p.x,p.y,cos(a)*p.x),Vector3(sin(b)*p.x,p.y,cos(b)*p.x),Vector3(sin(b)*q.x,q.y,cos(b)*q.x),Vector3(sin(a)*q.x,q.y,cos(a)*q.x)]
			for i in [0,1,2,0,2,3]: surface.add_vertex(corners[i])
	surface.generate_normals()
	var shell := P.mesh(parent,surface.commit(),Vector3.ZERO,IRON.darkened(0.12))
	shell.material_override = P.material(IRON.darkened(0.12), true)

func _prisoner(body: Node3D) -> void:
	_hide_placeholder(body)
	var art := _root(body,"WorldPrisonerPost")
	P.box(art,Vector3(0.20,2.2,0.20),Vector3(0,1.10,-0.25),WOOD)
	for y in [0.75,1.17]:
		P.box(art,Vector3(0.23,0.15,0.04),Vector3(0,y,-0.12),IRON.darkened(0.12))
		var eye := P.ring(art,0.055,Vector3(0,y,-0.08),IRON)
		eye.rotation.x = PI/2
	var loose := _root(art,"FreedShackles")
	loose.visible = body.spent
	for side in [-1.0,1.0]:
		P.ring(loose,0.085,Vector3(side*0.15,_floor_y(body)+0.025,0.18),IRON)
		_chain(loose,Vector3(0,0.75,-0.08),Vector3(side*0.15,_floor_y(body)+0.025,0.18))
	body.used.connect(func(_used: Node3D) -> void: loose.visible = true)
	var man := body.get_node_or_null("Man") as Node3D
	if man == null or body.spent or man.is_queued_for_deletion(): return
	_hide_placeholder(man)
	var model: Node3D = load("res://scripts/character_model.gd").new()
	model.name = "WorldPrisoner"
	model.model = load("res://assets/characters/Mage.glb")
	model.gear = PackedStringArray()
	model.hidden_parts = PackedStringArray(["Mage_Hat","Mage_Cape"])
	model.tint = Color(0.65,0.60,0.49)
	model.scale = Vector3.ONE*0.65
	model.position = Vector3(0,_floor_y(body)+0.01,0.13)
	model.rotation.x = 0.12
	model.rotation.y = -0.55
	man.add_child(model)
	for mesh: MeshInstance3D in model._instance.find_children("*","MeshInstance3D",true,false):
		if "Head" in String(mesh.name): continue
		var clothing := ShaderMaterial.new()
		clothing.shader = load("res://shaders/character_wardrobe.gdshader")
		clothing.set_shader_parameter("family",2)
		clothing.set_shader_parameter("part",5 if "Arm" in String(mesh.name) else (6 if "Leg" in String(mesh.name) else 0))
		clothing.set_shader_parameter("cloth",Color("524f41"))
		clothing.set_shader_parameter("linen",Color("554f42"))
		clothing.set_shader_parameter("leather",Color("473c2d"))
		clothing.set_shader_parameter("trim",Color("645c4b"))
		clothing.set_shader_parameter("skin",Color("b7987a"))
		mesh.material_override = clothing
		for surface in mesh.mesh.get_surface_count(): mesh.set_surface_override_material(surface,null)
	model._tree.active = false
	model._player.play("Idle")
	model._player.advance(0.25)
	model._player.pause()
	# Take the existing visual during the explicit event, before gameplay queues Man.
	_raid.events.prisoner_released.connect(func(released_body: StaticBody3D, released_man: Node3D) -> void:
		if released_body == body and released_man == man and is_instance_valid(model) and model.get_parent() == man:
			PRISONER_RELEASE.release(_raid,model,body,self)
	,CONNECT_ONE_SHOT)
	_prisoner_chains.call_deferred(man,model)

func _prisoner_chains(man: Node3D, model: Node3D) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(man) or not is_instance_valid(model): return
	if man.is_queued_for_deletion() or model.get_parent() != man: return
	if man.get_parent() == null or man.get_parent().get("spent") == true: return
	# Freeze a stock pose; chain endpoints use that real pose, not a guessed hand position.
	var rig: Skeleton3D = model._instance.find_child("Skeleton3D",true,false)
	for side in ["l","r"]:
		var cuff := BoneAttachment3D.new()
		cuff.name = "PrisonerCuff_"+side
		cuff.bone_name = "hand."+side
		rig.add_child(cuff)
		P.ring(cuff,0.145,Vector3(0,-0.04,0),IRON)
		var hand: Vector3 = man.to_local(rig.global_transform*rig.get_bone_global_pose(rig.find_bone(cuff.bone_name)).origin)
		# Route around the hips so the chain cannot disappear through the torso.
		var outside := Vector3(0.46 if side=="l" else -0.46,hand.y+0.12,0.12)
		_chain(man,Vector3(0,1.17 if side=="l" else 0.75,-0.08),outside)
		_chain(man,outside,hand)

func _floor_y(body: Node3D) -> float:
	# Town planks reach .18 m; a hardcoded .12 buries stains and cuffs under that floor.
	var index: int = _raid.sections.find(body.get_parent())
	if index < 0: return 0.12
	var template: Dictionary = load("res://scripts/raid/section_templates.gd").TEMPLATES[_raid.layout.cells[index].template]
	var piece: String = template.floor
	if _floor_heights.has(piece): return _floor_heights[piece]
	var path := "res://assets/%s.gltf.glb" % piece
	if not ResourceLoader.exists(path): path = "res://assets/%s.glb" % piece
	var source: Node3D = load(path).instantiate()
	var scale_factor := 0.75 if piece.begins_with("dungeon/") else 3.0
	var top := 0.0
	for mesh: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		var transform := Transform3D.IDENTITY
		var node: Node3D = mesh
		while node != source:
			transform = node.transform*transform
			node = node.get_parent()
		top = maxf(top,(transform*mesh.get_aabb()).end.y*scale_factor)
	source.free()
	_floor_heights[piece] = top
	return top

func _chain(parent: Node3D, from: Vector3, to: Vector3) -> void:
	var direction := (to-from).normalized()
	var count := clampi(ceili(from.distance_to(to)/0.075),2,24)
	for i in count:
		var t: float = (i+0.5)/count
		var link := P.ring(parent,0.047,from.lerp(to,t)-Vector3(0,sin(t*PI)*0.07,0),IRON)
		link.scale = Vector3(0.8,0.8,1.35)
		link.quaternion = Quaternion(Vector3.FORWARD,direction)*Quaternion(Vector3.FORWARD,PI*0.5 if i%2 else 0.0)
