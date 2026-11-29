extends RefCounted
## Visual-only work fittings on existing butcher-table footprints, after cover replacement.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const WOOD := Color("49352a")
const IRON := Color("55504a")
const MEAT := Color("985b50")

static func dress(raid: Node3D) -> void:
	var landmarks: Node = raid.get_node_or_null("DistrictLandmarkArt")
	if landmarks == null: return
	while is_instance_valid(landmarks) and not landmarks.finished:
		await raid.get_tree().process_frame
	if not is_instance_valid(raid) or not is_instance_valid(landmarks): return
	var root := Node3D.new()
	root.name = "ShamblesTradeArt"
	raid.add_child(root)
	for cell: Dictionary in raid.layout.cells:
		if cell.template not in [&"shambles_yard", &"slaughter_hall", &"shambles_killfloor"]: continue
		var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
		var sites: Array[Vector3] = []
		var rails: Array[Vector3] = []
		for row in 8:
			for col in 8:
				var at := RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + 3.0*col, 0, -10.5 + 3.0*row)
				if cell.template == &"shambles_yard" and rows[row][col] == "B": rails.append(at)
				if rows[row][col] != "T": continue
				if landmarks.placements.any(func(placement: Dictionary) -> bool: return placement.at == at): continue
				sites.append(at)
		var center: Vector3 = RaidGenerator.cell_center(cell.pos)
		sites.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(center) < b.distance_squared_to(center))
		rails.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(center) < b.distance_squared_to(center))
		var room := Node3D.new()
		room.name = "TradeRoom_%d_%d" % [cell.pos.x, cell.pos.y]
		root.add_child(room)
		if cell.template == &"shambles_yard":
			_clear_yard_floor(raid, room, cell, landmarks)
			if not rails.is_empty(): _rail_rack(room, rails[0])
		# A rack and lamp on one blocked table, a shallow collecting trough on another.
		if not sites.is_empty(): _rack(room, sites[0])
		if sites.size() > 1: _trough(room, sites[1])
	root.set_meta("complete", true)

## Replace only the central rocky floor visuals after baking, retaining the original floor collider.
## Use the landmark's exact-mesh matcher and abort the whole swap if any instance is missing.
static func _clear_yard_floor(raid: Node3D, parent: Node3D, cell: Dictionary, landmarks: Node) -> void:
	var plan := {}
	var positions: Array[Vector3] = []
	for row in range(1, 7):
		for col in range(1, 7):
			var at := RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + 3.0*col, 0, -10.5 + 3.0*row)
			var found: Dictionary = landmarks._replacement_plan(raid, {"piece": "dungeon/floor_dirt_large_rocky", "yaw": 0.0, "at": at})
			if found.is_empty(): return
			for batch: MultiMeshInstance3D in found:
				if not plan.has(batch): plan[batch] = []
				plan[batch].append_array(found[batch])
			positions.append(at)
	for batch: MultiMeshInstance3D in plan:
		var original: MultiMesh = batch.multimesh
		var kept: Array[Transform3D] = []
		for i in original.instance_count:
			if i not in plan[batch]: kept.append(original.get_instance_transform(i))
		var replacement := MultiMesh.new()
		replacement.transform_format = MultiMesh.TRANSFORM_3D
		replacement.mesh = original.mesh
		replacement.instance_count = kept.size()
		for i in kept.size(): replacement.set_instance_transform(i, kept[i])
		batch.multimesh = replacement
	var kit := RaidKit.new()
	for at in positions: kit.add("dungeon/floor_dirt_large", Transform3D(Basis.IDENTITY, at))
	var floor_art := Node3D.new()
	floor_art.name = "SweptYardFloor"
	parent.add_child(floor_art)
	kit.finish(floor_art)

static func _rail_rack(parent: Node3D, at: Vector3) -> void:
	var rail := Node3D.new()
	rail.name = "YardMeatRail"
	rail.position = at
	parent.add_child(rail)
	for x in [-1.20, 1.20]: P.box(rail, Vector3(0.09, 2.8, 0.09), Vector3(x, 1.45, 0), WOOD)
	P.box(rail, Vector3(2.5, 0.12, 0.12), Vector3(0, 2.82, 0), WOOD)
	for x in [-0.75, 0.0, 0.75]:
		_hanging_cut(rail, Vector3(x, 2.78, 0), 0.47, x == 0)

static func _rack(parent: Node3D, at: Vector3) -> void:
	var rack := Node3D.new()
	rack.name = "ButchersHangingRack"
	rack.position = at
	parent.add_child(rack)
	for x in [-0.60, 0.60]:
		P.box(rack, Vector3(0.10, 2.4, 0.10), Vector3(x, 1.7, -0.53), WOOD)
	P.box(rack, Vector3(1.34, 0.12, 0.12), Vector3(0, 2.88, -0.53), WOOD)
	for x in [-0.32, 0.25]:
		_hanging_cut(rack, Vector3(x, 2.84, -0.53), 0.38, x > 0)
	# A small hooded work lamp is mounted to the post; its light has no shadow cost.
	var lamp := Node3D.new()
	lamp.name = "ButchersWorkLamp"
	lamp.position = Vector3(0.55, 2.38, -0.48)
	rack.add_child(lamp)
	P.box(lamp, Vector3(0.30, 0.27, 0.27), Vector3.ZERO, Color("bc783e"))
	P.box(lamp, Vector3(0.36, 0.07, 0.33), Vector3(0, 0.17, 0), IRON)
	for x in [-0.15, 0.15]: P.box(lamp, Vector3(0.035, 0.30, 0.035), Vector3(x, 0, 0.14), IRON)
	var light := OmniLight3D.new()
	light.name = "WorkLampLight"
	light.light_color = Color(1.0, 0.48, 0.24)
	light.light_energy = 0.8
	light.omni_range = 5.0
	lamp.add_child(light)

static func _trough(parent: Node3D, at: Vector3) -> void:
	var trough := Node3D.new()
	trough.name = "ButchersBloodTrough"
	trough.position = at + Vector3(0.48, 0.84, 0)
	parent.add_child(trough)
	P.box(trough, Vector3(0.48, 0.09, 1.32), Vector3.ZERO, WOOD)
	for x in [-0.21, 0.21]: P.box(trough, Vector3(0.06, 0.18, 1.32), Vector3(x, 0.10, 0), WOOD)
	for z in [-0.63, 0.63]: P.box(trough, Vector3(0.42, 0.18, 0.06), Vector3(0, 0.10, z), WOOD)
	P.box(trough, Vector3(0.34, 0.012, 1.16), Vector3(0, 0.065, 0), Color("6c2925"))

# A real open hook and tapered cuts with a pale bone/fat edge: visible at the raid camera.
static func _hanging_cut(parent: Node3D, anchor: Vector3, width: float, dark: bool) -> void:
	var hook := Node3D.new()
	hook.name = "ButchersHookAndCut"
	hook.position = anchor
	parent.add_child(hook)
	A.bar(hook, Vector3(0, 0, 0), Vector3(0, -0.22, 0), 0.035, IRON.lightened(0.18))
	A.bar(hook, Vector3(0, -0.22, 0), Vector3(0.08, -0.30, 0), 0.035, IRON.lightened(0.18))
	A.bar(hook, Vector3(0.08, -0.30, 0), Vector3(0.16, -0.25, 0), 0.035, IRON.lightened(0.18))
	var meat := SphereMesh.new()
	meat.radius = 0.5
	meat.height = 1.0
	meat.radial_segments = 8
	meat.rings = 4
	var flesh := MEAT.darkened(0.15) if dark else MEAT
	var body := P.mesh(hook, meat, Vector3(0, -0.73, 0), flesh)
	body.scale = Vector3(width, 0.68, width * 0.82)
	# Split hindquarters and short pale shanks give the cut an animal silhouette.
	for side in [-1.0, 1.0]:
		var leg := P.cylinder(hook, width * 0.14, 0.35, Vector3(side * width * 0.25, -1.18, 0), flesh.darkened(0.08))
		leg.rotation.z = side * 0.12
		P.cylinder(hook, 0.04, 0.11, Vector3(side * width * 0.27, -1.40, 0), Color("b6a68d"))
	# Contrasting rib/fat lines remain visible in red lamplight.
	for i in 3:
		P.box(hook, Vector3(width * (0.56 - i * 0.08), 0.025, 0.025), Vector3(0, -0.62 - i * 0.13, width * 0.36), Color("c39b85"))
