extends SceneTree
## Matched views of real street fixtures, retaining the original figure, sway and label.
var out := "C:/Users/irarm/Documents/Corvasse-review/gibbet-2026-11-11"
var tag := "after"
var only := ""
var raid_seed := 4242
func _initialize()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
		if arg.begins_with("--tag="):tag=arg.trim_prefix("--tag=")
		if arg.begins_with("--only="):only=arg.trim_prefix("--only=")
		if arg.begins_with("--seed="):raid_seed=int(arg.trim_prefix("--seed="))
	_run.call_deferred()
func _run()->void:
	DirAccess.make_dir_recursive_absolute(out.path_join(tag))
	var campaign:Node=root.get_node("Campaign")
	campaign.save_path="user://gibbet_review_%d.json"%Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for district in [&"quays",&"shambles",&"goldsmiths_walk",&"outer_ward"]:
		if only!="" and only!=district:continue
		await _capture(district)
	for sound:AudioStreamPlayer3D in root.get_node("Sfx").get_children():sound.stop()
	for music:AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false):music.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("GIBBET REVIEW COMPLETE ",tag)
	quit()
func _capture(district:StringName)->void:
	root.get_node("Raid").end()
	var raid:Node3D=load("res://scenes/raid/raid.tscn").instantiate()
	raid.district=district
	raid.raid_seed=raid_seed
	raid.event=""
	raid.show_card=false
	if tag=="before":
		var baseline:=GDScript.new()
		baseline.source_code=FileAccess.get_file_as_string(out.path_join("raid_world_art_before.gd.txt"))
		assert(baseline.reload()==OK,"Saved original hook must parse")
		raid.get_node("RaidWorldArt").set_script(baseline)
	root.add_child(raid)
	current_scene=raid
	for frame in 900:
		_freeze(raid)
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed:break
	var gibbet:Node3D=raid.world.street.gibbet
	assert(gibbet!=null,"Real occupied district supplies the fixture")
	var pivot:Node3D=gibbet.get_node("Hanged")
	var label:Label3D=gibbet.find_children("*","Label3D",true,false)[0]
	var camera:=Camera3D.new()
	raid.add_child(camera)
	camera.current=true
	camera.fov=32
	raid.player.global_position=gibbet.to_global(Vector3(0,0.15,2.2))
	raid.player.reset_physics_interpolation()
	raid.player.body.visible=false
	for layer in root.find_children("*","CanvasLayer",true,false):layer.visible=false
	for control in root.find_children("*","Control",true,false):control.visible=false
	for words:Label3D in root.find_children("*","Label3D",true,false):words.visible=words==label
	for side in [1.0,-1.0]:
		# Wait for the gameplay-owned tween; never replace or seek its animation.
		var deadline:=Time.get_ticks_msec()+15000
		while absf(pivot.rotation.y-side*0.35)>0.001 and Time.get_ticks_msec()<deadline:
			_freeze(raid)
			await process_frame
		assert(absf(pivot.rotation.y-side*0.35)<0.002,"Sway reached the actual extremum")
		paused=true
		for view in ["close","raid","neck","back"]:
			var target:=gibbet.to_global(Vector3(0.2,1.85,0.10))
			var offset:=Vector3(3.6,3.6,6.6)
			if view=="raid":offset=Vector3(12,12,12)
			if view=="neck":
				target=pivot.to_global(Vector3(0.05,-0.85,0.22))
				offset=Vector3(2.8,2.8,3.8)
			if view=="back":
				target=pivot.to_global(Vector3(0.05,-0.85,0.22))
				offset=Vector3(2.8,2.1,-3.2)
			camera.global_position=gibbet.to_global(offset)
			camera.look_at(target)
			for frame in 5:
				for words:Label3D in root.find_children("*","Label3D",true,false):words.visible=words==label
				await process_frame
			await RenderingServer.frame_post_draw
			var filename:="%s-%s-%s.png"%[district,"right" if side>0 else "left",view]
			root.get_texture().get_image().save_png(out.path_join(tag).path_join(filename))
		paused=false
		print("GIBBET REVIEW ",district," seed=",raid_seed," yaw=",pivot.rotation.y," label=",label.text)
	raid.queue_free()
	await process_frame
	await process_frame
func _freeze(raid:Node3D)->void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active=false
