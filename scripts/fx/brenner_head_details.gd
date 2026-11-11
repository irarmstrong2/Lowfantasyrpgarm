extends RefCounted
## Surface details only. Every stock vertex, normal, UV, bone and weight is retained exactly.
const SHADER := preload("res://shaders/brenner_head_details.gdshader")
static var _coordinates := {}

static func apply(head: MeshInstance3D) -> void:
	if head == null or head.has_meta("brenner_head_details"): return
	var source := head.mesh as ArrayMesh
	if source == null: return
	var originals: Array[BaseMaterial3D] = []
	for surface in source.get_surface_count(): originals.append(head.get_active_material(surface) as BaseMaterial3D)
	if not _coordinates.has(source):
		var maps: Array[ImageTexture] = []
		for surface in source.get_surface_count():
			var vertices: PackedVector3Array = source.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			# An external lookup keeps the pigment attached during skinning without
			# rebuilding, rounding or changing any channel of the stock mesh.
			var map := Image.create(vertices.size(),1,false,Image.FORMAT_RGBF)
			for index in vertices.size():
				var vertex := vertices[index]
				map.set_pixel(index,0,Color(vertex.x,vertex.y,vertex.z))
			maps.append(ImageTexture.create_from_image(map))
		_coordinates[source] = maps
	for surface in originals.size():
		var original := originals[surface]
		if original == null: continue
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("bind_positions",_coordinates[source][surface])
		material.set_shader_parameter("stock_texture",original.albedo_texture)
		material.set_shader_parameter("stock_tint",original.albedo_color)
		material.set_shader_parameter("stock_roughness",original.roughness)
		material.set_shader_parameter("stock_metallic",original.metallic)
		material.set_shader_parameter("stock_specular",original.metallic_specular)
		material.set_shader_parameter("stock_rim",original.rim if original.rim_enabled else 0.0)
		material.set_shader_parameter("stock_rim_tint",original.rim_tint)
		head.set_surface_override_material(surface,material)
	head.set_meta("brenner_head_details",true)

