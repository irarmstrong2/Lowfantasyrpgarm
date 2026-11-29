extends SceneTree
## Stairs: builds the Weavers' Steps section (scripts/raid/section_templates.gd "weavers_stairs"),
## walks the player up its north stone stair ("Z", rising west to the house wall) and checks he
## reaches the top; then bakes the raid's navmesh settings over it and checks a path runs from
## the street up onto the stair, so enemies can follow.
## Run: godot --headless --path . -s res://tests/stairs_test.gd

const ISO_YAW := PI / 4.0
## The north stair's tile (row 1, col 1) in the section at cell (0, 0).
const STAIR := Vector3(-7.5, 0.0, -7.5)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures: Array[String] = []
	var raid := Node3D.new()
	root.add_child(raid)
	var layout := {"seed": 1, "cells": [{"pos": Vector2i.ZERO, "kind": "combat", "template": &"weavers_stairs", "enemies": [], "links": []}]}
	RaidGenerator.build(layout, raid)

	var player: CharacterBody3D = load("res://scenes/player.tscn").instantiate()
	raid.add_child(player)
	player.global_position = STAIR + Vector3(4.0, 0.1, 0.0)
	for i in 10:
		await physics_frame

	# Walk due west (the stick turned back through the camera's 45 degrees).
	var stick := Vector2(-1, 0).rotated(ISO_YAW)  # (x, z): a turn about +y is the other way in 2D
	Input.action_press("move_left", -stick.x)
	Input.action_press("move_up", -stick.y)
	var highest := 0.0
	for i in 240:
		await physics_frame
		highest = maxf(highest, player.global_position.y)
	Input.action_release("move_left")
	Input.action_release("move_up")
	print("  stair: highest %.2f m, ended at %s" % [highest, player.global_position])
	if highest < 2.2:
		failures.append("the player didn't climb the stone stair (highest %.2f m of 3)" % highest)
	if player.global_position.x > STAIR.x:
		failures.append("the player didn't reach the stair head by the wall (x %.2f)" % player.global_position.x)
	if player.global_position.x < STAIR.x - 1.6 or player.global_position.y < 1.5:
		failures.append("the player went off the stair head over the wall (ended at %s)" % player.global_position)
	# Off the side at the top: the rails keep him on the stair, not up on the wall beside it.
	Input.action_press("move_up", 1.0)
	Input.action_press("move_right", 1.0)  # with move_up: due north (-z) on the ground
	for i in 90:
		await physics_frame
	Input.action_release("move_up")
	Input.action_release("move_right")
	if player.global_position.y > 3.3 or player.global_position.z < STAIR.z - 1.0:
		failures.append("the player got off the stair's side onto the wall (at %s)" % player.global_position)

	# The navmesh, baked as the raid bakes it (scenes/raid/raid.tscn), reaches the stair head.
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
	raid.add_child(region)
	region.bake_navigation_mesh(false)
	for i in 5:
		await physics_frame
	var map := region.get_navigation_map()
	var top := NavigationServer3D.map_get_closest_point(map, STAIR + Vector3(-0.9, 2.6, 0.0))
	var path := NavigationServer3D.map_get_path(map, STAIR + Vector3(4.0, 0.0, 0.0), top, true)
	print("  navmesh: stair head at %s, path of %d points ending %s" % [top, path.size(), path[-1] if not path.is_empty() else Vector3.ZERO])
	if top.y < 2.0:
		failures.append("the navmesh doesn't cover the stair head (nearest point %s)" % top)
	elif path.is_empty() or path[-1].distance_to(top) > 0.3:
		failures.append("no navmesh path from the street up the stair")

	if failures.is_empty():
		print("STAIRS TEST PASSED")
	else:
		for f in failures:
			print("FAIL: " + f)
		print("STAIRS TEST FAILED")
	quit(0 if failures.is_empty() else 1)
