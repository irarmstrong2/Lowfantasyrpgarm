extends SceneTree
## Real player instances, frozen after each equipped tier so the row cannot silently converge.
var out := "user://weapon_tier_review"
var pass_name := "after"
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--pass="): pass_name = arg.trim_prefix("--pass=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://weapon_tier_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	var items: Node = root.get_node("Items")
	var data: Script = load("res://scripts/items/item_data.gd")
	var crew: Script = load("res://scripts/story/crew_data.gd")
	for id in ["brenner","nell","oddo","ravel"]:
		var line: StringName = {"brenner":&"axe","nell":&"hooks","oddo":&"maul","ravel":&"cane"}[id]
		var stage := Node3D.new()
		root.add_child(stage)
		current_scene = stage
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color("242a28")
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_energy = 0.4
		stage.add_child(env)
		var key := DirectionalLight3D.new()
		key.rotation_degrees = Vector3(-45,-30,0)
		key.light_energy = 1.2
		stage.add_child(key)
		var floor := MeshInstance3D.new()
		floor.mesh = PlaneMesh.new()
		floor.mesh.size = Vector2(60,60)
		floor.material_override = StandardMaterial3D.new()
		floor.material_override.albedo_color = Color("353a36")
		floor.material_override.roughness = 1
		stage.add_child(floor)
		var figures: Array[Node3D] = []
		items.outfit(id)
		for tier in 4:
			items.wearing(id).weapon = data.gear(line,tier)
			items.changed.emit()
			var figure: Node3D = load("res://scenes/player.tscn").instantiate()
			stage.add_child(figure)
			figure.set_crew(id)
			figure.set_physics_process(false)
			figure.position = Vector3((tier-1.5)*2.5,0,0)
			figure.body.rotation_degrees.y = 155
			for frame in 8: await process_frame
			for connection in items.changed.get_connections():
				var callback: Callable = connection.callable
				if callback.get_object() == figure.model or figure.is_ancestor_of(callback.get_object()):
					items.changed.disconnect(callback)
			figure.model._tree.active = false
			figure.model._player.play(figure.model._tree.tree_root.get_node("loco").get_blend_point_node(0).animation)
			figure.model._player.seek(0.25,true)
			figure.model._player.pause()
			figures.append(figure)
			var label := Label3D.new()
			label.text = ["Rusted","Issue","Forged","Masterwork"][tier]
			label.position = figure.position + Vector3(0,2.6,0)
			label.font_size = 40
			label.pixel_size = 0.006
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			stage.add_child(label)
		var camera := Camera3D.new()
		stage.add_child(camera)
		camera.current = true
		camera.fov = 32
		camera.position = Vector3(0,3.5,14.2)
		camera.look_at(Vector3(0,1.05,0))
		await _shot(pass_name+"-"+id+"-close")
		camera.position = Vector3(12,12,12)
		camera.look_at(Vector3(0,0.7,0))
		await _shot(pass_name+"-"+id+"-raid")
		for figure in figures:
			var animation: String = crew.CREW[id].lines[line].combo[0].animation
			figure.model._player.play(animation)
			figure.model._player.seek(0.28,true)
			figure.model._player.pause()
		camera.position = Vector3(0,3.5,14.2)
		camera.look_at(Vector3(0,1.05,0))
		await _shot(pass_name+"-"+id+"-attack")
		for figure in figures:
			figure.model._player.play("Dodge_Forward")
			figure.model._player.seek(figure.model._player.get_animation("Dodge_Forward").length*0.5,true)
			figure.model._player.pause()
		await _shot(pass_name+"-"+id+"-roll")
		stage.queue_free()
		await process_frame
		await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("WEAPON TIER REVIEW RENDERED "+out)
	quit()

func _shot(name: String) -> void:
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
