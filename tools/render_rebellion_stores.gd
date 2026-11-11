extends SceneTree
## Matched views of the real stores and their original interaction callbacks.
var out := "C:/Users/irarm/Documents/Corvasse-review/stores-2026-11-11"
var tag := "after"
var only := ""
var raid: Node3D
var camera: Camera3D

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out=arg.trim_prefix("--out=")
		if arg.begins_with("--tag="): tag=arg.trim_prefix("--tag=")
		if arg.begins_with("--only="): only=arg.trim_prefix("--only=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out.path_join(tag))
	var campaign: Node=root.get_node("Campaign")
	campaign.save_path="user://stores_render_%d.json"%Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for entry in [[&"bourse",2],[&"shambles",1],[&"lindenhall",2]]:
		if only!="" and only!=String(entry[0]): continue
		seed(4242)
		root.get_node("Raid").end()
		raid=load("res://scenes/raid/raid.tscn").instantiate()
		raid.district=entry[0]
		raid.stage=entry[1]
		raid.raid_seed=4242
		raid.event=""
		raid.show_card=false
		if tag=="before":
			var source_path:=out.path_join("raid_world_art_before.gd.txt")
			assert(FileAccess.file_exists(source_path),"Before requires the saved original art hook")
			var source:=GDScript.new()
			source.source_code=FileAccess.get_file_as_string(source_path)
			assert(source.reload()==OK)
			raid.get_node("RaidWorldArt").set_script(source)
		root.add_child(raid)
		current_scene=raid
		for frame in 900:
			_freeze()
			await process_frame
			if raid.nav_ready and raid.get_node("RaidWorldArt").dressed: break
		var job: Node=raid.rebel_job
		assert(job!=null and job.get_script().resource_path.ends_with("/bread_job.gd"))
		raid.player.global_position=job.stores[0].global_position+Vector3(0,0,3)
		raid.player.reset_physics_interpolation()
		raid.player.body.visible=false
		camera=Camera3D.new()
		raid.add_child(camera)
		camera.current=true
		camera.fov=32
		await _idle(0.15)
		await _capture("closed",job)
		job.stores[0].interact(raid.player)
		await _idle(0.15)
		await _capture("first-open",job)
		for store: Node3D in job.stores:
			if store.can_interact(): store.interact(raid.player)
		await _idle(0.15)
		await _capture("all-open",job)
		print("STORES REVIEW ",tag," ",raid.district," opened=",job.opened," wave_enemies=",job.section.living_count())
		raid.queue_free()
		await process_frame
		await process_frame
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for sound in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false): sound.stop()
	await create_timer(0.1).timeout
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	quit()

func _capture(state: String,job:Node) -> void:
	paused=true
	for view in ["close","raid"]:
		var centre:Vector3=job.stores[0].global_position+Vector3(0,0.48,0.18)
		camera.global_position=centre+(Vector3(2.8,2.5,4.5) if view=="close" else Vector3(12,12,12))
		camera.look_at(centre)
		for layer in root.find_children("*","CanvasLayer",true,false):layer.visible=false
		for label in root.find_children("*","Label3D",true,false):label.visible=false
		for frame in 5:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(tag).path_join("%s-%s-%s.png"%[raid.district,state,view]))
	paused=false

func _idle(seconds: float) -> void:
	var until:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<until:
		_freeze()
		await process_frame

func _freeze() -> void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player")!=null: enemy.bt_player.active=false
