extends SceneTree
## Live scenes, normal player-camera projection, isolated campaign; no gameplay edits.
const OUT := "C:/Users/irarm/Documents/Corvasse-review/drops-hub-fit"
const TROPHIES := preload("res://scripts/fx/brenner_trophies.gd")
var scene: Node3D
var camera: Camera3D

func _initialize() -> void: _run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://drops_hub_fit_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	campaign.services.append(&"smith")
	root.get_node("Story").quests.clear()
	scene = load("res://scenes/old_baths.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await _ready_frames(20)
	_setup_camera()
	var locations := {"hall": Vector3(1, 0.1, 1.5), "infirmary": Vector3(13, 0.1, -5.5), "forge": Vector3(17, 0.1, 3), "map": Vector3(1.5, 3.1, 19.5)}
	for tag in ["unbought", "purchased"]:
		if tag == "purchased":
			campaign.coin = 1000
			for id in [&"infirmary", &"forge", &"map_room"]: assert(campaign.build(id))
			await _ready_frames(5)
		for place in locations: await _capture(tag + "-" + place, locations[place])
	scene.queue_free()
	await process_frame
	if not ResourceLoader.exists("res://scripts/fx/district_atmosphere.gd"):
		printerr("RAID REVIEW INCOMPLETE: district_atmosphere.gd is missing")
		quit(1)
		return
	root.get_node("Raid").end()
	for id in TROPHIES.TROPHIES:
		if id != &"saltmarket": campaign.freed_week[id] = campaign.freed_week.size() + 1
	scene = load("res://scenes/raid/raid.tscn").instantiate()
	scene.district = &"quays"
	scene.stage = 3
	scene.raid_seed = 4243
	scene.show_card = false
	scene.event = ""
	root.add_child(scene)
	current_scene = scene
	for i in 1200:
		await process_frame
		if scene.nav_ready: break
	assert(scene.nav_ready)
	_setup_camera()
	var player: Node3D = scene.player
	var count: int = TROPHIES.dress(player.model, campaign.trophies())
	assert(count == 11)
	await _capture("raid-trophies", player.global_position)
	for actor in scene.get_node("Enemies").get_children():
		actor.set_physics_process(false)
		if actor.get("bt_player") != null: actor.bt_player.active = false
	player.set_physics_process(true)
	Input.action_press("move_right")
	for i in 24: await physics_frame
	camera.global_position = player.global_position + scene.get_node("PlayerRig/PlayerCam").follow_offset
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join("raid-trophies-moving.png"))
	Input.action_release("move_right")
	print("FIT REVIEW CAPTURED: 8 hub views and 11 trophies in Quays raid, idle and moving")
	scene.queue_free()
	await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	quit()

func _setup_camera() -> void:
	for layer in scene.find_children("*", "CanvasLayer", true, false): layer.visible = false
	scene.player.set_physics_process(false)
	var source: Camera3D = scene.get_node("PlayerRig/Camera3D")
	camera = Camera3D.new()
	scene.add_child(camera)
	camera.fov = source.fov
	camera.keep_aspect = source.keep_aspect
	camera.global_basis = source.global_basis
	camera.current = true

func _capture(name: String, at: Vector3) -> void:
	scene.player.global_position = at
	scene.player.reset_physics_interpolation()
	camera.global_position = at + scene.get_node("PlayerRig/PlayerCam").follow_offset
	await _ready_frames(8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join(name + ".png"))

func _ready_frames(count: int) -> void:
	for i in count: await process_frame
