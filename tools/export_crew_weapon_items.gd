extends SceneTree
## Export the approved equipped meshes as standalone item scenes, without hand transforms.
const DEST := "res://assets/items/crew_weapons"
const CREW := {"axe":"brenner", "hooks":"nell", "maul":"oddo", "cane":"ravel", "sword":"brenner", "polearm":"oddo"}
var out := ""
var only := PackedStringArray()
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--lines="): only = arg.trim_prefix("--lines=").split(",")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(DEST)
	var items: Node = root.get_node("Items")
	items.reset()
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	for line: String in CREW:
		if not only.is_empty() and not line in only: continue
		var crew: String = CREW[line]
		items.outfit(crew)
		player.set_crew(crew)
		for tier in 4:
			if line == "polearm" and tier > 0: continue # Reuse the single approved bill shape and finish.
			items.wearing(crew).weapon = ItemData.gear(StringName(line),tier)
			items.changed.emit()
			await process_frame
			await process_frame
			var model := Node3D.new()
			model.name = line.capitalize()+"Tier"+str(tier)
			var rig: Node = player.model._instance
			var source_name := "1H_Sword" if line == "sword" else ("2H_Axe" if line == "polearm" else "CrewWeaponArt")
			var held: Node3D = rig.find_child(source_name,true,false)
			assert(held != null,"The equipped weapon must exist before it can be exported")
			var part := held.duplicate() as Node3D
			part.transform = Transform3D.IDENTITY
			if line == "sword": part.scale = held.scale
			model.add_child(part)
			if line == "hooks":
				part.position.x = -0.23
				part.rotation.z = -0.18
				var second := held.duplicate() as Node3D
				second.transform = Transform3D.IDENTITY
				second.position = Vector3(0.23,0,0.16)
				second.rotation.z = 0.18
				model.add_child(second)
			elif line == "cane":
				var sheath := rig.find_child("CrewWeaponSheath",true,false).duplicate() as Node3D
				sheath.transform = Transform3D.IDENTITY
				sheath.position.x = 0.25
				model.add_child(sheath)
			for child in model.find_children("*","Node",true,false):
				child.owner = model
				if child is MeshInstance3D: child.material_overlay = null
			var packed := PackedScene.new()
			assert(packed.pack(model) == OK)
			assert(ResourceSaver.save(packed,DEST.path_join("%s_%d.scn" % [line,tier]),ResourceSaver.FLAG_COMPRESS) == OK)
			model.free()
	player.queue_free()
	await process_frame
	items.reset()
	print("CREW WEAPON ITEM ASSETS EXPORTED")
	if not out.is_empty(): await _render()
	quit()
func _render() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("252b28")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_energy = 0.65
	stage.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35,-20,0)
	stage.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.0
	camera.position = Vector3(0,1.2,6)
	stage.add_child(camera)
	camera.look_at(Vector3(0,0.5,0))
	camera.current = true
	for line: String in CREW:
		if not only.is_empty() and not line in only: continue
		var row := Node3D.new()
		stage.add_child(row)
		for tier in 4:
			var asset: Node3D = load(DEST.path_join("%s_%d.scn" % [line,0 if line == "polearm" else tier])).instantiate()
			asset.position.x = (tier-1.5)*1.1
			row.add_child(asset)
		for frame in 5: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(line+"-item-tiers.png"))
		row.queue_free()
		await process_frame
	print("CREW WEAPON ITEM STILLS RENDERED")
