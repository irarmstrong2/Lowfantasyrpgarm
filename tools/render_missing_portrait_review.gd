extends SceneTree
## Actual dialogue, stores and journal widgets. Run before adding the images, then after.
var out := "C:/Users/irarm/Documents/Corvasse-review/missing-portraits-2026-11-11"
var tag := "before"
var campaign: Node
var story: Node

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--tag="): tag = arg.trim_prefix("--tag=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out.path_join(tag))
	campaign = root.get_node("Campaign")
	story = root.get_node("Story")
	campaign.save_path = "user://portrait_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	story.tips_seen.assign(StoryData.TIPS.keys())
	var scene: Node3D = load("res://scenes/prologue/prologue.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	var window: Node
	for frame in 600:
		await process_frame
		for child in scene.get_children():
			if child.get_script() == load("res://scripts/ui/dialogue_window.gd"): window = child
		if window and window._speaker == "Guard": break
	assert(window and window._speaker == "Guard", "Capture the actual gaoler dialogue")
	if window._typing: window.advance()
	var camera := Camera3D.new()
	scene.add_child(camera)
	camera.current = true
	camera.fov = 32
	for view in ["raid", "close"]:
		var at: Vector3 = scene.player.global_position
		camera.global_position = at + (Vector3(12,12,12) if view == "raid" else Vector3(6,5,7))
		camera.look_at(at + Vector3(0,0.5,0))
		await _shot("gaoler-" + view)
	scene.queue_free()
	await process_frame
	await process_frame
	paused = false
	campaign.new_campaign()
	story.tips_seen.assign(StoryData.TIPS.keys())
	story.quests.clear() # Suppress only the automatic arrival conversation in this review save.
	campaign.flags["arlan_freed"] = true
	scene = load("res://scenes/old_baths.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	scene.player.set_physics_process(false)
	for frame in 25: await process_frame
	for spec in [["coss","start"],["wick","start"],["arlan","arrival"]]:
		window = load("res://scripts/ui/dialogue_window.gd").new()
		scene.add_child(window)
		window.start(load("res://dialogue/%s.dialogue" % spec[0]),spec[1])
		for frame in 120:
			await process_frame
			if window._line != null: break
		assert(window._line != null, "Actual dialogue must load")
		if window._typing: window.advance()
		await _shot(spec[0] + "-dialogue")
		window.close()
		await process_frame
		await process_frame
	var sell: Node = load("res://scripts/ui/sell_screen.gd").new()
	scene.add_child(sell)
	sell.open()
	await _shot("pells-man-stores")
	sell.close()
	await process_frame
	await process_frame
	# Reputation still hides Jessen's image in normal play. Record that gate separately.
	var journal: Node = load("res://scripts/ui/journal.gd").new()
	journal._selected["People"] = &"jessen"
	scene.add_child(journal)
	journal.open("People")
	await _shot("jessen-reputation-gate")
	journal.close()
	await process_frame
	await process_frame
	story.met[&"jessen"] = true # Diagnostic fixture only: exercise the image once identity is known.
	journal = load("res://scripts/ui/journal.gd").new()
	journal._selected["People"] = &"jessen"
	scene.add_child(journal)
	journal.open("People")
	await _shot("jessen-known-preview")
	journal.close()
	scene.queue_free()
	await process_frame
	await process_frame
	paused = false
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for music: AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false): music.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("MISSING PORTRAIT REVIEW COMPLETE ",tag)
	quit()

func _shot(filename: String) -> void:
	for frame in 15: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(tag).path_join(filename + ".png")) == OK)
