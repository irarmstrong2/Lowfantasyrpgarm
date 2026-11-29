extends SceneTree
## GPU real-raid test; reconstructs old markings only on existing fixtures for before/after state comparison.
const P := preload("res://scripts/fx/art_parts.gd")
var errors: Array[String] = []
var raid: Node3D
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("A rendering driver is required for landmark matching")
		quit(1)
		return
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://keep_chevron_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	for n in [4243,7319]: await _case(n)
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for e in errors: printerr("FAIL: ", e)
	if errors.is_empty(): print("KEEP CHEVRON PASS: real raids, both builders, bounded upward marks and unchanged layout, nav, collision and fixture bounds")
	quit(0 if errors.is_empty() else 1)
func _case(n: int) -> void:
	root.get_node("Raid").end()
	seed(n)
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"keep"
	raid.raid_seed = n
	raid.stage = 3
	raid.event = ""
	raid.show_card = false
	root.add_child(raid)
	current_scene = raid
	var ready := false
	for frame in 1200:
		_freeze()
		await process_frame
		var trade := raid.get_node_or_null("KeepTradeArt")
		if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed and trade != null and trade.get_meta("complete",false):
			ready = true
			break
	if not ready:
		errors.append("%d raid did not finish startup" % n)
		raid.queue_free()
		await process_frame
		return
	var landmarks: Node = raid.get_node("DistrictLandmarkArt")
	var snapshot := _snapshot()
	var small_count := 0
	var main_count := 0
	for p: Dictionary in landmarks.placements:
		var fixture: Node3D = p.node
		var marks := fixture.find_children("VarnChevron*", "MeshInstance3D", true, false)
		var expected := 4 if p.main else 2
		if marks.size() != expected: errors.append("%d %s has %d chevron arms, expected %d" % [n, fixture.name, marks.size(), expected])
		if p.main: main_count += 1
		else: small_count += 1
		for mark: MeshInstance3D in marks:
			var vertices: PackedVector3Array = mark.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			if vertices.size() != 6 or not is_equal_approx(vertices[0].y, vertices[3].y) or vertices[0].y <= vertices[1].y: errors.append("%d chevron arm is not an upward angled strip" % n)
		var new_bounds := _bounds(fixture)
		# Compare the unchanged fixture envelope against the pre-change bars, in place.
		for mark: MeshInstance3D in marks: mark.visible = false
		var old := Node3D.new()
		old.name = "PriorMarkProbe"
		fixture.add_child(old)
		if p.main:
			for side in [-1.0,1.0]:
				P.box(old,Vector3(0.11,1.27,0.025),Vector3(side*0.73,4.05,-0.89),Color("b09b64"))
				P.box(old,Vector3(0.54,0.11,0.025),Vector3(side*0.73,4.30,-0.89),Color("b09b64"))
		else:
			P.box(old,Vector3(0.10,0.79,0.025),Vector3(0,1.17,-0.06),Color("b09b64"))
			P.box(old,Vector3(0.64,0.10,0.025),Vector3(0,1.33,-0.06),Color("b09b64"))
		if not new_bounds.is_equal_approx(_bounds(fixture)): errors.append("%d %s outer dimensions changed" % [n,fixture.name])
		if snapshot != _snapshot(): errors.append("%d %s changed layout, nav, collision or landmark transforms" % [n,fixture.name])
		old.free()
		for mark: MeshInstance3D in marks: mark.visible = true
	if main_count != 1 or small_count == 0: errors.append("%d missing real main or small fixtures" % n)
	if snapshot != _snapshot(): errors.append("%d final layout/nav/collision differs" % n)
	print("CASE seed=",n," throne=",main_count," small=",small_count," nav=",raid.region.navigation_mesh.get_polygon_count())
	raid.queue_free()
	await process_frame
	await process_frame
func _freeze() -> void:
	if not is_instance_valid(raid) or raid.player == null: return
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false
func _bounds(parent: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in parent.find_children("*","MeshInstance3D",true,false):
		if not mesh.visible: continue
		var part: AABB = parent.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		bounds = part if first else bounds.merge(part)
		first = false
	return bounds
func _snapshot() -> Array:
	var nav: NavigationMesh = raid.region.navigation_mesh
	var data: Array = [raid.layout.duplicate(true),nav,nav.vertices,get_nodes_in_group("nav_source").duplicate()]
	for i in nav.get_polygon_count(): data.append(nav.get_polygon(i))
	for c: CollisionShape3D in raid.find_children("*","CollisionShape3D",true,false): data.append([c,c.shape,c.global_transform,c.disabled])
	for a: Area3D in raid.find_children("*","Area3D",true,false): data.append([a,a.global_transform,a.monitoring,a.monitorable])
	for p: Dictionary in raid.get_node("DistrictLandmarkArt").placements: data.append([p.at,p.size,p.mark,p.main,p.node,p.node.transform])
	return data
