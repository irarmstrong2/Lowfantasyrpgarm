extends SceneTree
## Real street fixtures with the target's own heading retained in matching raid views.
var out := "user://street_fixture_review"
var tag := "after"
var district: StringName = &"quays"
var raid_seed := 4242
var baseline_source := ""
var subject := "edict"
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
		if arg.begins_with("--tag="):tag=arg.trim_prefix("--tag=")
		if arg.begins_with("--district="):district=StringName(arg.trim_prefix("--district="))
		if arg.begins_with("--seed="):raid_seed=int(arg.trim_prefix("--seed="))
		if arg.begins_with("--baseline-source="):baseline_source=arg.trim_prefix("--baseline-source=")
		if arg.begins_with("--subject="):subject=arg.trim_prefix("--subject=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var campaign:Node=root.get_node("Campaign")
	campaign.save_path="user://street_fixture_review_%d.json"%Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	root.get_node("Raid").end()
	var raid:Node3D=load("res://scenes/raid/raid.tscn").instantiate()
	raid.district=district
	raid.raid_seed=raid_seed
	raid.event="?" if subject=="cart" else ""
	raid.show_card=false
	# A captured pre-edit source permits corrected framing of the actual old art, never a hidden-art imitation.
	if baseline_source!="":
		var original:=GDScript.new()
		original.source_code=FileAccess.get_file_as_string(baseline_source)
		assert(original.reload()==OK,"The captured pre-edit art source must parse")
		raid.get_node("RaidWorldArt").set_script(original)
	root.add_child(raid)
	current_scene=raid
	for frame in 900:
		_freeze(raid)
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed:break
	var camera:=Camera3D.new()
	raid.add_child(camera)
	camera.current=true
	camera.fov=32
	var count:=0
	for thing:Node3D in raid.world.get("street",{}).get("dressing",[]):
		if not String(thing.name).contains("BurnedCart" if subject=="cart" else "EdictBoard"):continue
		count+=1
		var heading:Label3D=null if subject=="cart" else thing.find_children("*","Label3D",true,false)[0]
		raid.player.global_position=thing.to_global(Vector3(0.8,0.15,1.7))
		raid.player.reset_physics_interpolation()
		raid.player.body.visible=false
		for view in ["close","raid"]:
			var close_at:=Vector3(4,4.8,5) if subject=="cart" else Vector3(0,4.4,4.4)
			camera.global_position=thing.to_global(close_at if view=="close" else Vector3(12,12,12))
			camera.look_at(thing.to_global(Vector3(0,0.8,0.25) if subject=="cart" else Vector3(0,1.0,0)))
			for layer in root.find_children("*","CanvasLayer",true,false):layer.visible=false
			for ui in root.find_children("*","Control",true,false):ui.visible=false
			for label:Label3D in root.find_children("*","Label3D",true,false):label.visible=label==heading
			if subject=="cart":
				# Give the actual GPU smoke a full lifetime after the camera reaches the fixture.
				var warm_until:=Time.get_ticks_msec()+3300
				while Time.get_ticks_msec()<warm_until:
					_freeze(raid)
					await process_frame
			for frame in 32 if subject=="cart" else 8:
				_freeze(raid)
				await process_frame
			for label:Label3D in root.find_children("*","Label3D",true,false):label.visible=label==heading
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s-%s-%s-%d-%s.png"%[tag,district,subject,count,view]))
		print("STREET FIXTURE ",district," seed ",raid_seed," #",count,": ",heading.text if heading else thing.name," event=",raid.events.kind)
	raid.queue_free()
	await process_frame
	for sound:AudioStreamPlayer3D in root.get_node("Sfx").get_children():sound.stop()
	for music:AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false):music.stop()
	await create_timer(0.1).timeout
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("STREET FIXTURE REVIEW RENDERED: ",count," ",subject)
	quit(0 if count>0 else 1)
func _freeze(raid:Node3D)->void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active=false
