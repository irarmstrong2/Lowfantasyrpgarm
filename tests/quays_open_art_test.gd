extends SceneTree
const ART := preload("res://scripts/fx/quays_cells_art.gd")
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("This check needs the renderer to inspect MultiMesh instance transforms; run without --headless.")
		quit(1)
		return
	root.get_node("Campaign").save_path = "user://quays_open_art_test.json"
	root.get_node("Campaign").new_campaign()
	root.get_node("Raid").end()
	for stage in [1, 2, 3]:
		ART.enabled = false
		var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = &"quays"
		raid.stage = stage
		raid.raid_seed = 4242
		raid.show_card = false
		raid.event = ""
		root.add_child(raid)
		current_scene = raid
		for frame in 900:
			raid.player.set_physics_process(false)
			for enemy in raid.get_node("Enemies").get_children():
				enemy.set_physics_process(false)
				enemy.bt_player.active = false
			await process_frame
			if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished: break
		_check(raid.nav_ready, "Navigation finishes before art")
		_check(raid.layout.get("whole", false) and raid.layout.get("backdrop", false) and raid.layout.cells.size() == 15, "All 15 opened map cells and backdrop are built")
		var blocks := 0
		for batch: MultiMeshInstance3D in raid.get_node("Backdrop").find_children("*", "MultiMeshInstance3D", true, false):
			if batch.multimesh.mesh.get_aabb().size.is_equal_approx(Vector3.ONE): blocks += batch.multimesh.instance_count
		var shapes := _shapes(raid)
		var sources := get_nodes_in_group("nav_source").duplicate()
		var nav: NavigationMesh = raid.region.navigation_mesh
		var polygons := nav.get_polygon_count()
		var depots: Array = raid.depots.duplicate()
		var gates := []
		for section in raid.sections: gates.append(section.gates.duplicate())
		ART.enabled = true
		var art: Node3D = ART.dress(raid)
		_check(art != null and art.placements > 100, "Trade art replaces the stage's placeholder walls and fixtures")
		var roofs := art.find_children("BackdropRoofs*", "MultiMeshInstance3D", true, false)
		_check(blocks > 0 and not roofs.is_empty(), "Backdrop has roof batches")
		for roof: MultiMeshInstance3D in roofs: _check(roof.multimesh.instance_count == blocks, "Every backdrop block has a batched roof")
		_check(art.find_children("*", "MeshInstance3D", true, false).is_empty(), "All trade mesh parts are batched")
		_check(ART.dress(raid) == art, "Repeated dressing returns the same art")
		await process_frame
		_check(_shapes(raid) == shapes and get_nodes_in_group("nav_source") == sources, "Every original collider and navigation source is retained")
		_check(raid.region.navigation_mesh == nav and nav.get_polygon_count() == polygons, "The baked routes are unchanged")
		_check(raid.depots == depots, "The warehouse job retains its original supplies")
		for i in raid.sections.size(): _check(raid.sections[i].gates == gates[i], "Doorways and gates retain their identity")
		_check(art.find_children("*", "CollisionObject3D", true, false).is_empty(), "Art introduces no hidden blockers")
		if stage in [1, 2]: _check(not art.find_children("QuaysBoat*", "", true, false).is_empty(), "Water moorings have boats")
		var reference: WeakRef = weakref(art)
		raid.queue_free()
		await process_frame
		await process_frame
		_check(reference.get_ref() == null, "Dressing is freed with its raid")
	ART.enabled = true
	for failure in failures: printerr("FAIL: ", failure)
	if failures.is_empty(): print("QUAYS OPEN ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)

func _shapes(raid: Node3D) -> Array:
	var result := []
	for shape: CollisionShape3D in raid.find_children("*", "CollisionShape3D", true, false):
		result.append([shape, shape.shape, shape.transform, shape.disabled])
	return result

func _check(condition: bool, words: String) -> void:
	if not condition: failures.append(words)
