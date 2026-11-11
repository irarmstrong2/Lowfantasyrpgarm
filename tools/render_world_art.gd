extends SceneTree
## Real generated raid objects, including the existing cut/free/smash interactions.
var out := "user://world_art_review"
var prefix := "after"
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--prefix="): prefix = arg.trim_prefix("--prefix=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://world_art_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for event in ["bell","prisoner"]:
		root.get_node("Raid").end()
		var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = &"quays"
		raid.raid_seed = 4242
		raid.event = event
		raid.show_card = false
		for child in raid.get_children():
			if child.get_script() and child.get_script().resource_path.ends_with("raid_world_art.gd"):
				child.free()
		root.add_child(raid)
		current_scene = raid
		raid.player.set_physics_process(false)
		raid.player.body.visible = false # Keep the normal nearby player's interaction light.
		for area in raid.find_children("*","Area3D",true,false): area.set_deferred("monitoring",false)
		while not raid.nav_ready: await process_frame
		for enemy in raid.get_node("Enemies").get_children():
			enemy.set_physics_process(false)
			enemy.bt_player.active = false
		if prefix != "before":
			var art: Node3D = load("res://scripts/fx/raid_world_art.gd").new()
			raid.add_child(art)
			while not art.dressed: await process_frame
		var camera := Camera3D.new()
		raid.add_child(camera)
		camera.current = true
		camera.fov = 32
		if event == "bell":
			for key in ["board","satchel"]:
				await _object(raid,camera,raid.world[key],key,0.95 if key=="board" else 0.40)
			var crate: Node3D = raid.world.crates[0]
			await _object(raid,camera,crate,"crate-intact",0.45)
			crate.interact(raid.player)
			await process_frame
			await _object(raid,camera,crate,"crate-broken",0.45)
		await _object(raid,camera,raid.events.thing,event+"-intact",1.25 if event=="bell" else 0.90)
		raid.events.thing.interact(raid.player)
		await process_frame
		await process_frame
		await _object(raid,camera,raid.events.thing,event+"-released",1.25 if event=="bell" else 0.90)
		raid.queue_free()
		await process_frame
		await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("WORLD ART REVIEW RENDERED " + out)
	quit()
func _object(raid: Node3D, camera: Camera3D, object: Node3D, label: String, height: float) -> void:
	var at := object.global_position
	raid.player.global_position = at+Vector3(0.8,0.15,1.7)
	for view in ["close","raid"]:
		var close_offset := Vector3(3.2,3.8,5.3) if label.begins_with("bell") else Vector3(2.5,3.0,4.2)
		camera.global_position = at+(close_offset if view=="close" else Vector3(12,12,12))
		camera.look_at(at+Vector3(0,height,0))
		for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
		for ui in root.find_children("*","Control",true,false): ui.visible = false
		for label3d in root.find_children("*","Label3D",true,false): label3d.visible = false
		for frame in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(prefix+"-"+label+"-"+view+".png"))
