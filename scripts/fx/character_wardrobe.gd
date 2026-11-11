extends RefCounted
## The approved Brenner and Varn looks use the existing palette, meshes and rig.

const SHADER := preload("res://shaders/character_wardrobe.gdshader")
static var enabled := true
static var _materials := {}
static var _heads := {}
static var _armour_meshes := {}

const LOOKS := {
	# cloth, steel, leather, trim, linen, skin, hair
	&"brenner": ["847c6d", "514b41", "54463a", "827660", "aba08c", "ad927d", "5e5c52"],
	&"varn": ["9b804f", "848b85", "4e4b3d", "b7a179", "aea48c", "b49b86", "5c5143"],
}
const KEYS := [&"cloth", &"steel", &"leather", &"trim", &"linen", &"skin", &"hair"]
const BRENNER_CLOTH := ["514d42", "605749", "454740", "343735"]
const BRENNER_STEEL := ["514b41", "514b43", "424644", "353b39"]
const BRENNER_CAPE := ["66594d", "50463d", "3d3b39", "303332"]
const REBEL_SASH := "4a2523"
const SHOULDER_BULK := [0.25, 0.90, 0.98, 1.10]
const SHIELD_SCALE := [1.0, 1.16, 1.14, 1.28]
const CAPE_SCALE := [Vector3.ONE, Vector3(0.82, 0.58, 1.0), Vector3(1.02, 0.82, 1.0), Vector3(1.20, 1.12, 1.0)]
const SWORD_SCALE := [1.0, 1.05, 1.10, 1.16]

static func identify(wrapper: Node3D) -> StringName:
	if wrapper.costume != &"":
		return wrapper.costume if LOOKS.has(wrapper.costume) else &""
	var kind: String = wrapper.model.resource_path.get_file().get_basename()
	var gear: PackedStringArray = wrapper.gear
	var actor := wrapper.get_parent()
	while actor and not actor is CharacterBody3D:
		actor = actor.get_parent()
	if kind == "Knight" and actor and actor.get("crew_id") == "brenner":
		var ancestor := wrapper.get_parent()
		while ancestor:
			if ancestor.get("is_memory") == true:
				return &""
			ancestor = ancestor.get_parent()
		return &"brenner"
	match kind:
		"Knight":
			if "2H_Sword" in gear or "Rectangle_Shield" in gear or "Spike_Shield" in gear:
				return &"varn"
		"Rogue", "Rogue_Hooded":
			if "2H_Crossbow" in gear or "Throwable" in gear:
				return &"varn"
			# Skirmishers share the gang's knife, but belong to the Varn garrison.
			if actor and actor.get_script() and actor.get_script().resource_path.ends_with("/skirmisher.gd"):
				return &"varn"
		"Barbarian":
			if "Barbarian_Round_Shield" in gear:
				return &"varn"
		"Mage":
			if "Spellbook" in gear:
				return &"varn"
	return &""

## Named pieces are sidegrades: they use an Issue-level look, not a fifth upgrade tier.
static func visual_tier(entry: Dictionary) -> int:
	if entry.is_empty():
		return 0
	if ItemData.is_named(entry.get("id", &"")):
		return 1
	return clampi(int(entry.get("tier", 0)), 0, 3)


## Widen the kit's existing upper-arm armour in its bind pose. Vertices keep their original
## bone weights, so the same skeleton and animations still move it; no new model is loaded.
static func shape_shoulder(mesh: MeshInstance3D, skeleton: Skeleton3D, tier: int) -> void:
	if skeleton == null or mesh.name not in ["Knight_ArmLeft", "Knight_ArmRight"]:
		return
	if not mesh.has_meta("wardrobe_original_mesh"):
		mesh.set_meta("wardrobe_original_mesh", mesh.mesh)
	var original := mesh.get_meta("wardrobe_original_mesh") as ArrayMesh
	if original == null:
		return
	tier = clampi(tier, 0, 3)
	var left := mesh.name == "Knight_ArmLeft"
	var bone := skeleton.find_bone("upperarm.l" if left else "upperarm.r")
	if bone < 0:
		return
	var key := [original, bone, tier, left]
	if not _armour_meshes.has(key):
		var copy := ArrayMesh.new()
		var amount: float = SHOULDER_BULK[tier]
		# Issue kit is mismatched, as if he has fitted what he could scavenge.
		if left and tier == 1:
			amount = 0.60
		for surface in original.get_surface_count():
			var arrays := original.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			if not vertices.is_empty() and not bones.is_empty() and bones.size() == weights.size() and bones.size() % vertices.size() == 0:
				var influences := bones.size() / vertices.size()
				for i in vertices.size():
					var weight := 0.0
					for j in influences:
						if bones[i * influences + j] == bone:
							weight += weights[i * influences + j]
					var vertex := vertices[i]
					vertex.y += (vertex.y - 1.10) * amount * weight
					vertex.z += vertex.z * amount * weight
					vertices[i] = vertex
				arrays[Mesh.ARRAY_VERTEX] = vertices
			copy.add_surface_from_arrays(original.surface_get_primitive_type(surface), arrays, [], {}, original.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			copy.surface_set_material(surface, original.surface_get_material(surface))
		_armour_meshes[key] = copy
	mesh.mesh = _armour_meshes[key]


static func material(source: Material, mesh: MeshInstance3D, model_path: String, look: StringName, armour_tier := 0, weapon_tier := 0) -> Material:
	if not enabled or not LOOKS.has(look) or not source is BaseMaterial3D:
		return null
	if look == &"brenner" and String(mesh.name).ends_with("_Head"):
		return null # Original face, hair and expression; armour does not repaint the man.
	var kind := model_path.get_file().get_basename()
	var family: int = {"Knight": 0, "Rogue": 1, "Rogue_Hooded": 1, "Mage": 2, "Barbarian": 3}.get(kind, -1)
	if family < 0:
		return null
	var part := 0
	var name := String(mesh.name)
	if "Head" in name: part = 1
	elif "Cape" in name: part = 2
	elif "Shield" in name: part = 4
	elif String(mesh.get_parent().name).begins_with("handslot"): part = 3
	elif "Arm" in name: part = 5
	elif "Leg" in name: part = 6
	elif "Helmet" in name or "Hat" in name: part = 7
	armour_tier = clampi(armour_tier, 0, 3)
	weapon_tier = clampi(weapon_tier, 0, 3)
	var left_arm := look == &"brenner" and name == "Knight_ArmLeft" and armour_tier < 2
	var key := [source, look, family, part, armour_tier if look == &"brenner" else 0,
		weapon_tier if look == &"brenner" else 0, left_arm]
	if not _materials.has(key):
		var result := ShaderMaterial.new()
		result.shader = SHADER
		result.set_shader_parameter("family", family)
		result.set_shader_parameter("part", part)
		result.set_shader_parameter("age", 1.55 if look == &"brenner" else 0.0)
		for i in KEYS.size():
			result.set_shader_parameter(KEYS[i], Color.html(LOOKS[look][i]))
		if look == &"brenner":
			result.set_shader_parameter("armor_stage", armour_tier)
			result.set_shader_parameter("castoff_cloth", armour_tier < 2)
			if armour_tier < 2:
				result.set_shader_parameter("linen", Color("6c6552") if armour_tier == 0 else Color("807460"))
				result.set_shader_parameter("trim", Color("615746"))
				result.set_shader_parameter("leather", Color("3e372c") if armour_tier == 0 else Color("514334"))
			result.set_shader_parameter("cloth", Color.html(BRENNER_CAPE[armour_tier] if part == 2 else BRENNER_CLOTH[armour_tier]))
			result.set_shader_parameter("steel", Color.html(BRENNER_STEEL[weapon_tier if part == 3 else armour_tier]))
			result.set_shader_parameter("scar_enabled", part == 1)
			result.set_shader_parameter("sash_enabled", part == 0 and armour_tier >= 2)
			result.set_shader_parameter("sash_colour", Color.html(REBEL_SASH))
			if left_arm:
				result.set_shader_parameter("steel", Color("65594b"))
		_materials[key] = result
	return _materials[key]

static func paint_head(mesh: MeshInstance3D, look: StringName) -> void:
	if not enabled or look != &"brenner" or not String(mesh.name).ends_with("_Head"):
		return
	var source := mesh.mesh as ArrayMesh
	if source == null:
		return
	var key := [source, look]
	if not _heads.has(key):
		# Reshape the existing head around the neck, keeping its original skin weights.
		# Pigment adds an unshaven jaw and grey temples.
		var copy := ArrayMesh.new()
		var box := source.get_aabb()
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var colours := PackedColorArray()
			var face_coordinates := PackedVector2Array()
			for i in vertices.size():
				var vertex := vertices[i]
				face_coordinates.append(Vector2(vertex.x, vertex.y))
				var height := (vertex.y - box.position.y) / box.size.y
				var front := (vertex.z - box.position.z) / box.size.z
				var side := absf(vertex.x - box.get_center().x) / (box.size.x * 0.5)
				var jaw := (1.0 - smoothstep(0.40, 0.57, height)) * smoothstep(0.40, 0.70, front)
				var temples := smoothstep(0.52, 0.85, side) * (1.0 - smoothstep(0.66, 0.88, height))
				colours.append(Color(front, jaw, temples, 1))
				# Keep the brow nearly level: he is weathered, not permanently scowling.
				if i < uv.size() and floori(uv[i].x * 8.0) == 1 and floori(uv[i].y * 4.0) == 0 and vertex.z > 0.32 and vertex.y > 1.65 and vertex.y < 1.82 and absf(vertex.x) < 0.4:
					vertex.y -= 0.012 * (1.0 - smoothstep(0.08, 0.36, absf(vertex.x)))
				# Lower the crown and scalp together to keep the close crop fitted.
				if vertex.y > 1.86:
					vertex.y = 1.86 + (vertex.y - 1.86) * 0.35
				# Ease down the corners without collapsing the mouth to a thin line.
				if i < uv.size() and floori(uv[i].x * 8.0) == 0 and floori(uv[i].y * 4.0) == 0 and vertex.z > 0.36 and vertex.y > 1.37 and vertex.y < 1.46 and absf(vertex.x) < 0.23:
					vertex.y = lerpf(vertex.y, 1.42, 0.75)
					if i < normals.size():
						normals[i] = normals[i].lerp(Vector3(0.0, 0.0, 1.0), 0.45).normalized()
				var jaw_taper := 1.0 - smoothstep(1.43, 1.72, vertex.y)
				vertex.x *= 0.70 * (1.0 - 0.14 * jaw_taper)
				vertex.y = 1.241425 + (vertex.y - 1.241425) * 0.80
				vertex.z *= 0.80
				vertices[i] = vertex
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_COLOR] = colours
			arrays[Mesh.ARRAY_TEX_UV2] = face_coordinates
			copy.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays, [], {}, source.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			copy.surface_set_material(surface, source.surface_get_material(surface))
		_heads[key] = copy
	mesh.mesh = _heads[key]
