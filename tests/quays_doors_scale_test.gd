extends SceneTree
## Real Quays routes: door art stays inside its wall and preserves gates and collision.
const DOORS := preload("res://scripts/fx/quays_doors_art.gd")
const CELLS := preload("res://scripts/fx/quays_cells_art.gd")
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	root.get_node("Campaign").save_path = "user://quays_door_scale_test.json"
	root.get_node("Campaign").new_campaign()
	root.get_node("Raid").end()
	DOORS.enabled = false
	CELLS.enabled = false
	for stage in [1, 2, 3]:
		var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = &"quays"
		raid.stage = stage
		raid.raid_seed = 4243
		raid.show_card = false
		raid.event = ""
		root.add_child(raid)
		for frame in 1000:
			raid.player.set_physics_process(false)
			for enemy in raid.get_node("Enemies").get_children():
				enemy.set_physics_process(false)
				enemy.bt_player.active = false
			await process_frame
			if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished: break
		_check(raid.nav_ready,"navigation finished for stage %d" % stage)
		var original := _shapes(raid)
		var nav: NavigationMesh = raid.region.navigation_mesh
		var polygons := nav.get_polygon_count()
		DOORS.enabled = true
		var art: Node3D = DOORS.dress(raid)
		art.set_process(false)
		_check(art.doors.size() > 0,"stage %d has doors" % stage)
		_check(_shapes(raid) == original and nav == raid.region.navigation_mesh and polygons == nav.get_polygon_count(),"door art preserves collision and baked navigation")
		var body: CapsuleShape3D = raid.player.get_node("Collision").shape
		for record: Dictionary in art.doors:
			var mount: Node3D = record.hinge.get_parent()
			var width := 1.78 * mount.scale.x
			var height := 2.46 * mount.scale.y
			_check(width > body.radius * 2.0,"door is wider than player")
			_check(height <= 1.5 if is_equal_approx(mount.scale.y, 0.56) else height <= 3.0,"frame stays below its wall top")
			_check(height >= 1.3 and height <= 1.9,"door scale fits the visible figure")
		for section in raid.sections:
			for gate in section.gates:
				_check(gate._shape.shape.size.x >= body.radius * 2.0,"existing player passage clears the player")
		if not art.doors.is_empty() and not raid.get_node("Enemies").get_children().is_empty():
			var enemy: Node3D = raid.get_node("Enemies").get_child(0)
			enemy.global_position = art.doors[0].entry
			art._process(0.5)
			_check(art.doors[0].hinge.rotation.y < -0.1,"arrival opens the visible leaf")
		raid.queue_free()
		await process_frame
		await process_frame
		DOORS.enabled = false
	DOORS.enabled = true
	CELLS.enabled = true
	for failure in failures: printerr("FAIL: ",failure)
	if failures.is_empty(): print("QUAYS DOOR SCALE TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _shapes(parent: Node3D) -> Array:
	var result := []
	for shape: CollisionShape3D in parent.find_children("*", "CollisionShape3D", true, false): result.append([shape,shape.shape,shape.transform,shape.disabled])
	return result
func _check(ok: bool, description: String) -> void:
	if not ok and description not in failures: failures.append(description)
