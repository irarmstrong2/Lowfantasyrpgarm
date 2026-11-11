extends "res://tests/rebellion_stores_art_test.gd"
## Stock identity and protected skin cells across every civilian look, plus actual street states.
var street_code: Script
var profiles: Dictionary = {}

func _run() -> void:
	street_code = load("res://scripts/raid/street_life.gd")
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://townsfolk_art_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	var combinations := 0
	for tier in street_code.FOLK:
		for look in street_code.FOLK[tier]:
			await _look(tier, look)
			combinations += 1
	var unique_profiles: Dictionary = {}
	for profile in profiles.values(): unique_profiles[profile] = true
	_expect(combinations == 11 and unique_profiles.size() == 4, "All eleven stock family/tier combinations have four distinct civilian profiles")
	for district in [&"saltmarket", &"shambles", &"goldsmiths_walk", &"keep"]:
		await _street(district, false)
		await _street(district, true)
	street_code = null
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for music: AudioStreamPlayer in root.get_node("Music").find_children("*", "AudioStreamPlayer", true, false): music.stop()
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty(): print("TOWNSFOLK ART TEST PASSED")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _look(tier: int, look: Array) -> void:
	var person: Node3D = street_code.Townsperson.new()
	person.model = load(look[0])
	person.hidden_parts = PackedStringArray(look[1])
	person.tint = look[2]
	person.costume = &"townsfolk"
	person.scale = Vector3.ONE * street_code.MODEL_SCALE
	root.add_child(person)
	await process_frame
	var before: Dictionary = _identity(person)
	var pose: Array = _poses(before.rig)
	var protected: Array = _protected(person)
	var art: Node3D = load("res://scripts/fx/townsfolk_art.gd").dress(person, tier)
	_expect(art != null, "Townsfolk tag receives civilian dressing")
	if art == null:
		person.queue_free()
		await process_frame
		return
	_check_identity(person, before)
	_expect(_poses(before.rig) == pose, "Applying clothing writes no bone poses")
	_check_protected(protected)
	_check_mips(art)
	_expect(art.wrapper == person and art.rig == before.rig and art.head == before.head and art.tier == tier, "Art uses the existing wrapper, skeleton and head")
	profiles[tier] = art.profile
	_expect(art.garments.size() == (2 if tier == 1 else 1), "Every approved civilian look has its fitted vest, apron or patch")
	var nodes: int = person.find_children("*", "MeshInstance3D", true, false).size()
	_expect(load("res://scripts/fx/townsfolk_art.gd").dress(person, tier) == art and person.find_children("*", "MeshInstance3D", true, false).size() == nodes, "Repeated dressing keeps one outfit on the original wrapper")
	_expect(person.find_children("*", "CollisionObject3D", true, false).is_empty(), "Civilian clothing adds no collision")
	for garment: MeshInstance3D in art.garments:
		var attached := false
		var parent: Node = garment.get_parent()
		while parent != null and parent != person:
			if parent is BoneAttachment3D: attached = true
			parent = parent.get_parent()
		_expect((garment.skin != null and garment.get_node_or_null(garment.skeleton) == before.rig) or attached, "New cloth follows original skin weights or a stock bone attachment")
		var prefix: String = "Rogue" if String(look[0]).contains("Rogue") else String(look[0]).get_file().get_basename()
		var body: MeshInstance3D = person._instance.find_child(prefix + "_Body", true, false)
		_check_coverage(garment, body)
	# Isolated fit fixture only: production art never alters animation processing or poses.
	person._tree.active = false
	person.set_process(false)
	for clip in ["Idle", "Sit_Floor_Idle", "Running_A"]:
		person._player.play(clip)
		person._player.advance(0.4)
		person._player.pause()
		before.rig.force_update_all_bone_transforms()
		await process_frame
		var source_bottom: float = INF
		for entry: Array in before.meshes:
			var original: MeshInstance3D = entry[0]
			if original.is_visible_in_tree():
				for vertex in _vertices(original, before.rig): source_bottom = minf(source_bottom, person.to_local(vertex).y)
		var garment_bottom: float = INF
		for garment: MeshInstance3D in art.garments:
			for vertex in _vertices(garment, before.rig):
				var local: Vector3 = person.to_local(vertex)
				garment_bottom = minf(garment_bottom, local.y)
				_expect(local.is_finite() and absf(local.x) < 1.3 and absf(local.z) < 1.8, "Animated cloth stays finite and close to the stock body")
		_expect(garment_bottom == INF or garment_bottom >= source_bottom - 0.04, "New cloth does not extend below the stock seated/running figure")
	var reference: WeakRef = weakref(art)
	person.queue_free()
	await process_frame
	await process_frame
	_expect(reference.get_ref() == null, "Civilian outfit is freed with its existing model")
	print("TOWNSFOLK LOOK ", tier, " ", String(look[0]).get_file())

func _street(district: StringName, freed: bool) -> void:
	var campaign: Node = root.get_node("Campaign")
	var hold: int = campaign.hold[district]
	campaign.hold[district] = 0 if freed else campaign.START_HOLD
	root.get_node("Raid").end()
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = 4242
	raid.event = ""
	raid.show_card = false
	var hook: Node3D = raid.get_node("RaidWorldArt")
	hook.owner = null
	raid.remove_child(hook)
	root.add_child(raid)
	current_scene = raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready: break
	_expect(raid.nav_ready, "Actual civilian raid finishes navigation")
	var folk: Array = raid.world.street.townsfolk
	var originals: Array = []
	for person: Node3D in folk: originals.append(_identity(person))
	var shapes: Dictionary = _shapes(raid)
	var sources: Array = get_nodes_in_group("nav_source").duplicate()
	var navigation: NavigationMesh = raid.region.navigation_mesh
	var polygons: int = navigation.get_polygon_count()
	raid.add_child(hook)
	for frame in 60:
		await process_frame
		if hook.dressed: break
	_expect(_shapes(raid) == shapes and get_nodes_in_group("nav_source") == sources and raid.region.navigation_mesh == navigation and navigation.get_polygon_count() == polygons, "Street clothing preserves collision and navigation")
	_expect(folk == raid.world.street.townsfolk and not folk.is_empty(), "Dressing keeps the actual generated townsfolk array")
	var arts: Array[WeakRef] = []
	for i in folk.size():
		var person: Node3D = folk[i]
		_check_identity(person, originals[i])
		var art: Node3D = person._instance.get_node_or_null("TownspersonArt")
		_expect(art != null, "Actual raid hook dresses the original townsperson")
		if art != null: arts.append(weakref(art))
		_expect(person.stays == freed and person.state == &"idle", "Clothing preserves occupied/freed behavior flags and idle state")
		if not freed: person.flees = i % 2 == 1
		person.react()
		if freed or person.section.enemy_ids.is_empty():
			_expect(person.state == &"watching" and person.visible, "Actual freed/quiet reaction keeps civilian watching")
		else:
			_expect(person.state in [&"cowering", &"fleeing"], "Actual occupied reaction still cowers or flees")
		_expect(person._tree.active and person.is_processing(), "Street reactions retain the original active animation tree and processing")
	_expect(load("res://scripts/fx/townsfolk_art.gd").dress(raid.player.model, 1) == null, "Civilian dressing cannot change Brenner")
	var gibbet: Node3D = raid.world.street.gibbet
	if gibbet != null:
		_expect(gibbet.find_children("TownspersonArt", "", true, false).is_empty(), "Street clothing does not redress the unapproved gibbet")
	Engine.time_scale = 12.0
	for frame in 600:
		_freeze()
		await process_frame
		if folk.all(func(p) -> bool: return not is_instance_valid(p) or p.state != &"fleeing"): break
	Engine.time_scale = 1.0
	for person in folk:
		if is_instance_valid(person): _expect(person.state != &"fleeing", "Original fleeing cleanup still retires runners")
	raid.queue_free()
	await process_frame
	await process_frame
	for reference in arts: _expect(reference.get_ref() == null, "Raid cleanup frees civilian art")
	campaign.hold[district] = hold
	print("TOWNSFOLK STREET ", district, " freed=", freed)

func _identity(person: Node3D) -> Dictionary:
	var meshes: Array = []
	var head: MeshInstance3D
	for mesh: MeshInstance3D in person._instance.find_children("*", "MeshInstance3D", true, false):
		meshes.append([mesh, mesh.mesh, mesh.skin, mesh.transform, mesh.get_parent(), mesh.visible])
		if String(mesh.name).contains("_Head"): head = mesh
	return {"instance": person._instance, "model": person.model, "tree": person._tree, "player": person._player, "rig": person._instance.find_child("Skeleton3D", true, false), "head": head, "meshes": meshes, "transform": person.transform, "gear": person.gear.duplicate(), "hidden": person.hidden_parts.duplicate(), "state": person.state, "stays": person.stays, "flees": person.flees, "line": person.line, "stone_line": person.stone_line, "thrown": person.thrown}

func _check_identity(person: Node3D, before: Dictionary) -> void:
	_expect(person._instance == before.instance and person.model == before.model and person._tree == before.tree and person._player == before.player and person.transform == before.transform and person.gear == before.gear and person.hidden_parts == before.hidden, "Outfit keeps stock model, tree, player, transform and empty hand slots")
	_expect(person.state == before.state and person.stays == before.stays and person.flees == before.flees and person.line == before.line and person.stone_line == before.stone_line and person.thrown == before.thrown, "Outfit writes no street-life state")
	_expect(before.rig.get_bone_count() == 41 and person._instance.find_children("*", "Skeleton3D", true, false).size() == 1 and person._tree.active and person.is_processing(), "Original 41-bone rig remains the only active animated body")
	for entry: Array in before.meshes:
		var mesh: MeshInstance3D = entry[0]
		_expect([mesh.mesh, mesh.skin, mesh.transform, mesh.get_parent(), mesh.visible] == entry.slice(1), "Stock mesh geometry, skin, transforms, parenting and visible gear remain")

func _poses(rig: Skeleton3D) -> Array:
	var result: Array = []
	for bone in rig.get_bone_count(): result.append(rig.get_bone_pose(bone))
	return result

func _protected(person: Node3D) -> Array:
	var result: Array = []
	var family: String = person.model.resource_path.get_file().get_basename()
	for mesh: MeshInstance3D in person._instance.find_children("*", "MeshInstance3D", true, false):
		var cells: Array[Vector2i] = []
		if String(mesh.name).contains("_Head"):
			cells.assign([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)])
			if family == "Rogue": cells.append(Vector2i(3, 0))
			if family == "Mage": cells.append(Vector2i(1, 1))
		elif "Arm" in String(mesh.name): cells.append(Vector2i(7, 2) if family in ["Mage", "Barbarian"] else Vector2i(5, 2))
		elif "Leg" in String(mesh.name) and family.begins_with("Rogue"): cells.append(Vector2i(0, 0))
		if cells.is_empty(): continue
		for surface in mesh.mesh.get_surface_count():
			var material: BaseMaterial3D = mesh.get_active_material(surface)
			result.append([mesh, surface, cells, _cell_bytes(material.albedo_texture, cells), material.albedo_color, material.roughness, material.cull_mode, material.rim_enabled])
	return result

func _check_protected(entries: Array) -> void:
	for entry: Array in entries:
		var mesh: MeshInstance3D = entry[0]
		var material: Material = mesh.get_active_material(entry[1])
		_expect(material is BaseMaterial3D, "Civilian palette keeps the stock material model")
		if not material is BaseMaterial3D: continue
		_expect(_cell_bytes(material.albedo_texture, entry[2]) == entry[3], "Head/hand/ankle palette pixels remain unchanged")
		_expect([material.albedo_color, material.roughness, material.cull_mode, material.rim_enabled] == entry.slice(4), "Protected skin retains original tint, roughness, culling and rim settings")

func _cell_bytes(texture: Texture2D, cells: Array) -> Array:
	var result: Array = []
	if texture == null: return result
	var image: Image = texture.get_image()
	if image.is_compressed(): image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var size := Vector2i(image.get_width() / 8, image.get_height() / 4)
	for cell: Vector2i in cells: result.append(image.get_region(Rect2i(cell * size, size)).get_data())
	return result

func _check_mips(art: Node3D) -> void:
	for textures: Dictionary in art.palette_textures.values():
		var actual: Image = textures.dressed.get_image()
		var expected: Image = actual.duplicate()
		expected.generate_mipmaps()
		_expect(actual.has_mipmaps() and actual.get_data() == expected.get_data(), "Distant palette levels are regenerated from the dressed base colours")

func _check_coverage(garment: MeshInstance3D, body: MeshInstance3D) -> void:
	# Compare frontmost coverage, so legitimate copied layers beneath a buckle are allowed.
	var reported := false
	for surface in garment.mesh.get_surface_count():
		var arrays: Array = garment.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if indices.is_empty():
			for i in vertices.size(): indices.append(i)
		for i in range(0, indices.size(), 3):
			var a: Vector3 = vertices[indices[i]]
			var b: Vector3 = vertices[indices[i + 1]]
			var c: Vector3 = vertices[indices[i + 2]]
			for point in [(a + b + c) / 3.0, a * 0.2 + b * 0.4 + c * 0.4]:
				var location := Vector2(point.x, point.y)
				var original: float = _front_height(body.mesh, location)
				var dressed: float = _front_height(garment.mesh, location)
				if original != -INF and dressed != -INF:
					if dressed < original + 0.005 and not reported:
						print("CLOTH COVERAGE ", body.name, " ", garment.name, " xy=", location, " body_z=", original, " cloth_z=", dressed)
						reported = true
					_expect(dressed >= original + 0.005, "Frontmost garment facets cover the stock torso and belt without poke-through")

func _front_height(mesh: Mesh, point: Vector2) -> float:
	var result := -INF
	for surface in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if indices.is_empty():
			for i in vertices.size(): indices.append(i)
		for i in range(0, indices.size(), 3):
			# Engine ray epsilon skips valid thin clipped facets (area around 6e-6 m²).
			# Analytic projection keeps those visible facets in this coverage measurement.
			var a: Vector3 = vertices[indices[i]]
			var b: Vector3 = vertices[indices[i + 1]]
			var c: Vector3 = vertices[indices[i + 2]]
			var denominator: float = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
			if absf(denominator) < 0.000000000001: continue
			var u: float = ((b.y - c.y) * (point.x - c.x) + (c.x - b.x) * (point.y - c.y)) / denominator
			var v: float = ((c.y - a.y) * (point.x - c.x) + (a.x - c.x) * (point.y - c.y)) / denominator
			var w: float = 1.0 - u - v
			if minf(u, minf(v, w)) >= -0.000001: result = maxf(result, a.z * u + b.z * v + c.z * w)
	return result

func _vertices(mesh: MeshInstance3D, rig: Skeleton3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	for surface in mesh.mesh.get_surface_count():
		var arrays: Array = mesh.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var influences: int = weights.size() / vertices.size()
		for i in vertices.size():
			var world: Vector3 = mesh.global_transform * vertices[i]
			if mesh.skin and influences > 0:
				world = Vector3.ZERO
				for j in influences:
					var weight: float = weights[i * influences + j]
					if weight <= 0.0: continue
					var bind: int = bones[i * influences + j]
					var bone_name: StringName = mesh.skin.get_bind_name(bind)
					var bone: int = rig.find_bone(bone_name) if bone_name != &"" else mesh.skin.get_bind_bone(bind)
					world += (rig.global_transform * rig.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind) * vertices[i]) * weight
			result.append(world)
	return result
