extends SceneTree
const SKY := preload("res://scripts/raid/district_sky.gd")
const OUT := "C:/Users/irarm/Documents/Corvasse-review/district-skies"
var tier := 1
var raid: Node3D
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tier="): tier = int(arg.trim_prefix("--tier="))
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.get_node("Campaign").save_path = "user://district_sky_review.json"
	root.get_node("Campaign").new_campaign()
	root.get_node("Raid").end()
	var original: PackedScene = load("res://scenes/night_environment.tscn")
	var original_node := original.instantiate()
	var shared: Environment = original_node.get_node("WorldEnvironment").environment
	var original_fog := shared.fog_light_color
	for id: StringName in DistrictData.SKIES:
		if DistrictData.get_district(id).tier != tier: continue
		raid = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = id
		raid.stage = 2
		raid.raid_seed = 4242
		raid.show_card = false
		raid.event = ""
		root.add_child(raid)
		current_scene = raid
		for frame in 900:
			_freeze()
			await process_frame
			if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished: break
		assert(raid.nav_ready)
		for layer in raid.find_children("*","CanvasLayer",true,false): layer.visible = false
		var camera := Camera3D.new()
		raid.add_child(camera)
		camera.fov = 32
		camera.current = true
		var cell: Dictionary = raid.layout.cells[mini(2,raid.layout.cells.size()-1)]
		var target := RaidGenerator.cell_center(cell.pos)+Vector3(0,0.6,0)
		camera.position = target+Vector3(12,12,12)
		camera.look_at(target)
		var night: Node = raid.get_node("NightEnvironment")
		var world: WorldEnvironment = night.get_node("WorldEnvironment")
		world.environment = shared
		var moon: DirectionalLight3D = night.get_node("Moon")
		var original_moon: DirectionalLight3D = original_node.get_node("Moon")
		moon.light_color = original_moon.light_color
		moon.light_energy = original_moon.light_energy
		moon.rotation = original_moon.rotation
		await _shot(String(id)+"-before")
		SKY.apply(night,id)
		assert(world.environment != shared and shared.fog_light_color == original_fog)
		assert(world.environment.fog_light_color == DistrictData.SKIES[id].fog_color)
		await _shot(String(id)+"-after")
		print("DISTRICT SKY CHECK PASSED ",id)
		raid.queue_free()
		await process_frame
		await process_frame
	original_node.free()
	print("DISTRICT SKY TIER REVIEW PASSED ",tier)
	quit()
func _shot(file: String) -> void:
	for frame in 5:
		_freeze()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join(file+".png"))
func _freeze() -> void:
	raid.player.set_physics_process(false)
	for actor in raid.get_node("Enemies").get_children():
		actor.set_physics_process(false)
		actor.bt_player.active = false
