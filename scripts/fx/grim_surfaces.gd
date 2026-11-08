extends RefCounted
## The grim surface pass for level geometry: RaidKit hands each batch of kit pieces here, and the
## kit's flat-colour materials become shaders/grim_surface.gdshader, which keeps their colour and
## adds mottling, grit, soot up the walls and damp on the floors. Only RaidKit's batches are
## touched; props, characters and items keep their own materials (other scripts read and tint those).
## The town kit (one flat palette for everything) is turned toward old stone, and its roads get setts.

const SHADER := preload("res://shaders/grim_surface.gdshader")

## Off: level geometry keeps the kit's own materials.
static var enabled := true
## How wet the weather has made every grim surface, 0..1 (scripts/fx/weather.gd sets it).
static var rain := 0.0
static var _materials := {}  # [source Material, style] -> ShaderMaterial, or null when it stays as it is
static var _meshes := {}  # [source Mesh, style] -> the same mesh with grim materials (several surfaces)
static var _two_sided: Shader


## Gives a batch of kit pieces the grim surfaces, before it enters the tree. `piece` is the kit
## piece the batch came from ("town/road", "dungeon/wall"...), which picks its style.
static func dress(instance: MultiMeshInstance3D, piece := "") -> void:
	if not enabled or instance.multimesh == null or instance.multimesh.mesh == null:
		return
	var style := _style_for(piece)
	var mesh := instance.multimesh.mesh
	if mesh.get_surface_count() == 1:
		var grim := _convert(mesh.surface_get_material(0), style)
		if grim:
			instance.material_override = grim
	else:
		instance.multimesh.mesh = _with_grim_surfaces(mesh, style)


## Wets (or dries) every grim surface at once: they all share a handful of materials.
static func set_rain(amount: float) -> void:
	rain = amount
	for material: Variant in _materials.values():
		if material:
			(material as ShaderMaterial).set_shader_parameter("rain", amount)


## "street" for roads (setts), "town" for the rest of the town kit (stone colours), "" otherwise.
static func _style_for(piece: String) -> String:
	if piece.begins_with("town/road"):
		return "street"
	if piece.begins_with("town/"):
		return "town"
	return ""


static func _with_grim_surfaces(mesh: Mesh, style: String) -> Mesh:
	var key := [mesh, style]
	if _meshes.has(key):
		return _meshes[key]
	var result := mesh
	var source := mesh as ArrayMesh
	if source:
		var swaps := []
		var any := false
		for i in source.get_surface_count():
			var grim := _convert(source.surface_get_material(i), style)
			swaps.append(grim)
			any = any or grim != null
		if any:
			var copy: ArrayMesh = source.duplicate()
			for i in swaps.size():
				if swaps[i]:
					copy.surface_set_material(i, swaps[i])
			result = copy
	_meshes[key] = result
	return result


## Plain, opaque, textured kit materials convert, one-sided or two-sided (the town kit's are
## two-sided); anything else (cut-outs, untextured) is left alone.
static func _convert(source: Material, style: String) -> Material:
	if source == null:
		return null
	var key := [source, style]
	if _materials.has(key):
		return _materials[key]
	var result: ShaderMaterial = null
	var plain := source as StandardMaterial3D
	if plain and plain.albedo_texture and plain.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
			and plain.cull_mode != BaseMaterial3D.CULL_FRONT:
		result = ShaderMaterial.new()
		result.shader = SHADER if plain.cull_mode == BaseMaterial3D.CULL_BACK else _two_sided_shader()
		result.set_shader_parameter("albedo_texture", plain.albedo_texture)
		result.set_shader_parameter("albedo_color", plain.albedo_color)
		result.set_shader_parameter("uv_scale", plain.uv1_scale)
		result.set_shader_parameter("uv_offset", plain.uv1_offset)
		result.set_shader_parameter("base_roughness", plain.roughness)
		result.set_shader_parameter("metallic", plain.metallic)
		result.set_shader_parameter("rain", rain)
		if style != "":
			# The town palette is clean and bright: grey it toward stone, and weather it harder.
			result.set_shader_parameter("desaturate", 0.6 if style == "street" else 0.3)
			result.set_shader_parameter("recolour", Color(0.9, 0.86, 0.78))
			result.set_shader_parameter("mottle", 0.34)
			result.set_shader_parameter("grit", 0.22)
			result.set_shader_parameter("cobbles", 1.0 if style == "street" else 0.0)
	_materials[key] = result
	return result


## The same shader drawing both faces, for the town kit's two-sided materials.
static func _two_sided_shader() -> Shader:
	if _two_sided == null:
		_two_sided = Shader.new()
		_two_sided.code = SHADER.code.replace("cull_back", "cull_disabled")
	return _two_sided
