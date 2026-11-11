extends SceneTree
## Matched real-raid views of the starting shield and its existing guard/roll poses.
var out := "user://shield_only_review"
var tag := "before"
var camera: Camera3D
var player: Node3D
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--tag="): tag = arg.trim_prefix("--tag=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://shield_only_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"quays"
	raid.raid_seed = 4242
	raid.show_card = false
	root.add_child(raid)
	current_scene = raid
	player = raid.player
	player.set_physics_process(false)
	player.body.rotation_degrees.y = 180
	for area in raid.find_children("*","Area3D",true,false): area.set_deferred("monitoring",false)
	while not raid.nav_ready: await process_frame
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active = false
	camera = Camera3D.new()
	raid.add_child(camera)
	camera.current = true
	camera.fov = 32
	for pose in [["idle","Idle",0.25],["guard","Blocking",0.3],["roll","Dodge_Forward",0.30]]:
		_pose(pose[1],pose[2])
		for view in ["close","raid"]: await _shot(tag+"-"+pose[0]+"-"+view,view)
	_pose("Blocking",0.3)
	player.model._overlay.albedo_color = Color(1,0.12,0.05,0.3)
	await _shot(tag+"-flash-close","close")
	player.model._overlay.albedo_color.a = 0
	load("res://scripts/fx/brenner_trophies.gd").dress(player.model,[&"tanners_row",&"candle_lane",&"lindenhall"])
	await _shot(tag+"-trophies-close","close")
	if tag=="after":
		var items: Node = root.get_node("Items")
		for armor: StringName in [&"jack",&"leathers"]:
			for tier in 4:
				items.wearing("brenner").armour = ItemData.gear(armor,tier)
				items.changed.emit()
				await process_frame
				_pose("Blocking",0.3)
				await _shot("after-%s-%d-close" % [armor,tier],"close")
	raid.queue_free()
	await process_frame
	await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("SHIELD ONLY REVIEW RENDERED ",tag)
	quit()
func _pose(clip: String,time: float) -> void:
	player.model._tree.active = false
	player.model._player.play(clip)
	player.model._player.seek(time,true)
	player.model._player.pause()
func _shot(name: String,view: String) -> void:
	var at: Vector3 = player.global_position
	camera.global_position = at+(Vector3(3.2,2.3,4.8) if view=="close" else Vector3(12,12,12))
	camera.look_at(at+Vector3(0,0.85,0) if view=="close" else at)
	for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
	for label in root.find_children("*","Label3D",true,false): label.visible = false
	for frame in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
