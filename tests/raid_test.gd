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
	_check_lowtown_templates()
	_check_cold_cellar_layouts()
	for district: StringName in [&"shambles", &"weavers_steps", &"candle_lane", &"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep"]:
		await _check_lowtown_raid(district)
	await _check_cold_cellar_raid()
	await _check_quays_operation()
	await _check_operations()
	await _check_events()
	await _check_side_goal()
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
				if _solid(tile):
					failures.append("template %s blocks an edge opening with '%s'" % [id, tile])


## A tile nobody walks through: a prop with a collider, a brazier, a cage or the stores.
func _solid(tile: String) -> bool:
	return tile in ["f", "P", "o"] or (RaidGenerator.PROPS.has(tile) and RaidGenerator.PROPS[tile][1] != Vector3.ZERO)


## Low Town's districts: every section they name exists, and each of their fight templates has
## enemy spawns, a fire for light, and no floor cut off from the openings.
func _check_lowtown_templates() -> void:
	# Low Town, and the Terraces' and Citadel's own places since.
	for district: StringName in [&"shambles", &"weavers_steps", &"candle_lane", &"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep"]:
		var data := DistrictData.get_district(district)
		for key in ["name", "tier", "service", "officer", "officer_line", "flavor", "tip", "rumour", "card", "sections", "pool"]:
			if not data.has(key):
				failures.append("%s has no %s" % [district, key])
		_expect_true(data.get("officer_health", 1.0) > 1.0, "%s's officer is a little tougher than the Waterside's" % district)
		_expect_true(data.pool.has(&"grenadier"), "%s's garrison has grenadiers" % district)
		for enemy: StringName in data.pool:
			_expect_true(load("res://scripts/raid/raid_section.gd").ENEMIES.has(enemy), "%s's %s is a real enemy" % [district, enemy])
		for id: StringName in data.sections:
			if not SectionTemplates.TEMPLATES.has(id):
				failures.append("%s names a missing template %s" % [district, id])
				continue
			var rows: Array = SectionTemplates.TEMPLATES[id].rows
			var spawns := 0
			var fires := 0
			for row: String in rows:
				spawns += row.count("s")
				fires += row.count("f")
			_expect_true(spawns >= 2 and fires >= 1, "template %s has spawns (%d) and a fire (%d)" % [id, spawns, fires])
			# Every open tile joins up with the openings.
			var seen := {}
			var todo: Array[Vector2i] = [Vector2i(3, 0)]
			while not todo.is_empty():
				var at: Vector2i = todo.pop_back()
				if seen.has(at) or at.x < 0 or at.y < 0 or at.x > 7 or at.y > 7 or _solid(rows[at.y][at.x]):
					continue
				seen[at] = true
				todo.append_array([at + Vector2i.LEFT, at + Vector2i.RIGHT, at + Vector2i.UP, at + Vector2i.DOWN])
			var open := 0
			for y in 8:
				for x in 8:
					open += 0 if _solid(rows[y][x]) else 1
			_expect_true(open == seen.size(), "template %s has floor cut off from the openings (%d of %d reached)" % [id, seen.size(), open])
	# Every district's arena: its officer's spot, the exit's mark, guards' spawns, light, and no
	# floor cut off from the openings.
	for district: StringName in DistrictData.DISTRICTS:
		var yard: StringName = DistrictData.get_district(district).get("yard", &"yard")
		if not SectionTemplates.TEMPLATES.has(yard):
			failures.append("%s names a missing arena %s" % [district, yard])
			continue
		var rows: Array = SectionTemplates.TEMPLATES[yard].rows
		var all := "".join(rows)
		_expect_true(all.count("O") == 1 and all.count("x") == 1 and all.count("s") >= 2 and all.count("f") >= 1,
			"arena %s has its officer, its exit mark, spawns and a fire" % yard)
		var seen := {}
		var todo: Array[Vector2i] = [Vector2i(3, 0)]
		while not todo.is_empty():
			var at: Vector2i = todo.pop_back()
			if seen.has(at) or at.x < 0 or at.y < 0 or at.x > 7 or at.y > 7 or _solid(rows[at.y][at.x]):
				continue
			seen[at] = true
			todo.append_array([at + Vector2i.LEFT, at + Vector2i.RIGHT, at + Vector2i.UP, at + Vector2i.DOWN])
		var open := 0
		for y in 8:
			for x in 8:
				open += 0 if _solid(rows[y][x]) else 1
		_expect_true(open == seen.size(), "arena %s has floor cut off (%d of %d)" % [yard, seen.size(), open])
	for id: StringName in [&"pens", &"cold_cellar"]:
		_expect_true(RaidGenerator.frees_prisoners(id), "%s frees prisoners" % id)
	_expect_true(not RaidGenerator.frees_prisoners(&"depot"), "the stores free nobody")
	var cages := 0
	for row: String in SectionTemplates.TEMPLATES[&"cold_cellar"].rows:
		cages += row.count("P")
	_expect_true(cages == 1, "the cold cellar has one cell (%d)" % cages)


func _check_layouts() -> void:
	var a := RaidGenerator.generate(1234, &"quays")
	var b := RaidGenerator.generate(1234, &"quays")
	if var_to_str(a) != var_to_str(b):
		failures.append("same seed gave different layouts")
	if var_to_str(a) == var_to_str(RaidGenerator.generate(1235, &"quays")):
		failures.append("different seeds gave the same layout")

	for district: StringName in DistrictData.DISTRICTS:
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
	var first: Dictionary = root.get_node("Story").tracker_entries()[0]
	_expect_true(first.id == &"raid" and first.step == "Fire the Varn stores" and first.progress == "0 / 3" and raid.current_goal()[1] == "Varn stores",
		"the tracker leads with the raid's job, and the marker points to a store (%s)" % [first])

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

	# Things in the world: a notice board, a courier's satchel and two or three crates, each on a
	# reachable floor; reading, searching and smashing do what they say.
	var world: Dictionary = raid.world
	_expect_true(world.board != null and world.satchel != null and world.crates.size() >= 2 and world.notice.begins_with("Salt is"),
		"a raid has its board, satchel and crates (%s crates)" % world.crates.size())
	var things: Array = [world.board, world.satchel] + world.crates
	for thing: Node3D in things:
		if thing == null:
			continue
		var at := NavigationServer3D.map_get_closest_point(map, thing.global_position)
		var way := NavigationServer3D.map_get_path(map, start, at, true)
		_expect_true(not way.is_empty() and way[-1].distance_to(at) < 0.5 and at.distance_to(thing.global_position) < 2.0,
			"%s can be reached (%.1f m off)" % [thing.prompt, at.distance_to(thing.global_position)])
	var coins_before: int = raid.coins_found
	world.crates[0].interact(player)
	world.satchel.interact(player)
	await _frames(2)
	_expect_true(raid.coins_found > coins_before and not world.crates[0].has_node("Crate") and not world.crates[0].can_interact(),
		"smashing a crate and searching the satchel pay a little coin")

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
	# The Tallow grudge: two more gang toughs, all in one fight that isn't the yard.
	var plain := RaidGenerator.generate(7, &"saltmarket", {})
	var grudged := RaidGenerator.generate(7, &"saltmarket", {"tallow_toughs": 2})
	var grown: Array = []
	for i in plain.cells.size():
		var more: int = grudged.cells[i].enemies.size() - plain.cells[i].enemies.size()
		if more != 0:
			grown.append([more, grudged.cells[i].kind, grudged.cells[i].enemies.slice(-2)])
	_expect_true(grown.size() == 1 and grown[0][0] == 2 and grown[0][1] != "officer" and grown[0][2] == [&"gang_tough", &"gang_tough"],
		"the Tallow grudge puts two toughs in one fight (%s)" % [grown])
	# The Commission's hunter: one of him, in a fight that isn't the yard.
	var hunted := RaidGenerator.generate(7, &"saltmarket", {"hunter": true})
	var found: Array = []
	for cell: Dictionary in hunted.cells:
		if &"hunter" in cell.enemies:
			found.append(cell.kind)
	_expect_true(found.size() == 1 and found[0] != "officer", "the hunter joins one fight, not the yard (%s)" % [found])
	# Going quiet: one fewer in every ambush of two or more; the officer's yard as it was.
	var loud := RaidGenerator.generate(7, &"saltmarket", {})
	var hushed := RaidGenerator.generate(7, &"saltmarket", {"quiet": true})
	var fewer := true
	for i in loud.cells.size():
		var want: int = loud.cells[i].enemies.size() - (1 if loud.cells[i].enemies.size() > 1 and loud.cells[i].kind != "officer" else 0)
		fewer = fewer and hushed.cells[i].enemies.size() == want
	_expect_true(fewer, "going quiet takes one man from every ambush of two or more")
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
	await _nav_settled(raid)  # a fresh bake takes the map a few frames to sync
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


## The cold cellar job (The Lad on the Stair) swaps the Shambles' objective for its one cell and
## adds the wave; the map stays the same.
func _check_cold_cellar_layouts() -> void:
	for seed in range(1, 41):
		var plain := RaidGenerator.generate(seed, &"shambles")
		var cellar := RaidGenerator.generate(seed, &"shambles", {"objective": "cold_cellar"})
		var objective: Array = cellar.cells.filter(func(c: Dictionary) -> bool: return c.kind == "objective")
		if objective.size() != 1 or objective[0].template != &"cold_cellar" or objective[0].get("wave", []).size() != RaidGenerator.PENS_WAVE:
			failures.append("shambles/%d: the cold cellar job didn't set up the cellar and its wave" % seed)
			return
		var same: bool = plain.cells.size() == cellar.cells.size()
		for i in mini(plain.cells.size(), cellar.cells.size()):
			same = same and plain.cells[i].pos == cellar.cells[i].pos and plain.cells[i].enemies == cellar.cells[i].enemies
		if not same:
			failures.append("shambles/%d: the cold cellar job changed the map" % seed)
			return


## A Low Town raid builds, every section can be walked to, its fights hold Low Town's enemies,
## and its officer comes out with the district's extra health.
func _check_lowtown_raid(district: StringName) -> void:
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = 31 + district.length()
	raid.district = district
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	await _nav_settled(raid)
	if not raid.nav_ready or raid.depots.size() != 3 or raid.exit == null:
		failures.append("%s: the raid didn't build (nav %s, %d depots)" % [district, raid.nav_ready, raid.depots.size()])
		raid.queue_free()
		await _frames(2)
		return
	var player: CharacterBody3D = raid.player
	var map: RID = raid.region.get_navigation_map()
	var start := NavigationServer3D.map_get_closest_point(map, player.global_position)
	for section in raid.sections:
		var goal: Vector3 = section.spawns[0] if not section.spawns.is_empty() else section.global_position
		if section.spawns.is_empty() and section.special_spot != Vector3.ZERO:
			goal = section.special_spot
		goal = NavigationServer3D.map_get_closest_point(map, goal)
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		if path.is_empty() or path[-1].distance_to(goal) > 0.5:
			failures.append("%s: section %s unreachable" % [district, section.name])
	var data := DistrictData.get_district(district)
	var templates: Array = raid.layout.cells.filter(func(c: Dictionary) -> bool: return c.kind == "combat").map(func(c: Dictionary) -> StringName: return c.template)
	_expect_true(templates.all(func(t: StringName) -> bool: return t in data.sections), "%s's fights use its own templates (%s)" % [district, templates])
	# The officer: walk into the yard (its gate is only barred to the way in) and he comes out tougher.
	player.damage_taken_mult = 0.0
	var yard = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
	await _teleport(player, yard.global_position)
	var officers: Array = yard.enemies.filter(func(e: Node3D) -> bool: return e.scene_file_path.ends_with("officer.tscn"))
	_expect_true(officers.size() == 1 and is_equal_approx(officers[0].max_health, 300.0 * data.officer_health) and is_equal_approx(officers[0].health, officers[0].max_health),
		"%s's officer has %.0f%% health (%s)" % [district, data.officer_health * 100.0, officers.map(func(o: Node3D) -> float: return o.max_health)])
	raid.queue_free()
	await _frames(2)


## The Lad on the Stair's job as a campaign raid would run it: the quest's step gives the
## Shambles the cold cellar, with Pim Arlan in its one cell. One lock starts the hold; when it's
## over he's through, the quest's flag is set and the yard opens.
func _check_cold_cellar_raid() -> void:
	var campaign: Node = root.get_node("Campaign")
	var story: Node = root.get_node("Story")
	var raid_state: Node = root.get_node("Raid")
	campaign.save_path = "user://test_raid_save.json"
	campaign.new_campaign()
	story.start_after_prologue()
	story.talked_to("pell")
	for id: StringName in [&"quays", &"saltmarket"]:
		campaign.hold[id] = 0
	story.set_flag("anything")
	_expect_true(story.is_step(&"lad_on_stair", 0), "Low Town opening starts The Lad on the Stair")
	story.talked_to("pell", "lad_on_stair")
	story.track(&"lad_on_stair")
	_expect_true(story.job_in(&"shambles").get("objective", "") == "cold_cellar", "the quest gives the Shambles the cold cellar (%s)" % [story.job_in(&"shambles")])
	raid_state.begin(&"shambles", "brenner", 4343)
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.show_card = false
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	await _nav_settled(raid)
	var job: Node = raid.pens_job
	if job == null or job.pens.size() != 1 or not raid.depots.is_empty():
		failures.append("the cold cellar raid built no job with one cell (%s)" % [job])
		raid_state.end()
		raid.queue_free()
		await _frames(2)
		return
	var pen: Node3D = job.pens[0]
	_expect_true(pen.who == &"arlan" and pen.prisoner.model == load("res://assets/characters/Knight.glb") and "Knight_Helmet" in pen.prisoner.hidden_parts,
		"Pim Arlan sits in the cell, a knight without his helmet (%s)" % pen.who)
	_expect_true(job.quest == &"lad_on_stair" and job.job.flag == "arlan_freed", "the job answers The Lad on the Stair (%s, %s)" % [job.quest, job.job.flag])
	var player: CharacterBody3D = raid.player
	player.damage_taken_mult = 0.0
	var map: RID = raid.region.get_navigation_map()
	var start := NavigationServer3D.map_get_closest_point(map, player.global_position)
	var lock: Vector3 = pen.lock_position()
	var near := NavigationServer3D.map_get_closest_point(map, lock)
	var path := NavigationServer3D.map_get_path(map, start, near, true)
	_expect_true(near.distance_to(Vector3(lock.x, near.y, lock.z)) <= 1.6 and not path.is_empty() and path[-1].distance_to(near) <= 0.5, "the cell's lock can be reached on foot")
	var yard = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
	_expect_closed(yard, true, "the yard is barred before he's out")
	var cellar: Node3D = job.section
	await _teleport(player, cellar.global_position)
	var line: Array = story.tracker_entries().filter(func(e: Dictionary) -> bool: return e.id == &"lad_on_stair")
	_expect_true(line.size() == 1 and line[0].step == "Break the lock on his cell" and line[0].progress == "", "the tracker asks for one lock, with no count (%s)" % [line])
	for enemy: CharacterBody3D in cellar.enemies.duplicate():
		enemy.take_damage(9999.0, player.global_position)
	await _frames(2)
	pen._lock.interact(player)
	await _frames(2)
	_expect_true(pen.open and job.holding, "the one lock starts the hold")
	line = story.tracker_entries().filter(func(e: Dictionary) -> bool: return e.id == &"lad_on_stair")
	_expect_true(line.size() == 1 and line[0].step == "Hold until he's through", "the tracker says to hold until he's through (%s)" % [line])
	await _frames(4)
	_expect_true(pen.running, "Arlan sets off for the far gate")
	job.time_left = 0.05
	for i in 60:
		await physics_frame
		if job.freed:
			break
	_expect_true(job.freed and raid.objective_done() and campaign.flags.has("arlan_freed"), "the hold ends, he's free, and the quest's flag is set")
	_expect_true(story.is_step(&"lad_on_stair", 2), "the quest moves on to talking to him at the Old Baths")
	_expect_closed(yard, false, "the yard opens once he's through")
	raid_state.end()
	raid.queue_free()
	await _frames(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))


## The Quays as a three-raid operation: the second raid's dispatch chest, told step by step on
## the tracker's raid line, with the marker moving from the counting house to the chest, the
## yard and the way out; and Strand's squad in the third.
## Every district's operation: three different jobs, a rearguard twice, then the officer (or
## his squad). And a target job, built: the lieutenant stands in the objective section with his
## name over him, and his death opens the yard.
func _check_operations() -> void:
	for district: StringName in DistrictData.DISTRICTS:
		var kinds := []
		var holders := []
		for hold in [3, 2, 1]:
			var stage := DistrictOperation.at_hold(district, hold)
			kinds.append(stage.get("objective", &""))
			holders.append(stage.get("encounter", "?"))
		_expect_true(kinds[0] != kinds[1] and kinds[1] != kinds[2] and kinds[0] != kinds[2] and not &"" in kinds
			and holders[0] == "rearguard" and holders[1] == "rearguard" and holders[2] != "rearguard",
			"%s: three different jobs, the officer only in the last (%s, %s)" % [district, kinds, holders])
	# Each stage leans the pool: regulars, then specialists, then heavies.
	var base: Dictionary = DistrictData.get_district(&"tanners_row").pool
	var leaned := [DistrictOperation.at_hold(&"tanners_row", 3).pool, DistrictOperation.at_hold(&"tanners_row", 2).pool, DistrictOperation.at_hold(&"tanners_row", 1).pool]
	_expect_true(leaned[0][&"footman"] == base[&"footman"] * 3 and leaned[1][&"crossbowman"] == base[&"crossbowman"] * 3
		and leaned[2][&"shock_trooper"] == base[&"shock_trooper"] * 3 and leaned[2][&"footman"] == base[&"footman"],
		"each stage leans the pool toward its soldiers (%s)" % [leaned])
	_expect_true(DistrictOperation.at_hold(&"bourse", 3).get("extra", 0) == 1 and DistrictOperation.at_hold(&"bourse", 2).get("extra", 0) == 0
		and DistrictOperation.at_hold(&"shambles", 3).get("extra", 0) == 0, "the Terraces' first stage brings one more man an ambush")
	root.get_node("Raid").end()  # outside the campaign: the stage comes from raid.stage
	root.get_node("Story").tips_seen.erase(&"lieutenant")
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = 77
	raid.district = &"saltmarket"
	raid.stage = 2
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	_expect_true(&"lieutenant" in root.get_node("Story").tips_seen, "a target job opens with the named man's tip")
	var objective: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "objective")[0]
	var yard: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
	await _teleport(raid.player, objective.global_position)
	var lieutenant: Node3D = raid._lieutenant()
	var line: Dictionary = root.get_node("Story").tracker_entries()[0]
	_expect_true(lieutenant != null and line.step == "Kill Weighmaster Brede" and raid.current_goal()[1] == "Weighmaster Brede",
		"a target job: the lieutenant is up and the tracker names him (%s)" % [line])
	if lieutenant:
		lieutenant.take_damage(99999.0, raid.player.global_position)
		await _idle(2)
	_expect_true(raid.objective_done() and yard.gates.all(func(g: Node3D) -> bool: return not g.is_closed()),
		"his death does the job and opens the yard")
	raid.queue_free()
	await _frames(3)


## Raid events: the bell rings at the job and sends men to the yard unless its rope is cut;
## the patrol comes once the job is done; the prisoner can be cut loose.
func _check_events() -> void:
	root.get_node("Raid").end()
	var story: Node = root.get_node("Story")
	for id: StringName in [&"bell", &"patrol", &"prisoner"]:
		story.tips_seen.erase(id)
	for kind: String in ["bell", "patrol", "prisoner"]:
		var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
		raid.raid_seed = 4242
		raid.district = &"saltmarket"
		raid.event = kind
		raid.finished.connect(func(_won: bool) -> void: pass)
		root.add_child(raid)
		for i in 600:
			await physics_frame
			if raid.nav_ready:
				break
		await _frames(3)
		var events: Node = raid.events
		var job: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "objective")[0]
		var yard: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
		match kind:
			"bell":
				var before: int = yard.enemy_ids.size()
				job._on_body_entered(raid.player)
				_expect_true(events.bell_left > 0.0 and raid.current_goal()[1] == "Bell-rope", "the bell rings at the job and marks its rope")
				_expect_true(&"bell" in story.tips_seen, "the bell brings its tip")
				events._process(BELL_SKIP)
				_expect_true(yard.enemy_ids.size() == before + events.REINFORCEMENTS, "the bell rung out sends men to the yard (%d -> %d)" % [before, yard.enemy_ids.size()])
			"patrol":
				await _teleport(raid.player, job.global_position)
				for enemy in job.enemies.duplicate():
					enemy.take_damage(99999.0, raid.player.global_position)
				for depot in raid.depots:
					depot.interact(raid.player)
				await _idle(2)
				events._process(0.1)
				events._process(events.PATROL_AFTER + 0.1)
				_expect_true(events.kind == "patrolled" and job.living_count() == events.PATROL, "a patrol comes on you once the job's done (%s, %d)" % [events.kind, job.living_count()])
				_expect_true(&"patrol" in story.tips_seen, "the patrol brings its tip")
			"prisoner":
				_expect_true(events.thing != null and events.thing.can_interact(), "a prisoner waits to be cut loose")
				# Coming into his fight brings his tip; an elite in it brings the elite's, and each
				# district's own man his own.
				var held: Node3D = events.thing.get_parent()
				_expect_true(not &"prisoner" in story.tips_seen, "the prisoner's tip waits until you come near him")
				held.elite_chance = 1.0
				story.tips_seen.erase(&"elite")
				held._on_body_entered(raid.player)
				_expect_true(&"prisoner" in story.tips_seen, "coming on the prisoner brings his tip")
				_expect_true(held.enemies.any(func(e: Node) -> bool: return e.elite != &"") and &"elite" in story.tips_seen, "an elite in the ambush brings the elite tip")
				var own: Array[StringName] = [&"warden", &"tallow_lad", &"duellist", &"pavisier"]
				for id: StringName in own:
					story.tips_seen.erase(id)
				held.spawn_wave(own, held.spawns)
				_expect_true(own.all(func(id: StringName) -> bool: return id in story.tips_seen), "each district's own man brings his tip the first time (%s)" % [story.tips_seen])
				events.thing.interact(raid.player)
				_expect_true(not events.thing.can_interact(), "cut loose once")
		raid.queue_free()
		await _frames(3)


const BELL_SKIP := 61.0


## A side goal in a campaign raid: smash every crate and it's done. The tracker carries it under
## the job; the raid opens with its tip, and the tips for the smoke bombs and draughts on the belt.
func _check_side_goal() -> void:
	var raid_state: Node = root.get_node("Raid")
	var story: Node = root.get_node("Story")
	var items: Node = root.get_node("Items")
	for id: StringName in [&"side_goal", &"smoke", &"draught"]:
		story.tips_seen.erase(id)
	items.belt.clear()
	items.belt.append_array([&"smoke_bomb", &"draught"])
	raid_state.begin(&"saltmarket", "brenner", 4242)
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.show_card = false
	raid.event = ""
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	_expect_true([&"side_goal", &"smoke", &"draught"].all(func(id: StringName) -> bool: return id in story.tips_seen),
		"the raid opens with the side goal's tip and the belt's (%s)" % [story.tips_seen])
	var side := func() -> String: return story.tracker_entries()[0].get("side", "")
	_expect_true(side.call().begins_with("Side goal: "), "the tracker shows the side goal under the job (%s)" % side.call())
	raid_state.side = &"crates"
	raid_state.side_done = false
	await _idle(2)
	_expect_true(side.call() == "Side goal: Smash every crate (20 coin)", "the tracker names the crates goal and its pay (%s)" % side.call())
	for crate: Node3D in raid.world.crates:
		_expect_true(not raid_state.side_done, "the crates goal waits for the last crate")
		crate.interact(raid.player)
	_expect_true(raid_state.side_done, "smashing every crate does the side goal")
	await _idle(2)
	_expect_true(side.call() == "Side goal done", "the tracker marks the side goal done (%s)" % side.call())
	raid.queue_free()
	await _frames(3)
	raid_state.end()
	items.belt.clear()


func _check_quays_operation() -> void:
	var campaign: Node = root.get_node("Campaign")
	var story: Node = root.get_node("Story")
	var raid_state: Node = root.get_node("Raid")
	campaign.new_campaign()
	story.start_after_prologue()
	campaign.hold[&"quays"] = 2
	_expect_true(campaign.raid_data(&"quays").title == "2 / 3 · Take his measure", "Hold 2 is the operation's second raid")
	raid_state.begin(&"quays", "brenner", 5151)
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.show_card = false
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	var job: Node = raid.dispatch_job
	if job == null:
		failures.append("the Quays' second raid has no dispatch chest")
		raid.queue_free()
		await _idle(2)
		return
	var line := func() -> Dictionary: return story.tracker_entries()[0]
	_expect_true(line.call().title == "2 / 3 · Take his measure" and line.call().step == "Clear the counting house" and raid.current_goal()[1] == "Counting house",
		"first the counting house (%s)" % [line.call()])
	job.chest.visible = true
	await _idle(2)
	_expect_true(line.call().step.begins_with("Press ") and raid.current_goal()[1] == "Dispatch chest", "then the chest (%s)" % [line.call()])
	job._take(job.chest)
	await _idle(2)
	_expect_true(line.call().step == "Hold the dispatches" and line.call().progress.ends_with("left") and raid.current_goal().is_empty(), "then the hold (%s)" % [line.call()])
	job.complete = true
	await _idle(2)
	_expect_true(line.call().step == "Clear the cellar rearguard" and raid.current_goal()[1] == "The yard", "then the rearguard's yard (%s)" % [line.call()])
	raid.exit.active = true
	await _idle(2)
	_expect_true(line.call().step == "Get out through the cellar hatch" and raid.current_goal()[1] == "Cellar exit", "then the way out")
	raid.queue_free()
	await _frames(3)
	_expect_true(story.tracker_entries().all(func(e: Dictionary) -> bool: return e.id != &"raid"), "the raid's line goes with the raid")
	campaign.hold[&"quays"] = 1
	var last: Dictionary = campaign.raid_data(&"quays")
	_expect_true(last.encounter == "strand" and last.officer == "Captain Ebbe Strand", "Hold 1 brings Strand himself")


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


## Idle frames, for what a scene updates in _process (physics can run several to one).
func _idle(count: int) -> void:
	for i in count:
		await process_frame


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


## The map takes a raid's baked floor a few frames after the bake (it syncs on a worker thread,
## later on a busy machine): wait for it, two seconds at most, before asking the way.
func _nav_settled(raid: Node3D) -> void:
	var map: RID = raid.region.get_navigation_map()
	for i in 120:
		if NavigationServer3D.map_get_iteration_id(map) > 0 \
				and NavigationServer3D.map_get_closest_point_owner(map, raid.player.global_position) == raid.region.get_rid():
			return
		await physics_frame
