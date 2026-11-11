extends SceneTree
## Existing free/contested street fixtures with the original words kept in both views.
var out:="C:/Users/irarm/Documents/Corvasse-review/uprising-marks-2026-11-11"
var tag:="after"
var only:=""
var seed_override:=-1
var raid:Node3D
var camera:Camera3D
var condition:=""

func _initialize()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
		if arg.begins_with("--tag="):tag=arg.trim_prefix("--tag=")
		if arg.begins_with("--only="):only=arg.trim_prefix("--only=")
		if arg.begins_with("--seed="):seed_override=int(arg.trim_prefix("--seed="))
	_run.call_deferred()

func _run()->void:
	DirAccess.make_dir_recursive_absolute(out.path_join(tag))
	var campaign:Node=root.get_node("Campaign")
	campaign.save_path="user://uprising_review_%d.json"%Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for district:StringName in [&"quays",&"tanners_row",&"bourse",&"keep"]:
		if only!="" and only!=String(district):continue
		for state in ["free","contested"]:
			condition=state
			var previous:int=campaign.hold[district]
			if state=="free":campaign.hold[district]=0
			else:campaign.contested[district]=1
			await _case(district,77 if state=="free" else 4242)
			campaign.hold[district]=previous
			campaign.contested.erase(district)
	condition="occupied"
	await _case(&"quays",4242)
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D:sound.stop()
	for music:AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false):music.stop()
	await create_timer(0.1).timeout
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	quit()

func _case(district:StringName,raid_seed:int)->void:
	if seed_override>=0:raid_seed=seed_override
	seed(raid_seed)
	root.get_node("Raid").end()
	raid=load("res://scenes/raid/raid.tscn").instantiate()
	raid.district=district
	raid.raid_seed=raid_seed
	raid.event=""
	raid.show_card=false
	if tag=="before":
		var source_path:=out.path_join("raid_world_art_before.gd.txt")
		assert(FileAccess.file_exists(source_path))
		var source:=GDScript.new()
		source.source_code=FileAccess.get_file_as_string(source_path)
		assert(source.reload()==OK)
		raid.get_node("RaidWorldArt").set_script(source)
	root.add_child(raid)
	current_scene=raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed:break
	camera=Camera3D.new()
	raid.add_child(camera)
	camera.current=true
	camera.fov=32
	var seen:=0
	for fixture:Node3D in raid.world.street.dressing:
		var subject:="banner" if String(fixture.name).contains("UprisingBanner") else ("chalk" if String(fixture.name).contains("ChalkMark") else "")
		if subject=="":continue
		seen+=1
		await _capture(fixture,subject)
		var wall:="west" if fixture.rotation.y>1.0 else ("north" if is_equal_approx(fixture.position.z,-11.55) else "house")
		print("UPRISING REVIEW ",tag," ",district," ",condition," seed=",raid_seed," ",subject," source=",fixture.position," yaw=",fixture.rotation.y," wall=",wall if subject=="chalk" else "pole")
	if condition=="occupied":
		assert(seen==0)
		var gibbet:Node3D=raid.world.street.gibbet
		if gibbet!=null:await _capture(gibbet,"occupied")
		print("UPRISING REVIEW ",tag," quays occupied: no uprising fixtures")
	else:assert(seen>0,"Actual free/contested case should contain its banner; chalk needs a suitable wall")
	raid.queue_free()
	await process_frame
	await process_frame

func _capture(fixture:Node3D,subject:String)->void:
	raid.player.global_position=fixture.to_global(Vector3(0.8,0.15,1.7))
	raid.player.reset_physics_interpolation()
	raid.player.body.visible=false
	var labels:Array=fixture.find_children("*","Label3D",true,false)
	for view in (["close","raid","back"] if subject=="banner" else ["close","raid"]):
		var centre:=Vector3(0,-0.15,0) if subject=="chalk" else Vector3(0,1.9,0)
		var close_at:=Vector3(0,0.65,4.2) if subject=="chalk" else Vector3(2,4.4,7)
		var at:=Vector3(-2,4.4,-7) if view=="back" else (close_at if view=="close" else Vector3(12,12,12))
		camera.global_position=fixture.to_global(at)
		camera.look_at(fixture.to_global(centre))
		for layer in root.find_children("*","CanvasLayer",true,false):layer.visible=false
		for label:Label3D in root.find_children("*","Label3D",true,false):label.visible=label in labels
		for frame in 8:
			_freeze()
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(tag).path_join("%s-%s-%s-%s.png"%[raid.district,condition,subject,view]))

func _freeze()->void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player")!=null:enemy.bt_player.active=false
