extends SceneTree
## Exercise real generated raids and check visual dressing never changes physics or nav.
const ART := preload("res://scripts/fx/shambles_trade_art.gd")
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://shambles_trade_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	for number in [4243, 7319]:
		await _check(number)
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty():
		print("SHAMBLES TRADE TEST PASSED: two real raid seeds; anchors, visual-only parts, collision and navigation")
		quit(0)
	else:
		for failure in failures: printerr("FAIL: ", failure)
		quit(1)

func _check(number: int) -> void:
	root.get_node("Raid").end()
	seed(number)
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	# Exercise the real art hook manually so the before snapshot precedes its floor swap.
	var surfaces := raid.get_node("DistrictSurfaces")
	raid.remove_child(surfaces)
	surfaces.free()
	raid.district = &"shambles"
	raid.raid_seed = number
	raid.stage = 3
	raid.show_card = false
	raid.event = ""
	root.add_child(raid)
	current_scene = raid
	for frame in 1200:
		if raid.player:
			raid.player.set_physics_process(false)
			for enemy in raid.get_node("Enemies").get_children():
				enemy.set_physics_process(false)
				if enemy.get("bt_player") != null: enemy.bt_player.active = false
		await process_frame
		if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished: break
	var before := _snapshot(raid)
	var yard: Dictionary = {}
	for cell: Dictionary in raid.layout.cells:
		if cell.template == &"shambles_yard": yard = cell; break
	var landmark_node: Node = raid.get_node("DistrictLandmarkArt")
	var floor_before := _yard_floor_matches(raid, yard, landmark_node)
	await ART.dress(raid)
	if not raid.has_node("ShamblesTradeArt"):
		failures.append("%d: missing trade dressing" % number)
		raid.queue_free()
		await process_frame
		return
	var old: Node3D = raid.get_node("ShamblesTradeArt")
	if not old.get_meta("complete", false): failures.append("%d: dressing did not complete" % number)
	var rack_count := old.find_children("ButchersHangingRack", "Node3D", true, false).size()
	var trough_count := old.find_children("ButchersBloodTrough", "Node3D", true, false).size()
	if rack_count < 1 or trough_count < 1: failures.append("%d: expected a table rack and trough (got %d and %d)" % [number, rack_count, trough_count])
	if not old.find_children("*", "CollisionObject3D", true, false).is_empty() or not old.find_children("*", "CollisionShape3D", true, false).is_empty(): failures.append("%d: visual art added collision" % number)
	if old.find_children("SweptYardFloor", "Node3D", true, false).is_empty(): failures.append("%d: yard floor replacement did not match" % number)
	if old.find_children("YardMeatRail", "Node3D", true, false).is_empty(): failures.append("%d: missing yard rail" % number)
	var floor_after := _yard_floor_matches(raid, yard, landmark_node)
	if floor_before != [36, 28] or floor_after != [0, 28]: failures.append("%d: unexpected rocky floor changes %s -> %s" % [number, floor_before, floor_after])
	for part: Node3D in old.find_children("*", "Node3D", true, false):
		if part.name not in ["ButchersHangingRack", "ButchersBloodTrough"]: continue
		for mesh: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
			var bounds: AABB = part.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			if bounds.position.x < -0.751 or bounds.end.x > 0.751 or bounds.position.z < -0.751 or bounds.end.z > 0.751: failures.append("%d: fitting leaves its table footprint" % number)
	for light: OmniLight3D in old.find_children("*", "OmniLight3D", true, false):
		if light.shadow_enabled: failures.append("%d: work lamp casts expensive shadows" % number)
	var landmarks: Node = raid.get_node("DistrictLandmarkArt")
	for rack: Node3D in old.find_children("ButchersHangingRack", "Node3D", true, false):
		var anchor_found := false
		for cell: Dictionary in raid.layout.cells:
			if cell.template not in [&"shambles_yard", &"slaughter_hall", &"shambles_killfloor"]: continue
			var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
			for row in 8:
				for col in 8:
					var at := RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + 3.0*col, 0, -10.5 + 3.0*row)
					if rows[row][col] == "T" and at == rack.position: anchor_found = true
		if not anchor_found or landmarks.placements.any(func(p: Dictionary) -> bool: return p.at == rack.position): failures.append("%d: rack did not use an unclaimed table" % number)
	if before != _snapshot(raid): failures.append("%d: dressing changed collision, navigation or layout" % number)
	raid.queue_free()
	await process_frame
	await process_frame

func _yard_floor_matches(raid: Node3D, cell: Dictionary, landmark_node: Node) -> Array:
	var result := [0, 0]
	if cell.is_empty(): return result
	for row in 8:
		for col in 8:
			var at := RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + 3.0*col, 0, -10.5 + 3.0*row)
			if not landmark_node._replacement_plan(raid, {"piece": "dungeon/floor_dirt_large_rocky", "yaw": 0.0, "at": at}).is_empty():
				var band := 0 if row >= 1 and row <= 6 and col >= 1 and col <= 6 else 1
				result[band] += 1
	return result

func _snapshot(raid: Node3D) -> Array:
	var nav: NavigationMesh = raid.region.navigation_mesh
	var data: Array = [raid.layout.duplicate(true), nav, nav.vertices, get_nodes_in_group("nav_source").duplicate()]
	for i in nav.get_polygon_count(): data.append(nav.get_polygon(i))
	for node: CollisionShape3D in raid.find_children("*", "CollisionShape3D", true, false): data.append([node, node.shape, node.transform, node.disabled])
	for node: Area3D in raid.find_children("*", "Area3D", true, false): data.append([node, node.transform, node.monitoring, node.monitorable])
	return data
