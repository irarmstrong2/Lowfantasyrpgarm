extends SceneTree
## Codex's Tanners' Row dressing (scripts/fx/tanners_map_art.gd) is wired into real raids: each
## stage and the conscripts' job gets it once, after the other art passes, and every section is
## still reachable on the navmesh.

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://test_tanners_map_wiring.json"
	for plan: Array in [[1, &""], [2, &""], [3, &""], [1, &"conscripts"]]:
		await _check(plan[0], plan[1])
	if failures.is_empty():
		print("TANNERS MAP WIRING TEST PASSED")
		quit(0)
	else:
		for failure in failures:
			print("FAIL: " + failure)
		quit(1)


func _check(stage: int, objective: StringName) -> void:
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = 4242
	raid.district = &"tanners_row"
	raid.stage = stage
	raid.objective = objective
	raid.event = ""
	raid.show_card = false
	root.add_child(raid)
	var name := "stage %d %s" % [stage, objective]
	for i in 900:
		await process_frame
		if raid.nav_ready and raid.get_node_or_null("TannersMapArt") != null:
			break
	var art := raid.get_node_or_null("TannersMapArt")
	_expect(raid.nav_ready and art != null and art.get_child_count() > 0, "%s: the dressing is applied (%s)" % [name, art])
	_expect(raid.find_children("TannersMapArt", "", false, false).size() == 1, "%s: only once" % name)
	await process_frame
	var map: RID = raid.region.get_navigation_map()
	var start := NavigationServer3D.map_get_closest_point(map, raid.player.global_position)
	for section: Node3D in raid.sections:
		var goal: Vector3 = section.spawns[0] if not section.spawns.is_empty() else section.global_position
		goal = NavigationServer3D.map_get_closest_point(map, goal)
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		_expect(not path.is_empty() and path[-1].distance_to(goal) < 0.5, "%s: %s is reachable" % [name, section.name])
	raid.queue_free()
	for i in 3:
		await process_frame


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)
