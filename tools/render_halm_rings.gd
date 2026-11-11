extends SceneTree
## Matched Halm hand fittings in his actual Goldsmiths' Walk officer yard.
var out := "C:/Users/irarm/Documents/Corvasse-review/round3-halm-2026-11-10"
var tag := "before"
var camera: Camera3D
var officer: Node3D
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--tag="): tag = arg.trim_prefix("--tag=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://halm_rings_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"goldsmiths_walk"
	raid.raid_seed = 4242
	raid.show_card = false
	root.add_child(raid)
	current_scene = raid
	raid.player.set_physics_process(false)
	for area in raid.find_children("*","Area3D",true,false): area.set_deferred("monitoring",false)
	while not raid.nav_ready: await process_frame
	var yard: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
	yard._spawn(&"officer",yard.officer_spawn)
	officer = yard.enemies.back()
	officer.global_position = yard.officer_spawn
	officer.get_node("Body").rotation_degrees.y = 180
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active = false
	camera = Camera3D.new()
	raid.add_child(camera)
	camera.current = true
	camera.fov = 32
	for pose in [["idle","2H_Melee_Idle",0.25],["slice","2H_Melee_Attack_Slice",0.3],["stab","2H_Melee_Attack_Stab",0.3]]:
		officer.model._tree.active = false
		officer.model._player.play(pose[1])
		officer.model._player.seek(pose[2],true)
		officer.model._player.pause()
		for frame in 3: await process_frame
		for view in ["close","raid","hands"]: await _shot(tag+"-"+pose[0]+"-"+view,view)
	raid.queue_free()
	await process_frame
	await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("HALM RINGS REVIEW RENDERED ",tag)
	quit()
func _shot(name: String,view: String) -> void:
	var at: Vector3 = officer.global_position
	if view == "hands":
		var hand: Node3D = officer.model.find_child("OfficerSignetRings",true,false)
		at = hand.global_position
		camera.global_position = at+Vector3(1.3,0.9,1.9)
		camera.look_at(at)
	else:
		camera.global_position = at+(Vector3(2.4,2.7,5.5) if view=="close" else Vector3(12,12,12))
		camera.look_at(at+Vector3(0,0.95,0) if view=="close" else at+Vector3(0,0.75,0))
	for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
	for label in root.find_children("*","Label3D",true,false): label.visible = false
	for frame in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
