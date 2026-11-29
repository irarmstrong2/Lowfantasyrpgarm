extends Node3D
## Pose the existing figure under its rope; the fixture owns the sway and physics.
const P := preload("res://scripts/fx/art_parts.gd")
const WOOD := Color("514032")
const IRON := Color("454640")
const ROPE := Color("8b7757")
var body:Node3D
var pivot:Node3D
var wrapper:Node3D
var rig:Skeleton3D
var head:MeshInstance3D
var rope:MeshInstance3D
var board:Node3D
var label:Label3D
var timbers:Array[MeshInstance3D]=[]
var cords:Array[MeshInstance3D]=[]
var loop:MeshInstance3D
var knots:Array[MeshInstance3D]=[]
var ties:Array[MeshInstance3D]=[]
var _head_back:float

static func dress(for_body:Node3D)->Node3D:
	if not is_instance_valid(for_body) or not for_body is StaticBody3D or for_body.name!=&"Gibbet":return null
	if for_body.has_node("StreetGibbetArt"):return for_body.get_node("StreetGibbetArt")
	var hanged:Node3D=for_body.get_node_or_null("Hanged")
	if hanged==null:return null
	var existing:Node3D=null
	for child in hanged.get_children():
		if child.get("costume")==&"hanged":existing=child
	if existing==null or not is_instance_valid(existing.get("_instance")):return null
	var art:=new()
	art.name="StreetGibbetArt"
	art.body=for_body
	art.pivot=hanged
	art.wrapper=existing
	for_body.add_child(art)
	art._build()
	return art

func _build()->void:
	rig=wrapper._instance.find_child("Skeleton3D",true,false)
	for child:MeshInstance3D in wrapper._instance.find_children("*","MeshInstance3D",true,false):
		if String(child.name).contains("_Head"):head=child
	_pose_hanged()
	for child in body.get_children():
		if child is MeshInstance3D:
			timbers.append(child)
			child.material_override=P.material(WOOD.darkened(0.08 if child.position.y<0.2 else 0.0))
	for child in pivot.get_children():
		if child is MeshInstance3D:rope=child
		if child is Node3D:
			for words in child.get_children():
				if words is Label3D and words.text=="TRAITOR":
					board=child
					label=words
	# Small surface-fitted joints repeat the approved gallows finish, keeping all timber geometry.
	for y in [0.18,3.27]:P.box(self,Vector3(0.256,0.065,0.256),Vector3(-0.6,y,0),IRON)
	for x in [-0.6,-0.10]:
		var peg:=P.cylinder(self,0.027,0.016,Vector3(x,3.30,0.109),IRON)
		peg.rotation.x=PI/2
	for at in [Vector3(-0.648,0.80,0.122),Vector3(-0.56,2.34,0.122)]:
		P.box(self,Vector3(0.009,0.23,0.006),at,WOOD.darkened(0.43))
	P.box(self,Vector3(0.22,0.009,0.006),Vector3(0.62,3.26,0.102),WOOD.darkened(0.43))
	# Original rope stays in place as an anchor; only its box rendering is replaced.
	rope.transparency=1.0
	rope.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rope.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	for i in 3:cords.append(P.cylinder(self,0.022,1.0,Vector3.ZERO,ROPE))
	var ring:=TorusMesh.new()
	ring.inner_radius=0.225
	ring.outer_radius=0.265
	ring.rings=12
	ring.ring_segments=6
	loop=P.mesh(self,ring,Vector3.ZERO,ROPE)
	for i in 4:knots.append(P.ring(self,0.046,Vector3.ZERO,ROPE))
	var bounds:=AABB()
	var points:=_posed_vertices(head)
	for i in points.size():
		bounds=AABB(points[i],Vector3.ZERO) if i==0 else bounds.expand(points[i])
	_head_back=bounds.position.z-0.045
	_fit_board()
	for i in 2:ties.append(P.cylinder(self,0.011,1.0,Vector3.ZERO,ROPE.darkened(0.10)))
	_process(0.0)

func _pose_hanged()->void:
	var anchor:=pivot.to_local(neck_point())
	wrapper._tree.active=false
	wrapper.set_process(false)
	rig.reset_bone_poses()
	wrapper._player.play("Idle")
	wrapper._player.advance(0.25)
	wrapper._player.pause()
	wrapper.rotation.x=0.0
	rig.force_update_all_bone_transforms()
	for side in ["l","r"]:
		_aim_limb("upperarm."+side,"lowerarm."+side,Vector3(0,-1,0.05))
		_aim_limb("lowerarm."+side,"hand."+side,Vector3(0,-1,0.10))
		_aim_limb("upperleg."+side,"lowerleg."+side,Vector3(0,-1,0.03))
		_aim_limb("lowerleg."+side,"foot."+side,Vector3(0,-1,-0.05))
	var neck:=rig.find_bone("head")
	rig.set_bone_pose_rotation(neck,rig.get_bone_pose_rotation(neck)*Quaternion(Vector3.RIGHT,0.30))
	rig.force_update_all_bone_transforms()
	wrapper.position+=anchor-pivot.to_local(neck_point())

func _aim_limb(name:String,child_name:String,direction:Vector3)->void:
	var bone:=rig.find_bone(name)
	var child:=rig.find_bone(child_name)
	var pose:=rig.get_bone_global_pose(bone)
	var current:=rig.get_bone_global_pose(child).origin-pose.origin
	var aimed:=Basis(Quaternion(current.normalized(),direction.normalized()))*pose.basis
	var parent:=rig.get_bone_parent(bone)
	var parent_basis:=rig.get_bone_global_pose(parent).basis if parent>=0 else Basis.IDENTITY
	rig.set_bone_pose_rotation(bone,(parent_basis.inverse()*aimed).get_rotation_quaternion())
	rig.force_update_all_bone_transforms()

func neck_point()->Vector3:
	return rig.global_transform*rig.get_bone_global_pose(rig.find_bone("head")).origin

func _collar_basis()->Basis:
	var chest:=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("chest")).origin
	var axis:Vector3=(neck_point()-chest).normalized()
	var forward:Vector3=pivot.global_basis.z
	forward=(forward-axis*forward.dot(axis)).normalized()
	return Basis(axis.cross(forward).normalized(),axis,forward)

func _collar()->Vector3:
	return neck_point()+_collar_basis()*Vector3(0,-0.035,0.02)

func _rope_points()->PackedVector3Array:
	var collar:=pivot.to_local(_collar())
	# The straight upper cord clears the actual posed hair/hood, then meets the collar's rear edge.
	var back:=Vector3(collar.x,collar.y+0.035,_head_back)
	var top:=rope.to_global(Vector3(0,0.375,0))
	var knot:=pivot.to_global(back)
	var collar_end:=_collar()-_collar_basis().z*0.245
	return PackedVector3Array([top,top.lerp(knot,0.5),knot,collar_end])

func _segment(part:MeshInstance3D,from:Vector3,to:Vector3)->void:
	var direction:=to-from
	part.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,direction.normalized())).scaled_local(Vector3(1,maxf(direction.length(),0.001),1)),(from+to)*0.5)

func _process(_delta:float)->void:
	if not is_instance_valid(rig) or not is_instance_valid(pivot):return
	var points:=_rope_points()
	for i in cords.size():_segment(cords[i],points[i],points[i+1])
	loop.global_transform=Transform3D(_collar_basis(),_collar())
	var cord_axis:Vector3=(points[1]-points[2]).normalized()
	var knot_basis:=Basis(Quaternion(Vector3.UP,cord_axis))
	for i in knots.size():knots[i].global_transform=Transform3D(knot_basis,points[2]+cord_axis*(0.018+i*0.027))
	for i in ties.size():
		var side:float=-1.0 if i==0 else 1.0
		_segment(ties[i],_collar()+_collar_basis()*Vector3(side*0.17,-0.02,0.14),board.to_global(Vector3(side*0.20,0.115,0.022)))

func _fit_board()->void:
	var torso:MeshInstance3D=null
	for mesh:MeshInstance3D in wrapper._instance.find_children("*","MeshInstance3D",true,false):
		if String(mesh.name).ends_with("_Body"):torso=mesh
	var points:=_posed_vertices(torso)
	var front:float=board.position.z-0.032
	var base:=0
	for surface in torso.mesh.get_surface_count():
		var arrays:Array=torso.mesh.surface_get_arrays(surface)
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		for i in range(0,indices.size(),3):
			var polygon:=PackedVector3Array([points[base+indices[i]],points[base+indices[i+1]],points[base+indices[i+2]]])
			for edge in [Vector3(0,board.position.x-0.25,1),Vector3(0,board.position.x+0.25,-1),Vector3(1,board.position.y-0.13,1),Vector3(1,board.position.y+0.13,-1)]:
				polygon=_clip(polygon,int(edge.x),edge.y,edge.z)
			for point in polygon:front=maxf(front,point.z)
		base+=(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	# Move only its original mounting, leaving the board mesh and original lettering intact.
	board.position.z=front+0.032
	for mesh in board.get_children():
		if mesh is MeshInstance3D:mesh.material_override=P.material(Color("97866b"))
	for x in [-0.22,0.22]:
		var nail:=P.cylinder(self,0.014,0.008,Vector3.ZERO,IRON)
		# New nails stay under the original moving board rather than altering its mesh.
		remove_child(nail)
		board.add_child(nail)
		nail.position=Vector3(x,0.10,0.019)
		nail.rotation.x=PI/2

static func _clip(points:PackedVector3Array,axis:int,edge:float,sign_value:float)->PackedVector3Array:
	var result:=PackedVector3Array()
	if points.is_empty():return result
	var previous:Vector3=points[-1]
	var previous_side:float=(previous[axis]-edge)*sign_value
	for point in points:
		var side:float=(point[axis]-edge)*sign_value
		if (side>=0)!=(previous_side>=0):result.append(previous.lerp(point,previous_side/(previous_side-side)))
		if side>=0:result.append(point)
		previous=point
		previous_side=side
	return result

func _posed_vertices(mesh:MeshInstance3D)->PackedVector3Array:
	var result:=PackedVector3Array()
	for surface in mesh.mesh.get_surface_count():
		var arrays:Array=mesh.mesh.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var influences:int=weights.size()/vertices.size()
		for i in vertices.size():
			var world:=Vector3.ZERO
			for j in influences:
				var weight:float=weights[i*influences+j]
				if weight<=0:continue
				var bind:int=bones[i*influences+j]
				var bone:int=rig.find_bone(mesh.skin.get_bind_name(bind))
				world+=(rig.global_transform*rig.get_bone_global_pose(bone)*mesh.skin.get_bind_pose(bind)*vertices[i])*weight
			result.append(pivot.to_local(world))
	return result
