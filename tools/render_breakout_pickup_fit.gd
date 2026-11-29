extends SceneTree
## Matched views in the real breakout, including the game's following camera.
const OUT := "C:/Users/irarm/Documents/Corvasse-review/breakout-pickup-fit"
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://breakout_fit_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	campaign.flags["prologue_checkpoint"] = 1
	var scene: Node3D = load("res://scenes/prologue/prologue.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	scene.player.set_physics_process(false)
	for enemy in scene.get_node("Enemies").get_children(): enemy.set_physics_process(false)
	for i in 30: await process_frame
	for layer in scene.find_children("*", "CanvasLayer", true, false): layer.visible = false
	for entry in [["sword", scene.sword, 0.022], ["plank", scene.plank, -0.014]]:
		var item: Node3D = entry[1]
		item.visible = true
		var art: Node3D = item.get_child(0)
		var after_y := art.position.y
		scene.player.global_position = item.global_position + Vector3(-1, 0.1, -2)
		scene.get_node("PlayerRig/PlayerCam").teleport_position()
		for i in 20: await process_frame
		var camera := Camera3D.new()
		scene.add_child(camera)
		camera.fov = 32
		var target := art.global_position + Vector3(0, 0.15, 0)
		camera.global_position = target + Vector3(3, 3.5, 4)
		camera.look_at(target)
		for version in ["before", "after"]:
			art.position.y = after_y + (entry[2] if version == "before" else 0.0)
			scene.get_node("PlayerRig/Camera3D").make_current()
			for i in 5: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OUT.path_join(entry[0] + "-" + version + "-game.png"))
			camera.make_current()
			for i in 5: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OUT.path_join(entry[0] + "-" + version + "-detail.png"))
		art.position.y = after_y
		camera.queue_free()
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("BREAKOUT PICKUP FIT CAPTURED")
	quit()
