extends Node
## Local work residue on the existing raid kit. No geometry, collision or layout changes.

const GRIM := preload("res://scripts/fx/grim_surfaces.gd")
const HARBOUR_WATER_ART := preload("res://scripts/fx/harbour_water_art.gd")
const FLOOR_CORRECTION := preload("res://scripts/fx/floor_correction_art.gd")
const ARTISAN_FLOOR := preload("res://scripts/fx/artisan_floor_variety.gd")
const TRADE_FLOOR_DETAILS := preload("res://scripts/fx/trade_floor_details_art.gd")
const SHAMBLES_TRADE := preload("res://scripts/fx/shambles_trade_art.gd")
const TANNERS_TRADE := preload("res://scripts/fx/tanners_trade_art.gd")
const TANNERS_MAP := preload("res://scripts/fx/tanners_map_art.gd")
const KEEP_TRADE := preload("res://scripts/fx/keep_trade_art.gd")
const SALTMARKET_TRADE := preload("res://scripts/fx/saltmarket_map_art.gd")
const LINDENHALL_TRADE := preload("res://scripts/fx/lindenhall_trade_art.gd")
const OUTER_WARD_TRADE := preload("res://scripts/fx/outer_ward_trade_art.gd")
const GOLDSMITHS_TRADE := preload("res://scripts/fx/goldsmiths_trade_art.gd")
const BOURSE_TRADE := preload("res://scripts/fx/bourse_strongroom_art.gd")
const TREASURY_TRADE := preload("res://scripts/fx/treasury_trade_art.gd")
const WEAVERS_TRADE := preload("res://scripts/fx/weavers_trade_art.gd")
const CANDLE_TRADE := preload("res://scripts/fx/candle_trade_art.gd")
const DEPOSITS := {
	&"weavers_steps": [Color(0.31, 0.46, 0.53), 0.80, 6], # old blue dye worked into the timber beside vats
	&"candle_lane": [Color(0.58, 0.52, 0.36), 0.76, 5], # dirty tallow around chandlery tubs and tables
	&"quays": [Color(0.32, 0.35, 0.25), 0.72, 4], # dock brine, dull salt and low damp staining
	&"saltmarket": [Color(0.59, 0.58, 0.52), 0.58, 1], # crusted salt and brine
	&"tanners_row": [Color(0.23, 0.18, 0.10), 0.78, 2], # lye and tannery runoff
	&"shambles": [Color(0.28, 0.09, 0.065), 0.72, 3], # old butcher-yard stains
	&"goldsmiths_walk": [Color(0.25, 0.20, 0.12), 0.72, 7], # assay dust, boot dirt, worn ochre plaster
	&"bourse": [Color(0.20, 0.18, 0.15), 0.70, 8], # tracked grime across the trading floor
	&"lindenhall": [Color(0.16, 0.24, 0.10), 0.82, 9], # damp moss below garden stonework
	&"outer_ward": [Color(0.21, 0.15, 0.085), 0.86, 10], # trampled mud, straw, iron runoff
	&"treasury": [Color(0.19, 0.18, 0.16), 0.76, 11], # pale worn stone, soot and vault dust
	&"keep": [Color(0.18, 0.13, 0.085), 0.88, 12], # soldiers' mud over the old ceremonial finish
}

## Saltmarket cycle-10 work fixtures. Keep all 30 authored sites within the shader's 32-site cap.
const SALTMARKET_WORK_SITES := {
	&"saltmarket_permit_market_w": "mg", &"saltmarket_permit_market_e": "mg",
	&"saltmarket_weighing_house": "TX", &"saltmarket_salt_sheds": "XC",
	&"saltmarket_salt_pans_n": "X", &"saltmarket_salt_pans_s": "c",
	&"saltmarket_tally_yard": "tC", &"saltmarket_coopers_lane": "n",
	&"saltmarket_salt_quay_w": "c", &"saltmarket_salt_quay_e": "c",
}

## Only authored fixtures: x/z/radius/type (0 boots/work, 1 brazier soot, 2 garden damp).
const UPPER_WORK_SITES := {
	&"goldsmiths_walk": {&"goldsmiths_row": "iAmgf", &"goldsmiths_assay": "DEQf"},
	&"bourse": {&"bourse_floor": "DEQf", &"bourse_strongroom": "AEQf"},
	&"lindenhall": {&"lindenhall_garden": "FLJef", &"lindenhall_summerhouse": "Lef"},
	&"outer_ward": {&"ward_wallwalk": "hJkbfC", &"outer_gatehouse": "f", &"barracks": "NzTf"},
	&"treasury": {&"treasury_vault": "AQSzf", &"treasury_cells": "Bzf"},
	&"keep": {&"keep_hall": "DEaf", &"keep_throne": "af", &"barracks": "NzTf"},
}
## Dressed stone and surviving painted lime finish, kept on private material copies.
const UPPER_FINISHES := {
	&"goldsmiths_walk": [Color(0.66, 0.59, 0.45), Color(0.51, 0.35, 0.16)],
	&"bourse": [Color(0.49, 0.52, 0.53), Color(0.25, 0.34, 0.36)],
	&"lindenhall": [Color(0.59, 0.63, 0.49), Color(0.40, 0.49, 0.31)],
	&"outer_ward": [Color(0.43, 0.42, 0.36), Color(0.29, 0.28, 0.22)],
	&"treasury": [Color(0.54, 0.54, 0.49), Color(0.31, 0.35, 0.34)],
	&"keep": [Color(0.43, 0.46, 0.48), Color(0.28, 0.23, 0.20)],
}

var _materials: Dictionary = {}
var _last_rain := -1.0
var _work_sites := PackedVector4Array()


func _ready() -> void:
	_apply.call_deferred()


func _apply() -> void:
	var raid := get_parent()
	if raid == null or not DEPOSITS.has(StringName(raid.get("district"))):
		set_process(false)
		return
	# Wait out the navmesh bake: swapping the meshes while the threaded bake reads them leaves
	# the raid with no walkable ground at all (raid_test's cage locks caught it).
	while raid.get("nav_ready") == false:
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(raid) or not raid.is_inside_tree():
			return
	if not is_instance_valid(raid) or not raid.is_inside_tree():
		return
	if raid.district in [&"quays", &"saltmarket"]:
		HARBOUR_WATER_ART.dress(raid)
	var treatment: Array = DEPOSITS[StringName(raid.get("district"))]
	_find_work_sites(raid)
	_dress_tannery(raid)
	_dress_workplaces(raid)
	if raid.district == &"shambles":
		await SHAMBLES_TRADE.dress(raid)
		if not is_instance_valid(raid) or not raid.is_inside_tree():
			return
	elif raid.district == &"tanners_row":
		TANNERS_TRADE.dress(raid)
		_dress_tanners_map(raid)
	elif raid.district == &"keep":
		KEEP_TRADE.dress(raid)
	elif raid.district == &"saltmarket":
		_dress_saltmarket(raid)
	elif raid.district == &"lindenhall":
		LINDENHALL_TRADE.dress(raid)
	elif raid.district == &"outer_ward":
		OUTER_WARD_TRADE.dress(raid)
	elif raid.district == &"goldsmiths_walk":
		GOLDSMITHS_TRADE.dress(raid)
	elif raid.district == &"bourse":
		BOURSE_TRADE.dress(raid)
	elif raid.district == &"treasury":
		TREASURY_TRADE.dress(raid)
	elif raid.district == &"weavers_steps":
		WEAVERS_TRADE.dress(raid)
	elif raid.district == &"candle_lane":
		CANDLE_TRADE.dress(raid)
	var geometry := raid.get_node_or_null("Geometry")
	if geometry == null:
		set_process(false)
		return
	for batch: Node in geometry.get_children():
		if not batch is MultiMeshInstance3D or batch.multimesh == null:
			continue
		if batch.material_override is ShaderMaterial:
			batch.material_override = _copy_material(batch.material_override, treatment)
		else:
			var mesh: Mesh = batch.multimesh.mesh
			if mesh == null or not mesh is ArrayMesh:
				continue
			var copy: ArrayMesh = mesh.duplicate()
			var changed := false
			for i in copy.get_surface_count():
				var source := copy.surface_get_material(i)
				if source is ShaderMaterial:
					copy.surface_set_material(i, _copy_material(source, treatment))
					changed = true
			if changed:
				batch.multimesh = batch.multimesh.duplicate()
				batch.multimesh.mesh = copy
	_update_rain()
	# The floor helper needs the finished district materials and stable landmark batches.
	var floor_status := "no_rooms"
	if FLOOR_CORRECTION.TARGETS.has(StringName(raid.district)):
		var landmarks := raid.get_node_or_null("DistrictLandmarkArt")
		while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
			await get_tree().process_frame
		if not is_instance_valid(raid) or not raid.is_inside_tree():
			return
		var floor_report: Dictionary = FLOOR_CORRECTION.dress(raid)
		floor_status = floor_report.status
		if floor_report.status not in ["applied", "no_rooms"]:
			push_warning("District floor correction skipped: %s" % str(floor_report))
	if ARTISAN_FLOOR.ROOMS.has(StringName(raid.district)):
		var landmarks := raid.get_node_or_null("DistrictLandmarkArt")
		while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
			await get_tree().process_frame
		if not is_instance_valid(raid) or not raid.is_inside_tree():
			return
		var artisan_report: Dictionary
		if not is_instance_valid(landmarks) or (raid.district == &"weavers_steps" and floor_status not in ["applied", "no_rooms"]):
			artisan_report = {"status": "art_not_ready"}
		else:
			artisan_report = ARTISAN_FLOOR.dress(raid)
		raid.set_meta("artisan_floor_variety_report", artisan_report)
		if artisan_report.status not in ["applied", "no_rooms"]:
			push_warning("Artisan floor variety skipped: %s" % str(artisan_report))
	if TRADE_FLOOR_DETAILS.ROOMS.has(StringName(raid.district)):
		var has_rooms := false
		for cell: Dictionary in raid.layout.cells:
			if TRADE_FLOOR_DETAILS.ROOMS[raid.district].has(cell.template):
				has_rooms = true
				break
		if not has_rooms:
			raid.set_meta("trade_floor_details_report", {"status": "no_rooms"})
			return
		var landmarks := raid.get_node_or_null("DistrictLandmarkArt")
		while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
			await get_tree().process_frame
		if not is_instance_valid(raid) or not raid.is_inside_tree():
			return
		var detail_report: Dictionary
		if not is_instance_valid(landmarks) or (raid.district == &"tanners_row" and floor_status not in ["applied", "no_rooms"]):
			detail_report = {"status": "art_not_ready"}
		else:
			detail_report = TRADE_FLOOR_DETAILS.dress(raid)
		raid.set_meta("trade_floor_details_report", detail_report)
		if detail_report.status not in ["applied", "no_rooms"]:
			push_warning("Trade floor details skipped: %s" % str(detail_report))


## Tanners' Row's hand-built dressing (tanners_map_art.gd, cycle 11): last, once the landmarks and the
## floor passes are done (the trade-floor pass always leaves its report on the raid).
func _dress_tanners_map(raid: Node3D) -> void:
	while is_instance_valid(raid) and raid.is_inside_tree() and not raid.has_meta("trade_floor_details_report"):
		await get_tree().process_frame
	if is_instance_valid(raid) and raid.is_inside_tree():
		TANNERS_MAP.dress(raid)


## Landmarks may replace a fixture's mesh; wait so details never float over a removed support.
func _dress_saltmarket(raid: Node3D) -> void:
	var landmarks := raid.get_node_or_null("DistrictLandmarkArt")
	while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
		await get_tree().process_frame
	if not is_instance_valid(raid) or not raid.is_inside_tree():
		return
	for i in mini(raid.layout.cells.size(), raid.sections.size()):
		var cell: Dictionary = raid.layout.cells[i]
		var template: Dictionary = SectionTemplates.TEMPLATES.get(cell.template, {})
		SALTMARKET_TRADE.cell(cell, template, raid.sections[i])
	SALTMARKET_TRADE.backdrop(raid)
	raid.set_meta("saltmarket_art_ready", true)


## Ground marks cluster around existing trade fixtures, with no new collision or props.
func _find_work_sites(raid: Node) -> void:
	var district := StringName(raid.get("district"))
	for cell: Dictionary in raid.layout.cells:
		var template: Dictionary = SectionTemplates.TEMPLATES.get(cell.template, {})
		var markers := ""
		match district:
			&"weavers_steps":
				if cell.template == &"dye_works":
					markers = "k"
			&"candle_lane":
				if cell.template == &"candle_works":
					markers = "qT"
			&"quays":
				if cell.template in [&"harbour_quay", &"harbour_warehouse"]:
					markers = "bkcCw"
			&"saltmarket":
				markers = SALTMARKET_WORK_SITES.get(cell.template, "")
			&"tanners_row":
				if cell.template == &"tannery_yard":
					markers = "k"
			&"shambles":
				if cell.template in [&"shambles_yard", &"slaughter_hall"]:
					markers = "TWk"
		if UPPER_WORK_SITES.has(district):
			markers = UPPER_WORK_SITES[district].get(cell.template, "")
		if markers.is_empty() or template.is_empty():
			continue
		var center: Vector3 = RaidGenerator.cell_center(cell.pos)
		for row in 8:
			var line: String = template.rows[row]
			for col in 8:
				if not line[col] in markers or _work_sites.size() >= 32:
					continue
				var at := center + Vector3(-12.0 + 3.0 * (col + 0.5), 0, -12.0 + 3.0 * (row + 0.5))
				var radius := 4.0
				var kind := 0.0
				if UPPER_WORK_SITES.has(district):
					if line[col] == "f":
						radius = 5.5
						kind = 1.0
					elif district == &"lindenhall" and line[col] in "FL":
						radius = 6.0
						kind = 2.0
				_work_sites.append(Vector4(at.x, at.z, radius, kind))


## Existing kit pieces are arranged on or immediately beside existing cover. They add no
## collision or navigation sources, and do not occupy the clear entrances and fighting lanes.
func _dress_workplaces(raid: Node) -> void:
	var district := StringName(raid.get("district"))
	if district in [&"quays", &"candle_lane", &"weavers_steps"] or UPPER_WORK_SITES.has(district):
		return # Surface-only passes retain the existing stock and combat lanes.
	var kit := RaidKit.new()
	var decor := Node3D.new()
	decor.name = "DistrictWorkplaceProps"
	raid.add_child(decor)
	for cell: Dictionary in raid.layout.cells:
		var template: Dictionary = SectionTemplates.TEMPLATES.get(cell.template, {})
		if template.is_empty():
			continue
		var center: Vector3 = RaidGenerator.cell_center(cell.pos)
		for row in 8:
			var line: String = template.rows[row]
			for col in 8:
				var mark := line[col]
				var at := center + Vector3(-12.0 + 3.0 * (col + 0.5), 0, -12.0 + 3.0 * (row + 0.5))
				if district == &"saltmarket" and cell.template in [&"market_square", &"harbour_street"] and mark == "m":
					# Stock on the stall and small packages under its counter.
					_prop(kit, "dungeon/box_small", at + Vector3(-0.55, 1.13, 0.0), 0.55)
					_prop(kit, "dungeon/barrel_small", at + Vector3(0.25, 1.13, 0.0), 0.52)
					_prop(kit, "dungeon/box_small", at + Vector3(0.8, 0.0, 0.8), 1.1)
					_prop(kit, "dungeon/box_small", at + Vector3(0.8, 0.83, 0.8), 0.75)
					_prop(kit, "dungeon/box_small", at + Vector3(-0.8, 0.0, 0.8), 1.05)
					_prop(kit, "dungeon/barrel_small", at + Vector3(-0.8, 0.0, -0.7), 1.0)
				elif district == &"saltmarket" and cell.template == &"harbour_warehouse" and mark == "c":
					_prop(kit, "dungeon/box_small", at + Vector3(0.0, 1.13, 0.0), 0.6)
				elif district == &"tanners_row" and cell.template == &"tannery_yard" and mark == "k":
					# Small tubs, bottles and a cloth roll stay close to the vats.
					_prop(kit, "dungeon/barrel_small", at + Vector3(-0.8, 0.0, -0.45), 0.85)
					_prop(kit, "dungeon/barrel_small", at + Vector3(0.8, 0.0, 0.45), 0.8)
					_prop(kit, "dungeon/bottle_A_brown", at + Vector3(0.0, 1.54, 0.0), 0.7)
					# Reuse plain cloth as a hide draped over the vat's upper surface.
					if (row + col) % 2 == 0:
						kit.add("dungeon/banner_brown", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.48), at + Vector3(0.0, 1.36, 0.75)))
				elif district == &"shambles" and cell.template in [&"shambles_yard", &"slaughter_hall"] and mark == "T":
					# A butcher's block with food and a blade laid on the working surface.
					_prop(kit, "dungeon/plate_food_A", at + Vector3(-0.32, 0.76, 0.0), 0.75)
					_prop(kit, "dungeon/plate_food_B", at + Vector3(0.38, 0.76, -0.35), 0.7)
					_prop(kit, "dungeon/barrel_small", at + Vector3(-0.72, 0.0, 0.7), 0.7)
					_add_blade(decor, at + Vector3(0.38, 0.84, 0.05))
				elif district == &"shambles" and cell.template == &"shambles_yard" and mark == "W":
					_prop(kit, "dungeon/box_small", at + Vector3(0.65, 0.0, 0.75), 0.75)
					_prop(kit, "dungeon/barrel_small", at + Vector3(-0.7, 0.0, -0.8), 0.65)
	kit.finish(decor)


func _prop(kit: RaidKit, piece: String, at: Vector3, size: float) -> void:
	kit.add(piece, Transform3D(Basis.from_scale(Vector3.ONE * size), at))


func _add_blade(parent: Node3D, at: Vector3) -> void:
	var blade: Node3D = load("res://assets/weapons/axe_1handed.gltf").instantiate()
	blade.name = "ButchersBlade"
	blade.position = at
	blade.rotation = Vector3(PI * 0.5, 0.0, PI * 0.25)
	blade.scale = Vector3.ONE * 0.65
	parent.add_child(blade)


## Existing plain brown cloth hung as drying hides on the far wall of the tannery yard.
## The wall is already solid; the hangings are visual only and leave entrances clear.
func _dress_tannery(raid: Node) -> void:
	if StringName(raid.get("district")) != &"tanners_row":
		return
	var cloth: PackedScene = load("res://assets/dungeon/banner_brown.gltf.glb")
	for cell: Dictionary in raid.layout.cells:
		if cell.template != &"tannery_yard":
			continue
		# Only an outer north edge has the full-height wall needed to hang from.
		var north: Vector2i = cell.pos + Vector2i(0, -1)
		if raid.layout.cells.any(func(other: Dictionary) -> bool: return other.pos == north):
			continue
		var center: Vector3 = RaidGenerator.cell_center(cell.pos)
		for x: float in [-7.5, 7.5]:
			var hanging: Node3D = cloth.instantiate()
			hanging.name = "TanneryHanging"
			hanging.position = center + Vector3(x, 2.5, -11.58)
			hanging.scale = Vector3.ONE * 0.75
			raid.add_child(hanging)


func _copy_material(source: ShaderMaterial, treatment: Array) -> ShaderMaterial:
	if not source.shader or not "district_deposit_strength" in source.shader.code:
		return source
	if not _materials.has(source):
		var copy: ShaderMaterial = source.duplicate()
		copy.set_shader_parameter("district_deposit", treatment[0])
		copy.set_shader_parameter("district_deposit_strength", treatment[1])
		copy.set_shader_parameter("district_wear_kind", treatment[2])
		copy.set_shader_parameter("district_work_sites", _work_sites)
		copy.set_shader_parameter("district_work_site_count", _work_sites.size())
		var district := StringName(get_parent().get("district"))
		if UPPER_FINISHES.has(district):
			copy.set_shader_parameter("district_stone", UPPER_FINISHES[district][0])
			copy.set_shader_parameter("district_plaster", UPPER_FINISHES[district][1])
		_materials[source] = copy
	return _materials[source]


func _process(_delta: float) -> void:
	if not is_equal_approx(_last_rain, GRIM.rain):
		_update_rain()


func _update_rain() -> void:
	_last_rain = GRIM.rain
	for material: ShaderMaterial in _materials.values():
		material.set_shader_parameter("rain", _last_rain)
