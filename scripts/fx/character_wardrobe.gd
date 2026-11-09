extends RefCounted
## The approved Brenner and Varn looks use the existing palette, meshes and rig.

const SHADER := preload("res://shaders/character_wardrobe.gdshader")
static var enabled := true
static var _materials := {}
static var _heads := {}

const LOOKS := {
	# cloth, steel, leather, trim, linen, skin, hair
	&"brenner": ["847c6d", "514b41", "54463a", "827660", "aba08c", "ad927d", "5e5c52"],
	&"varn": ["9b804f", "848b85", "4e4b3d", "b7a179", "aea48c", "b49b86", "5c5143"],
}
const KEYS := [&"cloth", &"steel", &"leather", &"trim", &"linen", &"skin", &"hair"]
const BRENNER_CLOTH := ["847c6d", "716452", "58645a", "52685d"]
const BRENNER_STEEL := ["514b41", "615e53", "70786b", "81897d"]
const REBEL_CLOTH := "855047"
const REBEL_SASH := "93584c"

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

static func material(source: Material, mesh: MeshInstance3D, model_path: String, look: StringName, armour_tier := 0, weapon_tier := 0) -> Material:
	if not enabled or not LOOKS.has(look) or not source is BaseMaterial3D:
		return null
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
			result.set_shader_parameter("cloth", Color.html(REBEL_CLOTH if part == 2 else BRENNER_CLOTH[armour_tier]))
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
		# Vertex pigment only: keep every position, index, normal, bone and weight unchanged.
		# An unshaven jaw and grey temples give the veteran's existing face some age.
		var copy := ArrayMesh.new()
		var box := source.get_aabb()
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colours := PackedColorArray()
			for vertex in vertices:
				var height := (vertex.y - box.position.y) / box.size.y
				var front := (vertex.z - box.position.z) / box.size.z
				var side := absf(vertex.x - box.get_center().x) / (box.size.x * 0.5)
				var jaw := (1.0 - smoothstep(0.36, 0.49, height)) * smoothstep(0.42, 0.72, front)
				var temples := smoothstep(0.52, 0.85, side) * (1.0 - smoothstep(0.66, 0.88, height))
				colours.append(Color(1, jaw, temples, 1))
			arrays[Mesh.ARRAY_COLOR] = colours
			copy.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays, [], {}, source.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			copy.surface_set_material(surface, source.surface_get_material(surface))
		_heads[key] = copy
	mesh.mesh = _heads[key]
