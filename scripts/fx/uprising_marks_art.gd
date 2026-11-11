extends Node3D
## Existing kit cloth and surface finishes, preserving the uprising's current five strokes.
const BANNER := preload("res://assets/dungeon/banner_brown.gltf.glb")
const CLOTH_SHADER := preload("res://shaders/uprising_cloth.gdshader")
const CHALK_SHADER := preload("res://shaders/uprising_chalk.gdshader")
static var _cloth_materials:Dictionary={}
static var _chalk_materials:Dictionary={}
var kind:StringName
var source_mark:Node3D
var original_strokes:Array[MeshInstance3D]=[]
var original_cloth:MeshInstance3D
var cloth:Node3D
var cloth_mesh:MeshInstance3D
var mark_material:ShaderMaterial
var cloth_material:ShaderMaterial
var projection:=Transform3D.IDENTITY
var stroke_rects:=PackedVector4Array()
var stroke_angles:=PackedFloat32Array()

static func dress(fixture:Node3D)->Node3D:
	if not is_instance_valid(fixture):return null
	var subject:StringName=&"banner" if String(fixture.name).contains("UprisingBanner") else (&"chalk" if String(fixture.name).contains("ChalkMark") else &"")
	if subject==&"":return null
	if fixture.has_node("WorldUprisingArt"):return fixture.get_node("WorldUprisingArt")
	var original_mark:Node3D
	var strokes:Array[MeshInstance3D]=[]
	for child in fixture.get_children():
		if not child is Node3D:continue
		var found:=_strokes(child)
		if found.size()==5:
			original_mark=child
			strokes=found
			break
	if original_mark==null:return null
	var old_cloth:MeshInstance3D
	if subject==&"banner":
		for child in fixture.get_children():
			if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size.is_equal_approx(Vector3(1.05,1.6,0.03)):
				old_cloth=child
				break
		if old_cloth==null:return null
	var art:=new()
	art.name="WorldUprisingArt"
	art.kind=subject
	art.source_mark=original_mark
	art.original_strokes=strokes
	art.original_cloth=old_cloth
	fixture.add_child(art)
	art._build()
	return art

static func _strokes(parent:Node3D)->Array[MeshInstance3D]:
	var result:Array[MeshInstance3D]=[]
	for child in parent.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and is_equal_approx(child.mesh.size.z,0.01):result.append(child)
	return result

func _build()->void:
	var mark_colour:Color=(original_strokes[0].get_active_material(0) as BaseMaterial3D).albedo_color
	for stroke in original_strokes:
		var size:Vector3=stroke.mesh.size
		stroke_rects.append(Vector4(stroke.position.x,stroke.position.y,size.x*0.5,size.y*0.5))
		stroke_angles.append(stroke.rotation.z)
	if kind==&"chalk":
		if not _chalk_materials.has(mark_colour):
			var material:=ShaderMaterial.new()
			material.shader=CHALK_SHADER
			material.set_shader_parameter("mark_colour",mark_colour)
			_chalk_materials[mark_colour]=material
		mark_material=_chalk_materials[mark_colour]
		for stroke in original_strokes:stroke.material_override=mark_material
		return
	cloth=BANNER.instantiate()
	cloth.name="ExistingBannerCloth"
	add_child(cloth)
	var bounds:=_bounds(cloth)
	var fit:Vector3=original_cloth.mesh.size/bounds.size
	# The complete unchanged kit mesh, including its fittings, remains inside the old cloth box.
	cloth.transform=original_cloth.transform*Transform3D(Basis.from_scale(fit),-bounds.get_center()*fit)
	cloth_mesh=cloth.find_children("*","MeshInstance3D",true,false)[0]
	projection=source_mark.transform.affine_inverse()*cloth.transform*_relative(cloth,cloth_mesh)
	var palette:Texture2D=(cloth_mesh.get_active_material(0) as BaseMaterial3D).albedo_texture
	var green:Color=(original_cloth.get_active_material(0) as BaseMaterial3D).albedo_color
	var key:int=hash([palette,green,mark_colour,projection,stroke_rects,stroke_angles])
	if not _cloth_materials.has(key):
		var material:=ShaderMaterial.new()
		material.shader=CLOTH_SHADER
		material.set_shader_parameter("source_palette",palette)
		material.set_shader_parameter("cloth_colour",green)
		material.set_shader_parameter("mark_colour",mark_colour)
		material.set_shader_parameter("mark_from_mesh",projection)
		material.set_shader_parameter("stroke_rects",stroke_rects)
		material.set_shader_parameter("stroke_angles",stroke_angles)
		_cloth_materials[key]=material
	cloth_material=_cloth_materials[key]
	mark_material=cloth_material
	cloth_mesh.material_override=cloth_material
	original_cloth.visible=false
	source_mark.visible=false

static func _relative(parent:Node3D,child:Node3D)->Transform3D:
	var result:=Transform3D.IDENTITY
	var node:=child
	while node!=parent:
		result=node.transform*result
		node=node.get_parent()
	return result

static func _bounds(parent:Node3D)->AABB:
	var result:=AABB()
	var first:=true
	for mesh:MeshInstance3D in parent.find_children("*","MeshInstance3D",true,false):
		var bounds:AABB=_relative(parent,mesh)*mesh.get_aabb()
		result=bounds if first else result.merge(bounds)
		first=false
	return result
