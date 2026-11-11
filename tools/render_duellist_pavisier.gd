extends SceneTree
## Actual enemy scenes, approved costumes, matching review light and the raid camera.
var out := "C:/Users/irarm/Documents/Corvasse-review/duellist-pavisier-2026-11-10"
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--before":
			push_error("This tool renders integrated art only. Use the recorded pre-integration placeholder stills in new-enemy-concepts-2026-11-10 for before comparisons.")
			quit(2)
			return
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var camp: Node = root.get_node("Campaign")
	camp.save_path = "user://duellist_pavisier_review_%d.json" % Time.get_ticks_usec()
	camp.new_campaign()
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("232824")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("aab5ae")
	env.environment.ambient_light_sky_contribution = 0.0
	env.environment.ambient_light_energy = 0.4
	stage.add_child(env)
	var light := DirectionalLight3D.new()
	light.light_energy = 1.35
	light.rotation_degrees = Vector3(-40,-25,0)
	light.shadow_enabled = false
	stage.add_child(light)
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	floor.mesh.size = Vector2(70,70)
	floor.material_override = StandardMaterial3D.new()
	floor.material_override.albedo_color = Color("373d36")
	floor.material_override.roughness = 1
	stage.add_child(floor)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	camera.fov = 32
	for id in [&"duellist",&"pavisier"]:
		var actor: Node3D = load("res://scenes/enemies/%s.tscn" % id).instantiate()
		stage.add_child(actor)
		actor.set_physics_process(false)
		actor.bt_player.active = false
		actor.body.rotation_degrees.y = 180
		load("res://scripts/fx/enemy_duellist_pavisier_art.gd").apply(actor.model,id)
		await create_timer(0.20).timeout
		for label in actor.find_children("*","Label3D",true,false): label.visible = false
		camera.position = Vector3(2.4,2.7,5.5)
		camera.look_at(Vector3(0,0.95,0))
		await _shot("after-%s-close" % id)
		camera.position = Vector3(12,12,12)
		camera.look_at(Vector3(0,0.75,0))
		await _shot("after-%s-raid" % id)
		camera.position = Vector3(-2.4,2.7,-5.5)
		camera.look_at(Vector3(0,0.95,0))
		await _shot("after-%s-back" % id)
		if id == &"pavisier":
			actor.model.set_move_speed(2.0)
			camera.position = Vector3(2.4,2.7,5.5)
			camera.look_at(Vector3(0,0.95,0))
			await create_timer(0.25).timeout
			await _shot("after-pavisier-guard-walking")
		camera.position = Vector3(2.4,2.7,5.5)
		camera.look_at(Vector3(0,0.95,0))
		actor.model._tree.active = false
		var actions: Array = ["1H_Melee_Attack_Stab","1H_Melee_Attack_Slice_Diagonal","Walking_A"] if id == &"duellist" else ["Blocking","1H_Melee_Attack_Stab","1H_Melee_Attack_Slice_Horizontal","Walking_A"]
		for clip: String in actions:
			var player: AnimationPlayer = actor.model._player
			for pose in 3:
				player.play(clip)
				player.seek(player.get_animation(clip).length*[0.18,0.45,0.72][pose],true)
				player.pause()
				await _shot("after-%s-%s-%d" % [id,clip.to_lower(),pose])
		actor.queue_free()
		await process_frame
		print("ENEMY COSTUME CAPTURED ",id)
	stage.queue_free()
	await process_frame
	if FileAccess.file_exists(camp.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(camp.save_path))
	print("DUELLIST AND PAVISIER RENDERED ",out)
	quit()
func _shot(name: String) -> void:
	for frame in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
