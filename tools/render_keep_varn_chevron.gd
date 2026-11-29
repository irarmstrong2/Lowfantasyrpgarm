extends SceneTree
## Real generated Keep landmarks, exploration lens/orientation/offset. Run twice with separate --out folders.
const SEEDS := [4243, 7319]
var out := ""
var raid: Node3D
var records: Array = []
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()
func _run() -> void:
	assert(not out.is_empty() and not DirAccess.dir_exists_absolute(out))
	assert(DirAccess.make_dir_recursive_absolute(out) == OK)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://keep_sigil_capture_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for n in SEEDS: await _capture(n)
	var f := FileAccess.open(out.path_join("evidence.json"), FileAccess.WRITE)
	assert(f != null)
	f.store_string(JSON.stringify(records, "\t"))
	f.close()
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("SIGIL CAPTURES: ", records.size())
	quit()
func _capture(n: int) -> void:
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
	for frame in 1200:
		_freeze()
		await process_frame
		var art := raid.get_node_or_null("KeepTradeArt")
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and art != null and art.get_meta("complete", false): break
	assert(raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished)
	var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
	var camera := Camera3D.new()
	raid.add_child(camera)
	camera.fov = source.fov
	camera.keep_aspect = source.keep_aspect
	camera.global_basis = source.global_basis
	camera.current = true
	for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
	for label in root.find_children("*", "Label3D", true, false): label.visible = false
	var landmarks: Node = raid.get_node("DistrictLandmarkArt")
	for main in [true, false]:
		var matches: Array = landmarks.placements.filter(func(p: Dictionary) -> bool: return p.main == main)
		assert(not matches.is_empty())
		var p: Dictionary = matches[0]
		raid.player.global_position = p.at + Vector3(0, 0.1, 2.0)
		raid.player.reset_physics_interpolation()
		camera.global_position = raid.player.global_position + raid.get_node("PlayerRig/PlayerCam").follow_offset
		for frame in 5:
			_freeze()
			await process_frame
		await RenderingServer.frame_post_draw
		var name := "keep-%d-%s.png" % [n, "throne" if main else "small"]
		assert(root.get_texture().get_image().save_png(out.path_join(name)) == OK)
		records.append({"seed":n, "variant":"throne" if main else "small", "cell":str(p.cell), "marker":p.mark, "position":str(p.at), "size":str(p.size), "file":name, "camera":str(camera.global_transform), "fov":camera.fov, "nav_polygons":raid.region.navigation_mesh.get_polygon_count(), "raining":raid.raining()})
	raid.queue_free()
	await process_frame
	await process_frame
func _freeze() -> void:
	if not is_instance_valid(raid) or raid.player == null: return
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false
	for person in get_nodes_in_group("townsfolk"): person.set_process(false)
