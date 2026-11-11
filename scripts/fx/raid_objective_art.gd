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
	# The existing closed shell and hinged lid remain; the district's seal is visible before use.
	P.box(art,Vector3(0.40,0.26,0.025),Vector3(0,0.31,0.66),binding)
	var seal := P.cylinder(art,0.075,0.024,Vector3(0,0.30,0.69),Color("785047"))
	seal.rotation.x = PI/2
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
	if animated:
		var tween := lid.create_tween()
		tween.tween_property(lid,"rotation:x",-1.1,0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else: lid.rotation.x = -1.1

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
