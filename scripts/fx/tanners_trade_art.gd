extends RefCounted
## Dressing replaces only the visual parts of existing cover, after the nav bake.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const FIRE := preload("res://scripts/fx/fire_fx.gd")
const WOOD := Color("574432")
const IRON := Color("4b4b40")

static func dress(raid: Node3D) -> void:
	var landmarks: Node = raid.get_node_or_null("DistrictLandmarkArt")
	if landmarks == null: return
	while is_instance_valid(landmarks) and not landmarks.finished:
		await raid.get_tree().process_frame
	if not is_instance_valid(raid) or not is_instance_valid(landmarks): return
	var root := Node3D.new()
	root.name = "TannersTradeArt"
	raid.add_child(root)
	for cell: Dictionary in raid.layout.cells:
		if cell.template not in [&"tannery_yard", &"tanners_drying"]: continue
		var room := Node3D.new()
		room.name = "TradeRoom_%d_%d" % [cell.pos.x, cell.pos.y]
		root.add_child(room)
		var candidates: Array = landmarks._candidates(raid)
		var count := 0
		for c: Dictionary in candidates:
			if c.cell != cell.pos or c.mark != ("q" if cell.template == &"tanners_drying" else "b"): continue
			if landmarks.placements.any(func(p: Dictionary) -> bool: return p.at == c.at): continue
			if count == 2 and not _clear_flames(raid, c.at): continue
			var plan: Dictionary = landmarks._replacement_plan(raid, c)
			if plan.is_empty(): continue
			_remove(plan)
			var fixture := Node3D.new()
			fixture.name = "LimeBasin" if count == 0 else ("TanningVat" if count == 1 else "DryingHideRack")
			fixture.position = c.at
			fixture.scale = Vector3(c.size.x / 2.4, 1.0, c.size.z / 2.4)
			fixture.set_meta("footprint", c.size)
			room.add_child(fixture)
			if count == 2: _rack(fixture)
			else: _basin(fixture, count == 0)
			if count == 0: _lamp(fixture)
			count += 1
			if count >= 3: break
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

static func _clear_flames(raid: Node3D, at: Vector3) -> bool:
	for fire: Node3D in raid.find_children("*", "Node3D", true, false):
		if fire.get_script() != FIRE: continue
		var delta := fire.global_position - at
		if Vector2(delta.x, delta.z).length() < 5.0: return false
	return true

static func _rack(root: Node3D) -> void:
	# Orient the hide toward the exploration camera while staying inside the cover footprint.
	var frame := Node3D.new()
	frame.name = "HideFrame"
	frame.rotation.y = PI * 0.25
	root.add_child(frame)
	for x in [-0.88, 0.88]: P.box(frame, Vector3(0.14, 2.65, 0.14), Vector3(x, 1.33, 0), WOOD)
	P.box(frame, Vector3(1.9, 0.14, 0.14), Vector3(0, 2.65, 0), WOOD)
	var hide := PackedVector3Array([Vector3(-0.75,2.48,0.04), Vector3(0.72,2.48,0.04), Vector3(0.60,2.05,0.07), Vector3(0.70,1.60,0.09), Vector3(0.52,0.78,0.11), Vector3(0.12,0.98,0.10), Vector3(-0.22,0.78,0.10), Vector3(-0.66,1.02,0.08), Vector3(-0.57,1.72,0.07)])
	P.panel(frame, hide, Color("b69a76"))
	for x in [-0.65, 0.0, 0.65]: A.bar(frame, Vector3(x,2.6,0), Vector3(x,2.38,0.04), 0.035, Color("827254"))
	# A few irregular scrape lines sell the stretched hide without cluttering the silhouette.
	for i in 3: A.bar(frame, Vector3(-0.36+i*0.30, 1.35+i*0.21, 0.115), Vector3(-0.19+i*0.30, 1.63+i*0.21, 0.115), 0.015, Color("8c7257"))

static func _basin(root: Node3D, lime: bool) -> void:
	# Rim and liquid stay within nominal 2.4 m cover footprint.
	P.box(root, Vector3(2.04, 0.20, 1.82), Vector3(0, 0.10, 0), WOOD)
	for x in [-0.97, 0.97]: P.box(root, Vector3(0.14, 0.64, 1.82), Vector3(x, 0.48, 0), WOOD)
	for z in [-0.84, 0.84]: P.box(root, Vector3(1.83, 0.64, 0.14), Vector3(0, 0.48, z), WOOD)
	P.box(root, Vector3(1.76, 0.035, 1.48), Vector3(0, 0.63, 0), Color("b7af91") if lime else Color("776b49"))
	for z in [-0.85, 0.85]: P.box(root, Vector3(2.1, 0.08, 0.10), Vector3(0, 0.74, z), IRON)
	# Uneven pale deposits at the rim and surface distinguish a working vat from a crate.
	var residue := Color("c1b89b") if lime else Color("aaa080")
	P.box(root, Vector3(0.65, 0.015, 0.06), Vector3(-0.37, 0.66, -0.27), residue)
	P.box(root, Vector3(0.37, 0.015, 0.06), Vector3(0.41, 0.66, 0.22), residue)
	if not lime:
		A.bar(root, Vector3(-0.7, 0.7, 0.0), Vector3(0.65, 1.25, 0.25), 0.035, WOOD.lightened(0.2))

static func _lamp(root: Node3D) -> void:
	var lamp := Node3D.new()
	lamp.name = "TannersWorkLantern"
	lamp.position = Vector3(0.78, 1.25, -0.58)
	root.add_child(lamp)
	P.box(lamp, Vector3(0.25, 0.31, 0.25), Vector3.ZERO, Color("bd8a50"))
	P.box(lamp, Vector3(0.32, 0.07, 0.32), Vector3(0, 0.19, 0), IRON)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.4)
	light.light_energy = 0.65
	light.omni_range = 5.0
	lamp.add_child(light)

