extends SceneTree
const ART := preload("res://scripts/fx/hub_people_art.gd")
const OUT := "C:/Users/irarm/Documents/Corvasse-review/hub-people"
var hub: Node3D
var camera: Camera3D
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://hub_people_review.json"
	campaign.new_campaign()
	campaign.services.append(&"smith")
	campaign.envoys[&"coss"] = campaign.week
	campaign.envoys[&"wick"] = campaign.week
	root.get_node("Story").quests.clear()
	hub = load("res://scenes/old_baths.tscn").instantiate()
	hub.get_node("HubPeopleArt").free()
	root.add_child(hub)
	current_scene = hub
	hub.player.set_physics_process(false)
	for frame in 12: await process_frame
	for layer in hub.find_children("*","CanvasLayer",true,false): layer.visible = false
	camera = Camera3D.new()
	hub.add_child(camera)
	camera.fov = 32
	camera.current = true
	var positions := {}
	var shapes := []
	for id in [&"pell",&"smith",&"sell",&"coss",&"wick"]:
		positions[id] = hub.stations[id].transform
	for shape in hub.find_children("*","CollisionShape3D",true,false): shapes.append([shape,shape.shape,shape.transform])
	await _views("before")
	var art := ART.new()
	hub.add_child(art)
	for frame in 3: await process_frame
	assert(art.dressed)
	for id in positions: assert(hub.stations[id].transform == positions[id])
	var after := []
	for shape in hub.find_children("*","CollisionShape3D",true,false): after.append([shape,shape.shape,shape.transform])
	assert(after == shapes)
	assert(hub.stations[&"wick"].has_node("WickTradeCart"))
	for id in [&"pell",&"smith"]: assert(not hub.stations[id].find_children("TradeApron*","",true,false).is_empty())
	await _views("after")
	hub.queue_free()
	await process_frame
	await process_frame
	print("HUB PEOPLE REVIEW PASSED: aprons, portrait heads, cart; station transforms/collision retained")
	quit()
func _views(tag: String) -> void:
	for id in [&"pell",&"smith",&"sell",&"coss",&"wick"]:
		var station: Node3D = hub.stations[id]
		var figure: Node3D
		for child in station.get_children():
			if "_instance" in child: figure = child
		var target := figure.global_position + Vector3(0,0.7,0)
		camera.global_position = target + figure.global_basis.z.normalized()*5 + Vector3(1,2,0)
		camera.look_at(target)
		for frame in 5: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT.path_join(String(id)+"-"+tag+".png"))
		if id == &"wick":
			camera.global_position = station.global_position + Vector3(5,5,5)
			camera.look_at(station.global_position+Vector3(0.7,0.6,0))
			for frame in 5: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OUT.path_join("cart-"+tag+".png"))
