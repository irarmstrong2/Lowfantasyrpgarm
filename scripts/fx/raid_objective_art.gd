extends Node3D
## Visual-only dressing on the existing objectives and named shock troopers.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const SUPPLIES := preload("res://scripts/fx/objective_supply_parts.gd")
const IRON := Color("434945")
const PAPER := Color("b5a78a")
const BINDINGS := {&"quays":"726448",&"tanners_row":"684f3b",&"weavers_steps":"3d4f60",&"goldsmiths_walk":"817047",&"bourse":"555b42",&"treasury":"404a44"}
var dressed := false

func _ready() -> void:
	var enemies := get_parent().get_node_or_null("Enemies")
	if enemies: enemies.child_entered_tree.connect(_on_enemy_added)
	_dress_raid.call_deferred()

func _dress_raid() -> void:
	var raid := get_parent()
	while is_inside_tree() and not raid.nav_ready:
		await get_tree().process_frame
	if not is_inside_tree(): return
	for depot: Node3D in raid.depots: dress_depot(depot,raid.district)
	if raid.dispatch_job: dress_chest(raid.dispatch_job.chest,raid.district)
	for enemy in raid.get_node("Enemies").get_children(): _on_enemy_added(enemy)
	dressed = true

func _on_enemy_added(enemy: Node) -> void:
	if enemy.has_meta(&"lieutenant"): dress_lieutenant.call_deferred(enemy)

static func dress_depot(depot: Node3D, district: StringName) -> void:
	if depot.has_node("DistrictSupplyArt"): return
	for name in ["Crates","Barrel","Box"]:
		var prop := depot.get_node_or_null(name) as Node3D
		if prop: prop.visible = false
	var skin := Node3D.new()
	skin.name = "DistrictSupplyArt"
	skin.set_meta(&"district",district)
	depot.add_child(skin)
	SUPPLIES.build(skin,district)

static func dress_chest(chest: Node3D, district: StringName) -> void:
	var shell := chest.get_node_or_null("Chest") as Node3D
	if shell == null or shell.has_node("DistrictDispatchArt"): return
	for mesh:MeshInstance3D in shell.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var source:=mesh.get_active_material(surface) as BaseMaterial3D
			if source:
				var matte:=source.duplicate() as BaseMaterial3D
				matte.albedo_color*=Color(0.62,0.64,0.62)
				matte.roughness=0.96
				matte.metallic_specular=0.15
				mesh.set_surface_override_material(surface,matte)
	var art := Node3D.new()
	art.name = "DistrictDispatchArt"
	art.set_meta(&"district",district)
	shell.add_child(art)
	var binding := Color(BINDINGS.get(district,"726448"))
	_closed_chest(shell,art,district)
	var contents := Node3D.new()
	contents.name = "Contents"
	art.add_child(contents)
	match district:
		&"quays":
			var board := Node3D.new()
			board.position = Vector3(-0.32,0.48,0.12)
			board.rotation.x = -0.55
			contents.add_child(board)
			P.box(board,Vector3(0.65,0.47,0.045),Vector3(0,0.21,0),PAPER)
			for row in 2:
				for col in 4: P.box(board,Vector3(0.018,0.12,0.008),Vector3(-0.20+col*0.11,0.12+row*0.19,0.028),Color("514936"))
			for i in 3: P.box(contents,Vector3(0.41,0.025,0.74),Vector3(0.30,0.49+i*0.035,0),PAPER.darkened(i*0.06))
		&"tanners_row":
			for z in [-0.25,0.19]:
				var roll := P.cylinder(contents,0.14,1.12,Vector3(0,0.60,z),PAPER)
				roll.rotation.z = PI/2
				var strap := P.cylinder(contents,0.147,0.13,Vector3(0,0.60,z),binding)
				strap.rotation.z = PI/2
		&"weavers_steps":
			for z in [-0.27,0.18]:
				P.cylinder(contents,0.14,0.33,Vector3(-0.38,0.62,z),binding)
				for y in [0.46,0.80]: P.cylinder(contents,0.19,0.035,Vector3(-0.38,y,z),Color("8b7755"))
			A.book(contents,Vector3(0.29,0.49,0),Color("797355"),1.05)
			P.box(contents,Vector3(0.17,0.014,0.87),Vector3(0.25,0.67,0.10),PAPER)
		&"goldsmiths_walk":
			var book := A.book(contents,Vector3(0,0.48,0),binding,1.55)
			book.rotation.y = 0.12
			for i in 7:
				var link := P.ring(contents,0.063,Vector3(-0.43+i*0.145,0.73,0.17),IRON)
				link.rotation.x = PI/2 if i%2==0 else 0
			P.cylinder(contents,0.13,0.025,Vector3(0.12,0.72,-0.15),Color("8e784d"))
		&"bourse":
			for i in 3:
				var book := A.book(contents,Vector3(-0.07+i*0.06,0.46+i*0.15,0),binding,1.35)
				book.rotation.y = (i-1)*0.05
			P.cylinder(contents,0.09,0.024,Vector3(0.15,0.95,0.05),Color("72473e"))
		&"treasury", _:
			var register := A.book(contents,Vector3(0,0.51,0),binding,1.55)
			register.rotation.z = -0.12
			var ring := P.ring(contents,0.11,Vector3(0.05,0.82,0.08),IRON.lightened(0.15))
			ring.rotation.x = PI/2
			P.box(contents,Vector3(0.045,0.025,0.29),Vector3(0.05,0.82,0.30),IRON.lightened(0.15))
			P.box(contents,Vector3(0.12,0.025,0.055),Vector3(0.09,0.82,0.42),IRON.lightened(0.15))
	chest.used.connect(func(_used: Node3D) -> void: _open_chest(chest))
	if chest.spent: _open_chest(chest,false)

static func _open_chest(chest: Node3D, animated := true) -> void:
	var lid := chest.get_node("Chest").find_child("chest_lid",true,false) as Node3D
	if lid == null: return
	var seal:=chest.get_node_or_null("Chest/DistrictDispatchArt/DispatchSeal") as Node3D
	if seal:seal.visible=false # The wax fastening breaks; body fittings remain in place.
	if animated:
		var tween := lid.create_tween()
		tween.tween_property(lid,"rotation:x",-1.1,0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else: lid.rotation.x = -1.1

static func _closed_chest(shell:Node3D,art:Node3D,district:StringName)->void:
	var body:=Node3D.new()
	body.name="ClosedBodyFittings"
	art.add_child(body)
	var original_lid:=shell.find_child("chest_lid",true,false) as Node3D
	var lid:=Node3D.new()
	lid.name="ClosedLidFittings"
	original_lid.add_child(lid)
	# Author in the shell's closed coordinates, but parent every lid fitting to its hinge.
	lid.transform=original_lid.transform.affine_inverse()
	var seal:=Node3D.new()
	seal.name="DispatchSeal"
	art.add_child(seal)
	var wax:=P.cylinder(seal,0.085,0.025,Vector3(0,0.30,0.705),Color("815248"))
	wax.rotation.x=PI/2
	match district:
		&"quays":
			# The levy office's pale scoring boards sit under the original iron hoops.
			for z in [-0.13,0.13]:
				P.box(lid,Vector3(1.48,0.035,0.21),Vector3(0,1.218,z),Color("b1a080"))
				for i in 5:P.box(lid,Vector3(0.035,0.009,0.13),Vector3(-0.25+i*0.12,1.24,z),Color("4c4637"))
			P.box(lid,Vector3(0.62,0.24,0.035),Vector3(0,0.83,0.615),Color("b1a080"))
			for i in 4:P.box(lid,Vector3(0.025,0.16,0.012),Vector3(-0.20+i*0.13,0.83,0.639),Color("4c4637"))
			P.box(body,Vector3(0.40,0.26,0.035),Vector3(0,0.30,0.66),Color("857557"))
		&"tanners_row":
			# Broad cured hide wraps the trunk; irregular cut edges distinguish it from metal.
			_ribbon(lid,0,0.69,Color("80513a"),0.012,true)
			P.box(body,Vector3(0.70,0.42,0.035),Vector3(0,0.24,0.64),Color("754a36"))
			for x in [-0.25,0.25]:
				P.box(body,Vector3(0.055,0.37,0.04),Vector3(x,0.24,0.665),Color("a1855e"))
				for y in [0.12,0.25,0.38]:P.box(body,Vector3(0.065,0.018,0.015),Vector3(x,y,0.69),Color("c0a783"))
			for side in [-1.0,1.0]:
				P.box(body,Vector3(0.035,0.30,0.58),Vector3(side*0.815,0.27,0),Color("754a36"))
		&"weavers_steps":
			_ribbon(lid,0,0.70,Color("3d5b6a"),0.018)
			P.box(body,Vector3(0.69,0.39,0.035),Vector3(0,0.24,0.645),Color("3d5b6a"))
			# A bold measuring tape crosses the blue cloth, secured against the two hoops.
			P.box(lid,Vector3(1.54,0.016,0.13),Vector3(0,1.313,-0.09),Color("beb193"))
			for x in [-0.65,-0.45,-0.25,-0.05,0.15,0.35,0.55]:P.box(lid,Vector3(0.014,0.005,0.07),Vector3(x,1.324,-0.10),Color("5c594b"))
			for x in [-0.16,0.15]:
				var thread:=P.cylinder(lid,0.054,0.14,Vector3(x,1.258,0.13),Color("8d7959"))
				thread.rotation.z=PI/2
				for end in [-0.079,0.079]:
					var flange:=P.cylinder(lid,0.062,0.018,Vector3(x+end,1.258,0.13),Color("a8936d"))
					flange.rotation.z=PI/2
		&"goldsmiths_walk":
			# Keep the original shell, but its black iron finish and corner shoes read as a strongbox.
			for mesh:MeshInstance3D in shell.find_children("*","MeshInstance3D",true,false):
				if mesh.name in [&"chest",&"chest_lid"]:mesh.material_override=P.material(Color("353d39"))
			for x in [-0.77,0.77]:
				for z in [-0.53,0.53]:P.box(body,Vector3(0.12,0.43,0.18),Vector3(x,0.23,z),Color("6b746b"))
			for x in [-0.78,0.78]:_ribbon(lid,x,0.10,Color("74776b"),0.018)
			for index in 7:
				var z:float=-0.36+index*0.12
				var lift:=0.032 if index%2==1 else 0.018
				var link:=P.ring(lid,0.078,Vector3(0,_roof_height(z)+lift,z),Color("a18f61"))
				link.rotation.z=PI/2 if index%2==1 else 0.0
			P.box(body,Vector3(0.34,0.27,0.035),Vector3(0,0.28,0.66),Color("8a794f"))
		&"bourse":
			P.box(body,Vector3(1.23,0.32,0.035),Vector3(0,0.26,0.655),Color("556044"))
			# Paybooks travel strapped to the lid as a complete bundle, not loose floating goods.
			P.box(lid,Vector3(0.67,0.075,0.40),Vector3(0,1.241,0),PAPER)
			for y in [1.199,1.286]:P.box(lid,Vector3(0.70,0.016,0.43),Vector3(0,y,0),Color("556044"))
			for x in [-0.25,0.25]:_ribbon(lid,x,0.09,Color("4a3d30"),0.15)
			for x in [-0.25,0.25]:P.box(body,Vector3(0.09,0.35,0.042),Vector3(x,0.25,0.68),Color("4a3d30"))
		&"treasury",_:
			wax.position=Vector3(0.25,0.17,0.71) # Seal the register band beside the raised keyplate.
			for x in [-0.22,0.22]:
				_ribbon(lid,x,0.20,Color("747e76"),0.06)
				P.box(body,Vector3(0.20,0.42,0.045),Vector3(x,0.24,0.655),Color("59655c"))
			P.box(body,Vector3(0.36,0.31,0.045),Vector3(0,0.27,0.69),Color("ae9561"))
			var hole:=P.cylinder(body,0.07,0.012,Vector3(0,0.32,0.719),Color("303b35"))
			hole.rotation.x=PI/2
			P.box(body,Vector3(0.06,0.10,0.014),Vector3(0,0.25,0.72),Color("303b35"))
			var keyring:=P.ring(body,0.12,Vector3(0.81,0.34,0.04),Color("929c8c"))
			keyring.rotation.z=PI/2
			for z in [-0.03,0.10]:
				P.box(body,Vector3(0.026,0.24,0.035),Vector3(0.815,0.16,z),Color("929c8c"))
				P.box(body,Vector3(0.026,0.045,0.09),Vector3(0.815,0.06,z+0.025),Color("929c8c"))

static func _roof_height(z:float)->float:
	var distance:=absf(z)
	if distance<=0.22:return 1.215
	if distance<=0.46:return lerpf(1.215,1.08,(distance-0.22)/0.24)
	if distance<=0.59:return lerpf(1.08,0.84,(distance-0.46)/0.13)
	return lerpf(0.84,0.62,clampf((distance-0.59)/0.03,0.0,1.0))

static func _ribbon(parent:Node3D,x:float,width:float,colour:Color,rise:float=0.0,ragged:=false)->void:
	var stops:=[-0.62,-0.59,-0.46,-0.22,0.22,0.46,0.59,0.62]
	for index in stops.size()-1:
		var a:float=stops[index]
		var b:float=stops[index+1]
		var top_a:=_roof_height(a)+rise*(1.0-clampf(absf(a)/0.62,0.0,1.0))
		var top_b:=_roof_height(b)+rise*(1.0-clampf(absf(b)/0.62,0.0,1.0))
		var edge:=0.028 if ragged and index%2==0 else 0.0
		P.panel(parent,PackedVector3Array([Vector3(x-width*0.5,top_a,a),Vector3(x+width*0.5+edge,top_a,a),Vector3(x+width*0.5-edge,top_b,b),Vector3(x-width*0.5,top_b,b)]),colour)

static func dress_lieutenant(enemy: Node) -> void:
	if not is_instance_valid(enemy) or not enemy.has_meta(&"lieutenant"): return
	var wrapper := enemy.get_node_or_null("Body/Model") as Node3D
	if wrapper == null or not is_instance_valid(wrapper._instance): return
	var skeleton := wrapper._instance.find_child("Skeleton3D",true,false) as Skeleton3D
	if skeleton == null or skeleton.has_node("LieutenantMantle"): return
	var cape:=wrapper._instance.find_child("Barbarian_Cape",true,false) as Node3D
	if cape: cape.visible=false
	var chest := BoneAttachment3D.new()
	chest.name = "LieutenantMantle"
	chest.bone_name = "chest"
	skeleton.add_child(chest)
	var ochre := Color("89703d")
	for segment in 12:
		var a := TAU*segment/12.0
		var b := TAU*(segment+1)/12.0
		P.panel(chest,PackedVector3Array([Vector3(sin(a)*0.23,0.42,cos(a)*0.23),Vector3(sin(b)*0.23,0.42,cos(b)*0.23),Vector3(sin(b)*0.78,0.12-(segment%2)*0.07,cos(b)*0.49),Vector3(sin(a)*0.78,0.12-((segment+1)%2)*0.07,cos(a)*0.49)]),ochre,wrapper._overlay)
	P.mesh(chest,SphereMesh.new(),Vector3(0.30,0.31,0.40),IRON.lightened(0.20),wrapper._overlay).scale = Vector3.ONE*0.10
	var head := BoneAttachment3D.new()
	head.name = "LieutenantHelm"
	head.bone_name = "head"
	skeleton.add_child(head)
	for ring in 3:
		var low := float(ring)/3.0*PI/2
		var high := float(ring+1)/3.0*PI/2
		for segment in 10:
			var a := TAU*segment/10.0
			var b := TAU*(segment+1)/10.0
			P.panel(head,PackedVector3Array([_dome(a,low),_dome(b,low),_dome(b,high),_dome(a,high)]),IRON.lightened(ring*0.025),wrapper._overlay)
	for side in [-1.0,1.0]:
		P.box(head,Vector3(0.10,0.31,0.38),Vector3(side*0.51,0.40,0.06),IRON,wrapper._overlay)
	# Low iron ridge, not a feather plume: readable above the shock trooper's broad silhouette.
	P.panel(head,PackedVector3Array([Vector3(-0.045,0.96,-0.44),Vector3(-0.045,1.23,-0.25),Vector3(-0.045,1.26,0.18),Vector3(-0.045,1.04,0.45)]),IRON.lightened(0.18),wrapper._overlay)
	P.box(head,Vector3(0.095,0.12,0.57),Vector3(0,1.15,0),IRON.lightened(0.10),wrapper._overlay)

static func _dome(angle: float, rise: float) -> Vector3:
	return Vector3(sin(angle)*cos(rise)*0.59,0.55+sin(rise)*0.56,cos(angle)*cos(rise)*0.56)
