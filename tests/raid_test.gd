extends SceneTree
## Headless checks for procedural raids: determinism, layout rules, navmesh reachability,
## and the ambush → objective → officer → exit flow.
## Run: godot --headless --path . -s res://tests/raid_test.gd

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_templates()
	_check_layouts()
	await _check_built_raid()
	if failures.is_empty():
		print("RAID TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _check_templates() -> void:
	for id: StringName in SectionTemplates.TEMPLATES:
		var rows: Array = SectionTemplates.TEMPLATES[id].rows
		if rows.size() != 8 or rows.any(func(r: String) -> bool: return r.length() != 8):
			failures.append("template %s is not 8x8" % id)
			continue
		for i in [3, 4]:
			for tile: String in [rows[0][i], rows[7][i], rows[i][0], rows[i][7]]:
				if RaidGenerator.PROPS.has(tile) and RaidGenerator.PROPS[tile][1] != Vector3.ZERO:
					failures.append("template %s blocks an edge opening with '%s'" % [id, tile])


func _check_layouts() -> void:
	var a := RaidGenerator.generate(1234, &"quays")
	var b := RaidGenerator.generate(1234, &"quays")
	if var_to_str(a) != var_to_str(b):
		failures.append("same seed gave different layouts")
	if var_to_str(a) == var_to_str(RaidGenerator.generate(1235, &"quays")):
		failures.append("different seeds gave the same layout")

	for district: StringName in [&"quays", &"saltmarket", &"tanners_row"]:
		for seed in range(1, 201):
			var layout := RaidGenerator.generate(seed, district)
			var cells: Array = layout.cells
			var kinds := cells.map(func(c: Dictionary) -> String: return c.kind)
			if cells.size() < 6 or cells.size() > 9:
				failures.append("%s/%d: %d sections" % [district, seed, cells.size()])
			for kind in ["start", "objective", "officer"]:
				if kinds.count(kind) != 1:
					failures.append("%s/%d: %d '%s' sections" % [district, seed, kinds.count(kind), kind])
			var by_pos := {}
			for c: Dictionary in cells:
				by_pos[c.pos] = c
			for c: Dictionary in cells:
				for dir: Vector2i in c.links:
					var other: Dictionary = by_pos.get(c.pos + dir, {})
					if other.is_empty() or not (-dir in other.links):
						failures.append("%s/%d: one-way or dangling link at %s" % [district, seed, c.pos])
			if failures.size() > 10:
				return


func _check_built_raid() -> void:
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = 4242
	raid.district = &"saltmarket"
	var results := []
	raid.finished.connect(func(won: bool) -> void: results.append(won))
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	if not raid.nav_ready:
		failures.append("navmesh never finished baking")
		return
	if raid.depots.size() != 3 or raid.exit == null:
		failures.append("objective (%d depots) or exit missing" % raid.depots.size())
		return

	# Every section reachable from the start on the navmesh.
	var player: CharacterBody3D = raid.player
	var map: RID = raid.region.get_navigation_map()
	var start := NavigationServer3D.map_get_closest_point(map, player.global_position)
	for section in raid.sections:
		var goal: Vector3 = section.global_position
		if not section.spawns.is_empty():
			goal = section.spawns[0]
		elif section.special_spot != Vector3.ZERO:
			goal = section.special_spot
		goal = NavigationServer3D.map_get_closest_point(map, goal)
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		if path.is_empty() or path[-1].distance_to(goal) > 0.5:
			failures.append("section %s unreachable" % section.name)

	# Ambush: walking into a fight section shuts its gates until everything is dead.
	var fight = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "combat")[0]
	await _teleport(player, fight.global_position)
	if fight.state != fight.State.FIGHTING or not fight.gates.all(func(g: Node3D) -> bool: return g.is_closed()):
		failures.append("ambush did not spring and shut the gates")
	player.health = 50.0
	for enemy: CharacterBody3D in fight.enemies.duplicate():
		enemy.take_damage(9999.0, player.global_position)
	await _frames(2)
	if fight.state != fight.State.CLEARED:
		failures.append("fight section not cleared after its enemies died")
	if not is_equal_approx(player.health, 65.0):
		failures.append("clearing an ambush did not give the breather (health %.1f)" % player.health)

	# Yard stays barred until the stores burn.
	var yard = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
	if not yard.gates.all(func(g: Node3D) -> bool: return g.is_closed()):
		failures.append("yard not barred before the objective")
	for depot in raid.depots:
		depot.interact(player)
	if not raid.objective_done() or yard.gates.any(func(g: Node3D) -> bool: return g.is_closed()):
		failures.append("yard did not open after the stores burned")

	# Officer down opens the exit; using it wins the raid.
	await _teleport(player, yard.global_position)
	if raid.exit.can_interact():
		failures.append("exit open before the officer fell")
	for enemy: CharacterBody3D in yard.enemies.duplicate():
		if enemy.scene_file_path.ends_with("officer.tscn"):
			enemy.take_damage(9999.0, player.global_position)
	await _frames(2)
	if not raid.exit.can_interact():
		failures.append("exit did not open after the officer fell")
	raid.exit.interact(player)
	await _frames(2)
	if results != [true]:
		failures.append("raid did not finish as won (%s)" % [results])


func _teleport(player: CharacterBody3D, at: Vector3) -> void:
	player.global_position = at + Vector3(0, 0.2, 0)
	player.reset_physics_interpolation()
	await _frames(4)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
