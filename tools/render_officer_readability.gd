extends SceneTree
## Actual officers, under matching light and the raid camera; review files only.
var out := "C:/Users/irarm/Documents/Corvasse-review/officer-fixes-2026-11-10"
var pass_name := "after"
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--pass="): pass_name = arg.trim_prefix("--pass=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var camp: Node = root.get_node("Campaign")
	camp.save_path = "user://officer_readability_%d.json" % Time.get_ticks_usec()
	camp.new_campaign()
	var data: Script = load("res://scripts/raid/district_data.gd")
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
	var figures: Array[Node3D] = []
	var ids: Array = data.DISTRICTS.keys()
	for id in ids:
		var actor: Node3D = load("res://scenes/enemies/officer.tscn").instantiate()
		actor.signature = data.DISTRICTS[id].officer_signature.duplicate(true).merged({"district":id})
		stage.add_child(actor)
		actor.set_physics_process(false)
		actor.bt_player.active = false
		actor.get_node("Body").rotation_degrees.y = 180
		for label in actor.find_children("*","Label3D",true,false): label.visible = false
		for other in figures: other.visible = false
		figures.append(actor)
		camera.position = Vector3(2.4,2.7,5.5)
		camera.look_at(Vector3(0,0.95,0))
		await _shot(pass_name+"-"+String(id)+"-close")
		camera.position = Vector3(12,12,12)
		camera.look_at(Vector3(0,0.75,0))
		await _shot(pass_name+"-"+String(id)+"-raid")
		if id == &"saltmarket":
			camera.position = Vector3(2.4,2.7,-5.5)
			camera.look_at(Vector3(0,0.95,0))
			await _shot(pass_name+"-saltmarket-back")
		if pass_name == "after" and id in [&"shambles",&"outer_ward"]:
			camera.position = Vector3(2.4,2.7,5.5)
			camera.look_at(Vector3(0,0.95,0))
			actor.model._tree.active = false
			for action_name in ([&"sweep",&"chop"] if id == &"shambles" else [&"sweep",&"lunge"]):
				var animation: String = actor.melee_actions[action_name].animation
				var player: AnimationPlayer = actor.model._player
				for pose in 3:
					player.play(animation)
					player.seek(player.get_animation(animation).length * [0.18,0.45,0.72][pose],true)
					player.pause()
					await _shot(pass_name+"-"+String(id)+"-"+String(action_name)+"-%d" % pose)
			actor.model._tree.active = true
	for group in 3:
		for index in figures.size():
			figures[index].visible = index / 4 == group
			figures[index].position.x = ((index % 4)-1.5)*3.2
		camera.position = Vector3(0,3.7,15)
		camera.look_at(Vector3(0,1.0,0))
		await _shot(pass_name+"-lineup-%d" % group)
		camera.position = Vector3(12,12,12)
		camera.look_at(Vector3(0,0.75,0))
		await _shot(pass_name+"-lineup-raid-%d" % group)
	stage.queue_free()
	await process_frame
	if FileAccess.file_exists(camp.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(camp.save_path))
	print("OFFICER READABILITY RENDERED " + pass_name)
	quit()
func _shot(name: String) -> void:
	for frame in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
