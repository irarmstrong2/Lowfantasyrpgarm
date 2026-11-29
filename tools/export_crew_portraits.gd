extends SceneTree
## Render portraits directly from the same player setup used by crew raids.
var out := "user://crew_portrait_review"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	root.get_node("Items").reset()
	for id in ["oddo", "ravel"]:
		await _portrait(id)
	print("CREW PORTRAITS EXPORTED ", out)
	quit()

func _portrait(id: String) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(400, 400)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_4X
	root.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("171b20")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("a0a8b8")
	environment.environment.ambient_light_energy = 0.35
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	stage.add_child(environment)
	var key := DirectionalLight3D.new()
	key.light_color = Color("eee4d4")
	key.light_energy = 1.0
	key.rotation_degrees = Vector3(-35, -40, 0)
	stage.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("94a7ba")
	fill.light_energy = 0.3
	fill.rotation_degrees = Vector3(-15, 135, 0)
	stage.add_child(fill)
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	stage.add_child(player)
	player.set_crew(id)
	player.set_physics_process(false)
	player.body.rotation.y = 0.0
	for frame in 12: await process_frame
	var figure: Node3D = player.model
	figure._tree.active = false
	figure.set_process(false)
	figure._player.play("Idle")
	figure._player.advance(0.25)
	figure._player.pause()
	var rig: Skeleton3D = figure._instance.find_child("Skeleton3D", true, false)
	rig.force_update_all_bone_transforms()
	var neck := rig.global_transform * rig.get_bone_global_pose(rig.find_bone("head")).origin
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.60
	var target := neck + Vector3(0, 0.10, 0)
	var front := figure.global_basis.z.normalized()
	var side := figure.global_basis.x.normalized()
	camera.position = target + front * 2.7 + side * 0.55 + Vector3.UP * 0.12
	camera.look_at(target)
	camera.make_current()
	for frame in 12: await process_frame
	await RenderingServer.frame_post_draw
	assert(viewport.get_texture().get_image().save_jpg(out.path_join(id + ".jpg"), 0.96) == OK)
	viewport.size = Vector2i(800, 800)
	camera.size = 3.2
	target = Vector3(0, 0.80, 0)
	camera.position = target + front * 3.6 + side * 1.4 + Vector3.UP * 0.6
	camera.look_at(target)
	for frame in 12: await process_frame
	await RenderingServer.frame_post_draw
	assert(viewport.get_texture().get_image().save_png(out.path_join(id + "-live-model.png")) == OK)
	print("PORTRAIT uses Player.set_crew: ", id, " model=", figure.model.resource_path, " tint=", figure.tint)
	viewport.queue_free()
	await process_frame
	await process_frame
