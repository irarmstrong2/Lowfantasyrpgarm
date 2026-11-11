extends SceneTree
## Actual chained-prisoner interaction under the existing Quays light and raid camera.
var out := "user://prisoner_release_review"
var baseline := false
var district: StringName = &"quays"
var tag := "after"
var baseline_source := ""
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg == "--before": baseline = true
		if arg.begins_with("--district="): district = StringName(arg.trim_prefix("--district="))
		if arg.begins_with("--tag="): tag = arg.trim_prefix("--tag=")
		if arg.begins_with("--baseline-source="): baseline_source = arg.trim_prefix("--baseline-source=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var release_art: Script = load("res://scripts/fx/prisoner_release_art.gd")
	release_art.enabled = not baseline
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://prisoner_release_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = 4242
	raid.event = "prisoner"
	raid.show_card = false
	if baseline_source != "":
		var original := GDScript.new()
		original.source_code = FileAccess.get_file_as_string(baseline_source)
		assert(original.reload() == OK)
		raid.get_node("RaidWorldArt").set_script(original)
	root.add_child(raid)
	current_scene = raid
	raid.player.set_physics_process(false)
	for area in raid.find_children("*","Area3D",true,false): area.set_deferred("monitoring",false)
	while not raid.nav_ready or not raid.get_node("RaidWorldArt").dressed: await process_frame
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false
	var post: Node3D = raid.events.thing
	var at := post.global_position
	raid.player.global_position = at+Vector3(1.5,0,1.5)
	raid.player.reset_physics_interpolation()
	raid.player.body.visible = false # Retain the normal interaction light, without blocking the puppet.
	var camera := Camera3D.new()
	raid.add_child(camera)
	camera.current = true
	camera.fov = 32
	await _views(camera,at,"chained")
	post.interact(raid.player)
	await create_timer(0.15).timeout
	await _views(camera,at,"released")
	await create_timer(0.7).timeout
	await _views(camera,at,"walking")
	await create_timer(2.5).timeout
	await _views(camera,at,"away")
	raid.queue_free()
	await process_frame
	await process_frame
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for sound in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false): sound.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("PRISONER RELEASE REVIEW RENDERED "+out)
	quit()
func _views(camera: Camera3D,at: Vector3,label: String) -> void:
	for view in ["close","raid"]:
		camera.global_position = at+(Vector3(3.5,3.8,5.7) if view=="close" else Vector3(12,12,12))
		camera.look_at(at+Vector3(0,0.9,0))
		for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
		for control in root.find_children("*","Control",true,false): control.visible = false
		for title in root.find_children("*","Label3D",true,false): title.visible = false
		for frame in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s-%s-%s.png" % ["before" if baseline else tag,label,view]))
