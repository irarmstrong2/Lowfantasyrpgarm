extends SceneTree
## The real Saltmarket gallows, including its original hang, cut and walk-off transitions.
var out := "user://gallows_review"
var tag := "after"
var baseline_source := ""
var raid: Node3D
var camera: Camera3D
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out=arg.trim_prefix("--out=")
		if arg.begins_with("--tag="): tag=arg.trim_prefix("--tag=")
		if arg.begins_with("--baseline-source="): baseline_source=arg.trim_prefix("--baseline-source=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var campaign: Node=root.get_node("Campaign")
	campaign.save_path="user://gallows_render_%d.json"%Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	root.get_node("Raid").end()
	raid=load("res://scenes/raid/raid.tscn").instantiate()
	raid.district=&"saltmarket"
	raid.stage=2
	raid.raid_seed=77
	raid.event=""
	raid.show_card=false
	if baseline_source!="":
		var original:=GDScript.new()
		original.source_code=FileAccess.get_file_as_string(baseline_source)
		assert(original.reload()==OK)
		raid.get_node("RaidWorldArt").set_script(original)
	root.add_child(raid)
	current_scene=raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed:break
	var job:Node=raid.rebel_job
	assert(job!=null and job.condemned.size()==3)
	job.set_process(false)
	raid.player.global_position=job.scaffold.to_global(Vector3(0,0,4))
	raid.player.reset_physics_interpolation()
	raid.player.body.visible=false
	camera=Camera3D.new()
	raid.add_child(camera)
	camera.current=true
	camera.fov=32
	await _idle(0.25)
	await _capture("waiting",job.scaffold)
	job.hang(0)
	await _idle(0.5)
	await _capture("hanged",job.scaffold)
	await _detail("hanged-contact",job.scaffold,Vector3(4,2.2,5),Vector3(-0.9,1.2,0))
	job.condemned[1].cut.interact(raid.player)
	await _idle(0.12)
	await _capture("cut",job.scaffold)
	await _idle(0.95)
	await _capture("walking",job.scaffold)
	await _detail("walking-figure",job.condemned[1].node,Vector3(3,2.2,4),Vector3(0,0.9,0))
	print("GALLOWS REVIEW ",tag," hanged=",job.hanged()," saved=",job.saved())
	raid.queue_free()
	await process_frame
	await process_frame
	for sound:AudioStreamPlayer3D in root.get_node("Sfx").get_children():sound.stop()
	for music:AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false):music.stop()
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	quit()
func _capture(state:String,fixture:Node3D)->void:
	paused=true
	for view in ["close","raid"]:
		camera.global_position=fixture.to_global(Vector3(5,4.5,7) if view=="close" else Vector3(12,12,12))
		camera.look_at(fixture.to_global(Vector3(0,1.8,0)))
		for layer in root.find_children("*","CanvasLayer",true,false):layer.visible=false
		for label in root.find_children("*","Label3D",true,false):label.visible=false
		for frame in 5:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s-%s-%s.png"%[tag,state,view]))
	paused=false
func _detail(label:String,fixture:Node3D,from:Vector3,target:Vector3)->void:
	paused=true
	camera.global_position=fixture.to_global(from)
	camera.look_at(fixture.to_global(target))
	for frame in 5:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("%s-%s.png"%[tag,label]))
	paused=false
func _idle(seconds:float)->void:
	var until:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<until:
		_freeze()
		await process_frame
func _freeze()->void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active=false
