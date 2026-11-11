extends "res://tests/townsfolk_art_test.gd"
## Existing faction identity, source geometry and words survive the surface-only finish.
var banners := 0
var chalks := 0
var wall_yaws: Dictionary = {}

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://uprising_art_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for district in [&"quays", &"tanners_row", &"bourse", &"keep"]:
		await _marks_case(district, 77, "free")
		await _marks_case(district, 4242, "contested")
	await _marks_case(&"quays", 77, "occupied")
	_expect(banners == 8 and chalks >= 6 and wall_yaws.size() >= 2, "Natural free/contested fixtures cover four tiers and both wall axes")
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for sound in root.get_node("Music").find_children("*", "AudioStreamPlayer", true, false): sound.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty(): print("UPRISING MARKS ART TEST PASSED")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _marks_case(district: StringName, number: int, control: String) -> void:
	var campaign: Node = root.get_node("Campaign")
	var old_hold: int = campaign.hold[district]
	campaign.hold[district] = 0 if control == "free" else campaign.START_HOLD
	if control == "contested": campaign.contested[district] = 1
	root.get_node("Raid").end()
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = number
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
	_expect(raid.nav_ready, "Actual uprising fixture raid finishes navigation")
	var originals: Array = []
	for fixture: Node3D in raid.world.street.dressing:
		if not (String(fixture.name).begins_with("UprisingBanner") or String(fixture.name).begins_with("ChalkMark")): continue
		var strokes: Array[MeshInstance3D] = []
		var mark: Node3D
		var old_cloth: MeshInstance3D
		for child in fixture.get_children():
			if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size.is_equal_approx(Vector3(1.05, 1.6, 0.03)): old_cloth = child
			var candidates: Array[MeshInstance3D] = []
			for item in child.get_children():
				if item is MeshInstance3D and item.mesh is BoxMesh: candidates.append(item)
			if candidates.size() == 5:
				mark = child
				strokes = candidates
		var meshes: Array = []
		for mesh: MeshInstance3D in fixture.find_children("*", "MeshInstance3D", true, false):
			var sources: Array = []
			for surface in mesh.mesh.get_surface_count():
				var material: Material = mesh.mesh.surface_get_material(surface)
				sources.append([material, _material_properties(material)])
			meshes.append([mesh, mesh.mesh, mesh.transform, mesh.get_parent(), sources])
		var labels: Array = []
		for label: Label3D in fixture.find_children("*", "Label3D", true, false): labels.append([label, label.get_parent(), label.transform, label.text, label.modulate, label.pixel_size, label.font_size, label.shaded])
		originals.append({"fixture": fixture, "transform": fixture.transform, "mark": mark, "mark_transform": mark.transform, "strokes": strokes, "cloth": old_cloth, "meshes": meshes, "labels": labels})
	var shapes: Dictionary = _shapes(raid)
	var nav_sources: Array = get_nodes_in_group("nav_source").duplicate()
	var navigation: NavigationMesh = raid.region.navigation_mesh
	var polygons: int = navigation.get_polygon_count()
	raid.add_child(hook)
	for frame in 60:
		await process_frame
		if hook.dressed: break
	_expect(originals.is_empty() if control == "occupied" else not originals.is_empty(), "Only free or contested streets have uprising marks")
	var references: Array[WeakRef] = []
	for saved: Dictionary in originals:
		var fixture: Node3D = saved.fixture
		var art: Node3D = fixture.get_node_or_null("WorldUprisingArt")
		_expect(art != null, "Actual raid hook finishes every existing uprising fixture")
		if art == null: continue
		references.append(weakref(art))
		_expect(fixture.transform == saved.transform and art.source_mark == saved.mark and saved.mark.transform == saved.mark_transform and art.original_strokes == saved.strokes, "Fixture placement and original five-stroke identity are unchanged")
		for entry: Array in saved.meshes:
			var mesh: MeshInstance3D = entry[0]
			_expect([mesh.mesh, mesh.transform, mesh.get_parent()] == entry.slice(1, 4), "All original mesh resources, transforms and parents remain")
			for surface in mesh.mesh.get_surface_count():
				var source: Array = entry[4][surface]
				_expect(mesh.mesh.surface_get_material(surface) == source[0] and _material_properties(source[0]) == source[1], "Original shared materials and their emission settings are not mutated")
		for entry: Array in saved.labels:
			var label: Label3D = entry[0]
			_expect([label.get_parent(), label.transform, label.text, label.modulate, label.pixel_size, label.font_size, label.shaded] == entry.slice(1), "Original slogan label, exact words, pose and finish remain")
		if saved.cloth != null:
			banners += 1
			_expect(art.original_cloth == saved.cloth and art.cloth_mesh != null and not saved.cloth.is_visible_in_tree() and not saved.mark.is_visible_in_tree(), "Only original banner cloth and raised glyph rendering are replaced")
			var target: AABB = saved.cloth.transform * saved.cloth.get_aabb()
			var fitted: AABB = fixture.global_transform.affine_inverse() * art.cloth_mesh.global_transform * art.cloth_mesh.get_aabb()
			_expect(target.position.distance_to(fitted.position) < 0.0002 and target.size.distance_to(fitted.size) < 0.0002, "Complete existing banner mesh fits the exact old cloth envelope")
			var donor: Node3D = load(art.cloth.scene_file_path).instantiate()
			var source_mesh: MeshInstance3D = donor.find_child("*", true, false) as MeshInstance3D
			if source_mesh == null:
				var source_meshes: Array = donor.find_children("*", "MeshInstance3D", true, false)
				if not source_meshes.is_empty(): source_mesh = source_meshes[0]
			_expect(source_mesh != null and art.cloth_mesh.mesh == source_mesh.mesh, "Cloth reuses the imported mesh without rebuilding its topology")
			donor.free()
			var projection: Transform3D = saved.mark.global_transform.affine_inverse() * art.cloth_mesh.global_transform
			_expect(art.projection.is_equal_approx(projection) and art.cloth_material.get_shader_parameter("mark_from_mesh").is_equal_approx(projection), "Paint projection includes the full mesh fit and original marker transform")
			_expect(art.cloth_material.get_shader_parameter("cloth_colour").is_equal_approx(Color(0.2, 0.32, 0.17)) and art.cloth_material.get_shader_parameter("mark_colour").is_equal_approx(Color(0.86, 0.84, 0.77)), "Existing uprising green and chalk colour remain exact")
			for i in 5:
				var stroke: MeshInstance3D = saved.strokes[i]
				var rectangle := Vector4(stroke.position.x, stroke.position.y, stroke.mesh.size.x * stroke.scale.x * 0.5, stroke.mesh.size.y * stroke.scale.y * 0.5)
				_expect(art.stroke_rects[i].is_equal_approx(rectangle) and is_equal_approx(art.stroke_angles[i], stroke.rotation.z), "Projected emblem uses every original rectangle and angle")
			_check_glyph_contact(art)
		else:
			chalks += 1
			wall_yaws[roundi(fixture.rotation.y * 100)] = true
			for stroke: MeshInstance3D in saved.strokes: _expect(stroke.is_visible_in_tree() and stroke.material_override == art.mark_material, "Chalk finish stays on the original visible stroke geometry")
		var count: int = fixture.find_children("*", "MeshInstance3D", true, false).size()
		_expect(load("res://scripts/fx/uprising_marks_art.gd").dress(fixture) == art and fixture.find_children("*", "MeshInstance3D", true, false).size() == count, "Repeated finishing adds no duplicate banners or symbols")
	_expect(load("res://scripts/fx/uprising_marks_art.gd").dress(raid.player.model) == null, "Uprising finish cannot dress a character")
	_expect(_shapes(raid) == shapes and get_nodes_in_group("nav_source") == nav_sources and raid.region.navigation_mesh == navigation and navigation.get_polygon_count() == polygons, "Surface finishing changes no collision or baked navigation")
	raid.queue_free()
	await process_frame
	await process_frame
	for reference in references: _expect(reference.get_ref() == null, "Fixture cleanup frees its local projected material and kit instance")
	campaign.hold[district] = old_hold
	campaign.contested.erase(district)
	print("UPRISING ART CASE ", district, " ", control)

func _material_properties(material: Material) -> Array:
	if not material is BaseMaterial3D: return [material]
	return [material.albedo_color, material.albedo_texture, material.emission_enabled, material.emission, material.emission_energy_multiplier, material.roughness, material.metallic, material.cull_mode, material.transparency]

func _check_glyph_contact(art: Node3D) -> void:
	var points := PackedVector3Array()
	var triangles := PackedInt32Array()
	var base := 0
	for surface in art.cloth_mesh.mesh.get_surface_count():
		var arrays: Array = art.cloth_mesh.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for vertex in vertices: points.append(art.projection * vertex)
		for i in range(0, indices.size(), 3):
			if uv[indices[i]].x > 0.5 and uv[indices[i + 1]].x > 0.5 and uv[indices[i + 2]].x > 0.5:
				triangles.append_array(PackedInt32Array([base + indices[i], base + indices[i + 1], base + indices[i + 2]]))
		base += vertices.size()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = triangles
	var projected := ArrayMesh.new()
	projected.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for stroke: MeshInstance3D in art.original_strokes:
		for offset in [Vector2.ZERO, Vector2(stroke.mesh.size.x * 0.4, 0), Vector2(0, stroke.mesh.size.y * 0.4), Vector2(0, -stroke.mesh.size.y * 0.4)]:
			var sample: Vector3 = stroke.transform * Vector3(offset.x, offset.y, 0)
			_expect(_front_height(projected, Vector2(sample.x, sample.y)) != -INF, "Each current emblem stroke lies over real cloth facets, away from hanging hardware")
