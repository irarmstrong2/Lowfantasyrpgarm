extends RefCounted
## Individual faces sculpted from the existing Knight head. Skin weights and rig stay intact.
const PARTS := preload("res://scripts/fx/art_parts.gd")
const SHADER := preload("res://shaders/officer_face.gdshader")
const FACES := {
	&"quays": {"width": 0.77, "height": 0.98, "jaw": 0.83, "nose": 1.05, "eye": 0.62, "hair": "545850", "skin": "b3987e", "style": 0},
	&"saltmarket": {"width": 0.94, "height": 0.89, "jaw": 1.03, "nose": 1.10, "eye": 0.61, "hair": "69695c", "skin": "ab8b70", "style": 0},
	&"tanners_row": {"width": 0.83, "height": 0.91, "jaw": 0.88, "nose": 0.88, "eye": 1.0, "hair": "786345", "skin": "c3aa8b", "style": 0},
	&"shambles": {"width": 0.98, "height": 0.91, "jaw": 1.05, "nose": 1.20, "eye": 0.65, "hair": "373731", "skin": "ad8c70", "style": 0, "beard": 1.0},
	&"weavers_steps": {"width": 0.76, "height": 1.0, "jaw": 0.84, "nose": 1.15, "eye": 0.60, "hair": "686055", "skin": "b39b83", "style": 1},
	&"candle_lane": {"width": 0.78, "height": 0.96, "jaw": 0.87, "nose": 1.35, "eye": 0.58, "hair": "484943", "skin": "aa927a", "style": 2},
	&"goldsmiths_walk": {"width": 1.03, "height": 0.90, "jaw": 1.13, "nose": 1.05, "eye": 0.59, "hair": "606257", "skin": "b69b80", "style": 4},
	&"bourse": {"width": 0.78, "height": 0.96, "jaw": 0.77, "nose": 1.08, "eye": 0.64, "hair": "30332f", "skin": "baa58e", "style": 3},
	&"lindenhall": {"width": 0.78, "height": 1.01, "jaw": 0.87, "nose": 1.20, "eye": 0.55, "hair": "a09d8a", "skin": "b59e85", "style": 4, "beard": 0.15},
	&"outer_ward": {"width": 0.96, "height": 0.88, "jaw": 1.04, "nose": 0.82, "eye": 0.59, "hair": "85867a", "skin": "aa8b72", "style": 0, "scar": 0.85},
	&"treasury": {"width": 0.73, "height": 1.01, "jaw": 0.82, "nose": 1.23, "eye": 0.58, "hair": "62645b", "skin": "ac9783", "style": 5},
	&"keep": {"width": 0.87, "height": 0.94, "jaw": 1.0, "nose": 1.0, "eye": 0.90, "hair": "797b70", "skin": "ab9179", "style": 0, "beard": 0.75, "scar": 0.65},
}
static var _heads := {}

static func apply(instance: Node, skeleton: Skeleton3D, district: StringName, overlay: Material) -> void:
	var head := instance.find_child("Knight_Head", true, false) as MeshInstance3D
	if not head or not FACES.has(district):
		return
	var spec: Dictionary = FACES[district]
	var original := head.mesh as ArrayMesh
	if not _heads.has(district):
		_heads[district] = _sculpt(original, spec, district)
	head.mesh = _heads[district]
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("skin", Color(spec.skin))
	material.set_shader_parameter("hair", Color(spec.hair))
	material.set_shader_parameter("hair_style", spec.style)
	material.set_shader_parameter("beard", spec.get("beard", 0.0))
	material.set_shader_parameter("scar", spec.get("scar", 0.0))
	head.material_override = material
	var anchor := BoneAttachment3D.new()
	anchor.name = "OfficerHair"
	anchor.bone_name = "head"
	skeleton.add_child(anchor)
	var hair := Color(spec.hair)
	if spec.style in [4, 5]:
		# A fitted cap closes the exposed original scalp after removing the hair island.
		var cap := SphereMesh.new()
		cap.radius = 0.44
		cap.height = 0.68
		cap.radial_segments = 12
		cap.rings = 7
		var scalp := PARTS.mesh(anchor, cap, Vector3(0, 0.47, -0.06), Color(spec.skin).darkened(0.02), overlay)
		scalp.scale = Vector3(1.12 * spec.width, spec.height, 1.0)
	if spec.style == 1:
		_lump(anchor, Vector3(0.22, 0.21, 0.20), Vector3(0.0, 0.84, -0.23), hair, overlay)
	elif spec.style == 2:
		for i in 5:
			_lump(anchor, Vector3(0.12 - i * 0.01, 0.115, 0.12 - i * 0.01), Vector3(0.31 + 0.015 * sin(i * 2.0), 0.27 - i * 0.13, -0.13 + i * 0.08), hair, overlay)
	elif spec.style == 3:
		for side in [-1.0, 1.0]:
			PARTS.panel(anchor, PackedVector3Array([Vector3(side * 0.35, 0.67, 0.04), Vector3(side * 0.44, 0.60, -0.23), Vector3(side * 0.43, 0.26, -0.30), Vector3(side * 0.32, 0.23, 0.07)]), hair, overlay)
			PARTS.panel(anchor, PackedVector3Array([Vector3(side * 0.43, 0.60, -0.23), Vector3(0, 0.66, -0.43), Vector3(0, 0.25, -0.43), Vector3(side * 0.43, 0.26, -0.30)]), hair.darkened(0.07), overlay)
	elif district == &"saltmarket":
		for i in 4:
			var x := -0.29 + i * 0.17
			_lump(anchor, Vector3(0.11, 0.055, 0.17), Vector3(x, 0.79 - i * 0.012, 0.02), hair, overlay)
	elif district == &"shambles":
		_beard(anchor, spec, hair, overlay)
	elif district in [&"goldsmiths_walk", &"lindenhall"]:
		var y: float = (1.475 - 1.241425) * spec.height
		for side in [-1.0, 1.0]:
			var moustache := PARTS.panel(anchor, PackedVector3Array([
				Vector3(side * 0.015, y + 0.035, 0.43), Vector3(side * 0.19, y - 0.015, 0.40), Vector3(side * 0.06, y - 0.025, 0.46)]), hair, overlay)
			moustache.name = "Moustache"
		if district == &"lindenhall":
			PARTS.panel(anchor, PackedVector3Array([Vector3(-0.08, 0.15, 0.40), Vector3(0.08, 0.15, 0.40), Vector3(0, 0.04, 0.37)]), hair, overlay)

static func _sculpt(source: ArrayMesh, spec: Dictionary, district: StringName) -> ArrayMesh:
	var copy := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var original_vertices := vertices.duplicate()
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var scalp := _scalp(arrays)
		var coordinates := PackedVector2Array()
		var colours := PackedColorArray()
		for i in vertices.size():
			var v := vertices[i]
			var original := v
			var cell := floori(uv[i].x * 8.0)
			var is_scalp: bool = scalp.has(v.snapped(Vector3.ONE * 0.00001)) and cell == 1
			coordinates.append(Vector2(v.x, v.y))
			colours.append(Color((v.z + 0.49) / 1.03, 1.0 if is_scalp else 0.0, 0.0))
			if is_scalp:
				if spec.style == 3: # Corbel's short asymmetric bob, from the original hair.
					v.y = 1.80 + (v.y - 1.80) * 0.57
					if absf(v.x) > 0.30 and original.y < 1.91:
						v.y -= 0.10
					v.y += v.x * 0.10
				else:
					if v.y > 1.85:
						var crop: float = {&"saltmarket": 0.66, &"keep": 0.72, &"outer_ward": 0.43, &"shambles": 0.48}.get(district, 0.54)
						v.y = 1.85 + (v.y - 1.85) * crop
					if v.z > 0.20 and original.y < 1.92:
						v.y = maxf(v.y, 1.81 + v.x * 0.11)
					v.x *= 1.03
			elif cell == 1: # Relax and differentiate the existing brows, not painted angry lines.
				v.y = 1.735 + (v.y - 1.735) * 0.56
				if district == &"tanners_row":
					v.y += (0.29 - absf(v.x)) * 0.12
				elif district != &"keep":
					v.y += 0.007 * signf(v.x)
			elif cell == 2:
				v.y = 1.607 + (v.y - 1.607) * float(spec.eye)
			elif v.z > 0.36 and v.y > 1.375 and v.y < 1.497 and absf(v.x) < 0.23 and not (absf(v.x) < 0.13 and v.z > 0.46):
				# Set the sculpted lips firmly; preserve their volume instead of drawing a line.
				v.y = 1.413 + (v.y - 1.44) * 0.10 - absf(v.x) * 0.012
			if cell == 0 and absf(original.x) < 0.13 and original.y > 1.46 and original.y < 1.54 and original.z > 0.44:
				v.z = 0.43 + (v.z - 0.43) * float(spec.nose)
				if district == &"outer_ward":
					v.x += 0.015
			var jaw := 1.0 - smoothstep(1.38, 1.73, v.y)
			v.x *= float(spec.width) * lerpf(1.0, float(spec.jaw), jaw)
			if district == &"goldsmiths_walk" and cell == 0 and v.y < 1.65 and v.z > 0.0:
				v.x *= 1.07
				v.z += 0.055 * jaw
			v.y = 1.241425 + (v.y - 1.241425) * float(spec.height)
			v.z *= 0.91
			vertices[i] = v
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV2] = coordinates
		arrays[Mesh.ARRAY_COLOR] = colours
		# Recalculate faceted normals after sculpting, retaining UV seams, indices and skin weights.
		var normals := PackedVector3Array()
		normals.resize(vertices.size())
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if spec.style in [4, 5]:
			# Reveal the kit's existing closed scalp, rather than tinting a hair-shaped bald cap.
			var kept := PackedInt32Array()
			for t in range(0, indices.size(), 3):
				var index := indices[t]
				var is_hair: bool = floori(uv[index].x * 8.0) == 1 and scalp.has(original_vertices[index].snapped(Vector3.ONE * 0.00001))
				var centre := (original_vertices[index] + original_vertices[indices[t + 1]] + original_vertices[indices[t + 2]]) / 3.0
				if is_hair and (spec.style == 5 or centre.y > 1.82 or centre.z > 0.18): continue
				for j in 3: kept.append(indices[t + j])
			indices = kept
			arrays[Mesh.ARRAY_INDEX] = indices
		for t in range(0, indices.size(), 3):
			var a := indices[t]
			var b := indices[t + 1]
			var c := indices[t + 2]
			var n := (vertices[c] - vertices[a]).cross(vertices[b] - vertices[a]).normalized()
			for index in [a, b, c]:
				normals[index] += n
		for i in normals.size():
			normals[i] = normals[i].normalized()
		arrays[Mesh.ARRAY_NORMAL] = normals
		copy.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays, [], {}, source.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	return copy

static func _scalp(arrays: Array) -> Dictionary:
	# The original hair is one connected island; the two eyebrows are separate islands.
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var links := {}
	var start := Vector3.ZERO
	for t in range(0, indices.size(), 3):
		if floori(uv[indices[t]].x * 8.0) != 1:
			continue
		for k in 3:
			var p := vertices[indices[t + k]].snapped(Vector3.ONE * 0.00001)
			if p.y > 2.1:
				start = p
			if not links.has(p): links[p] = []
			for j in 3:
				links[p].append(vertices[indices[t + j]].snapped(Vector3.ONE * 0.00001))
	var found := {}
	var todo := [start]
	while not todo.is_empty():
		var p: Vector3 = todo.pop_back()
		if found.has(p) or not links.has(p): continue
		found[p] = true
		for q: Vector3 in links[p]:
			if not found.has(q): todo.append(q)
	return found

static func _lump(parent: Node3D, size: Vector3, at: Vector3, colour: Color, overlay: Material) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 7
	sphere.rings = 3
	var mesh := PARTS.mesh(parent, sphere, at, colour, overlay)
	mesh.scale = size

static func _beard(parent: Node3D, spec: Dictionary, colour: Color, overlay: Material) -> void:
	for side in [-1.0, 1.0]:
		PARTS.panel(parent, PackedVector3Array([Vector3(side * 0.42 * spec.width, 0.27, 0.20), Vector3(side * 0.36, 0.09, 0.37), Vector3(side * 0.12, 0.06, 0.42), Vector3(side * 0.12, 0.15, 0.43), Vector3(side * 0.26, 0.22, 0.40)]), colour, overlay)
	PARTS.panel(parent, PackedVector3Array([Vector3(-0.13, 0.13, 0.43), Vector3(0.13, 0.13, 0.43), Vector3(0.11, 0.055, 0.40), Vector3(-0.11, 0.055, 0.40)]), colour, overlay)
