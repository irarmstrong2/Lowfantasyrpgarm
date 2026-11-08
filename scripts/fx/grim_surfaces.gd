extends RefCounted
## The grim surface pass for level geometry: RaidKit hands each batch of kit pieces here, and the
## kit's flat-colour materials become shaders/grim_surface.gdshader, which keeps their colour and
## adds mottling, grit, soot up the walls and damp on the floors. Only RaidKit's batches are
## touched; props, characters and items keep their own materials (other scripts read and tint those).

const SHADER := preload("res://shaders/grim_surface.gdshader")

## Off: level geometry keeps the kit's own materials.
static var enabled := true
static var _materials := {}  # source Material -> ShaderMaterial, or null when it stays as it is
static var _meshes := {}  # source Mesh -> the same mesh with grim materials (several surfaces)


## Gives a batch of kit pieces the grim surfaces, before it enters the tree.
static func dress(instance: MultiMeshInstance3D) -> void:
	if not enabled or instance.multimesh == null or instance.multimesh.mesh == null:
		return
	var mesh := instance.multimesh.mesh
	if mesh.get_surface_count() == 1:
		var grim := _convert(mesh.surface_get_material(0))
		if grim:
			instance.material_override = grim
	else:
		instance.multimesh.mesh = _with_grim_surfaces(mesh)


static func _with_grim_surfaces(mesh: Mesh) -> Mesh:
	if _meshes.has(mesh):
		return _meshes[mesh]
	var result := mesh
	var source := mesh as ArrayMesh
	if source:
		var swaps := []
		var any := false
		for i in source.get_surface_count():
			var grim := _convert(source.surface_get_material(i))
			swaps.append(grim)
			any = any or grim != null
		if any:
			var copy: ArrayMesh = source.duplicate()
			for i in swaps.size():
				if swaps[i]:
					copy.surface_set_material(i, swaps[i])
			result = copy
	_meshes[mesh] = result
	return result


## Plain, opaque, textured kit materials convert; anything else (cut-outs, two-sided cloth,
## untextured) is left alone.
static func _convert(source: Material) -> Material:
	if source == null:
		return null
	if _materials.has(source):
		return _materials[source]
	var result: ShaderMaterial = null
	var plain := source as StandardMaterial3D
	if plain and plain.albedo_texture and plain.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
			and plain.cull_mode == BaseMaterial3D.CULL_BACK:
		result = ShaderMaterial.new()
		result.shader = SHADER
		result.set_shader_parameter("albedo_texture", plain.albedo_texture)
		result.set_shader_parameter("albedo_color", plain.albedo_color)
		result.set_shader_parameter("uv_scale", plain.uv1_scale)
		result.set_shader_parameter("uv_offset", plain.uv1_offset)
		result.set_shader_parameter("base_roughness", plain.roughness)
		result.set_shader_parameter("metallic", plain.metallic)
	_materials[source] = result
	return result
