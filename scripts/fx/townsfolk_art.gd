extends Node3D
## Clothing on the existing street actor. Its rig, animation tree and reactions remain its own.
const P:=preload("res://scripts/fx/art_parts.gd")
const PROFILES:=[&"waterside",&"low_town",&"terraces",&"citadel"]
# Shirt, secondary cloth, linen/apron, belt and boots. Four finite palettes, not campaign gear tiers.
const COLOURS:=[
	[Color("879397"),Color("8c7352"),Color("a49b7f"),Color("66543d"),Color("423c32")],
	[Color("777466"),Color("655b4a"),Color("b09a70"),Color("63523d"),Color("413b32")],
	[Color("58616b"),Color("656a6b"),Color("b8b6a3"),Color("51483d"),Color("373a37")],
	[Color("92958e"),Color("7b8078"),Color("a3a398"),Color("62655b"),Color("41433e")],
]
static var enabled:=true
static var _palettes:Dictionary={}
var wrapper:Node3D
var rig:Skeleton3D
var head:MeshInstance3D
var tier:int
var family:String
var profile:StringName
var garments:Array[MeshInstance3D]=[]
var clothing_meshes:Array[MeshInstance3D]=[]
## Mesh name -> {source:Texture2D, dressed:Texture2D}; protected head pixels remain byte-identical.
var palette_textures:Dictionary={}
var _finishes:Array[Material]=[]

static func dress(for_wrapper:Node3D,city_tier:int)->Node3D:
	if not enabled or not is_instance_valid(for_wrapper) or for_wrapper.get("costume")!=&"townsfolk":return null
	var instance:Node=for_wrapper.get("_instance")
	if not is_instance_valid(instance):return null
	if instance.has_node("TownspersonArt"):return instance.get_node("TownspersonArt")
	var art:=new()
	art.name="TownspersonArt"
	art.wrapper=for_wrapper
	art.tier=clampi(city_tier,1,4)
	art.family=for_wrapper.model.resource_path.get_file().get_basename()
	art.profile=PROFILES[art.tier-1]
	instance.add_child(art)
	art._build()
	return art

func _build()->void:
	rig=wrapper._instance.find_child("Skeleton3D",true,false)
	var prefix:="Rogue" if family=="Rogue_Hooded" else family
	head=wrapper._instance.find_child("Rogue_Head_Hooded" if family=="Rogue_Hooded" else prefix+"_Head",true,false)
	for part in ["Body","ArmLeft","ArmRight","LegLeft","LegRight"]:
		var mesh:MeshInstance3D=wrapper._instance.find_child(prefix+"_"+part,true,false)
		if mesh:
			_finish(mesh,"arm" if part.begins_with("Arm") else ("leg" if part.begins_with("Leg") else "body"))
			clothing_meshes.append(mesh)
	if family=="Rogue_Hooded":_finish(head,"hood")
	var body:MeshInstance3D=wrapper._instance.find_child(prefix+"_Body",true,false)
	match tier:
		1:
			# Two fitted vest fronts leave the shirt visible between them.
			for side in [-1.0,1.0]:
				_panel(body,[Vector2(side*0.045,1.12),Vector2(side*0.27,1.12),Vector2(side*0.30,0.79),Vector2(side*0.045,0.73)],COLOURS[0][1],"WorkVest")
		2:
			_panel(body,[Vector2(-0.23,1.12),Vector2(0.23,1.12),Vector2(0.30,0.57),Vector2(-0.30,0.57)],COLOURS[1][2],"WorkApron")
		3:
			_panel(body,[Vector2(-0.23,0.98),Vector2(0.23,0.98),Vector2(0.29,0.56),Vector2(-0.29,0.56)],COLOURS[2][2],"ServantApron")
		4:
			_panel(body,[Vector2(0.10,1.03),Vector2(0.27,1.02),Vector2(0.26,0.84),Vector2(0.09,0.85)],COLOURS[3][2],"TunicPatch")

func _finish(mesh:MeshInstance3D,part:String)->void:
	var original:=mesh.get_active_material(0) as StandardMaterial3D
	if original==null or original.albedo_texture==null:return
	var texture:=_palette(original.albedo_texture,part)
	var finish:=original.duplicate() as StandardMaterial3D
	finish.albedo_texture=texture
	# Tint/overlay and all existing lighting properties stay local to this actor.
	_finishes.append(finish)
	mesh.material_override=finish
	for surface in mesh.mesh.get_surface_count():mesh.set_surface_override_material(surface,null)
	palette_textures[String(mesh.name)]={"source":original.albedo_texture,"dressed":texture}

func _palette(source:Texture2D,part:String)->Texture2D:
	var key:=[source,family,part,tier]
	if _palettes.has(key):return _palettes[key]
	var pixels:=source.get_image()
	if pixels.is_compressed():pixels.decompress()
	pixels.convert(Image.FORMAT_RGBA8)
	var result:=pixels.duplicate()
	var maxima:Dictionary={}
	for y in pixels.get_height():
		for x in pixels.get_width():
			var cell:=Vector2i(x*8/pixels.get_width(),y*4/pixels.get_height())
			maxima[cell]=maxf(maxima.get(cell,0.001),pixels.get_pixel(x,y).get_luminance())
	for y in pixels.get_height():
		for x in pixels.get_width():
			var cell:=Vector2i(x*8/pixels.get_width(),y*4/pixels.get_height())
			var dye:=_dye(cell,part)
			if dye.a==0.0:continue
			var old:=pixels.get_pixel(x,y)
			var shade:=old.get_luminance()/float(maxima[cell])
			result.set_pixel(x,y,Color(dye.r*shade,dye.g*shade,dye.b*shade,old.a))
	# Imported palettes carry mipmaps; regenerate them so raid-distance cloth uses its new dye too.
	if pixels.has_mipmaps():result.generate_mipmaps()
	_palettes[key]=ImageTexture.create_from_image(result)
	return _palettes[key]

func _dye(cell:Vector2i,part:String)->Color:
	var colours:Array=COLOURS[tier-1]
	if part=="hood":return colours[1] if cell==Vector2i(1,1) else Color.TRANSPARENT
	# Keep stock hands, gloves and any exposed ankle skin, including their original shading.
	if cell in [Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(7,2),Vector2i(5,2)]:return Color.TRANSPARENT
	if part=="leg":return colours[4] if cell in [Vector2i(3,2),Vector2i(2,1)] else colours[1].darkened(0.15)
	if cell==Vector2i(7,1) or cell==Vector2i(5,0) or cell==Vector2i(2,1):return colours[3]
	if cell==Vector2i(3,0) or cell==Vector2i(2,2) or cell==Vector2i(0,2):return colours[1]
	if cell==Vector2i(4,0) or cell==Vector2i(1,1):return colours[2] if tier==3 else colours[1]
	return colours[0]

func _panel(body:MeshInstance3D,corners:Array,colour:Color,label:String)->void:
	if body==null:return
	# Clip the actual torso facets, rather than stretching a flat panel over its protrusions.
	# Each clipped vertex carries the source triangle's interpolated skin weights.
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var bones:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	var area:=0.0
	for i in corners.size():area+=(corners[i] as Vector2).cross(corners[(i+1)%corners.size()])
	if area<0.0:corners.reverse()
	for surface in body.mesh.get_surface_count():
		var source:=body.mesh.surface_get_arrays(surface)
		var points:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
		var source_normals:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
		var indices:PackedInt32Array=source[Mesh.ARRAY_INDEX]
		var source_bones:PackedInt32Array=source[Mesh.ARRAY_BONES]
		var source_weights:PackedFloat32Array=source[Mesh.ARRAY_WEIGHTS]
		var influences:int=source_weights.size()/points.size()
		for triangle in range(0,indices.size(),3):
			var a:Vector3=points[indices[triangle]]
			var b:Vector3=points[indices[triangle+1]]
			var c:Vector3=points[indices[triangle+2]]
			# Godot's front faces wind clockwise; include steep belt/button facets as well.
			var facing:Vector3=(c-a).cross(b-a).normalized()
			if facing.z<=0.00001:continue
			var polygon:Array=[]
			for i in 3:
				var index:=indices[triangle+i]
				var weighted:Dictionary={}
				for influence in influences:
					var weight:=source_weights[index*influences+influence]
					if weight>0.0:weighted[source_bones[index*influences+influence]]=weight
				polygon.append({"at":points[index],"normal":source_normals[index],"weights":weighted})
			for edge in corners.size():
				var boundary:Vector2=corners[edge]
				var direction:Vector2=corners[(edge+1)%corners.size()]-boundary
				var clipped:Array=[]
				for i in polygon.size():
					var current:Dictionary=polygon[i]
					var next:Dictionary=polygon[(i+1)%polygon.size()]
					var distance_a:=direction.cross(Vector2(current.at.x,current.at.y)-boundary)
					var distance_b:=direction.cross(Vector2(next.at.x,next.at.y)-boundary)
					if distance_a>=0.0:clipped.append(current)
					if (distance_a>=0.0)!=(distance_b>=0.0):clipped.append(_mix_vertex(current,next,distance_a/(distance_a-distance_b)))
				polygon=clipped
				if polygon.is_empty():break
			for i in range(1,polygon.size()-1):
				for corner in [0,i,i+1]:
					var point:Dictionary=polygon[corner]
					vertices.append(point.at+Vector3(0,0,0.016))
					normals.append(point.normal)
					var order:Array=point.weights.keys()
					order.sort_custom(func(first:int,second:int)->bool:return point.weights[first]>point.weights[second])
					var total:=0.0
					for influence in mini(4,order.size()):total+=point.weights[order[influence]]
					for influence in 4:
						bones.append(order[influence] if influence<order.size() else 0)
						weights.append(point.weights[order[influence]]/maxf(total,0.00001) if influence<order.size() else 0.0)
	if vertices.is_empty():return
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_BONES]=bones
	arrays[Mesh.ARRAY_WEIGHTS]=weights
	var geometry:=ArrayMesh.new()
	geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var panel:=MeshInstance3D.new()
	panel.name=label
	panel.mesh=geometry
	panel.skin=body.skin
	panel.skeleton=body.skeleton
	panel.transform=body.transform
	var finish:=P.material(colour,true).duplicate() as StandardMaterial3D
	finish.albedo_color*=wrapper.tint
	_finishes.append(finish)
	panel.material_override=finish
	panel.material_overlay=wrapper._overlay
	body.get_parent().add_child(panel)
	garments.append(panel)

static func _mix_vertex(a:Dictionary,b:Dictionary,amount:float)->Dictionary:
	var weighted:Dictionary={}
	for bone in a.weights:weighted[bone]=a.weights[bone]*(1.0-amount)
	for bone in b.weights:weighted[bone]=float(weighted.get(bone,0.0))+b.weights[bone]*amount
	return {"at":(a.at as Vector3).lerp(b.at,amount),"normal":(a.normal as Vector3).lerp(b.normal,amount).normalized(),"weights":weighted}

## Actual front-surface contact and interpolated skin weights, also useful to focused fit checks.
static func _front_sample(mesh:Mesh,point:Vector2)->Dictionary:
	var hit_z:=-INF
	var result:Dictionary={}
	for surface in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var source_bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var source_weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var influences:int=source_weights.size()/vertices.size()
		for i in range(0,indices.size(),3):
			var a:=vertices[indices[i]]
			var b:=vertices[indices[i+1]]
			var c:=vertices[indices[i+2]]
			var denom:=(b.y-c.y)*(a.x-c.x)+(c.x-b.x)*(a.y-c.y)
			if absf(denom)<0.00001:continue
			var u:=((b.y-c.y)*(point.x-c.x)+(c.x-b.x)*(point.y-c.y))/denom
			var v:=((c.y-a.y)*(point.x-c.x)+(a.x-c.x)*(point.y-c.y))/denom
			var w:=1.0-u-v
			if minf(u,minf(v,w))<-0.0001:continue
			var position:=a*u+b*v+c*w
			if position.z<=hit_z:continue
			hit_z=position.z
			var combined:Dictionary={}
			for corner in 3:
				var index:=indices[i+corner]
				var bary:float=[u,v,w][corner]
				for influence in influences:
					var bone:=source_bones[index*influences+influence]
					combined[bone]=float(combined.get(bone,0.0))+source_weights[index*influences+influence]*bary
			var order:Array=combined.keys()
			order.sort_custom(func(x:int,y:int)->bool:return combined[x]>combined[y])
			var fitted_bones:=PackedInt32Array([0,0,0,0])
			var fitted_weights:=PackedFloat32Array([0,0,0,0])
			var total:=0.0
			for influence in mini(4,order.size()):
				fitted_bones[influence]=order[influence]
				fitted_weights[influence]=combined[order[influence]]
				total+=fitted_weights[influence]
			for influence in 4:fitted_weights[influence]/=maxf(total,0.00001)
			result={"position":position,"bones":fitted_bones,"weights":fitted_weights}
	return result
