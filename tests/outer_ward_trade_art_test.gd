extends SceneTree
const ART := preload("res://scripts/fx/outer_ward_trade_art.gd")
var errors: Array[String] = []

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://outer_ward_trade_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	for number in [4243, 7319]: await _case(number)
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for error in errors: printerr("FAIL: ", error)
	if errors.is_empty(): print("OUTER WARD TRADE TEST PASSED: two real raids, footprint, unchanged layout, collisions and navigation")
	quit(0 if errors.is_empty() else 1)

func _case(number: int) -> void:
	root.get_node("Raid").end()
	seed(number)
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"outer_ward"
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
	await ART.dress(raid)
	if raid.find_children("OuterWardTradeArt", "Node3D", false, false).size() != 1: errors.append("dressing is not idempotent")
	var art := raid.get_node_or_null("OuterWardTradeArt")
	if art == null or not art.get_meta("complete", false): errors.append("%d art missing" % number)
	else:
		if number == 4243 and art.find_children("BarracksKit", "Node3D", true, false).is_empty(): errors.append("barracks kit missing")
		for label in ["WallGuardRack", "GuardLantern"]:
			if art.find_children(label, "Node3D", true, false).is_empty(): errors.append("%d missing %s" % [number, label])
		if not art.find_children("*", "CollisionObject3D", true, false).is_empty(): errors.append("new collision")
		for fixture: Node3D in art.find_children("*", "Node3D", true, false):
			if not fixture.has_meta("footprint"): continue
			var size: Vector3 = fixture.get_meta("footprint")
			for mesh: MeshInstance3D in fixture.find_children("*", "MeshInstance3D", true, false):
				var bounds: AABB = fixture.get_parent().global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
				if bounds.position.x < fixture.position.x-size.x/2-0.001 or bounds.end.x > fixture.position.x+size.x/2+0.001 or bounds.position.z < fixture.position.z-size.z/2-0.001 or bounds.end.z > fixture.position.z+size.z/2+0.001: errors.append("%d %s exceeds cover" % [number, fixture.name])
		for light: OmniLight3D in art.find_children("*", "OmniLight3D", true, false):
			if light.shadow_enabled: errors.append("lamp casts shadows")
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
