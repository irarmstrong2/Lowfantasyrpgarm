extends Node3D
## A visual observer of the original informer job. Choices, paths, timing and rewards stay theirs.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const CIVILIAN := preload("res://scripts/fx/rebellion_civilian_art.gd")
const WOOD := Color("514032")
const IRON := Color("4b4e46")
const PAPER := Color("b6a68a")
const ROPE := Color("8b7757")
const LOOKS := {
	"chandler":["Knight",Color("574738")],
	"goldsmith":["Mage",Color("4a414c")],
	"turnkey":["Barbarian",Color("4c5047")],
}
var job: Node
var civilian: Node3D
var letter: Node3D
var sign: Node3D
var rope_art: Node3D
var cords: Array[MeshInstance3D] = []
var loop: MeshInstance3D
var knots: Array[MeshInstance3D] = []
var pose: StringName

static func dress(for_job: Node) -> Node3D:
	if not is_instance_valid(for_job) or for_job.get_script().resource_path!="res://scripts/raid/collaborator_job.gd":return null
	if for_job.section.has_node("RebellionInformerArt"):return for_job.section.get_node("RebellionInformerArt")
	var art:=new()
	art.name="RebellionInformerArt"
	art.job=for_job
	for_job.section.add_child(art)
	art._build()
	return art

func _build() -> void:
	var trade: String=job.trade()
	var look: Array=LOOKS.get(trade,LOOKS.chandler)
	var old: Node3D=job.informer.get_node("Figure")
	for mesh: MeshInstance3D in old.find_children("*","MeshInstance3D",true,false):mesh.visible=false
	civilian=CIVILIAN.build(old,look[0],look[1],false,{"bound":false,"floor_offset":0.0,"body_family":"Mage","plain_coat":true})
	var head:=_anchor("head","InformerCap")
	_cap(head,look[1].darkened(0.18))
	var chest:=_anchor("chest","InformerCoat")
	for side in [-1.0,1.0]:
		P.panel(chest,PackedVector3Array([Vector3(side*0.025,0.17,0.37),Vector3(side*0.22,0.34,0.30),Vector3(side*0.30,0.14,0.34),Vector3(side*0.12,-0.05,0.40)]),look[1].lightened(0.10))
	for y in [-0.08,-0.21]:P.box(chest,Vector3(0.035,0.035,0.018),Vector3(0,y,0.385),Color("3c342c"))
	if trade=="chandler":
		P.panel(chest,PackedVector3Array([Vector3(-0.25,-0.20,0.38),Vector3(0.25,-0.20,0.38),Vector3(0.26,-0.56,0.34),Vector3(-0.26,-0.56,0.34)]),Color("81735a"))
		for at in [Vector3(-0.14,-0.32,0.385),Vector3(0.09,-0.44,0.368)]:P.box(chest,Vector3(0.075,0.045,0.008),at,Color("a49472"))
	elif trade=="goldsmith":
		var seal:=P.ring(chest,0.075,Vector3(0.29,-0.18,0.39),Color("998358"))
		seal.rotation.x=PI/2
	else:
		var keys:=Node3D.new()
		keys.name="TurnkeyKeys"
		keys.position=Vector3(0.31,-0.20,0.37)
		chest.add_child(keys)
		P.ring(keys,0.09,Vector3.ZERO,IRON).rotation.x=PI/2
		for i in 3:
			P.cylinder(keys,0.018,0.27,Vector3(-0.06+i*0.06,-0.20,0),IRON)
			P.box(keys,Vector3(0.065,0.04,0.027),Vector3(-0.035+i*0.06,-0.31,0),IRON)
	letter=Node3D.new()
	letter.name="InformerLetter"
	chest.add_child(letter)
	letter.position=Vector3(0,-0.07,0.47)
	P.box(letter,Vector3(0.32,0.38,0.025),Vector3.ZERO,PAPER)
	P.panel(letter,PackedVector3Array([Vector3(-0.16,0.19,0.014),Vector3(0.16,0.19,0.014),Vector3(0,0.035,0.018)]),PAPER.lightened(0.08))
	P.box(letter,Vector3(0.055,0.05,0.008),Vector3(0,0.03,0.023),Color("664439"))
	sign=job.section.get_node("InformerSign")
	_sign(trade)
	job.rope.transparency=1.0
	job.rope.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	job.rope.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	rope_art=Node3D.new()
	rope_art.name="InformerFittedRope"
	add_child(rope_art)
	for segment in 3:cords.append(P.cylinder(rope_art,0.022,1.0,Vector3.ZERO,ROPE))
	var torus:=TorusMesh.new()
	torus.inner_radius=0.21
	torus.outer_radius=0.25
	torus.rings=12
	torus.ring_segments=6
	loop=P.mesh(rope_art,torus,Vector3.ZERO,ROPE)
	for coil in 4:knots.append(P.ring(rope_art,0.045,Vector3.ZERO,ROPE))
	_process(0.0)

func _anchor(bone: String,label: String) -> BoneAttachment3D:
	var anchor:=BoneAttachment3D.new()
	anchor.name=label
	anchor.bone_name=bone
	civilian.rig.add_child(anchor)
	return anchor

func _cap(parent: Node3D,colour: Color) -> void:
	# Fit around the original hair crown; no head vertices, expression or skin are changed.
	var height: float=civilian.head.get_aabb().end.y-civilian.rig.get_bone_global_rest(civilian.rig.find_bone("head")).origin.y
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a:=TAU*i/12.0
		var b:=TAU*(i+1)/12.0
		var low_a:=Vector3(sin(a)*0.58,height-0.20,cos(a)*0.54)
		var low_b:=Vector3(sin(b)*0.58,height-0.20,cos(b)*0.54)
		var high_a:=Vector3(sin(a)*0.59,height-0.035,cos(a)*0.55-0.035)
		var high_b:=Vector3(sin(b)*0.59,height-0.035,cos(b)*0.55-0.035)
		for point in [low_a,high_b,low_b,low_a,high_a,high_b,high_a,Vector3(-0.08,height+0.09,-0.08),high_b]:surface.add_vertex(point)
	surface.generate_normals()
	P.mesh(parent,surface.commit(),Vector3.ZERO,colour)
	P.panel(parent,PackedVector3Array([Vector3(-0.44,height-0.205,0.29),Vector3(0.44,height-0.205,0.29),Vector3(0.41,height-0.24,0.64),Vector3(0,height-0.25,0.73),Vector3(-0.41,height-0.24,0.64)]),colour.darkened(0.12))

func _sign(trade: String) -> void:
	for child in sign.get_children():
		if child is MeshInstance3D:child.visible=false
	var art:=Node3D.new()
	art.name="TradeSignArt"
	art.set_meta("trade",trade)
	sign.add_child(art)
	P.box(art,Vector3(0.20,3.0,0.20),Vector3(0,1.5,0),WOOD)
	P.box(art,Vector3(1.4,0.15,0.15),Vector3(-0.60,2.9,0),WOOD)
	A.bar(art,Vector3(0,2.30,0),Vector3(-0.60,2.84,0),0.045,WOOD.darkened(0.10))
	for y in [0.18,2.75]:P.box(art,Vector3(0.22,0.08,0.22),Vector3(0,y,0),IRON)
	var board:=Node3D.new()
	board.name="TradeBoard"
	board.position=Vector3(-0.22,2.45,0)
	art.add_child(board)
	P.box(board,Vector3(0.60,0.55,0.07),Vector3.ZERO,WOOD.darkened(0.18))
	for x in [-0.27,0.27]:P.box(board,Vector3(0.035,0.55,0.018),Vector3(x,0,0.043),IRON)
	for x in [-0.42,-0.02]:A.bar(art,Vector3(x,2.86,0),Vector3(x,2.73,0),0.018,IRON)
	if trade=="chandler":
		for i in 3:
			var x: float=(i-1)*0.15
			P.box(board,Vector3(0.08,0.26 if i==1 else 0.20,0.026),Vector3(x,-0.015,0.052),Color("bead87"))
			P.panel(board,PackedVector3Array([Vector3(x-0.035,0.14,0.07),Vector3(x,0.23,0.07),Vector3(x+0.035,0.14,0.07)]),Color("ab864f"))
	elif trade=="goldsmith":
		P.ring(board,0.19,Vector3(0,-0.015,0.07),Color("a58c59")).rotation.x=PI/2
		P.box(board,Vector3(0.13,0.09,0.035),Vector3(0,0.17,0.08),Color("a58c59"))
	else:
		P.ring(board,0.11,Vector3(-0.12,0.12,0.07),Color("aaa58e")).rotation.x=PI/2
		A.bar(board,Vector3(-0.06,0.06,0.07),Vector3(0.16,-0.18,0.07),0.028,Color("aaa58e"))
		P.box(board,Vector3(0.11,0.05,0.035),Vector3(0.12,-0.19,0.075),Color("aaa58e"))
		# Slade's existing hanging point reads as the lodge's iron lamp-hook.
		A.bar(art,Vector3(-0.78,2.91,0),Vector3(-1.08,2.91,0),0.043,IRON)
		A.bar(art,Vector3(-1.08,2.91,0),Vector3(-1.08,2.79,0),0.043,IRON)

func _hold_letter() -> void:
	for side in ["l","r"]:
		var sign_x:=1.0 if side=="l" else -1.0
		var chest: Transform3D=civilian.rig.get_bone_global_pose(civilian.rig.find_bone("chest"))
		civilian._aim(civilian.rig.find_bone("upperarm."+side),civilian.rig.find_bone("lowerarm."+side),chest*Vector3(sign_x*0.40,-0.24,0.22))
		civilian._aim(civilian.rig.find_bone("lowerarm."+side),civilian.rig.find_bone("hand."+side),chest*Vector3(sign_x*0.13,-0.25,0.48))

func _collar() -> Vector3:
	return civilian.neck_point()+job.informer.global_basis*Vector3(0,-0.035,0.045)

func _rope_points() -> PackedVector3Array:
	var collar:=_collar()
	var side: Vector3=job.informer.global_basis*Vector3(-0.50,0,-0.12)
	return PackedVector3Array([job.rope.to_global(Vector3(0,0.25,0)),collar+side+Vector3.UP*0.72,collar+side+Vector3.UP*0.08,collar+job.informer.global_basis*Vector3(-0.22,0,-0.04)])

func _process(_delta: float) -> void:
	if not is_instance_valid(job) or not is_instance_valid(civilian):return
	var next: StringName=&"hanged" if job.choice==&"hang" else (&"running" if job.choice==&"run" else (&"walking" if job.choice==&"keep" else (&"kneeling" if job.talk.visible else &"idle")))
	if next!=pose:
		pose=next
		civilian.set_pose(pose)
		letter.visible=pose in [&"idle",&"kneeling"]
		if letter.visible:_hold_letter()
	rope_art.visible=job.rope.visible
	if rope_art.visible:
		var points:=_rope_points()
		for i in 3:
			var direction:=points[i+1]-points[i]
			cords[i].global_transform=Transform3D(Basis(Quaternion(Vector3.UP,direction.normalized())).scaled_local(Vector3(1,direction.length(),1)),(points[i]+points[i+1])*0.5)
		loop.global_transform=Transform3D(job.informer.global_basis,_collar())
		for i in knots.size():knots[i].global_transform=Transform3D(job.informer.global_basis,points[2]+Vector3.UP*(0.018+i*0.027))
