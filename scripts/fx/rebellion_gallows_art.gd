extends Node3D
## Dressing follows the existing job's scaffold, traps, ropes and condemned parents.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const CIVILIAN := preload("res://scripts/fx/rebellion_civilian_art.gd")
const WOOD := Color("514032")
const IRON := Color("454640")
const ROPE := Color("8b7757")
var job: Node
var people:Array[Dictionary]=[]

static func dress(for_job:Node)->Node3D:
	if not is_instance_valid(for_job) or for_job.get_script().resource_path!="res://scripts/raid/gallows_job.gd":return null
	if for_job.scaffold.has_node("RebellionGallowsArt"):return for_job.scaffold.get_node("RebellionGallowsArt")
	var art:=new()
	art.name="RebellionGallowsArt"
	art.job=for_job
	for_job.scaffold.add_child(art)
	art._build()
	return art

func _build()->void:
	var retained:Array=[]
	for entry:Dictionary in job.condemned:retained.append_array([entry.trap,entry.rope])
	for child in job.scaffold.get_children():
		if child is MeshInstance3D and child not in retained:child.visible=false
	# The continuous old deck is hidden. These boards leave actual apertures for the traps.
	for z in [-0.735,0.735]:
		for i in 8:P.box(self,Vector3(0.688,0.12,0.53),Vector3(-2.45+i*0.7,1.14,z),WOOD.lightened(0.024*(i%3)))
	for gap in [Vector2(-2.8,-2.35),Vector2(-1.45,-0.45),Vector2(0.45,1.45),Vector2(2.35,2.8)]:
		P.box(self,Vector3(gap.y-gap.x-0.012,0.12,0.9),Vector3((gap.x+gap.y)/2,1.14,0),WOOD)
	for side in [-1.0,1.0]:
		P.box(self,Vector3(5.6,0.18,0.12),Vector3(0,1.06,side*0.93),WOOD.darkened(0.13))
		for x in [-2.64,2.64]:
			P.box(self,Vector3(0.25,1.08,0.25),Vector3(x,0.54,side*0.82),WOOD.darkened(0.13))
		P.box(self,Vector3(0.27,2.60,0.25),Vector3(side*2.65,2.5,0),WOOD.darkened(0.07))
		A.bar(self,Vector3(side*2.61,2.72,0),Vector3(side*1.90,3.48,0),0.085,WOOD.lightened(0.03))
		for y in [1.42,3.56]:
			P.box(self,Vector3(0.29,0.12,0.27),Vector3(side*2.65,y,0),IRON)
			_stud(Vector3(side*2.65,y,0.146))
	P.box(self,Vector3(5.6,0.22,0.25),Vector3(0,3.59,0),WOOD)
	# Joint pegs and sparse end splits stay part of the timber surfaces.
	for x in [-2.25,2.25]:
		_stud(Vector3(x,3.59,0.132))
		P.box(self,Vector3(0.27,0.012,0.012),Vector3(x+0.12,3.53,0.128),WOOD.darkened(0.45))
	var lever:=Node3D.new()
	lever.name="LeverArt"
	add_child(lever)
	P.box(lever,Vector3(0.28,0.13,0.28),Vector3(2.3,1.265,-0.5),IRON)
	A.bar(lever,Vector3(2.3,1.3,-0.5),Vector3(2.3,2.1,-0.38),0.038,IRON)
	var grip:=P.cylinder(lever,0.07,0.28,Vector3(2.3,2.1,-0.38),WOOD.lightened(0.10))
	grip.rotation.z=PI/2
	for i in job.condemned.size():
		var entry:Dictionary=job.condemned[i]
		var trap:MeshInstance3D=entry.trap
		_hide_geometry(trap)
		var boards:=Node3D.new()
		boards.name="TrapBoards"
		trap.add_child(boards)
		for plank in 4:P.box(boards,Vector3(0.213,0.06,0.88),Vector3(-0.33+plank*0.22,0,0),WOOD.darkened(0.07*(plank%2)))
		for z in [-0.30,0.30]:P.box(boards,Vector3(0.85,0.014,0.055),Vector3(0,0.037,z),IRON)
		var old:Node3D=entry.node.get_node("Figure")
		for mesh:MeshInstance3D in old.find_children("*","MeshInstance3D",true,false):mesh.visible=false
		var civilian:Node3D=CIVILIAN.build(old,["Rogue","Mage","Barbarian"][i%3],[Color("62574a"),Color("50554d"),Color("66523f")][i%3])
		_hide_geometry(entry.rope)
		var rope_art:=Node3D.new()
		rope_art.name="FittedRope"
		add_child(rope_art)
		var cords:Array[MeshInstance3D]=[]
		for segment in 3:cords.append(P.cylinder(rope_art,0.022,1.0,Vector3.ZERO,ROPE))
		var loop_mesh:=TorusMesh.new()
		loop_mesh.inner_radius=0.245
		loop_mesh.outer_radius=0.285
		loop_mesh.rings=12
		loop_mesh.ring_segments=6
		var loop:=P.mesh(rope_art,loop_mesh,Vector3.ZERO,ROPE)
		var knots:Array[MeshInstance3D]=[]
		for coil in 4:knots.append(P.ring(rope_art,0.046,Vector3.ZERO,ROPE))
		people.append({"entry":entry,"civilian":civilian,"cords":cords,"loop":loop,"knots":knots,"rope_art":rope_art,"side":-1.0 if i==2 else 1.0})
	_process(0.0)

func _hide_geometry(mesh:MeshInstance3D)->void:
	# Keep the original node, mesh and gameplay transform, without hiding its new children.
	mesh.transparency=1.0
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.gi_mode=GeometryInstance3D.GI_MODE_DISABLED

func _stud(at:Vector3)->void:
	var peg:=P.cylinder(self,0.045,0.018,at,IRON)
	peg.rotation.x=PI/2

func _segment(mesh:MeshInstance3D,from:Vector3,to:Vector3)->void:
	var basis:=Basis(Quaternion(Vector3.UP,(to-from).normalized()))
	mesh.global_transform=Transform3D(basis.scaled_local(Vector3(1,maxf(from.distance_to(to),0.001),1)),(from+to)*0.5)

func _collar(person:Dictionary)->Vector3:
	return person.civilian.neck_point()+person.entry.node.global_basis*Vector3(0,-0.035,0.045)

func _rope_points(person:Dictionary)->PackedVector3Array:
	var entry:Dictionary=person.entry
	var top:Vector3=entry.rope.to_global(Vector3(0,0.5,0))
	if entry.state=="cut":return PackedVector3Array([top,entry.rope.to_global(Vector3(0,-0.5,0))])
	var collar:=_collar(person)
	# The stock hood is broad. Route the cord beside it, then into the collar, not through the head.
	var side:Vector3=entry.node.global_basis*Vector3(person.side*0.53,0,-0.14)
	return PackedVector3Array([top,collar+side+Vector3.UP*0.75,collar+side+Vector3.UP*0.08,collar+entry.node.global_basis*Vector3(person.side*0.255,0,-0.06)])

func _process(_delta:float)->void:
	if not is_instance_valid(job):return
	for person:Dictionary in people:
		var entry:Dictionary=person.entry
		var civilian:Node3D=person.civilian
		if not is_instance_valid(entry.node) or not is_instance_valid(civilian):continue
		var cut:bool=entry.state=="cut"
		var angle:float=entry.trap.rotation.x
		entry.trap.get_node("TrapBoards").position=Vector3(0,-0.44*sin(angle),0.44*(1.0-cos(angle)))
		civilian.set_pose((&"running" if entry.node.position.y<0.05 else &"cut") if cut else StringName(entry.state))
		var points:=_rope_points(person)
		for segment in points.size()-1:_segment(person.cords[segment],points[segment],points[segment+1])
		if cut:
			person.cords[1].visible=false
			person.cords[2].visible=false
			person.loop.visible=false
			for knot:MeshInstance3D in person.knots:knot.visible=false
		else:
			person.loop.global_transform=Transform3D(entry.node.global_basis,_collar(person))
			for coil in person.knots.size():person.knots[coil].global_transform=Transform3D(entry.node.global_basis,points[2]+Vector3.UP*(0.018+coil*0.027))
