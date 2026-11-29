extends RefCounted
## Keep military fittings sit on existing blocked props, leaving their geometry and collision intact.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const DECOR := preload("res://scripts/raid/raid_decor.gd")
const WOOD := Color("4c3b2e")
const IRON := Color("73766c")
const CLOTH := Color("655c42")
const ROOMS := [&"keep_hall", &"barracks", &"ward_wallwalk", &"keep_throne"]

static func dress(raid: Node3D) -> void:
	var landmarks: Node = raid.get_node_or_null("DistrictLandmarkArt")
	if landmarks == null: return
	while is_instance_valid(landmarks) and not landmarks.finished:
		await raid.get_tree().process_frame
	if not is_instance_valid(raid) or not is_instance_valid(landmarks): return
	var root := Node3D.new()
	root.name = "KeepTradeArt"
	raid.add_child(root)
	var candidates: Array = landmarks._candidates(raid)
	for cell: Dictionary in raid.layout.cells:
		if cell.template not in ROOMS: continue
		var room := Node3D.new()
		room.name = "KeepRoom_%d_%d" % [cell.pos.x, cell.pos.y]
		root.add_child(room)
		if cell.template == &"keep_hall":
			for c: Dictionary in candidates:
				if c.cell != cell.pos or c.mark != "E": continue
				if landmarks.placements.any(func(p: Dictionary) -> bool: return p.at == c.at): continue
				var plan: Dictionary = landmarks._replacement_plan(raid, c)
				if plan.is_empty(): continue # A claimed or unidentifiable instance is never guessed at.
				_remove(plan)
				var work := Node3D.new()
				work.name = "ArmourWorkTable"
				work.position = c.at
				work.scale = Vector3(c.size.x / 2.4, 1.0, c.size.z / 2.4)
				work.set_meta("footprint", c.size)
				room.add_child(work)
				_work_table(work)
		var count := 0
		for c: Dictionary in candidates:
			if c.cell != cell.pos: continue
			var allowed := "DE" if cell.template == &"keep_hall" else ("Tz" if cell.template == &"barracks" else ("C" if cell.template == &"ward_wallwalk" else ""))
			if not c.mark in allowed or landmarks.placements.any(func(p: Dictionary) -> bool: return p.at == c.at): continue
			var fixture := Node3D.new()
			fixture.name = "WeaponRack" if count == 0 else "ArmourStand"
			fixture.position = c.at + Vector3.UP * maxf(c.size.y - 0.22, 0.0)
			fixture.scale = Vector3(c.size.x / 2.4, 1.0, c.size.z / 2.4)
			fixture.set_meta("footprint", c.size)
			room.add_child(fixture)
			if count == 0:
				_rack(fixture)
				_lantern(fixture)
			else: _armour(fixture)
			count += 1
			if count >= 2: break
		if cell.template == &"keep_throne": _banners(room, cell)
		_paths(room, cell)
	root.set_meta("complete", true)

static func _remove(plan: Dictionary) -> void:
	for batch: MultiMeshInstance3D in plan:
		var old: MultiMesh = batch.multimesh
		var kept: Array[Transform3D] = []
		for i in old.instance_count:
			if i not in plan[batch]: kept.append(old.get_instance_transform(i))
		var replacement := MultiMesh.new()
		replacement.transform_format = MultiMesh.TRANSFORM_3D
		replacement.mesh = old.mesh
		replacement.instance_count = kept.size()
		for i in kept.size(): replacement.set_instance_transform(i, kept[i])
		batch.multimesh = replacement

static func _work_table(root: Node3D) -> void:
	for x in [-0.78, 0.78]:
		for z in [-0.72, 0.72]: P.box(root, Vector3(0.15, 0.68, 0.15), Vector3(x, 0.34, z), WOOD)
	P.box(root, Vector3(1.95, 0.16, 1.85), Vector3(0, 0.72, 0), WOOD)
	# Two blades, a shield and folded armour lie low so the central cover remains readable.
	for x in [-0.53, -0.16]:
		P.box(root, Vector3(0.10, 0.05, 1.18), Vector3(x, 0.84, -0.12), IRON)
		P.box(root, Vector3(0.25, 0.055, 0.08), Vector3(x, 0.86, 0.48), WOOD.lightened(0.2))
		P.box(root, Vector3(0.07, 0.07, 0.25), Vector3(x, 0.86, 0.63), WOOD)
	P.cylinder(root, 0.40, 0.10, Vector3(0.50, 0.85, -0.32), IRON.darkened(0.28))
	P.cylinder(root, 0.11, 0.13, Vector3(0.50, 0.91, -0.32), IRON)
	P.box(root, Vector3(0.60, 0.17, 0.45), Vector3(0.45, 0.88, 0.47), IRON.darkened(0.24))

static func _rack(root: Node3D) -> void:
	P.box(root, Vector3(2.05, 0.32, 1.85), Vector3(0, 0.16, 0), WOOD)
	for x in [-0.86, 0.86]: P.box(root, Vector3(0.16, 1.65, 0.16), Vector3(x, 0.96, -0.35), WOOD)
	P.box(root, Vector3(1.85, 0.13, 0.16), Vector3(0, 1.72, -0.35), WOOD)
	for x in [-0.55, -0.18, 0.19, 0.56]:
		A.bar(root, Vector3(x, 0.38, -0.06), Vector3(x, 1.95, -0.34), 0.045, WOOD.lightened(0.2))
		P.box(root, Vector3(0.13, 0.42, 0.08), Vector3(x, 2.03, -0.35), IRON)
	P.box(root, Vector3(1.7, 0.16, 0.65), Vector3(0, 0.43, 0.53), WOOD.lightened(0.08))

static func _armour(root: Node3D) -> void:
	P.box(root, Vector3(1.92, 0.26, 1.78), Vector3(0, 0.13, 0), WOOD)
	P.box(root, Vector3(0.18, 1.65, 0.18), Vector3(0, 0.96, 0), WOOD)
	var breast := CylinderMesh.new()
	breast.top_radius = 0.39
	breast.bottom_radius = 0.30
	breast.height = 0.76
	breast.radial_segments = 8
	var cuirass := P.mesh(root, breast, Vector3(0, 1.38, 0), IRON.darkened(0.25))
	cuirass.scale.z = 0.65
	P.box(root, Vector3(0.65, 0.09, 0.46), Vector3(0, 1.10, 0), WOOD)
	var helmet := SphereMesh.new()
	helmet.radius = 0.24
	helmet.height = 0.42
	helmet.radial_segments = 8
	helmet.rings = 4
	P.mesh(root, helmet, Vector3(0, 1.94, 0), IRON.darkened(0.12))
	P.box(root, Vector3(0.32, 0.07, 0.03), Vector3(0, 1.94, 0.22), WOOD.darkened(0.3))

static func _lantern(root: Node3D) -> void:
	var lamp := Node3D.new()
	lamp.name = "ArmouryLantern"
	lamp.position = Vector3(0.70, 1.34, 0.43)
	root.add_child(lamp)
	P.box(lamp, Vector3(0.24, 0.30, 0.24), Vector3.ZERO, Color("bd8a50"))
	P.box(lamp, Vector3(0.30, 0.07, 0.30), Vector3(0, 0.19, 0), IRON.darkened(0.4))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.70, 0.43)
	light.light_energy = 0.65
	light.omni_range = 5.0
	lamp.add_child(light)

static func _banners(room: Node3D, cell: Dictionary) -> void:
	# Back-row pillars only: the camera-facing half of the officer arena stays open.
	for col in [0, 7]:
		var root := Node3D.new()
		root.name = "PillarBanner"
		root.position = RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + col * 3, 0, -10.5)
		root.set_meta("footprint", Vector3(1.2, 3, 1.2))
		room.add_child(root)
		P.panel(root, PackedVector3Array([Vector3(-0.48,2.95,0.55), Vector3(0.48,2.95,0.55), Vector3(0.48,1.25,0.55), Vector3(0,1.02,0.55), Vector3(-0.48,1.25,0.55)]), CLOTH)
		var badge := P.box(root, Vector3(0.28,0.28,0.025), Vector3(0,2.12,0.57), Color("aa945e"))
		badge.rotation.z = PI / 4

static func _paths(room: Node3D, cell: Dictionary) -> void:
	var template: Dictionary = SectionTemplates.TEMPLATES[cell.template]
	var top: float = DECOR._top_of(template.floor)
	for row in range(1, 7):
		for col in [3, 4]:
			if template.rows[row][col] != ".": continue
			var at := RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + col * 3, top, -10.5 + row * 3)
			var mark := A.residue(room, at, Vector2(2.35, 2.5), Color(0.28,0.22,0.14,0.24))
			mark.name = "BootWear"
