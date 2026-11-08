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
	_check_pens_layouts()
	await _check_built_raid()
	await _check_pens_raid()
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
	raid.queue_free()
	await _frames(2)


## The pens job swaps only the objective's template and adds its wave; the map stays the same.
func _check_pens_layouts() -> void:
	for seed in range(1, 41):
		var plain := RaidGenerator.generate(seed, &"saltmarket")
		var pens := RaidGenerator.generate(seed, &"saltmarket", {"objective": "pens"})
		var objective: Array = pens.cells.filter(func(c: Dictionary) -> bool: return c.kind == "objective")
		if objective.size() != 1 or objective[0].template != &"pens" or objective[0].get("wave", []).size() != RaidGenerator.PENS_WAVE:
			failures.append("saltmarket/%d: the pens job didn't set up the pens and their wave" % seed)
			return
		var same: bool = plain.cells.size() == pens.cells.size()
		for i in mini(plain.cells.size(), pens.cells.size()):
			same = same and plain.cells[i].pos == pens.cells[i].pos and plain.cells[i].links == pens.cells[i].links \
				and plain.cells[i].enemies == pens.cells[i].enemies
		if not same:
			failures.append("saltmarket/%d: the pens job changed the map" % seed)
			return
	var veteran := RaidGenerator.generate(7, &"saltmarket", {"objective": "pens", "extra_per_ambush": 1})
	var wave: Array = veteran.cells.filter(func(c: Dictionary) -> bool: return c.kind == "objective")[0].wave
	if wave.size() != RaidGenerator.PENS_WAVE + 1:
		failures.append("Veteran's extra enemy doesn't join the pens' wave (%d)" % wave.size())


## A Saltmarket raid with the pens job: the cages build, the locks break one by one, the third
## starts the hold and its wave, and when the time is up the prisoners are through and the
## officer's yard unbars.
func _check_pens_raid() -> void:
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = 4242
	raid.district = &"saltmarket"
	raid.objective = &"pens"
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	var job: Node = raid.pens_job
	if job == null or job.pens.size() != 3 or not raid.depots.is_empty():
		failures.append("the pens raid built no pens job with three cages (%s)" % [job])
		raid.queue_free()
		return
	var player: CharacterBody3D = raid.player
	var map: RID = raid.region.get_navigation_map()
	var start := NavigationServer3D.map_get_closest_point(map, player.global_position)
	for pen: Node3D in job.pens:
		var lock: Vector3 = pen.lock_position()
		var near := NavigationServer3D.map_get_closest_point(map, lock)
		var path := NavigationServer3D.map_get_path(map, start, near, true)
		if near.distance_to(Vector3(lock.x, near.y, lock.z)) > 1.6 or path.is_empty() or path[-1].distance_to(near) > 0.5:
			failures.append("cage %d's lock can't be reached on foot (lock %s, nearest walkable %s, path %d points ending %s, map iteration %d)" % [pen.index, lock, near, path.size(), path[-1] if not path.is_empty() else Vector3.ZERO, NavigationServer3D.map_get_iteration_id(map)])
	var yard = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
	_expect_closed(yard, true, "the yard is barred before the prisoners are out")

	# The sheds' guards, then the locks.
	var shed: Node3D = job.section
	await _teleport(player, shed.global_position)
	for enemy: CharacterBody3D in shed.enemies.duplicate():
		enemy.take_damage(9999.0, player.global_position)
	await _frames(2)
	for i in job.pens.size():
		var pen: Node3D = job.pens[i]
		_expect_true(pen._lock.can_interact(), "cage %d's lock can be broken" % i)
		pen._lock.interact(player)
		await _frames(2)
		_expect_true(pen.open and not pen._lock.can_interact(), "cage %d opens once" % i)
		_expect_true(job.holding == (i == job.pens.size() - 1), "the hold starts with the third lock, not before (lock %d)" % i)
	var alive: int = shed.enemies.filter(func(e: Node3D) -> bool: return e.is_alive()).size()
	_expect_true(shed.state == shed.State.FIGHTING and alive == ceili(shed.wave.size() / 2.0), "the first half of the wave comes in (%d)" % alive)
	await _frames(2)
	_expect_true(job.pens[0].running, "the first prisoner sets off for the far gate")
	_expect_true(not raid.objective_done(), "the job isn't done until the hold is")

	# Time's up: the rest of the wave has come, the prisoners are through, the yard opens.
	player.health = player.max_health
	job.time_left = 0.05
	for i in 60:
		await physics_frame
		if job.freed:
			break
	_expect_true(job.freed and raid.objective_done(), "the hold ends and the prisoners are free")
	_expect_true(shed.enemies.size() == 3 + shed.wave.size(), "the second half of the wave came in (%d)" % shed.enemies.size())
	_expect_closed(yard, false, "the yard opens once they're through")
	raid.queue_free()
	await _frames(2)


func _expect_true(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func _expect_closed(section: Node3D, closed: bool, what: String) -> void:
	var gates: Array = section.gates.filter(func(g: Node3D) -> bool: return g.is_closed())
	if (gates.size() == section.gates.size()) != closed or (not closed and not gates.is_empty()):
		failures.append(what)


func _teleport(player: CharacterBody3D, at: Vector3) -> void:
	player.global_position = at + Vector3(0, 0.2, 0)
	player.reset_physics_interpolation()
	await _frames(4)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
