extends SceneTree
## Matched real raids: hold the surface node outside the tree until the baseline is captured.
## No scene/source toggles; the same baked level, sky, fixtures and raid camera frame both shots.
const GRIM := preload("res://scripts/fx/grim_surfaces.gd")
const ROOMS := {
	&"goldsmiths_walk": &"goldsmiths_row",
	&"bourse": &"bourse_floor",
	&"lindenhall": &"lindenhall_garden",
	&"outer_ward": &"ward_wallwalk",
	&"treasury": &"treasury_vault",
	&"keep": &"keep_hall",
}
var out := "C:/Users/irarm/Documents/Corvasse-review/upper-surfaces"
var raid: Node3D
var evidence: Array[Dictionary] = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()

func _run() -> void:
	assert(DirAccess.make_dir_recursive_absolute(out) == OK)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://upper_surfaces_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for district: StringName in ROOMS:
		await _district(district)
	GRIM.set_rain(0.0)
	var file := FileAccess.open(out.path_join("evidence.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(evidence, "\t"))
	file.close()
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for music: AudioStreamPlayer in root.get_node("Music").find_children("*", "AudioStreamPlayer", true, false): music.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("UPPER SURFACE REVIEW PASSED: six matched raid-camera pairs; unchanged collision, navigation, layout, props and geometry")
	quit()

func _district(district: StringName) -> void:
	root.get_node("Raid").end()
	# Select a deterministic genuine generated layout containing the district's native room.
	var chosen_seed := 4243
	while not RaidGenerator.generate(chosen_seed, district).cells.any(func(cell: Dictionary) -> bool: return cell.template == ROOMS[district]):
		chosen_seed += 1
		assert(chosen_seed < 4343, "Native room must be available")
	seed(chosen_seed)
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = chosen_seed
	raid.stage = 3
	raid.event = ""
	raid.show_card = false
	var dressing: Node = raid.get_node("DistrictSurfaces")
	dressing.owner = null
	raid.remove_child(dressing)
	root.add_child(raid)
	current_scene = raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 3: break
	assert(raid.nav_ready and raid.region.navigation_mesh.get_polygon_count() > 0)
	var found := false
	var target := Vector3.ZERO
	for cell: Dictionary in raid.layout.cells:
		if cell.template == ROOMS[district]:
			target = RaidGenerator.cell_center(cell.pos)
			found = true
			break
	assert(found, "Capture must use the real native district room")
	# Actual raid exploration lens, angle and distance from scenes/player_rig.tscn.
	var camera := Camera3D.new()
	camera.name = "SurfaceReviewCamera"
	raid.add_child(camera)
	camera.fov = 32.0
	camera.current = true
	# The fountain sits near the middle; other rooms frame the working furniture to the west.
	if district != &"lindenhall": target += Vector3(-3.0, 0.0, -1.5)
	raid.player.global_position = target + Vector3(0, 0.1, 3.0)
	raid.player.reset_physics_interpolation()
	for frame in 5:
		_freeze()
		await process_frame
	# Pause gameplay, weather, particles and animation between shots; rendering stays active.
	raid.process_mode = Node.PROCESS_MODE_DISABLED
	var original := _snapshot()
	var baseline_hash := ""
	for tag in ["before", "after"]:
		if tag == "after":
			raid.add_child(dressing)
			await process_frame
			await process_frame
			assert(not dressing._materials.is_empty())
			var changed := _snapshot()
			assert(original == changed, "Surface art must preserve all collision, nav, kit and prop placements")
		for wet in [false, true]:
			GRIM.set_rain(1.0 if wet else 0.0)
			if tag == "after": dressing._process(0.0)
			camera.global_position = target + Vector3(12, 12, 12)
			camera.look_at(target)
			var name := "%s-%s%s.png" % [district, tag, "-wet" if wet else ""]
			var capture_hash: String = await _shot(name)
			if not wet:
				if tag == "before": baseline_hash = capture_hash
				else: assert(capture_hash != baseline_hash, "The new treatment must affect visible pixels")
		GRIM.set_rain(0.0)
		if tag == "after": dressing._process(0.0)
		camera.global_position = target + Vector3(6, 5, 7)
		camera.look_at(target + Vector3(0, 0.5, 0))
		await _shot("%s-%s-close.png" % [district, tag])
	evidence.append({"district": String(district), "seed": chosen_seed, "template": String(ROOMS[district]),
		"raid_camera_fov": 32, "raid_camera_offset": "12,12,12", "target": str(target),
		"nav_polygons": raid.region.navigation_mesh.get_polygon_count(), "work_sites": dressing._work_sites.size(),
		"preserved": ["collision shapes/resources/transforms", "baked nav resource/polygons/vertices", "nav sources", "layout", "all existing prop nodes/transforms", "mesh vertices/normals/UVs/indices", "kit instance transforms/counts"],
		"before": String(district) + "-before.png", "after": String(district) + "-after.png"})
	print("UPPER SURFACE CAPTURE PASSED ", district, " seed=", chosen_seed, " template=", ROOMS[district], " nav_polygons=", raid.region.navigation_mesh.get_polygon_count())
	raid.queue_free()
	await process_frame
	await process_frame

func _snapshot() -> Array:
	var result: Array = [raid.layout.duplicate(true), raid.region.navigation_mesh, get_nodes_in_group("nav_source").duplicate()]
	var nav: NavigationMesh = raid.region.navigation_mesh
	result.append(nav.vertices)
	for i in nav.get_polygon_count(): result.append(nav.get_polygon(i))
	for node in raid.find_children("*", "", true, false):
		if node.name in ["DistrictSurfaces", "SurfaceReviewCamera"]: continue
		result.append([node, node.transform] if node is Node3D else [node])
		if node is CollisionShape3D: result.append([node.shape, node.shape.get_debug_mesh().get_faces(), node.disabled])
		if node is MultiMeshInstance3D and node.multimesh:
			result.append([node.multimesh.buffer, node.multimesh.instance_count])
			for surface in node.multimesh.mesh.get_surface_count(): result.append(node.multimesh.mesh.surface_get_arrays(surface))
	return result

func _shot(filename: String) -> String:
	for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
	for control in root.find_children("*", "Control", true, false): control.visible = false
	for label in root.find_children("*", "Label3D", true, false): label.visible = false
	for frame in 6: await process_frame
	await RenderingServer.frame_post_draw
	var capture := root.get_texture().get_image()
	assert(capture.save_png(out.path_join(filename)) == OK)
	return capture.get_data().hex_encode().sha256_text()

func _freeze() -> void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false
	for person in get_nodes_in_group("townsfolk"): person.set_process(false)
