extends SceneTree
## Capture the live Quays doors beside the real player at the gameplay camera angle.
const OUT := "C:/Users/irarm/Documents/Corvasse-review/quays-door-scale"
var raid: Node3D
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://quays_door_scale_review.json"
	campaign.new_campaign()
	root.get_node("Raid").end()
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"quays"
	raid.stage = 3
	raid.raid_seed = 4243
	raid.show_card = false
	raid.event = ""
	root.add_child(raid)
	current_scene = raid
	for frame in 1200:
		_freeze()
		await process_frame
		if raid.nav_ready and raid.has_node("QuaysDoorsArt") and raid.has_node("QuaysCellsArt"): break
	assert(raid.nav_ready and raid.has_node("QuaysDoorsArt"))
	for layer in raid.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
		layer.process_mode = Node.PROCESS_MODE_DISABLED
	var doors: Node3D = raid.get_node("QuaysDoorsArt")
	doors.set_process(false)
	var source_camera: Camera3D = raid.get_node("PlayerRig/Camera3D")
	var camera := Camera3D.new()
	raid.add_child(camera)
	camera.fov = source_camera.fov
	camera.keep_aspect = source_camera.keep_aspect
	camera.global_basis = source_camera.global_basis
	camera.current = true
	for i in doors.doors.size():
		var record: Dictionary = doors.doors[i]
		var hinge: Node3D = record.hinge
		var mount: Node3D = hinge.get_parent()
		var target: Vector3 = mount.global_position + mount.global_basis.z * 1.2
		raid.player.global_position = target
		raid.player.reset_physics_interpolation()
		camera.global_position = target + raid.get_node("PlayerRig/PlayerCam").follow_offset
		for frame in 4:
			_freeze()
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(OUT.path_join("door-%02d.png" % i))
		print("DOOR ",i," at=",mount.global_position," entry=",record.entry)
	print("DOOR SCALE REVIEW COMPLETED count=",doors.doors.size())
	raid.queue_free()
	await process_frame
	quit()
func _freeze() -> void:
	raid.player.set_physics_process(false)
	for actor in raid.get_node("Enemies").get_children():
		actor.set_physics_process(false)
		if actor.get("bt_player") != null: actor.bt_player.active = false
