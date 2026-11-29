extends SceneTree
var failures: Array[String] = []
var player: CharacterBody3D
var hub: Node3D
func _initialize() -> void: _run.call_deferred()
func check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok: failures.append(msg)
func _run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://old_baths_rooms_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	campaign.services.append(&"smith")
	root.get_node("Story").quests.clear()
	campaign.coin = 1000
	hub = load("res://scenes/old_baths.tscn").instantiate()
	root.add_child(hub)
	current_scene = hub
	player = hub.player
	for i in 10: await physics_frame
	var art := hub.get_node("HubImprovementsArt")
	check(art.get_child_count() == 0, "unbought rooms have no purchased furnishings")
	check(hub.stations[&"map"].position == Vector3(1.5,3,21), "map station exists upstairs before purchase")
	await walk(Vector3(7,0,-4.5), Vector2(1,0), 120)
	check(player.position.x > 11.0, "walk east into infirmary")
	await move(Vector2(-1,0), 120)
	check(player.position.x < 8.8, "walk back from infirmary")
	await walk(Vector3(7,0,4.5), Vector2(1,0), 120)
	check(player.position.x > 11.0, "walk east into boiler room")
	player.global_position = Vector3(16.5, 0.1, 1.5)
	player.velocity = Vector3.ZERO
	await physics_frame
	player._update_interact()
	check(player.interact_target == hub.stations[&"smith"] and hub.stations[&"smith"].prompt == "Talk to the smith", "smith prompt reachable in boiler room")
	await move(Vector2(0,1), 32)
	await move(Vector2(-1,0), 130)
	check(player.position.x < 8.8, "walk back from boiler room")
	await walk(Vector3(1.5,0,7.2), Vector2(0,1), 155)
	check(player.position.z > 17.2 and player.position.y > 2.8, "walk up stair to upper landing")
	await move(Vector2(0,1), 20)
	player._update_interact()
	check(player.interact_target == hub.stations[&"map"], "map prompt reachable before purchase")
	player.interact_target.interact(player)
	await process_frame
	var screens := hub.get_children().filter(func(n): return n is UiScreen)
	check(not screens.is_empty(), "map interaction opens a screen")
	for screen in screens: screen.close()
	await process_frame
	await move(Vector2(0,-1), 180)
	check(player.position.z < 9.5 and player.position.y < 0.5, "walk down stair to hall")
	await walk(Vector3(1.5,0,7.2), Vector2(0,1), 70)
	await move(Vector2(-1,0), 60)
	check(player.position.x > 0.1 and player.position.y > 0.5, "stair side rail prevents a fall")
	for id in [&"infirmary", &"forge", &"map_room"]:
		check(campaign.build(id), "purchase " + String(id))
		await process_frame
		check(art.has_node(String(id)), "purchase shows " + String(id))
		check(not campaign.build(id), "cannot buy twice: " + String(id))
	campaign.save_game()
	for id in [&"infirmary", &"forge", &"map_room"]: campaign.flags.erase("built_" + String(id))
	check(campaign.load_game(), "isolated campaign reloads")
	campaign.changed.emit()
	await process_frame
	for id in [&"infirmary", &"forge", &"map_room"]:
		check(campaign.has_built(id) and art.has_node(String(id)), "saved purchase restored: " + String(id))
	check(art.get_child_count() == 3, "refresh and reload produce exactly one prefab each")
	await walk(Vector3(1.5,0,7.2), Vector2(0,1), 155)
	player._update_interact()
	check(player.interact_target == hub.stations[&"map"], "map remains reachable after purchase and reload")
	check(not hub.stations[&"map"].get_children().filter(func(n): return n is Node3D and n.scene_file_path.begins_with("res://assets/dungeon/") and n.visible).size(), "purchased map has no duplicate table")
	# Bake the same collider source with the raid's agent dimensions; the hub itself has no NPC navigation.
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav.geometry_source_group_name = &"nav_source"
	nav.cell_size = 0.25
	nav.cell_height = 0.25
	nav.agent_height = 2.0
	nav.agent_radius = 0.5
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nav
	hub.add_child(region)
	region.bake_navigation_mesh(false)
	for i in 5: await physics_frame
	var navmap := region.get_navigation_map()
	for dest in [Vector3(14,0,-4.5), Vector3(13,0,4.5), Vector3(1.5,3,18)]:
		var path := NavigationServer3D.map_get_path(navmap, Vector3(5,0,5), dest, true)
		check(not path.is_empty() and path[-1].distance_to(dest) < 1.0, "nav route reaches %s" % dest)
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("OLD BATHS ROOMS " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)
func walk(start: Vector3, direction: Vector2, frames: int) -> void:
	player.global_position = start + Vector3(0,0.1,0)
	player.velocity = Vector3.ZERO
	for i in 8: await physics_frame
	await move(direction, frames)
func move(direction: Vector2, frames: int) -> void:
	var stick := direction.rotated(PI / 4.0)
	if stick.x < 0: Input.action_press("move_left", -stick.x)
	if stick.x > 0: Input.action_press("move_right", stick.x)
	if stick.y < 0: Input.action_press("move_up", -stick.y)
	if stick.y > 0: Input.action_press("move_down", stick.y)
	for i in frames: await physics_frame
	for action in ["move_left", "move_right", "move_up", "move_down"]: Input.action_release(action)
	for i in 10: await physics_frame
	print("  player at ", player.position)
