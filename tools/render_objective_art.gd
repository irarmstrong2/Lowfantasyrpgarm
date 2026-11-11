extends SceneTree
## Actual generated raid scenes, existing objective interactions and raid-camera framing.
var out := "user://objective_review"
var pass_name := "after"
var only := ""
var subject := ""
var art_script: Script
var raid: Node3D
var camera: Camera3D
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out=arg.trim_prefix("--out=")
		if arg.begins_with("--pass="): pass_name=arg.trim_prefix("--pass=")
		if arg.begins_with("--district="): only=arg.trim_prefix("--district=")
		if arg.begins_with("--subject="): subject=arg.trim_prefix("--subject=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	art_script=load("res://scripts/fx/raid_objective_art.gd")
	var campaign: Node=root.get_node("Campaign")
	campaign.save_path="user://objective_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	var districts=[&"quays",&"saltmarket",&"tanners_row",&"shambles",&"weavers_steps",&"candle_lane",&"goldsmiths_walk",&"bourse",&"lindenhall",&"outer_ward",&"treasury",&"keep"]
	for district: StringName in districts:
		if subject!="" and subject!="supply":continue
		if only!="" and String(district)!=only: continue
		if pass_name=="before" and district!=&"quays": continue
		await _make_raid(district,&"depot")
		var depot: Node3D=raid.depots[1]
		if pass_name=="before":
			depot.get_node("DistrictSupplyArt").visible=false
			for name in ["Crates","Barrel","Box"]: depot.get_node(name).visible=true
		var at:=depot.global_position
		raid.player.global_position=at+Vector3(-2,0,1.5)
		raid.player.reset_physics_interpolation()
		await _views(at,"supply-"+String(district))
		if district==&"quays" and pass_name=="after":
			depot.interact(raid.player)
			for frame in 24: await process_frame
			await _shot("supply-quays-burning")
		await _clear()
	for district: StringName in [&"quays",&"tanners_row",&"weavers_steps",&"goldsmiths_walk",&"bourse",&"treasury"]:
		if subject!="" and subject!="dispatch":continue
		if only!="" and String(district)!=only: continue
		if pass_name=="before" and district!=&"quays": continue
		await _make_raid(district,&"dispatches")
		var chest: Node3D=raid.dispatch_job.chest
		chest.visible=true
		if pass_name=="before":
			chest.get_node("Chest/DistrictDispatchArt").visible=false
			chest.get_node("Chest").find_child("ClosedLidFittings",true,false).visible=false
		var at:=chest.global_position
		raid.player.global_position=at+Vector3(-1.6,0,1.1)
		raid.player.reset_physics_interpolation()
		await _views(at,"dispatch-"+String(district)+"-sealed")
		if pass_name=="after":
			chest.interact(raid.player)
			for frame in 45:
				_freeze()
				await process_frame
			await _views(at,"dispatch-"+String(district)+"-opened")
		await _clear()
	if (subject=="" or subject=="lieutenant") and (only=="" or only=="lieutenant"):
		await _make_raid(&"saltmarket",&"target")
		var section: Node3D=raid.sections.filter(func(s:Node3D)->bool:return s.kind=="objective")[0]
		var at:Vector3=section.special_spot
		section._spawn(&"lieutenant",at)
		var lieutenant:Node3D=raid.get_node("Enemies").get_children().back()
		lieutenant.global_position=at
		lieutenant.get_node("Body").rotation_degrees.y=155
		for frame in 8: await process_frame
		_freeze()
		if pass_name=="before":
			lieutenant.model._instance.find_child("LieutenantMantle",true,false).visible=false
			lieutenant.model._instance.find_child("LieutenantHelm",true,false).visible=false
		raid.player.global_position=at+Vector3(-2,0,0)
		raid.player.reset_physics_interpolation()
		await _views(at,"lieutenant")
		await _clear()
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("OBJECTIVE ART REVIEW RENDERED "+out)
	quit()

func _make_raid(district:StringName,objective:StringName)->void:
	root.get_node("Raid").end()
	raid=load("res://scenes/raid/raid.tscn").instantiate()
	raid.district=district
	raid.raid_seed=4242
	raid.objective=objective
	raid.show_card=false
	raid.event=""
	root.add_child(raid)
	current_scene=raid
	var art:Node=raid.get_node_or_null("RaidObjectiveArt")
	if art==null:
		art=art_script.new()
		art.name="RaidObjectiveArt"
		raid.add_child(art)
	for frame in 600:
		_freeze()
		await process_frame
		if raid.nav_ready and art.dressed:break
	camera=Camera3D.new()
	raid.add_child(camera)
	camera.current=true
	camera.fov=32
	for area in raid.find_children("*","Area3D",true,false):area.set_deferred("monitoring",false)

func _freeze()->void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active=false

func _views(at:Vector3,name:String)->void:
	camera.global_position=at+Vector3(4,4.2,5)
	camera.look_at(at+Vector3(0,0.70,0))
	await _shot(name+"-close")
	camera.global_position=at+Vector3(12,12,12)
	camera.look_at(at+Vector3(0,0.35,0))
	await _shot(name+"-raid")

func _shot(name:String)->void:
	for layer in root.find_children("*","CanvasLayer",true,false):layer.visible=false
	for ui in root.find_children("*","Control",true,false):ui.visible=false
	for label in root.find_children("*","Label3D",true,false):label.visible=false
	for frame in 6:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(pass_name+"-"+name+".png"))

func _clear()->void:
	raid.queue_free()
	await process_frame
	await process_frame
