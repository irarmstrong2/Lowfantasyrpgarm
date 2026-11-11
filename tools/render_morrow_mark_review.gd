extends SceneTree
## Actual hunter instances with Campaign marks, rendered in one consistent pose and light.
var out := "user://morrow_mark_review"
var prefix := "after"
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--prefix="): prefix = arg.trim_prefix("--prefix=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://morrow_marks_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("242b29")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_energy = 0.4
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.25
	key.rotation_degrees = Vector3(-42,-25,0)
	key.shadow_enabled = true
	stage.add_child(key)
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	floor.mesh.size = Vector2(80,80)
	floor.material_override = StandardMaterial3D.new()
	floor.material_override.albedo_color = Color("393e38")
	floor.material_override.roughness = 1
	stage.add_child(floor)
	var officers: Array[Node3D] = []
	for marks in 4:
		campaign.flags["hunter_marks"] = marks
		var officer: Node3D = load("res://scenes/enemies/officer.tscn").instantiate()
		officer.hunter = true
		stage.add_child(officer)
		officer.set_physics_process(false)
		officer.bt_player.active = false
		officer.get_node("Body").rotation_degrees.y = 180
		officer.position.x = (marks-1.5)*2.5
		for ui in officer.find_children("*","Label3D",true,false): ui.visible = false
		officers.append(officer)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	camera.fov = 32
	for frame in 20: await process_frame
	for officer in officers:
		officer.model._tree.active = false
		officer.model._player.play("Idle")
		officer.model._player.advance(0.2)
		officer.model._player.pause()
	for view in ["close","raid"]:
		camera.position = Vector3(0,3.8,13.2) if view == "close" else Vector3(12,12,12)
		camera.look_at(Vector3(0,0.9,0))
		await _shot(prefix+"-"+view)
	for marks in 4:
		for figure in officers: figure.visible = figure == officers[marks]
		var at := officers[marks].position
		camera.position = at+Vector3(1.6,2.6,5.5)
		camera.look_at(at+Vector3(0,0.9,0))
		await _shot(prefix+"-mark-%d" % marks)
	for action in ["Walking_A","2H_Melee_Attack_Slice"]:
		officers[3].model._player.play(action)
		officers[3].model._player.advance(0.3)
		officers[3].model._player.pause()
		await _shot(prefix+"-"+action.to_lower())
	stage.queue_free()
	await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("MORROW MARK REVIEW RENDERED " + out)
	quit()
func _shot(name: String) -> void:
	for frame in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
