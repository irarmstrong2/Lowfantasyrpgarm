extends SceneTree
## Matching real raid views; run before editing surfaces, then again after.
var out := "C:/Users/irarm/Documents/Corvasse-review/candle-surfaces-2026-11-11"
var tag := "before"
var raid: Node3D

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--tag="): tag = arg.trim_prefix("--tag=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out.path_join(tag))
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://candle_surfaces_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	root.get_node("Raid").end()
	seed(4243)
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"candle_lane"
	raid.raid_seed = 4243
	raid.event = ""
	raid.show_card = false
	if tag == "before":
		# Restore the saved real pre-edit script/shader inside this review process only.
		var source := GDScript.new()
		source.source_code = FileAccess.get_file_as_string(out.path_join("district_surfaces_before.gd.txt"))
		assert(source.reload() == OK,"Saved baseline surface script must parse")
		raid.get_node("DistrictSurfaces").set_script(source)
		var shader: Shader = load("res://shaders/grim_surface.gdshader")
		shader.code = FileAccess.get_file_as_string(out.path_join("grim_surface_before.gdshader.txt"))
	root.add_child(raid)
	current_scene = raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and frame > 3: break
	var camera := Camera3D.new()
	raid.add_child(camera)
	camera.current = true
	camera.fov = 32
	var found := false
	for cell: Dictionary in raid.layout.cells:
		if cell.template != &"candle_works": continue
		found = true
		var center: Vector3 = RaidGenerator.cell_center(cell.pos)
		# Existing chandlery tubs and hearth; preserve the generated combat lane.
		var target := center + Vector3(-5.5, 0.1, -3.0)
		raid.player.global_position = target + Vector3(2.0, 0, 1.0)
		raid.player.reset_physics_interpolation()
		for wetness in [0.0, 1.0]:
			load("res://scripts/fx/grim_surfaces.gd").set_rain(wetness)
			for view in ["raid", "close"]:
				camera.global_position = target + (Vector3(12,12,12) if view == "raid" else Vector3(6,5,7))
				camera.look_at(target + Vector3(0,0.5,0))
				await _shot("chandlery-%s-%s" % ["wet" if wetness > 0 else "dry",view])
		print("CANDLE SURFACE REVIEW template=",cell.template," center=",center," seed=4243")
		break
	assert(found, "Seed must contain an actual chandlery")
	raid.queue_free()
	await process_frame
	load("res://scripts/fx/grim_surfaces.gd").set_rain(0.0)
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for music: AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false): music.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("CANDLE SURFACE REVIEW COMPLETE ",tag)
	quit()

func _shot(filename: String) -> void:
	for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
	for control in root.find_children("*","Control",true,false): control.visible = false
	for label in root.find_children("*","Label3D",true,false): label.visible = false
	for frame in 12:
		_freeze()
		await process_frame
	for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
	for control in root.find_children("*","Control",true,false): control.visible = false
	for label in root.find_children("*","Label3D",true,false): label.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(tag).path_join(filename+".png"))

func _freeze() -> void:
	raid.player.set_physics_process(false)
	for person in get_nodes_in_group("townsfolk"): person.set_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false
