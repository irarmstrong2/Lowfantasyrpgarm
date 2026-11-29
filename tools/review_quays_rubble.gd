extends SceneTree
## Inspect the existing rubble beside Brenner without changing game assets.
const OUT := "C:/Users/irarm/Documents/Corvasse-review/play-art-fixes"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	stage.add_child(load("res://scenes/night_environment.tscn").instantiate())
	var kit := RaidKit.new()
	for x in range(-3, 4):
		for z in range(-3, 4):
			kit.add("town/road", Transform3D(Basis.IDENTITY, Vector3(x * 3, 0, z * 3)))
	kit.add("dungeon/rubble_half", Transform3D.IDENTITY)
	kit.finish(stage)
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	stage.add_child(player)
	player.set_physics_process(false)
	player.position = Vector3(0, 0, 1.7)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-3, 4, 3)
	lamp.omni_range = 14
	lamp.light_color = Color(1, 0.72, 0.45)
	lamp.light_energy = 3
	stage.add_child(lamp)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.position = Vector3(5, 6, 6)
	camera.look_at(Vector3(0, 0.7, 0))
	camera.fov = 32
	camera.make_current()
	for frame in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join("native-rubble-half.png"))
	print("RUBBLE REFERENCE: unmodified dungeon/rubble_half at RaidKit scale")
	quit()
