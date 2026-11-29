extends RefCounted
## Optional visual-only dressing; call after the raid has entered the tree.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")

static func dress(raid: Node3D) -> void:
	if raid.district != &"lindenhall" or raid.get_node_or_null("LindenhallTradeArt") != null: return
	var landmarks: Node = raid.get_node_or_null("DistrictLandmarkArt")
	if landmarks == null: return
	while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
		await raid.get_tree().process_frame
	if not is_instance_valid(raid) or not is_instance_valid(landmarks) or raid.get_node_or_null("LindenhallTradeArt") != null: return
	var root := Node3D.new()
	root.name = "LindenhallTradeArt"
	raid.add_child(root)
	for c: Dictionary in landmarks._candidates(raid):
		var cell: Dictionary = {}
		for item: Dictionary in raid.layout.cells:
			if item.pos == c.cell: cell = item; break
		if cell.is_empty() or cell.template not in [&"lindenhall_garden", &"lindenhall_summerhouse"] or c.mark != "e": continue
		if landmarks.placements.any(func(p: Dictionary) -> bool: return p.at == c.at): continue
		var fixture := Node3D.new()
		fixture.name = "GardenWorkBench"
		fixture.position = c.at
		fixture.set_meta("footprint", c.size)
		root.add_child(fixture)
		_work(fixture)
	root.set_meta("complete", true)

static func _work(f: Node3D) -> void:
	var wood := Color("5c4936")
	var iron := Color("797b6d")
	# Potted cuttings, seed tray, a hand trowel and clippings on the existing bench.
	P.box(f, Vector3(0.55,0.12,0.63), Vector3(0,0.78,-0.66), wood)
	P.box(f, Vector3(0.48,0.025,0.55), Vector3(0,0.86,-0.66), Color("342d21"))
	for z in [-0.84,-0.65,-0.46]:
		P.box(f, Vector3(0.30,0.11,0.055), Vector3(0,0.94,z), Color("6e8050"))
	P.cylinder(f, 0.18, 0.26, Vector3(0,0.84,0.10), Color("8d6347"))
	for x in [-0.09,0.0,0.09]:
		A.bar(f, Vector3(x,0.98,0.10), Vector3(x*1.6,1.35,0.08), 0.025, Color("63794a"))
	A.bar(f, Vector3(-0.12,0.76,0.55), Vector3(0.10,0.79,1.12), 0.035, wood.lightened(0.22))
	P.box(f, Vector3(0.18,0.035,0.25), Vector3(0.12,0.79,1.16), iron)
	for z in [0.42,0.52,0.61]: P.box(f, Vector3(0.18,0.018,0.045), Vector3(-0.20,0.74,z), Color("596a3b"))
	var lamp := Node3D.new()
	lamp.name = "GardenLantern"
	lamp.position = Vector3(0,0.98,-1.05)
	f.add_child(lamp)
	P.box(lamp, Vector3(0.20,0.25,0.20), Vector3.ZERO, Color("b88c56"))
	P.box(lamp, Vector3(0.25,0.05,0.25), Vector3(0,0.15,0), iron.darkened(0.4))
	var light := OmniLight3D.new()
	light.light_color = Color("ffd49a")
	light.light_energy = 0.45
	light.omni_range = 3.5
	lamp.add_child(light)
