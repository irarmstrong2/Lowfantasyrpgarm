extends SceneTree
## One real raid per room. Restore exactly the suppressed legacy instances for the before shot,
## then remove only that visual-only batch for the after shot; the live raid stays paused.
const DECOR := preload("res://scripts/raid/raid_decor.gd")
const ROOMS := {&"goldsmiths_walk": &"goldsmiths_row", &"bourse": &"bourse_floor", &"lindenhall": &"lindenhall_garden", &"treasury": &"treasury_vault", &"keep": &"keep_hall"}
class Recorder extends RaidKit:
	var placed: Array = []
	func add(piece: String, where: Transform3D) -> void:
		placed.append([piece, where])
var out := "C:/Users/irarm/Documents/Corvasse-review/14c-clutter"
var raid: Node3D
var evidence: Array = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()

func _run() -> void:
	assert(DirAccess.make_dir_recursive_absolute(out) == OK)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://clutter_capture_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for district in ROOMS: await _district(district)
	var file := FileAccess.open(out.path_join("evidence.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(evidence, "\t"))
	file.close()
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("CLUTTER CAPTURES PASSED: five matched real raids; isolated saves; gameplay snapshot unchanged")
	quit()

func _district(district: StringName) -> void:
	root.get_node("Raid").end()
	var chosen_seed := 4243
	while not RaidGenerator.generate(chosen_seed, district).cells.any(func(c: Dictionary) -> bool: return c.template == ROOMS[district]):
		chosen_seed += 1
		assert(chosen_seed < 4343)
	seed(chosen_seed)
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = chosen_seed
	raid.stage = 3
	raid.event = ""
	raid.show_card = false
	root.add_child(raid)
	current_scene = raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 3: break
	assert(raid.nav_ready and raid.region.navigation_mesh.get_polygon_count() > 0)
	var target := Vector3.ZERO
	var selected: Dictionary = {}
	for cell: Dictionary in raid.layout.cells:
		if cell.template == ROOMS[district]:
			selected = cell
			target = RaidGenerator.cell_center(cell.pos)
			break
	assert(not selected.is_empty())
	if district != &"lindenhall": target += Vector3(-3, 0, -1.5)
	raid.player.global_position = target + Vector3(0, 0.1, 3)
	raid.player.reset_physics_interpolation()
	var camera := Camera3D.new()
	raid.add_child(camera)
	camera.fov = 32
	camera.global_position = target + Vector3(12, 12, 12)
	camera.look_at(target)
	camera.current = true
	for frame in 5:
		_freeze()
		await process_frame
	raid.process_mode = Node.PROCESS_MODE_DISABLED
	var overlay := Node3D.new()
	overlay.name = "LegacyClutterForBefore"
	raid.add_child(overlay)
	var kit := RaidKit.new()
	var removed := _legacy_removed(selected, chosen_seed)
	assert(not removed.is_empty(), "Capture seed must actually remove clutter")
	for entry in removed: kit.add(entry[0], entry[1])
	kit.finish(overlay)
	var snapshot := _gameplay_snapshot()
	await _shot("%s-before.png" % district)
	overlay.visible = false
	await _shot("%s-after.png" % district)
	assert(snapshot == _gameplay_snapshot(), "Collision, navigation or interactive state changed")
	evidence.append({"district": district, "template": selected.template, "seed": chosen_seed,
		"camera_fov": 32, "camera_offset": [12,12,12], "target": str(target),
		"removed": removed.map(func(entry): return {"piece": entry[0], "position": str(entry[1].origin)}),
		"nav_polygons": raid.region.navigation_mesh.get_polygon_count()})
	print("CAPTURE ", district, " seed=", chosen_seed, " removed=", removed.size())
	raid.queue_free()
	await process_frame
	await process_frame

func _legacy_removed(cell: Dictionary, seed_value: int) -> Array:
	var template: Dictionary = SectionTemplates.TEMPLATES[cell.template]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, cell.pos, "decor"])
	var items: Array = DECOR.CLUTTER[DECOR._floor_kind(template.floor)]
	var top: float = DECOR._top_of(template.floor)
	var recorder := Recorder.new()
	for row in 8:
		var line: String = template.rows[row]
		for col in 8:
			if line[col] != "." or rng.randf() > DECOR.CLUTTER_CHANCE: continue
			var local := Vector3(-12.0 + 3.0 * (col + 0.5), 0, -12.0 + 3.0 * (row + 0.5))
			DECOR._clutter(recorder, items[rng.randi() % items.size()], RaidGenerator.cell_center(cell.pos) + local, top, rng)
	return recorder.placed.filter(func(entry): return DECOR._suppressed(cell.template, entry[0]))

func _gameplay_snapshot() -> Array:
	var nav: NavigationMesh = raid.region.navigation_mesh
	var result: Array = [raid.layout.duplicate(true), nav, nav.vertices, get_nodes_in_group("nav_source").duplicate()]
	for i in nav.get_polygon_count(): result.append(nav.get_polygon(i))
	for node in raid.find_children("*", "CollisionShape3D", true, false):
		result.append([node, node.shape, node.transform, node.disabled])
	for node in raid.find_children("*", "Area3D", true, false):
		result.append([node, node.transform, node.monitoring, node.monitorable])
	return result

func _shot(name: String) -> void:
	for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
	for control in root.find_children("*", "Control", true, false): control.visible = false
	for label in root.find_children("*", "Label3D", true, false): label.visible = false
	for frame in 6: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(name)) == OK)

func _freeze() -> void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false
	for person in get_nodes_in_group("townsfolk"): person.set_process(false)
