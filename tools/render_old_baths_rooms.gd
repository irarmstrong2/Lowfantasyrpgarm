extends SceneTree
const OUT := "C:/Users/irarm/Documents/Corvasse-review/old-baths-rooms"
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://old_baths_rooms_capture.json"
	campaign.new_campaign()
	campaign.services.append(&"smith")
	root.get_node("Story").quests.clear()
	for id in [&"infirmary", &"forge", &"map_room"]: campaign.flags["built_" + String(id)] = true
	var hub: Node3D = load("res://scenes/old_baths.tscn").instantiate()
	root.add_child(hub)
	current_scene = hub
	hub.player.set_physics_process(false)
	for i in 30: await process_frame
	for layer in hub.find_children("*", "CanvasLayer", true, false): layer.visible = false
	var mode := "after" if "after" in OS.get_cmdline_user_args() else "before"
	var locations := {"hall": Vector3(1,0.1,1.5)}
	if mode == "after":
		locations.merge({"infirmary": Vector3(14,0.1,-5), "forge": Vector3(16,0.1,3), "stairs": Vector3(1.5,1.6,13), "map": Vector3(1.5,3.1,19)})
	for label in locations:
		hub.player.global_position = locations[label]
		hub.get_node("PlayerRig/PlayerCam").teleport_position()
		for i in 25: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT.path_join(mode + "-" + label + ".png"))
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	quit()
