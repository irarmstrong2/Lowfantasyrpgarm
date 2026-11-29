extends SceneTree
## All twelve finishes: authored markers, geometry/nav, private sources and wet/dry weather.
const FLOOR_ART := preload("res://scripts/fx/floor_correction_art.gd")
const SUBJECTS := {
	&"saltmarket": [1, 0.58, {
		&"saltmarket_permit_market_w": "mg", &"saltmarket_permit_market_e": "mg",
		&"saltmarket_weighing_house": "TX", &"saltmarket_salt_sheds": "XC",
		&"saltmarket_salt_pans_n": "X", &"saltmarket_salt_pans_s": "c",
		&"saltmarket_tally_yard": "tC", &"saltmarket_coopers_lane": "n",
		&"saltmarket_salt_quay_w": "c", &"saltmarket_salt_quay_e": "c"}],
	&"tanners_row": [2, 0.78, {&"tannery_yard": "k"}],
	&"shambles": [3, 0.72, {&"shambles_yard": "TWk", &"slaughter_hall": "TWk"}],
	&"quays": [4, 0.72, {&"harbour_quay": "bkcCw", &"harbour_warehouse": "bkcCw"}],
	&"candle_lane": [5, 0.76, {&"candle_works": "qT"}],
	&"weavers_steps": [6, 0.80, {&"dye_works": "k"}],
	&"goldsmiths_walk": [7, 0.72, {&"goldsmiths_row": "iAmgf", &"goldsmiths_assay": "DEQf"}],
	&"bourse": [8, 0.70, {&"bourse_floor": "DEQf", &"bourse_strongroom": "AEQf"}],
	&"lindenhall": [9, 0.82, {&"lindenhall_garden": "FLJef", &"lindenhall_summerhouse": "Lef"}],
	&"outer_ward": [10, 0.86, {&"ward_wallwalk": "hJkbfC", &"outer_gatehouse": "f", &"barracks": "NzTf"}],
	&"treasury": [11, 0.76, {&"treasury_vault": "AQSzf", &"treasury_cells": "Bzf"}],
	&"keep": [12, 0.88, {&"keep_hall": "DEaf", &"keep_throne": "af", &"barracks": "NzTf"}],
}
class MarkerRaid extends Node3D:
	var district: StringName
	var layout: Dictionary

var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://district_surfaces_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for district: StringName in SUBJECTS:
		await _case(district)
	_marker_coverage()
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for music: AudioStreamPlayer in root.get_node("Music").find_children("*", "AudioStreamPlayer", true, false): music.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty(): print("DISTRICT SURFACES TEST PASSED: all 12 districts, authored markers, geometry/nav, private materials, dry/wet/dry")
	else:
		for failure in failures: printerr("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)

func _case(district: StringName) -> void:
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = 4243
	# Ensure the three floor-integrated districts exercise their authored target rooms.
	if district in [&"lindenhall", &"tanners_row", &"weavers_steps"]: raid.stage = 3
	raid.event = ""
	raid.show_card = false
	var dressing: Node = raid.get_node("DistrictSurfaces")
	dressing.owner = null
	raid.remove_child(dressing)
	root.add_child(raid)
	for frame in 900:
		_freeze(raid)
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 3: break
	_expect(raid.nav_ready, "%s navigation bake finishes" % district)
	var nav: NavigationMesh = raid.region.navigation_mesh
	var polygons := nav.get_polygon_count()
	var vertices := nav.vertices
	var nav_polygons := []
	for i in polygons: nav_polygons.append(nav.get_polygon(i))
	var sources := get_nodes_in_group("nav_source").duplicate()
	var shapes := _shapes(raid)
	var layout: Dictionary = raid.layout.duplicate(true)
	var batches: Array = []
	for batch: MultiMeshInstance3D in raid.get_node("Geometry").get_children():
		var mesh: Mesh = batch.multimesh.mesh
		var surfaces: Array = []
		for surface in mesh.get_surface_count():
			surfaces.append([mesh.surface_get_arrays(surface), mesh.surface_get_material(surface)])
		batches.append([batch, batch.transform, batch.multimesh.buffer, batch.multimesh.instance_count, surfaces, batch.material_override])
	var floor_plan := _floor_plan(raid, district)
	var actors: Array = []
	for actor: Node in [raid.player, raid.get_node("Enemies")]:
		for mesh: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
			actors.append([mesh, mesh.mesh, mesh.material_override])
	var upper: bool = SUBJECTS[district][0] >= 7
	var nodes := raid.find_children("*", "", true, false)
	raid.add_child(dressing)
	await process_frame
	await process_frame
	if district == &"saltmarket":
		for frame in 300:
			if raid.get_meta("saltmarket_art_ready", false): break
			await process_frame
	if not floor_plan.is_empty():
		for frame in 300:
			if raid.has_meta("floor_correction_report"): break
			await process_frame
		_expect(raid.has_meta("floor_correction_report"), "%s finishes automatic floor correction" % district)
	var current_polygons := []
	for i in nav.get_polygon_count(): current_polygons.append(nav.get_polygon(i))
	_expect(raid.region.navigation_mesh == nav and nav.get_polygon_count() == polygons and polygons > 0 and nav.vertices == vertices and current_polygons == nav_polygons, "%s retains baked navigation" % district)
	_expect(_shapes(raid) == shapes and get_nodes_in_group("nav_source") == sources, "%s retains collision and nav sources" % district)
	_expect(raid.layout == layout, "%s retains authored layout" % district)
	if upper:
		var after_nodes := raid.find_children("*", "", true, false)
		after_nodes.erase(dressing)
		# The upper-city trade passes now add art-only details. Preserve every
		# existing node and permit new nodes only under that district's art root.
		var trade_roots := {&"goldsmiths_walk": "GoldsmithsTradeArt", &"bourse": "BourseStrongroomArt",
			&"lindenhall": "LindenhallTradeArt", &"outer_ward": "OuterWardTradeArt",
			&"treasury": "TreasuryTradeArt", &"keep": "KeepTradeArt"}
		var trade: Node = raid.get_node_or_null(trade_roots[district])
		var floor_details: Node = raid.get_node_or_null("TradeFloorDetails") if district == &"keep" else null
		_expect(trade != null, "%s creates its trade art" % district)
		for prior: Node in nodes:
			_expect(prior in after_nodes, "%s retains existing nodes" % district)
		for added: Node in after_nodes:
			if added in nodes: continue
			var corrected := not floor_plan.is_empty() and added is MultiMeshInstance3D and added.get_parent() == raid.get_node("Geometry") and String(added.name).begins_with("CorrectedFloorBatch")
			var detail_node := floor_details != null and (added == floor_details or floor_details.is_ancestor_of(added))
			_expect((trade != null and (added == trade or trade.is_ancestor_of(added))) or corrected or detail_node, "%s only adds trade art or floor visuals" % district)
			_expect(not added is CollisionObject3D and not added is CollisionShape3D and not added is NavigationRegion3D, "%s adds visual-only trade art" % district)
	var added_floors := 0
	if not floor_plan.is_empty() and raid.has_meta("floor_correction_report"):
		var report: Dictionary = raid.get_meta("floor_correction_report")
		_expect(report.status == "applied" and report.tiles == floor_plan.targets.size(), "%s corrects every target floor tile" % district)
		added_floors = int(report.get("added_batches", -1))
		_verify_floor(raid, district, floor_plan)
	_expect(raid.get_node("Geometry").get_child_count() == batches.size() + added_floors, "%s retains expected geometry batch count" % district)
	for entry: Array in batches:
		var batch: MultiMeshInstance3D = entry[0]
		# These trade passes intentionally replace selected existing visual instances;
		# their own rendered tests verify the replacements and unchanged physics.
		var replaces_visuals := district in [&"tanners_row", &"shambles", &"candle_lane", &"weavers_steps", &"keep"]
		_expect(batch.transform == entry[1], "%s retains kit batch transforms" % district)
		if not floor_plan.is_empty() and batch == floor_plan.batch:
			_check_source(entry[5], district)
			continue # Checked in detail by _verify_floor, including the old source and all placements.
		if replaces_visuals:
			_expect(batch.multimesh.instance_count <= entry[3], "%s does not add instances to original kit batches" % district)
		else:
			_expect(batch.multimesh.buffer == entry[2] and batch.multimesh.instance_count == entry[3], "%s retains kit placements" % district)
		for surface in batch.multimesh.mesh.get_surface_count():
			var arrays: Array = batch.multimesh.mesh.surface_get_arrays(surface)
			for channel in Mesh.ARRAY_MAX:
				_expect(arrays[channel] == entry[4][surface][0][channel], "%s retains mesh channel %d" % [district, channel])
			_check_source(entry[4][surface][1], district)
		_check_source(entry[5], district)
	for entry: Array in actors:
		_expect(entry[0].mesh == entry[1] and entry[0].material_override == entry[2], "%s retains actor materials" % district)
	_expect(not dressing._materials.is_empty(), "%s receives private materials" % district)
	_expect(dressing._work_sites == _expected_sites(district, raid.layout.cells), "%s follows exact authored fixtures" % district)
	if district == &"saltmarket":
		_expect(dressing._work_sites.size() == 30, "Saltmarket includes all 30 intact-map sites within the shader limit")
	var props := raid.get_node_or_null("DistrictWorkplaceProps")
	if district == &"saltmarket":
		_expect(raid.get_meta("saltmarket_art_ready", false), "Saltmarket finishes the cycle 10 art hook")
		_expect(props == null or props.get_child_count() == 0, "Saltmarket has no obsolete procedural workplace props")
		for index in raid.layout.cells.size():
			var cell: Dictionary = raid.layout.cells[index]
			var art: Node = raid.sections[index].get_node_or_null("SaltmarketMapArt")
			_expect(art != null and art.get_child_count() > 0, "Saltmarket dresses authored template %s" % cell.template)
			if art != null:
				_expect(art.find_children("*", "CollisionObject3D", true, false).is_empty(), "Saltmarket art adds no collision")
		_expect(not raid.find_children("BrineBank", "Node3D", true, false).is_empty(), "Saltmarket dresses brine edges")
		_expect(not raid.find_children("SaltDust", "CPUParticles3D", true, false).is_empty(), "Saltmarket adds dust at salt work")
	elif district in [&"tanners_row", &"shambles"]:
		_expect(props != null and props.get_child_count() > 0, "%s retains earlier workplace dressing" % district)
	else:
		_expect(props == null, "%s adds no workplace props" % district)
	for source: ShaderMaterial in dressing._materials:
		var material: ShaderMaterial = dressing._materials[source]
		_expect(source != material and source.shader == material.shader, "%s copies materials locally" % district)
		_expect(material.get_shader_parameter("district_wear_kind") == SUBJECTS[district][0], "%s receives its own wear kind" % district)
		_expect(is_equal_approx(material.get_shader_parameter("district_deposit_strength"), SUBJECTS[district][1]), "%s retains intended residue strength" % district)
		_expect(material.get_shader_parameter("district_work_sites") == dressing._work_sites and material.get_shader_parameter("district_work_site_count") == dressing._work_sites.size(), "%s receives local work areas" % district)
		for parameter in ["albedo_texture", "albedo_color", "metallic", "uv_scale", "uv_offset", "cobbles"]:
			_expect(source.get_shader_parameter(parameter) == material.get_shader_parameter(parameter), "%s retains source %s" % [district, parameter])
	for amount in [0.0, 1.0, 0.0]:
		load("res://scripts/fx/grim_surfaces.gd").set_rain(amount)
		await process_frame
		for material: ShaderMaterial in dressing._materials.values():
			_expect(is_equal_approx(material.get_shader_parameter("rain"), amount), "%s follows dry/wet/dry" % district)
	print("DISTRICT SURFACE CHECK ", district, " sites=", dressing._work_sites.size(), " nav_polygons=", polygons)
	raid.queue_free()
	await process_frame
	await process_frame


## Snapshot the original floor batch and expected target transforms before the pass.
func _floor_plan(raid: Node3D, district: StringName) -> Dictionary:
	if not FLOOR_ART.TARGETS.has(district): return {}
	var targets: Array[Transform3D] = []
	var piece := ""
	var kit := RaidKit.new()
	for cell: Dictionary in raid.layout.cells:
		if not FLOOR_ART.TARGETS[district].has(cell.template): continue
		piece = FLOOR_ART.TARGETS[district][cell.template]
		var part: Array = kit._parts(piece)[0]
		for row in 8:
			for col in 8:
				var pos: Vector3 = RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + 3.0*col, 0, -10.5 + 3.0*row)
				targets.append(Transform3D(Basis.from_scale(Vector3.ONE*RaidKit.DUNGEON_SCALE),pos) * part[1])
	if targets.is_empty():
		_expect(false, "%s test needs an authored floor correction room" % district)
		return {}
	var source: Mesh = kit._parts(piece)[0][0]
	var expected: Mesh = kit._parts("dungeon/floor_tile_large")[0][0] if district == &"weavers_steps" else FLOOR_ART._ground_only(source)
	_expect(expected != null, "%s derives corrected floor mesh" % district)
	if expected == null: return {}
	var batch: MultiMeshInstance3D = null
	for candidate: MultiMeshInstance3D in raid.get_node("Geometry").get_children():
		if raid.get_node("DistrictLandmarkArt")._same_geometry(candidate.multimesh.mesh, source):
			_expect(batch == null, "%s has one source floor batch" % district)
			batch = candidate
	_expect(batch != null, "%s has its source floor batch" % district)
	if batch == null: return {}
	var originals: Array[Transform3D] = []
	for i in batch.multimesh.instance_count: originals.append(batch.multimesh.get_instance_transform(i))
	for at: Transform3D in targets: _expect(originals.count(at) == 1, "%s target exists exactly once before correction" % district)
	return {"batch":batch, "targets":targets, "originals":originals, "source":source, "corrected":expected}

## Only target transforms may change mesh. Untargeted source transforms must survive exactly.
func _verify_floor(raid: Node3D, district: StringName, plan: Dictionary) -> void:
	var original_arrays: Array = plan.source.surface_get_arrays(0)
	var corrected_arrays: Array = plan.corrected.surface_get_arrays(0)
	var old_transforms: Array[Transform3D] = []
	var new_transforms: Array[Transform3D] = []
	for batch: MultiMeshInstance3D in raid.get_node("Geometry").get_children():
		var mesh: Mesh = batch.multimesh.mesh
		if mesh.get_surface_count() != 1: continue
		var arrays: Array = mesh.surface_get_arrays(0)
		var is_old: bool = arrays[Mesh.ARRAY_VERTEX] == original_arrays[Mesh.ARRAY_VERTEX] and arrays[Mesh.ARRAY_INDEX] == original_arrays[Mesh.ARRAY_INDEX]
		var is_new: bool = arrays[Mesh.ARRAY_VERTEX] == corrected_arrays[Mesh.ARRAY_VERTEX] and arrays[Mesh.ARRAY_INDEX] == corrected_arrays[Mesh.ARRAY_INDEX]
		if not is_old and not is_new: continue
		for i in batch.multimesh.instance_count:
			var at := batch.multimesh.get_instance_transform(i)
			if at not in plan.originals: continue
			if is_old: old_transforms.append(at)
			if is_new:
				new_transforms.append(at)
				_expect(batch.material_override is ShaderMaterial and batch.material_override.get_shader_parameter("district_wear_kind") == SUBJECTS[district][0], "%s corrected floor retains district material" % district)
	for at: Transform3D in plan.originals:
		if at in plan.targets:
			_expect(old_transforms.count(at) == 0 and new_transforms.count(at) == 1, "%s corrects each target exactly once" % district)
		else:
			_expect(old_transforms.count(at) == 1 and new_transforms.count(at) == 0, "%s preserves untargeted original floors" % district)

func _expected_sites(district: StringName, cells: Array) -> PackedVector4Array:
	var result := PackedVector4Array()
	for cell: Dictionary in cells:
		var markers: String = SUBJECTS[district][2].get(cell.template, "")
		var center: Vector3 = RaidGenerator.cell_center(cell.pos)
		var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
		for row in 8:
			for col in 8:
				var mark: String = rows[row][col]
				if not mark in markers or result.size() >= 32: continue
				var kind := 0.0
				var radius := 4.0
				if SUBJECTS[district][0] >= 7:
					if mark == "f":
						kind = 1.0
						radius = 5.5
					elif district == &"lindenhall" and mark in "FL":
						kind = 2.0
						radius = 6.0
				result.append(Vector4(center.x - 12.0 + 3.0 * (col + 0.5), center.z - 12.0 + 3.0 * (row + 0.5), radius, kind))
	return result

func _marker_coverage() -> void:
	# Cover every native room/yard, no eligible room, and overflowing the 32-site shader array.
	for district: StringName in SUBJECTS:
		for template: StringName in SUBJECTS[district][2]:
			var raid := MarkerRaid.new()
			raid.district = district
			raid.layout = {"cells": [{"template": template, "pos": Vector2i(2, -3)}]}
			var dressing := Node.new()
			dressing.set_script(load("res://scripts/fx/district_surfaces.gd"))
			raid.add_child(dressing)
			dressing._find_work_sites(raid)
			_expect(not dressing._work_sites.is_empty() and dressing._work_sites == _expected_sites(district, raid.layout.cells), "%s covers native template %s" % [district, template])
			raid.free()
	var raid := MarkerRaid.new()
	raid.district = &"goldsmiths_walk"
	raid.layout = {"cells": [{"template": &"quiet", "pos": Vector2i.ZERO}]}
	var dressing := Node.new()
	dressing.set_script(load("res://scripts/fx/district_surfaces.gd"))
	raid.add_child(dressing)
	dressing._find_work_sites(raid)
	_expect(dressing._work_sites.is_empty(), "No invented work sites in unrelated rooms")
	for i in 10: raid.layout.cells.append({"template": &"goldsmiths_row", "pos": Vector2i(i, -2)})
	dressing._find_work_sites(raid)
	_expect(dressing._work_sites.size() == 32 and dressing._work_sites == _expected_sites(raid.district, raid.layout.cells), "Work sites respect shader array capacity")
	raid.free()

func _check_source(material: Material, district: StringName) -> void:
	if material is ShaderMaterial:
		var kind: Variant = material.get_shader_parameter("district_wear_kind")
		_expect(kind == null or kind == 0, "%s leaves shared source untreated" % district)

func _freeze(raid: Node3D) -> void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false

func _shapes(raid: Node) -> Array:
	var result: Array = []
	for shape: CollisionShape3D in raid.find_children("*", "CollisionShape3D", true, false):
		result.append([shape, shape.shape, shape.transform, shape.disabled])
	return result

func _expect(ok: bool, message: String) -> void:
	if not ok and not message in failures: failures.append(message)
