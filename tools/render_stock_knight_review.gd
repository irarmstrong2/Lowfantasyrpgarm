extends RefCounted
## Optional baseline script is an exported historical character_model.gd, outside the checkout.
static func run(tree: SceneTree, out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var baseline := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--baseline-model="): baseline = arg.trim_prefix("--baseline-model=")
	var camp: Node = tree.root.get_node("Campaign")
	camp.save_path = "user://stock_knight_review_%d.json" % Time.get_ticks_usec()
	camp.new_campaign()
	var items: Node = tree.root.get_node("Items")
	var passes := ["after"] if baseline.is_empty() else ["before","after"]
	for pass_name in passes:
		items.reset()
		var stage := Node3D.new()
		tree.root.add_child(stage)
		tree.current_scene = stage
		var environment := WorldEnvironment.new()
		environment.environment = Environment.new()
		environment.environment.background_mode = Environment.BG_COLOR
		environment.environment.background_color = Color("252a28")
		environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.environment.ambient_light_energy = 0.45
		stage.add_child(environment)
		var light := DirectionalLight3D.new()
		light.light_energy = 1.2
		light.rotation_degrees = Vector3(-40,-25,0)
		stage.add_child(light)
		var floor := MeshInstance3D.new()
		floor.mesh = PlaneMesh.new()
		floor.mesh.size = Vector2(60,60)
		floor.material_override = StandardMaterial3D.new()
		floor.material_override.albedo_color = Color("353a36")
		floor.material_override.roughness = 1
		stage.add_child(floor)
		var figures: Array[Node3D] = []
		for id in ["brenner","nell"]:
			var player: Node3D = load("res://scenes/player.tscn").instantiate()
			if id == "brenner" and pass_name == "before":
				var wrapper: Node3D = player.get_node("Body/Model")
				wrapper.set_script(load(baseline))
				wrapper.model = load("res://assets/characters/Knight.glb")
				wrapper.gear = PackedStringArray(["1H_Sword","Round_Shield"])
				wrapper.hidden_parts = PackedStringArray(["Knight_Helmet"])
				wrapper.tint = Color(0.82,0.95,0.95)
			stage.add_child(player)
			player.set_crew(id)
			player.set_physics_process(false)
			player.body.rotation_degrees.y = 180
			player.position.x = -1.9 if id == "nell" else 0
			figures.append(player)
		var soldier: Node3D = load("res://scenes/enemies/footman.tscn").instantiate()
		stage.add_child(soldier)
		soldier.position.x = 1.9
		soldier.get_node("Body").rotation_degrees.y = 180
		soldier.set_physics_process(false)
		soldier.bt_player.active = false
		var camera := Camera3D.new()
		stage.add_child(camera)
		camera.current = true
		camera.fov = 32
		for frame in 15: await tree.process_frame
		for view in ["close","raid"]:
			camera.position = Vector3(0,2.7,8.8) if view == "close" else Vector3(12,12,12)
			camera.look_at(Vector3(0,0.85,0))
			await _shot(tree,out,pass_name+"-"+view)
		figures[1].visible = false
		soldier.visible = false
		if pass_name == "after":
			for tier in 4:
				items.wearing("brenner").armour = load("res://scripts/items/item_data.gd").gear(&"jack",tier)
				items.wearing("brenner").weapon = load("res://scripts/items/item_data.gd").gear(&"sword",tier)
				items.changed.emit()
				camera.position = Vector3(1.8,2.1,5.4)
				camera.look_at(Vector3(0,0.85,0))
				await _shot(tree,out,"stock-armour-%d" % tier)
		stage.queue_free()
		await tree.process_frame
		await tree.process_frame
	if FileAccess.file_exists(camp.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(camp.save_path))
	print("STOCK KNIGHT REVIEW RENDERED " + out)

static func _shot(tree: SceneTree, out: String, name: String) -> void:
	for frame in 8: await tree.process_frame
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(out.path_join(name+".png"))
