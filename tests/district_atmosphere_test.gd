extends SceneTree
const IDS := [&"quays", &"tanners_row", &"shambles", &"candle_lane", &"weavers_steps", &"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep", &"saltmarket"]
const EXPECTED := {&"goldsmiths_walk": "Moths", &"bourse": "Moths", &"lindenhall": "Moths", &"outer_ward": "Banner", &"treasury": "Banner", &"keep": "Banner"}
var raid: Node3D
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://atmosphere_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Raid").end()
	for id in IDS:
		raid = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = id
		raid.raid_seed = 4243
		raid.stage = 3
		raid.show_card = false
		raid.event = ""
		root.add_child(raid)
		current_scene = raid
		var initial := raid.get_node_or_null("NightEnvironment/DistrictAtmosphere")
		if initial: initial.free()
		for frame in 1200:
			_freeze()
			await process_frame
			if raid.nav_ready: break
		assert(raid.nav_ready, "nav bake failed for " + String(id))
		var before := _snapshot()
		load("res://scripts/raid/district_sky.gd").apply(raid.get_node("NightEnvironment"), id)
		await process_frame
		await process_frame
		var fx := raid.get_node_or_null("NightEnvironment/DistrictAtmosphere")
		if not EXPECTED.has(id):
			assert(fx == null)
		else:
			assert(fx and fx.finished, "atmosphere not ready for " + String(id))
			assert(fx.find_children("*", "CollisionObject3D", true, false).is_empty())
			assert(fx.find_children("*", "CollisionShape3D", true, false).is_empty())
			assert(fx.find_children("*", "NavigationRegion3D", true, false).is_empty())
			assert(fx.find_children("*", "GPUParticles3D", true, false).size() <= 8)
			if EXPECTED.has(id): assert(not fx.find_children(EXPECTED[id] + "*", "Node3D", true, false).is_empty(), "Missing effect for " + String(id))
			var count := fx.get_child_count()
			load("res://scripts/raid/district_sky.gd").apply(raid.get_node("NightEnvironment"), id)
			assert(raid.get_node("NightEnvironment/DistrictAtmosphere") == fx and fx.get_child_count() == count)
		assert(before == _snapshot(), "Atmosphere changed gameplay geometry or navigation for " + String(id))
		assert(raid.region.navigation_mesh.get_polygon_count() > 0)
		print("ATMOSPHERE PASSED ", id, " children=", fx.get_child_count() if fx else 0)
		raid.queue_free()
		await process_frame
		await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("ATMOSPHERE TEST PASSED")
	quit()
func _snapshot() -> Array:
	var nav: NavigationMesh = raid.region.navigation_mesh
	var result: Array = [raid.layout.duplicate(true), nav.vertices, get_nodes_in_group("nav_source").duplicate()]
	for i in nav.get_polygon_count(): result.append(nav.get_polygon(i))
	for shape in raid.find_children("*", "CollisionShape3D", true, false):
		result.append([shape, shape.shape, shape.global_transform, shape.disabled])
	for area in raid.find_children("*", "Area3D", true, false):
		result.append([area, area.global_transform, area.monitoring, area.monitorable])
	return result
func _freeze() -> void:
	if raid.player: raid.player.set_physics_process(false)
	for actor in raid.get_node("Enemies").get_children():
		actor.set_physics_process(false)
		if actor.get("bt_player") != null: actor.bt_player.active = false
