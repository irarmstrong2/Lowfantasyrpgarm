extends Node3D
## Stock civilian rigs. Only poses, fitted clothing and surface colours change here.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const PALETTE := preload("res://shaders/character_wardrobe.gdshader")
const ROPE := Color("8b7757")
var model: Node3D
var rig: Skeleton3D
var head: MeshInstance3D
var hood: Node3D
var bindings: Node3D
var state: StringName
var _standing_neck := Vector3.ZERO
var _bound := true
var _floor_offset := 0.06
static var _hood: ArrayMesh
static var _clothing: Dictionary = {}

static func build(parent:Node3D,family:String,cloth:Color,hooded:=true,options:Dictionary={})->Node3D:
	var result:=new()
	result.name="CivilianArt"
	parent.add_child(result)
	result._build(family,cloth,hooded,options)
	return result

func _build(family:String,cloth:Color,hooded:bool,options:Dictionary)->void:
	_bound=options.get("bound",true)
	_floor_offset=options.get("floor_offset",0.06)
	var body_family:String=options.get("body_family",family)
	var plain_coat:bool=options.get("plain_coat",false)
	model=load("res://scripts/character_model.gd").new()
	model.name="StockCivilian"
	model.model=load("res://assets/characters/"+family+".glb")
	model.costume=&"civilian"
	model.hidden_parts=PackedStringArray([family+"_Hat",family+"_Cape",family+"_Helmet"])
	model.scale=Vector3.ONE*0.78
	model.tint=Color(0.86,0.82,0.75)
	add_child(model)
	model._tree.active=false
	model.set_process(false)
	rig=model._instance.find_child("Skeleton3D",true,false)
	head=model._instance.find_child(family+"_Head",true,false)
	if body_family!=family:
		# These stock clothes share all 41 named bones; the head and owning rig stay original.
		var donor:Node3D=load("res://assets/characters/"+body_family+".glb").instantiate()
		for suffix in ["Body","ArmLeft","ArmRight","LegLeft","LegRight"]:
			var target:MeshInstance3D=model._instance.find_child(family+"_"+suffix,true,false)
			var source:MeshInstance3D=donor.find_child(body_family+"_"+suffix,true,false)
			target.mesh=source.mesh
			target.skin=source.skin
		donor.free()
	for mesh:MeshInstance3D in model._instance.find_children("*","MeshInstance3D",true,false):
		if mesh==head:continue
		var part:=5 if "Arm" in String(mesh.name) else (6 if "Leg" in String(mesh.name) else 0)
		var key:=[body_family,part,cloth,plain_coat]
		if not _clothing.has(key):
			var finish:=ShaderMaterial.new()
			finish.shader=PALETTE
			finish.set_shader_parameter("family",["Knight","Rogue","Mage","Barbarian"].find(body_family))
			finish.set_shader_parameter("part",part)
			finish.set_shader_parameter("cloth",cloth)
			finish.set_shader_parameter("linen",cloth.lightened(0.12))
			finish.set_shader_parameter("leather",Color("453d32"))
			finish.set_shader_parameter("trim",cloth.darkened(0.14))
			finish.set_shader_parameter("steel",cloth.darkened(0.08))
			finish.set_shader_parameter("skin",cloth if plain_coat and part==0 else Color("af9177"))
			_clothing[key]=finish
		mesh.material_override=_clothing[key]
		# The garment override covers every surface. Release unused wrapper copies before drawing.
		for surface in mesh.mesh.get_surface_count():mesh.set_surface_override_material(surface,null)
	_stock_pose("Idle")
	model.position.y=_floor_offset
	if _bound:_bind_arms()
	_standing_neck=to_local(neck_point())
	hood=MeshInstance3D.new()
	hood.name="ClothHood"
	hood.mesh=_hood_mesh()
	hood.skin=head.skin
	hood.skeleton=head.skeleton
	hood.transform=head.transform
	hood.material_override=P.material(Color("6d6351"),true)
	hood.visible=hooded
	head.get_parent().add_child(hood)
	bindings=Node3D.new()
	bindings.name="WristBindings"
	add_child(bindings)
	bindings.visible=_bound
	if _bound:_make_bindings()
	state=&"waiting"

static func _hood_mesh()->ArrayMesh:
	if _hood:return _hood
	var source:Node3D=load("res://assets/characters/Rogue_Hooded.glb").instantiate()
	var original:MeshInstance3D=source.find_child("Rogue_Head_Hooded",true,false)
	_hood=ArrayMesh.new()
	for surface in original.mesh.get_surface_count():
		var arrays:Array=original.mesh.surface_get_arrays(surface)
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var keep:=PackedInt32Array()
		for i in range(0,indices.size(),3):
			var cell:=Vector2i(floori(uv[indices[i]].x*8.0),floori(uv[indices[i]].y*4.0))
			if cell.y==0 and cell.x in [0,1,2]:continue
			keep.append_array(indices.slice(i,i+3))
		arrays[Mesh.ARRAY_INDEX]=keep
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		for vertex in vertices.size():vertices[vertex]=Vector3(0,1.75,0)+(vertices[vertex]-Vector3(0,1.75,0))*1.12
		arrays[Mesh.ARRAY_VERTEX]=vertices
		if not keep.is_empty():_hood.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	source.free() # This resource inspection instance never enters the render tree.
	return _hood

func _stock_pose(clip:String)->void:
	rig.reset_bone_poses()
	model._player.play(clip)
	model._player.advance(0.25)
	model._player.pause()
	rig.force_update_all_bone_transforms()

func _aim(bone:int,child:int,target:Vector3)->void:
	var pose:=rig.get_bone_global_pose(bone)
	var current:=rig.get_bone_global_pose(child).origin-pose.origin
	var wanted:=target-pose.origin
	if current.length()<0.001 or wanted.length()<0.001:return
	var aimed:=Basis(Quaternion(current.normalized(),wanted.normalized()))*pose.basis
	var parent:=rig.get_bone_parent(bone)
	var parent_basis:=rig.get_bone_global_pose(parent).basis if parent>=0 else Basis.IDENTITY
	var local:=parent_basis.inverse()*aimed
	rig.set_bone_pose_rotation(bone,local.get_rotation_quaternion())
	rig.force_update_all_bone_transforms()

func _bind_arms()->void:
	for side in ["l","r"]:
		var sign:=1.0 if side=="l" else -1.0
		var upper:=rig.find_bone("upperarm."+side)
		var lower:=rig.find_bone("lowerarm."+side)
		var hand:=rig.find_bone("hand."+side)
		_aim(upper,lower,rig.to_local(model.to_global(Vector3(sign*0.40,0.70,0.24))))
		_aim(lower,hand,rig.to_local(model.to_global(Vector3(sign*0.14,0.66,0.45))))

func _limp_arms()->void:
	for side in ["l","r"]:
		var sign:=1.0 if side=="l" else -1.0
		var upper:=rig.find_bone("upperarm."+side)
		var lower:=rig.find_bone("lowerarm."+side)
		var hand:=rig.find_bone("hand."+side)
		_aim(upper,lower,rig.to_local(model.to_global(Vector3(sign*0.32,0.22,-0.65))))
		_aim(lower,hand,rig.to_local(model.to_global(Vector3(sign*0.23,0.15,-0.45))))

func _make_bindings()->void:
	var points:Array[Vector3]=[]
	var index:=0
	for side in ["l","r"]:
		var bone:=rig.get_bone_global_pose(rig.find_bone("hand."+side))
		var wrist:=bindings.to_local(rig.global_transform*bone.origin)
		points.append(wrist)
		for offset in [-0.018,0.018]:
			var cuff:MeshInstance3D=bindings.get_child(index) if bindings.get_child_count()>index else P.ring(bindings,0.105,Vector3.ZERO,ROPE)
			cuff.position=wrist+Vector3(0,offset,0)
			cuff.rotation.x=PI/2
			index+=1
	for offset in [-0.025,0.025]:
		var from:=points[0]+Vector3(0,offset,0.025)
		var to:=points[1]+Vector3(0,offset,0.025)
		var tie:MeshInstance3D=bindings.get_child(index) if bindings.get_child_count()>index else P.cylinder(bindings,0.018,1.0,Vector3.ZERO,ROPE)
		tie.position=(from+to)*0.5
		tie.scale.y=from.distance_to(to)
		tie.quaternion=Quaternion(Vector3.UP,(to-from).normalized())
		index+=1

func neck_point()->Vector3:
	return rig.global_transform*rig.get_bone_global_pose(rig.find_bone("head")).origin

func set_pose(next:StringName)->void:
	if state==next:return
	state=next
	if next==&"hanged":
		_stock_pose("Death_A_Pose")
		_limp_arms()
		model.rotation=Vector3(PI/2,0,0)
		model.position=Vector3.ZERO
		model.position=_standing_neck-to_local(neck_point())
		if _bound:_make_bindings()
	elif next in [&"cut",&"running"]:
		hood.visible=false
		bindings.visible=false
		model.rotation=Vector3.ZERO
		model.position=Vector3.ZERO
		_stock_pose("Idle" if next==&"cut" else "Running_A")
		if next==&"running":model._player.play("Running_A")
	elif next in [&"idle",&"walking",&"kneeling"]:
		model.rotation=Vector3.ZERO
		model.position=Vector3(0,_floor_offset,0)
		_stock_pose("Walking_A" if next==&"walking" else "Idle")
		if next==&"walking":model._player.play("Walking_A")
		elif next==&"kneeling":
			var hips:=rig.find_bone("hips")
			rig.set_bone_pose_position(hips,rig.get_bone_pose_position(hips)+Vector3(0,-0.25,0))
			rig.force_update_all_bone_transforms()
			for side in ["l","r"]:
				var x:=0.18 if side=="l" else -0.18
				var foot:=rig.find_bone("foot."+side)
				var foot_basis:=rig.get_bone_global_pose(foot).basis
				_aim(rig.find_bone("upperleg."+side),rig.find_bone("lowerleg."+side),Vector3(x,0.07,0.25))
				_aim(rig.find_bone("lowerleg."+side),foot,Vector3(x,0.22,-0.20))
				# Fold the shins behind the knees while keeping the stock boot soles on the floor.
				var local:=rig.get_bone_global_pose(rig.get_bone_parent(foot)).basis.inverse()*foot_basis
				rig.set_bone_pose_rotation(foot,local.get_rotation_quaternion())
				rig.force_update_all_bone_transforms()
