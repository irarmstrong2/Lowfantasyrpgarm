extends SceneTree
## Integrated enemy scenes under their own district lighting, beside the current player.
var out := "user://new_enemy_raids"
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://new_enemy_raids_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for entry in [["duellist",&"lindenhall"],["warden",&"quays"],["tallow_lad",&"candle_lane"],["pavisier",&"outer_ward"]]:
		root.get_node("Raid").end()
		var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = entry[1]
		raid.raid_seed = 4242
		raid.show_card = false
		raid.objective = &"target"
		raid.event = ""
		root.add_child(raid)
		current_scene = raid
		raid.player.set_physics_process(false)
		for area in raid.find_children("*","Area3D",true,false): area.set_deferred("monitoring",false)
		while not raid.nav_ready: await process_frame
		var section: Node3D = raid.sections.filter(func(s:Node3D)->bool:return s.kind=="objective")[0]
		var at: Vector3 = section.special_spot
		for enemy in raid.get_node("Enemies").get_children():
			enemy.visible = false
			enemy.set_physics_process(false)
			enemy.bt_player.active = false
		var actor: Node3D = load("res://scenes/enemies/%s.tscn" % entry[0]).instantiate()
		raid.get_node("Enemies").add_child(actor)
		actor.global_position = at
		actor.body.rotation_degrees.y = 180
		actor.set_physics_process(false)
		actor.bt_player.active = false
		actor.reset_physics_interpolation()
		raid.player.global_position = at+Vector3(-2.0,0,0)
		raid.player.body.rotation_degrees.y = 180
		raid.player.reset_physics_interpolation()
		var camera := Camera3D.new()
		raid.add_child(camera)
		camera.current = true
		camera.fov = 32
		for view in ["close","raid"]:
			camera.global_position = at+(Vector3(4,3.2,6) if view=="close" else Vector3(12,12,12))
			camera.look_at(at+Vector3(-0.6,0.9,0))
			for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
			for label in root.find_children("*","Label3D",true,false): label.visible = false
			for control in root.find_children("*","Control",true,false): control.visible = false
			for frame in 24: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s-%s.png" % [entry[0],view]))
		raid.queue_free()
		await process_frame
		await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("NEW ENEMY RAID VIEWS RENDERED "+out)
	quit()
