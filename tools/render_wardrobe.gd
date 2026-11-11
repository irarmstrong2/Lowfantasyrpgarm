extends SceneTree
## Same models, poses and lighting before/after the wardrobe pass. Review files only; no new UI.
const WARDROBE := preload("res://scripts/fx/character_wardrobe.gd")
const MODEL := preload("res://scripts/character_model.gd")
var out := "user://wardrobe_review"
var stage: Node3D
var camera: Camera3D
var caption: Label

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	_run.call_deferred()

func _run() -> void:
	if "--only=stock-knight" in OS.get_cmdline_user_args():
		await load("res://tools/render_stock_knight_review.gd").run(self, out)
		quit()
		return
	DirAccess.make_dir_recursive_absolute(out)
	var review_save := "user://wardrobe_review_%d.json" % Time.get_ticks_usec()
	root.get_node("Campaign").save_path = review_save
	var layer := CanvasLayer.new()
	root.add_child(layer)
	caption = Label.new()
	caption.position = Vector2(42, 28)
	caption.add_theme_font_override("font", UiTheme.FONT)
	caption.add_theme_font_size_override("font_size", 32)
	caption.add_theme_color_override("font_color", Color("ded3b5"))
	caption.add_theme_constant_override("outline_size", 8)
	layer.add_child(caption)
	var cast := [
		["Brenner", "Knight", ["1H_Sword", "Round_Shield"], ["Knight_Helmet"], Color(0.82, 0.95, 0.95), &"brenner"],
		["Nell Quarry", "Rogue", ["Knife", "Knife_Offhand"], ["Rogue_Cape"], Color(0.74, 0.66, 0.58), &""],
		["Varn footman", "Knight", ["1H_Sword", "Rectangle_Shield"], ["Knight_Cape"], Color(1.05, 0.85, 0.55), &""],
		["Captain Strand", "Knight", ["2H_Sword"], [], Color(1.1, 0.72, 0.48), &"varn"],
	]
	var civilians := [
		["Pell · baker", "Mage", [], ["Mage_Hat", "Mage_Cape"], Color(0.95, 0.88, 0.78), &"pell"],
		["The smith", "Barbarian", [], ["Barbarian_Hat", "Barbarian_Cape"], Color(0.8, 0.72, 0.62), &"smith"],
		["Coss · Council", "Mage", [], [], Color(0.42, 0.5, 0.45), &"coss"],
		["Wick · Tallow Men", "Rogue", [], [], Color(0.5, 0.45, 0.4), &"wick"],
	]
	var soldiers := [
		["Crossbowman", "Rogue_Hooded", ["2H_Crossbow"], [], Color(0.95, 0.85, 0.65), &""],
		["Shock trooper", "Barbarian", ["1H_Axe", "Barbarian_Round_Shield"], ["Barbarian_Hat"], Color(0.85, 0.75, 0.6), &""],
		["Grenadier", "Rogue", ["Throwable"], [], Color(1.05, 0.68, 0.45), &""],
		["Gang tough", "Rogue", ["Knife"], ["Rogue_Cape"], Color(0.75, 0.62, 0.5), &""],
	]
	for pass_name in ["before", "after"]:
		WARDROBE.enabled = pass_name == "after"
		await _lineup(cast, "close", pass_name, true)
		await _lineup([cast[0], cast[2]], "brenner-footman", pass_name, true)
		await _lineup(cast, "raid-camera", pass_name, false)
		await _lineup(civilians, "civilians", pass_name, true)
		await _lineup(soldiers, "garrison-and-gang", pass_name, true)
		await _hub(pass_name)
		await _raid(pass_name)
	await _progression()
	caption.queue_free()
	if FileAccess.file_exists(review_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(review_save))
	print("WARDROBE REVIEW RENDERED " + out)
	quit()

func _clear() -> void:
	if is_instance_valid(stage):
		stage.queue_free()
	await process_frame
	await process_frame
	stage = Node3D.new()
	root.add_child(stage)
	current_scene = stage

func _lineup(cast: Array, name: String, pass_name: String, close: bool) -> void:
	await _clear()
	if close:
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color("202522")
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color("abb6ad")
		env.environment.ambient_light_energy = 0.35
		stage.add_child(env)
		var key := DirectionalLight3D.new()
		key.light_color = Color("fff0db")
		key.light_energy = 1.5
		key.rotation_degrees = Vector3(-45, -30, 0)
		key.shadow_enabled = true
		stage.add_child(key)
	else:
		stage.add_child(load("res://scenes/night_environment.tscn").instantiate())
		for x in [-6.0, 6.0]:
			var fire: Node3D = load("res://scenes/brazier.tscn").instantiate()
			fire.position = Vector3(x, 0, 3)
			stage.add_child(fire)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(48, 48)
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color("363a35") if close else Color("242724")
	surface.roughness = 1.0
	plane.material = surface
	floor.mesh = plane
	stage.add_child(floor)
	for i in cast.size():
		var data: Array = cast[i]
		var figure := MODEL.new()
		figure.model = load("res://assets/characters/%s.glb" % data[1])
		figure.gear = PackedStringArray(data[2])
		figure.hidden_parts = PackedStringArray(data[3])
		figure.tint = data[4]
		figure.costume = data[5]
		figure.scale = Vector3.ONE * 0.75
		figure.position = Vector3((i - (cast.size() - 1) * 0.5) * 3.3, 0, 0)
		stage.add_child(figure)
		var label := Label3D.new()
		label.text = data[0]
		label.font = UiTheme.FONT
		label.font_size = 40
		label.pixel_size = 0.006
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = figure.position + Vector3(0, 2.2 if cast.size() == 2 else 2.7, 0)
		label.no_depth_test = true
		stage.add_child(label)
	camera = Camera3D.new()
	stage.add_child(camera)
	camera.fov = 38.0 if close else 32.0
	camera.position = Vector3(0, 3.8, 13.7) if close else Vector3(12, 12, 12)
	if close and cast.size() == 2:
		camera.fov = 32.0
		camera.position = Vector3(0, 2.8, 6.5)
	camera.look_at(Vector3(0, 0.9, 0))
	camera.current = true
	caption.text = "Corvasse · %s · %s" % [name.replace("-", " "), pass_name]
	caption.position = Vector2(42, 28)
	caption.add_theme_font_size_override("font_size", 32)
	for i in 25:
		await process_frame
	await _shot(pass_name + "-" + name)

func _hub(pass_name: String) -> void:
	await _clear()
	stage.queue_free()
	await process_frame
	var campaign: Node = root.get_node("Campaign")
	campaign.new_campaign()
	campaign.services.assign([&"smith", &"fence", &"apothecary"])
	campaign.flags.pens_freed = true
	campaign.flags.arlan_freed = true
	campaign.envoys[&"coss"] = campaign.week
	campaign.envoys[&"wick"] = campaign.week
	stage = load("res://scenes/old_baths.tscn").instantiate()
	root.add_child(stage)
	current_scene = stage
	caption.text = "Old Baths wardrobe · %s" % pass_name
	caption.position = Vector2(550, 28)
	caption.add_theme_font_size_override("font_size", 24)
	for i in 60:
		await process_frame
	await _shot(pass_name + "-old-baths")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	if error != OK:
		push_error("Could not save review " + name)


func _progression() -> void:
	await _clear()
	WARDROBE.enabled = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("222a28")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c3c4b9")
	env.environment.ambient_light_energy = 0.63
	stage.add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color("fff0db")
	key.light_energy = 1.45
	key.rotation_degrees = Vector3(-52, -24, 0)
	key.shadow_enabled = true
	stage.add_child(key)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(48, 48)
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color("3c403b")
	plane.material = surface
	floor.mesh = plane
	stage.add_child(floor)
	var items: Node = root.get_node("Items")
	var figures: Array[Node3D] = []
	for tier in 4:
		# The four test figures share Items; set up each look without broadcasting a change.
		items.wearing("brenner").armour = ItemData.gear(&"jack", tier)
		items.wearing("brenner").weapon = ItemData.gear(&"sword", tier)
		var figure := MODEL.new()
		figure.model = load("res://assets/characters/Knight.glb")
		figure.gear = PackedStringArray(["1H_Sword", "Round_Shield"])
		figure.hidden_parts = PackedStringArray(["Knight_Helmet"])
		figure.costume = &"brenner"
		figure.scale = Vector3.ONE * 0.9
		figure.position = Vector3((tier - 1.5) * 2.35, 0, 0)
		figure.rotation_degrees.y = -12.0
		stage.add_child(figure)
		figures.append(figure)
		var label := Label3D.new()
		label.text = ItemData.TIERS[tier]
		label.font = UiTheme.FONT
		label.font_size = 45
		label.pixel_size = 0.004
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.position = figure.position + Vector3(0, 2.55, 0)
		stage.add_child(label)
	camera = Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0, 2.65, 10.6)
	stage.add_child(camera)
	camera.look_at(Vector3(0, 0.95, 0))
	camera.current = true
	caption.text = "Brenner · equipped progression"
	caption.position = Vector2(42, 28)
	caption.add_theme_font_size_override("font_size", 32)
	for i in 30:
		await process_frame
	await _shot("after-brenner-progression")
	for figure in figures:
		figure.rotation_degrees.y = 168.0
	caption.text = "Brenner · equipped progression from behind"
	for i in 15:
		await process_frame
	await _shot("after-brenner-progression-back")
	for figure in figures:
		figure.rotation_degrees.y = -12.0
		figure.play_action("1H_Melee_Attack_Chop", 0.9)
	caption.text = "Brenner · equipment in motion"
	for i in 18:
		await process_frame
	await _shot("after-brenner-progression-action")


func _raid(pass_name: String) -> void:
	await _clear()
	stage.queue_free()
	await process_frame
	root.get_node("Raid").end()
	root.get_node("Campaign").new_campaign()
	stage = load("res://scenes/raid/raid.tscn").instantiate()
	stage.raid_seed = 4242
	stage.show_card = false
	root.add_child(stage)
	current_scene = stage
	stage.player.set_physics_process(false)
	stage.player.global_position = Vector3(-1.5, 0.1, 1.5)
	stage.player.reset_physics_interpolation()
	stage.get_node("PlayerRig/PlayerCam").teleport_position.call_deferred()
	var footman: CharacterBody3D = load("res://scenes/enemies/footman.tscn").instantiate()
	stage.get_node("Enemies").add_child(footman)
	footman.global_position = Vector3(1.5, 0.1, -0.5)
	footman.bt_player.active = false
	footman.set_physics_process(false)
	footman.reset_physics_interpolation()
	caption.text = "Quays wardrobe · %s" % pass_name
	caption.position = Vector2(550, 28)
	caption.add_theme_font_size_override("font_size", 24)
	for i in 60:
		await process_frame
	await _shot(pass_name + "-quays-scene")
	if pass_name == "after":
		var items: Node = root.get_node("Items")
		for tier in [1, 2, 3]:
			items.wearing("brenner").armour = ItemData.gear(&"jack", tier)
			items.wearing("brenner").weapon = ItemData.gear(&"sword", tier)
			items.changed.emit()
			for i in 8:
				await process_frame
			await _shot("after-quays-" + ItemData.TIERS[tier].to_lower())
