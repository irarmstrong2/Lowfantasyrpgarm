extends RefCounted
## Approved light armour, fitted to the existing Knight skeleton. Never edits the head.
const PARTS := preload("res://scripts/fx/art_parts.gd")
const SHADER := preload("res://shaders/brenner_leathers.gdshader")
const COLOURS := ["534a3d", "474337", "383b34", "2b302b"]
static var _hoods := {}


static func clear(instance: Node) -> void:
	for part in instance.find_children("BrennerLeather*", "Node3D", true, false):
		part.free()
	for suffix in ["Body", "ArmLeft", "ArmRight", "LegLeft", "LegRight"]:
		var mesh := instance.find_child("Knight_" + suffix, true, false) as MeshInstance3D
		if mesh == null or not mesh.has_meta("leathers_original_mesh"):
			continue
		if suffix == "Body":
			mesh.mesh = mesh.get_meta("leathers_original_mesh")
			mesh.skin = mesh.get_meta("leathers_original_skin")
		if suffix.begins_with("Arm") or suffix.begins_with("Leg"):
			mesh.visible = true
		mesh.material_override = null


static func apply(instance: Node, tier: int, overlay: Material) -> void:
	var skeleton := instance.find_child("Skeleton3D", true, false) as Skeleton3D
	var donor: Node3D = load("res://assets/characters/Rogue_Hooded.glb").instantiate()
	var colour := Color(COLOURS[tier])
	# The kit's plain leather torso replaces the sculpted breastplate; bones and head stay put.
	for suffix in ["Body", "ArmLeft", "ArmRight", "LegLeft", "LegRight"]:
		var target := instance.find_child("Knight_" + suffix, true, false) as MeshInstance3D
		if not target.has_meta("leathers_original_mesh"):
			target.set_meta("leathers_original_mesh", target.mesh)
			target.set_meta("leathers_original_skin", target.skin)
		if suffix == "Body":
			var source := donor.find_child("Rogue_Body", true, false) as MeshInstance3D
			target.mesh = source.mesh
			target.skin = source.skin
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("leather", colour)
		material.set_shader_parameter("linen", Color("8a7f69") if tier == 0 else Color("686052"))
		material.set_shader_parameter("part", 0 if suffix == "Body" else (1 if suffix.begins_with("Arm") else 2))
		target.material_override = material
		if suffix.begins_with("Arm") or suffix.begins_with("Leg"):
			# A complete light set: plain sleeves, trousers and boots, with every plate limb hidden.
			target.visible = false
			var sleeve_source := donor.find_child("Rogue_" + suffix, true, false) as MeshInstance3D
			var sleeve := MeshInstance3D.new()
			sleeve.name = "BrennerLeather" + suffix
			sleeve.mesh = sleeve_source.mesh
			sleeve.skin = sleeve_source.skin
			sleeve.skeleton = NodePath("..")
			var sleeve_material := material.duplicate() as ShaderMaterial
			sleeve_material.set_shader_parameter("part", 3 if suffix.begins_with("Arm") else 2)
			sleeve.material_override = sleeve_material
			sleeve.material_overlay = overlay
			skeleton.add_child(sleeve)
	var source_hood := donor.find_child("Rogue_Head_Hooded", true, false) as MeshInstance3D
	var hood := MeshInstance3D.new()
	hood.name = "BrennerLeatherHood"
	hood.mesh = _hood(source_hood.mesh, tier)
	hood.skin = source_hood.skin
	hood.skeleton = NodePath("..")
	hood.material_override = PARTS.material(colour)
	hood.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	hood.material_overlay = overlay
	skeleton.add_child(hood)
	donor.free()
	var chest := instance.find_child("chest", true, false) as Node3D
	var clothes := Node3D.new()
	clothes.name = "BrennerLeatherLayers"
	chest.add_child(clothes)
	if tier == 0:
		for y in [-0.05, -0.20]: PARTS.box(clothes, Vector3(0.14,0.04,0.025), Vector3(0,y,0.35), colour.lightened(0.14), overlay)
	elif tier == 1:
		_cowl(clothes, colour, overlay, true, 0.59)
		for side in [-1.0,1.0]:
			var strap := PARTS.box(clothes, Vector3(0.065,0.52,0.025), Vector3(side*0.03,-0.03,0.37), colour.lightened(0.12), overlay)
			strap.rotation.z = side * 0.66
	else:
		_cowl(clothes, colour, overlay, false, 0.49 if tier == 2 else 0.66)
		for y in [-0.06,-0.19]:
			PARTS.panel(clothes, PackedVector3Array([Vector3(-0.29,y+0.08,0.32),Vector3(0,y+0.055,0.39),Vector3(0.29,y+0.08,0.32),Vector3(0.29,y-0.035,0.32),Vector3(0,y-0.075,0.39),Vector3(-0.29,y-0.035,0.32)]), colour.lightened(0.035), overlay)
		for side in [-1.0,1.0]:
			for front in [-1.0,1.0]:
				PARTS.panel(clothes, PackedVector3Array([Vector3(side*0.045,-0.27,front*0.34),Vector3(side*0.30,-0.27,front*0.27),Vector3(side*0.36,-0.59,front*0.27),Vector3(side*0.11,-0.66,front*0.36)]), colour, overlay)
			var forearm := BoneAttachment3D.new()
			forearm.name = "BrennerLeatherBracer" + ("L" if side > 0 else "R")
			forearm.bone_name = "lowerarm.l" if side > 0 else "lowerarm.r"
			skeleton.add_child(forearm)
			for i in (2 if tier == 2 else 3):
				PARTS.box(forearm,Vector3(0.22,0.085,0.23),Vector3(0,0.04+i*0.065,0),colour,overlay)
	if tier == 3:
		# Empty leather trophy loops; earned officer trophies remain driven by campaign kills.
		for x in [0.14,0.23,0.32]:
			PARTS.box(clothes,Vector3(0.04,0.13,0.025),Vector3(x,-0.34,0.37),colour.lightened(0.17),overlay)


static func _hood(original: ArrayMesh, tier: int) -> ArrayMesh:
	if _hoods.has(tier): return _hoods[tier]
	var copy := ArrayMesh.new()
	for surface in original.get_surface_count():
		var arrays := original.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, indices.size(), 3):
			# Extract ONLY the donor's hood. None of its face, hair or eyes are retained.
			var sample := uv[indices[i]]
			if Vector2i(floori(sample.x*8.0),floori(sample.y*4.0)) == Vector2i(1,1):
				for j in 3: kept.append(indices[i+j])
		for i in vertices.size():
			var v := vertices[i]
			v.x *= 1.06 + tier * 0.015
			v.y = 1.24 + (v.y-1.24) * (1.10 if tier < 3 else 1.12)
			v.z *= 1.06
			# Fit the cloth around the untouched stock haircut, including its front quiff.
			if v.y > 1.46:
				var centre := Vector3(0,1.77,0.015)
				var direction := (v-centre).normalized()
				var radii := Vector3(0.66,0.70,0.67)
				var radius := 1.0 / (direction/radii).length()
				v = centre + direction * maxf((v-centre).length(),radius)
			vertices[i] = v
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_INDEX] = kept
		copy.add_surface_from_arrays(original.surface_get_primitive_type(surface), arrays, [], {}, original.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	_hoods[tier] = copy
	return copy


static func _cowl(parent: Node3D, colour: Color, overlay: Material, half: bool, width: float) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i+1) / 10.0
		if half and sin((a+b)*0.5) < 0: continue
		var inner_a := Vector3(sin(a)*0.19,0.34,cos(a)*0.23)
		var inner_b := Vector3(sin(b)*0.19,0.34,cos(b)*0.23)
		var outer_a := Vector3(sin(a)*width,0.065,cos(a)*0.42)
		var outer_b := Vector3(sin(b)*width,0.065,cos(b)*0.42)
		PARTS.panel(parent,PackedVector3Array([inner_a,inner_b,outer_b,outer_a]),colour.lightened(0.035),overlay)
