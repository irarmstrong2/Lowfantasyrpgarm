extends SceneTree
## Keep-only, repeatable real-raid baseline / after captures. Run with -- --out=<empty directory>.
## Uses the exploration camera's FOV, orientation and follow offset, and isolated campaign saves.
const ART := preload("res://scripts/fx/outer_ward_trade_art.gd")
const SEEDS := [4243, 7319]
const ROOMS := [&"barracks", &"ward_wallwalk", &"outer_gatehouse"]
var out := ""
var raid: Node3D
var records: Array = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()

func _run() -> void:
	assert(not out.is_empty(), "Supply --out=<new, empty directory> to avoid overwriting evidence")
	assert(not DirAccess.dir_exists_absolute(out), "Output directory already exists")
	assert(DirAccess.make_dir_recursive_absolute(out) == OK)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://outer_ward_capture_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for seed_value in SEEDS: await _capture(seed_value)
	var file := FileAccess.open(out.path_join("evidence.json"), FileAccess.WRITE)
	assert(file != null)
	file.store_string(JSON.stringify(records, "\t"))
	file.close()
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("OUTER WARD CAPTURE COMPLETE: ", records.size(), " rooms")
	quit()

func _capture(seed_value: int) -> void:
	root.get_node("Raid").end()
	seed(seed_value)
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"outer_ward"
	raid.raid_seed = seed_value
	raid.stage = 3
	raid.event = ""
	raid.show_card = false
	root.add_child(raid)
	current_scene = raid
	for frame in 1200:
		_freeze()
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 3: break
	assert(raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished)
	assert(raid.region.navigation_mesh.get_polygon_count() > 0)
	var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
	var camera := Camera3D.new()
	raid.add_child(camera)
	camera.fov = source.fov
	camera.keep_aspect = source.keep_aspect
	camera.global_basis = source.global_basis
	camera.current = true
	for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
	for label in root.find_children("*", "Label3D", true, false): label.visible = false
	await _rooms(seed_value, camera, "before")
	await ART.dress(raid)
	await _rooms(seed_value, camera, "after")
	print("OUTER WARD SEED ", seed_value, " recorded")
	raid.queue_free()
	await process_frame
	await process_frame

func _rooms(seed_value: int, camera: Camera3D, phase: String) -> void:
	for cell: Dictionary in raid.layout.cells:
		if cell.template not in ROOMS: continue
		var target: Vector3 = RaidGenerator.cell_center(cell.pos)
		raid.player.global_position = target + Vector3(0, 0.1, 2)
		raid.player.reset_physics_interpolation()
		camera.global_position = raid.player.global_position + raid.get_node("PlayerRig/PlayerCam").follow_offset
		for frame in 5:
			_freeze()
			await process_frame
		await RenderingServer.frame_post_draw
		var filename := "outer_ward-%d-%s-%d_%d-%s.png" % [seed_value, cell.template, cell.pos.x, cell.pos.y, phase]
		assert(root.get_texture().get_image().save_png(out.path_join(filename)) == OK)
		records.append({"phase":phase, "district":"outer_ward", "seed":seed_value, "stage":3, "template":cell.template,
			"cell":[cell.pos.x,cell.pos.y], "file":filename, "fov":camera.fov,
			"camera_position":str(camera.global_position), "camera_basis":str(camera.global_basis),
			"player_position":str(raid.player.global_position), "raining":raid.raining(),
			"nav_polygons":raid.region.navigation_mesh.get_polygon_count()})

func _freeze() -> void:
	if not is_instance_valid(raid) or raid.player == null: return
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false
	for person in get_nodes_in_group("townsfolk"): person.set_process(false)
