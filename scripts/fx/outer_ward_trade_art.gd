extends RefCounted
## Optional fittings on existing cover; no gameplay or layout changes.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")

static func dress(raid: Node3D) -> void:
	if raid.district != &"outer_ward" or raid.get_node_or_null("OuterWardTradeArt") != null: return
	var landmarks: Node = raid.get_node_or_null("DistrictLandmarkArt")
	if landmarks == null: return
	while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
		await raid.get_tree().process_frame
	if not is_instance_valid(raid) or not is_instance_valid(landmarks) or raid.get_node_or_null("OuterWardTradeArt") != null: return
	var root := Node3D.new()
	root.name = "OuterWardTradeArt"
	raid.add_child(root)
	for cell: Dictionary in raid.layout.cells:
		if cell.template not in [&"barracks", &"ward_wallwalk"]: continue
		var count := 0
		for c: Dictionary in landmarks._candidates(raid):
			if c.cell != cell.pos: continue
			if c.mark != ("T" if cell.template == &"barracks" else "h"): continue
			if landmarks.placements.any(func(p: Dictionary) -> bool: return p.at == c.at): continue
			var fixture := Node3D.new()
			fixture.name = "BarracksKit" if cell.template == &"barracks" else "WallGuardRack"
			fixture.position = c.at + Vector3.UP * c.size.y
			fixture.set_meta("footprint", c.size)
			root.add_child(fixture)
			if cell.template == &"barracks": _kit(fixture)
			else: _rack(fixture)
			count += 1
			if count >= 2: break
	root.set_meta("complete", true)

static func _kit(f: Node3D) -> void:
	var wood := Color("594536")
	var iron := Color("75776c")
	# A folded blanket, helmet, belt and a few loose buckles on the table.
	P.box(f, Vector3(0.64,0.14,0.65), Vector3(-0.34,0.07,-0.30), Color("686251"))
	P.box(f, Vector3(0.62,0.06,0.12), Vector3(-0.34,0.16,-0.30), Color("81745c"))
	var helm := SphereMesh.new()
	helm.radius = 0.24
	helm.height = 0.35
	helm.radial_segments = 8
	helm.rings = 4
	P.mesh(f, helm, Vector3(0.28,0.19,-0.25), iron.darkened(0.15))
	P.box(f, Vector3(0.53,0.035,0.11), Vector3(0.0,0.03,0.33), wood)
	P.box(f, Vector3(0.12,0.045,0.14), Vector3(0.02,0.05,0.33), iron)
	_lamp(f, Vector3(0.42,0.22,0.40))

static func _rack(f: Node3D) -> void:
	var wood := Color("544638")
	var iron := Color("77786b")
	# Stakes and guard spears rest over the existing wall block; bundled straw collects there.
	for x in [-0.70,-0.25,0.20,0.65]:
		A.bar(f, Vector3(x,0.04,-0.65), Vector3(x,0.32,0.70), 0.045, wood.lightened(0.15))
		P.box(f, Vector3(0.10,0.10,0.27), Vector3(x,0.35,0.72), iron)
	P.box(f, Vector3(1.75,0.09,0.13), Vector3(0,0.17,-0.35), wood.darkened(0.25))
	for x in [-0.8,-0.55,-0.3,0.35,0.6,0.85]:
		var straw := P.box(f, Vector3(0.24,0.025,0.035), Vector3(x,0.035,0.95), Color("99865d"))
		straw.rotation.y = x * 0.5
	_lamp(f, Vector3(0.95,0.28,-0.85))

static func _lamp(f: Node3D, at: Vector3) -> void:
	var lamp := Node3D.new()
	lamp.name = "GuardLantern"
	lamp.position = at
	f.add_child(lamp)
	P.box(lamp, Vector3(0.23,0.28,0.23), Vector3.ZERO, Color("ba8351"))
	P.box(lamp, Vector3(0.29,0.06,0.29), Vector3(0,0.17,0), Color("474942"))
	var light := OmniLight3D.new()
	light.light_color = Color("ffbe7c")
	light.light_energy = 0.55
	light.omni_range = 4.0
	lamp.add_child(light)
