extends SceneTree
const ART := preload("res://scripts/fx/bourse_strongroom_art.gd")
var errors: Array[String] = []

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://keep_trade_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	for number in [4243, 7319]: await _case(number)
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for error in errors: printerr("FAIL: ", error)
	if errors.is_empty(): print("BOURSE TRADE TEST PASSED: two real raids, footprint, unchanged layout, collisions and navigation")
	quit(0 if errors.is_empty() else 1)

func _case(number: int) -> void:
	root.get_node("Raid").end()
	seed(number)
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	var surfaces := raid.get_node("DistrictSurfaces")
	raid.remove_child(surfaces)
	surfaces.free()
	raid.district = &"bourse"
	raid.raid_seed = number
	raid.stage = 3
	raid.show_card = false
	raid.event = ""
	root.add_child(raid)
	current_scene = raid
	for frame in 1200:
		if raid.player: raid.player.set_physics_process(false)
		for enemy in raid.get_node("Enemies").get_children():
			enemy.set_physics_process(false)
			if enemy.get("bt_player") != null: enemy.bt_player.active = false
		await process_frame
		if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished: break
	if not raid.nav_ready: errors.append("%d nav not ready" % number)
	var before := _snapshot(raid)
	await ART.dress(raid)
	var art := raid.get_node_or_null("BourseStrongroomArt")
	if art == null or not art.get_meta("complete", false): errors.append("%d art missing" % number)
	else:
		var details := art.find_children("PayRegister", "Node3D", true, false)
		if details.is_empty(): errors.append("%d no register on small landmark fixtures" % number)
		if not art.find_children("*", "CollisionObject3D", true, false).is_empty(): errors.append("new collision")
		for detail: Node3D in details:
			var support := raid.get_node_or_null(detail.get_meta("support")) as Node3D
			if support == null or not detail.global_transform.is_equal_approx(support.global_transform): errors.append("unmatched support")
			for mesh: MeshInstance3D in detail.find_children("*", "MeshInstance3D", true, false):
				var bounds: AABB = detail.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
				if bounds.position.x < -1.09 or bounds.end.x > 1.09 or bounds.position.z < .98 or bounds.end.z > 1.04 or bounds.position.y < .40 or bounds.end.y > .83: errors.append("pay register outside table edge")
	if before != _snapshot(raid): errors.append("%d changed layout, navigation, collisions or areas" % number)
	raid.queue_free()
	await process_frame
	await process_frame

func _snapshot(raid: Node3D) -> Array:
	var nav: NavigationMesh = raid.region.navigation_mesh
	var data: Array = [raid.layout.duplicate(true), nav, nav.vertices, get_nodes_in_group("nav_source").duplicate()]
	for i in nav.get_polygon_count(): data.append(nav.get_polygon(i))
	for node: CollisionShape3D in raid.find_children("*", "CollisionShape3D", true, false): data.append([node, node.shape, node.global_transform, node.disabled])
	for node: Area3D in raid.find_children("*", "Area3D", true, false): data.append([node, node.global_transform, node.monitoring, node.monitorable])
	return data

