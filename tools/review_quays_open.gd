extends SceneTree
const OUT := "C:/Users/irarm/Documents/Corvasse-review/quays-open"
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.get_node("Campaign").save_path = "user://quays_open_review.json"
	root.get_node("Campaign").new_campaign()
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"quays"
	raid.stage = 1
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
		if raid.nav_ready and raid.has_node("QuaysCellsArt") and raid.get_node("RaidWorldArt").dressed: break
	assert(raid.nav_ready and raid.has_node("QuaysCellsArt"))
	for batch: MultiMeshInstance3D in raid.get_node("Backdrop").find_children("*", "MultiMeshInstance3D", true, false):
		print("BACKDROP ", batch.name, " instances=", batch.multimesh.instance_count, " bounds=", batch.multimesh.mesh.get_aabb(), " first=", batch.multimesh.get_instance_transform(0))
	var suffix := OS.get_environment("QUAYS_REVIEW_SUFFIX")
	for view in [{"name":"rope", "at":Vector3(0,0,0)}, {"name":"market", "at":Vector3(48,0,24)}, {"name":"wharf", "at":Vector3(24,0,72)}]:
		raid.player.global_position = view.at
		for frame in 120: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT.path_join(view.name + "-" + suffix + ".png"))
		print("CAPTURE ", view.name, " camera=", root.get_camera_3d().global_transform)
	# Same live camera, with only the skyline caps hidden for the matched pair.
	var roofs := raid.get_node("QuaysCellsArt").find_children("BackdropRoofs*", "MultiMeshInstance3D", true, false)
	for view in [{"name":"north-edge", "at":Vector3(0,0,-9)}, {"name":"lane-edge", "at":Vector3(24,0,-9)}]:
		raid.player.global_position = view.at
		for frame in 180: await process_frame
		for roof in roofs: roof.visible = false
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT.path_join(view.name + "-before.png"))
		for roof in roofs: roof.visible = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT.path_join(view.name + "-after.png"))
		print("MATCHED ", view.name, " camera=", root.get_camera_3d().global_transform)
	raid.queue_free()
	await process_frame
	await process_frame
	quit()
