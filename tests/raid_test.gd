extends SceneTree
## Headless checks for procedural raids: determinism, layout rules, navmesh reachability,
## and the ambush → objective → officer → exit flow.
## Run: godot --headless --path . -s res://tests/raid_test.gd

var failures: Array[String] = []
## The rebellion's jobs (scripts/raid/rebel_job.gd), and a district and stage that has each.
const REBEL_JOBS := {&"gallows": [&"saltmarket", 2], &"collaborator": [&"candle_lane", 2], &"bread": [&"shambles", 1], &"armoury": [&"tanners_row", 2]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_templates()
	_check_quays_map()
	_check_layouts()
	_check_pens_layouts()
	await _check_open_maps()
	await _check_built_raid()
	await _check_warehouse_fire()
	await _check_posts()
	await _check_pens_raid()
	_check_lowtown_templates()
	_check_prop_gaps()
	_check_cold_cellar_layouts()
	for district: StringName in [&"shambles", &"weavers_steps", &"candle_lane", &"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep"]:
		await _check_lowtown_raid(district)
	await _check_cold_cellar_raid()
	await _check_quays_operation()
	await _check_operations()
	await _check_gallows()
	await _check_collaborator()
	await _check_stores(&"bread")
	await _check_stores(&"armoury")
	await _check_rebellion_outcomes()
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
		# Hand-built rooms open where their place does (_check_quays_map).
		if SectionTemplates.TEMPLATES[id].get("map", false):
			continue
		for i in [3, 4]:
			for tile: String in [rows[0][i], rows[7][i], rows[i][0], rows[i][7]]:
				if _solid(tile):
					failures.append("template %s blocks an edge opening with '%s'" % [id, tile])


## The hand-built Quays (DistrictMaps): each stage's route steps square to square, every doorway
## between two places is a gate's width (two tiles walkable on both sides), two squares of one place
## open into each other, rooms with men have spots for them, and each objective has its things.
func _check_quays_map() -> void:
	var maps: Script = load("res://scripts/raid/district_maps.gd")
	# Every hand-built district (the Quays, Saltmarket), each stage and each quest job with its own route.
	for district: StringName in maps.MAPS:
		var plans: Array = [[1, &""], [2, &""], [3, &""]]
		for job: StringName in maps.MAPS[district].get("jobs", {}):
			plans.append([1, job])
		for plan: Array in plans:
			_check_map_route(maps, district, plan[0], plan[1])


## One route of a hand-built district: its steps, doorways, men's spots, objective and hatch.
func _check_map_route(maps: Script, district: StringName, stage: int, job: StringName) -> void:
	# What each job's objective room needs: three stacks, a chest, guard posts, gallows spots, cages.
	var need_for := {&"depot": "o", &"dispatches": "x", &"checkpoint": "G", &"gallows": "v", &"pens": "P",
		&"armoury": "v", &"target": "G", &"conscripts": "P"}
	var kind: StringName = job if job != &"" else StringName(DistrictOperation.at_hold(district, 4 - stage).get("objective", ""))
	var name := "%s %s" % [district, job if job != &"" else str(stage)]
	if true:
		var cells: Array[Dictionary] = maps.cells(district, stage, job)
		var by_pos := {}
		for c: Dictionary in cells:
			by_pos[c.pos] = c
		for c: Dictionary in cells:
			var rows: Array = SectionTemplates.TEMPLATES[c.template].rows
			if c.kind in ["combat", "objective", "officer"] and not rows.any(func(r: String) -> bool: return "G" in r or "R" in r or "s" in r):
				failures.append("%s: %s has nowhere for its men to stand" % [name, c.template])
			for dir: Vector2i in c.links:
				var other: Dictionary = by_pos.get(c.pos + dir, {})
				if other.is_empty() or not (-dir in other.links):
					failures.append("%s: %s links %s one way" % [name, c.template, dir])
					continue
				var open := 0
				for i in 8:
					if RaidGenerator._walkable(RaidGenerator._edge_tile(SectionTemplates.TEMPLATES[c.template], dir, i)) \
							and RaidGenerator._walkable(RaidGenerator._edge_tile(SectionTemplates.TEMPLATES[other.template], -dir, i)):
						open += 1
				var joined: bool = maps.same_place(district, c.pos, other.pos)
				# Two open (outdoor) places meet wide; a door into a building is a gate's width.
				var wide: bool = SectionTemplates.TEMPLATES[c.template].get("open", false) and SectionTemplates.TEMPLATES[other.template].get("open", false)
				if ((joined or wide) and open < 2) or (not joined and not wide and open != 2):
					failures.append("%s: %s to %s opens %d tiles" % [name, c.template, other.template, open])
		var objective: Dictionary = cells[maps.objective_index(district, stage, job)]
		var text := "".join(SectionTemplates.TEMPLATES[objective.template].rows)
		var needs: String = need_for.get(kind, "")
		if objective.kind != "objective" or needs == "" or text.count(needs) < (3 if needs in ["o", "P"] else 1):
			failures.append("%s: the objective %s lacks its things (%s)" % [name, objective.template, kind])
		var hatch: Dictionary = cells.filter(func(c: Dictionary) -> bool: return c.kind == "officer")[0]
		if not "x" in "".join(SectionTemplates.TEMPLATES[hatch.template].rows):
			failures.append("%s: %s has no cellar hatch" % [name, hatch.template])


## A tile nobody walks through: a prop with a collider, a brazier, a cage or the stores.
func _solid(tile: String) -> bool:
	return tile in ["f", "P", "o"] or (RaidGenerator.PROPS.has(tile) and RaidGenerator.PROPS[tile][1] != Vector3.ZERO)


## No slot a man can be shoved into and not walk out of (one in Goldsmiths' Walk held a player for
## good: 0.8 m between a stall and a barrel stack, just his width). For every random room and a
## spread of seeds, its colliders as RaidGenerator._build_cell lays them (PROPS, the seed's turns,
## the edge rule, the edge walls): no gap between two of them, or one and a wall, wider than a crack
## and narrower than a body walks out of, open to the room; and no floor a body can stand on that
## is shut off from the rest of the room.
const SLOT_MIN := 0.05
const SLOT_MAX := 1.1
const BODY_RADIUS := 0.4


func _check_prop_gaps() -> void:
	var found := {}
	for id: StringName in SectionTemplates.TEMPLATES:
		var template: Dictionary = SectionTemplates.TEMPLATES[id]
		# Hand-built rooms open where their place does: their edges are checked elsewhere.
		if template.get("map", false):
			continue
		for seed in 16:
			var boxes := _cell_boxes(template, seed)
			var problems := _slots(boxes)
			if seed < 4:
				problems.append_array(_pockets(boxes))
			for problem: Array in problems:
				var key := "%s %s" % [id, problem[0]]
				if not found.has(key):
					found[key] = "%s: %s (seed %d)" % [id, problem[1], seed]
	for key: String in found:
		failures.append(found[key])


## A room's colliders seen from above, [Rect2 (x east, y south, 0-24 m), what it is], as
## _build_cell makes them with cell.pos (0, 0).
func _cell_boxes(template: Dictionary, seed: int) -> Array:
	var tile := RaidGenerator.TILE
	var cell := tile * RaidGenerator.TILES
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, Vector2i.ZERO])
	var turns := RaidGenerator._turns(template, rng)
	# The edge walls are 0.6 m thick on the edge line (_build_edge): 0.3 m of them inside.
	var boxes := [[Rect2(0, 0, cell, 0.3), "the wall"], [Rect2(0, cell - 0.3, cell, 0.3), "the wall"],
		[Rect2(0, 0, 0.3, cell), "the wall"], [Rect2(cell - 0.3, 0, 0.3, cell), "the wall"]]
	for row in RaidGenerator.TILES:
		var line: String = template.rows[row]
		for col in RaidGenerator.TILES:
			var char := line[col]
			var at := Vector2(tile * (col + 0.5), tile * (row + 0.5))
			var name := "'%s' (%d,%d)" % [char, row, col]
			var shapes := []
			if char in ["~", "V", "f", "o", "A"]:
				# The water's box, a brazier's drum (round: it makes no slot), a depot, a coffer's chest.
				var size := RaidGenerator._footprint(template, row, col, turns)
				shapes.append([size, Vector3.ZERO])
			if char == "A" or (RaidGenerator.PROPS.has(char) and RaidGenerator.PROPS[char][1] != Vector3.ZERO):
				shapes.append(RaidGenerator.prop_box(template, row, col, turns))
			if char == "P":
				# A cage (_build_pen): a back wall and its sides.
				shapes.append([Vector3(3.0, 3.0, 0.6), Vector3(0, 0, -0.75)])
				shapes.append([Vector3(0.6, 3.0, 3.0), Vector3(1.5, 0, 0)])
				if col == 0 or line[col - 1] != "P":
					shapes.append([Vector3(0.6, 3.0, 3.0), Vector3(-1.5, 0, 0)])
			for shape: Array in shapes:
				var size := Vector2(shape[0].x, shape[0].z)
				var middle: Vector2 = at + Vector2(shape[1].x, shape[1].z)
				boxes.append([Rect2(middle - size * 0.5, size), name, char == "f"])
	return boxes


## Gaps between two colliders that face each other: [where, what] for each that is free along a
## body's length and open at an end.
func _slots(boxes: Array) -> Array:
	var problems := []
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			var a: Rect2 = boxes[i][0]
			var b: Rect2 = boxes[j][0]
			if boxes[i].size() > 2 and boxes[i][2] or boxes[j].size() > 2 and boxes[j][2]:
				continue
			for axis in 2:
				var across := 1 - axis
				var from := maxf(a.position[axis], b.position[axis])
				var to := minf(a.end[axis], b.end[axis])
				var gap := maxf(b.position[across] - a.end[across], a.position[across] - b.end[across])
				if to - from <= 0.0 or gap <= SLOT_MIN or gap >= SLOT_MAX - 0.005:
					continue
				var mid := (a.end[across] + b.position[across]) * 0.5
				if a.position[across] - b.end[across] > b.position[across] - a.end[across]:
					mid = (b.end[across] + a.position[across]) * 0.5
				# Walk the slot's middle line from 0.5 m before it to 0.5 m past: a free run that is
				# a body's length inside the slot and reaches out of it at an end.
				var run_from := -1.0
				var t := from - 0.5
				while t <= to + 0.55:
					var point := Vector2.ZERO
					point[axis] = t
					point[across] = mid
					var free := not boxes.any(func(box: Array) -> bool: return box[0].has_point(point))
					var last := t + 0.05 > to + 0.55
					if free and run_from < 0.0:
						run_from = t
					if run_from >= 0.0 and (not free or last):
						var run_to := t if free else t - 0.05
						var inside := minf(run_to, to) - maxf(run_from, from)
						if inside >= 0.3 and (run_from < from or run_to > to):
							var where := point
							where[axis] = (maxf(run_from, from) + minf(run_to, to)) * 0.5
							var tile := Vector2i(where / RaidGenerator.TILE)
							problems.append(["slot %s %s" % [boxes[i][1], boxes[j][1]],
								"a %.2f m slot at tile (%d,%d) between %s and %s" % [gap, tile.y, tile.x, boxes[i][1], boxes[j][1]]])
						run_from = -1.0
					t += 0.05
	return problems


## Floor a body can stand on (its middle at least its radius from every collider) that it can't
## walk from to the rest of the room, on a 0.1 m grid.
func _pockets(boxes: Array) -> Array:
	var step := 0.1
	var size := int(RaidGenerator.TILE * RaidGenerator.TILES / step)
	var radius := BODY_RADIUS - 0.03
	var blocked := PackedByteArray()
	blocked.resize(size * size)
	for box: Array in boxes:
		var rect: Rect2 = box[0]
		for gz in range(maxi(0, int((rect.position.y - radius) / step)), mini(size, int((rect.end.y + radius) / step) + 1)):
			for gx in range(maxi(0, int((rect.position.x - radius) / step)), mini(size, int((rect.end.x + radius) / step) + 1)):
				var point := Vector2((gx + 0.5) * step, (gz + 0.5) * step)
				var nearest := point.clamp(rect.position, rect.end)
				if point.distance_squared_to(nearest) < radius * radius:
					blocked[gz * size + gx] = 1
	var parts := []
	var seen := blocked.duplicate()
	for start in size * size:
		if seen[start] == 1:
			continue
		seen[start] = 1
		var queue := PackedInt32Array([start])
		var head := 0
		while head < queue.size():
			var here := queue[head]
			head += 1
			for next: int in [here - 1, here + 1, here - size, here + size]:
				if next < 0 or next >= size * size or seen[next] == 1:
					continue
				if absi(next % size - here % size) > 1:
					continue
				seen[next] = 1
				queue.append(next)
		parts.append(queue)
	parts.sort_custom(func(p: PackedInt32Array, q: PackedInt32Array) -> bool: return p.size() > q.size())
	var problems := []
	for part: PackedInt32Array in parts.slice(1):
		if part.size() < 10:
			continue
		var first := part[0]
		var tile := Vector2i(int((first % size) * step / RaidGenerator.TILE), int((first / size) * step / RaidGenerator.TILE))
		problems.append(["pocket (%d,%d)" % [tile.y, tile.x],
			"%.2f m² of floor shut off at tile (%d,%d)" % [part.size() * step * step, tile.y, tile.x]])
	return problems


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
			# A "whole" map builds every place each raid; its route and sides are the rest of this check.
			var route := kinds.filter(func(k: String) -> bool: return k != "street").size()
			if route < 6 or route > 9 or (not DistrictMaps.flag(district, "whole") and cells.size() != route):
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
		enemy.take_damage(9999.0, enemy.global_position + Vector3.UP)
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
			enemy.take_damage(9999.0, enemy.global_position + Vector3.UP)
	await _frames(2)
	if not raid.exit.can_interact():
		failures.append("exit did not open after the officer fell")
	# The last objective done, the raid ends by itself after a short beat: nobody walks to the hatch.
	await create_timer(raid.END_BEAT + 0.4).timeout
	_expect_true(results == [true] and raid.outcome == "won", "the raid ends by itself once its last objective is done (%s)" % [results])
	raid.exit.interact(player)
	await _frames(2)
	if results != [true]:
		failures.append("raid did not finish as won (%s)" % [results])
	raid.queue_free()
	await _frames(2)


## The pens job: Saltmarket is hand-built, so the prison break takes its own route to the salt sheds
## (DistrictMaps "jobs"), whose three cages and wave the job uses. Elsewhere (random rooms) the pens
## job swaps only the objective's template and adds its wave; the map stays the same.
func _check_pens_layouts() -> void:
	for seed in range(1, 41):
		var pens := RaidGenerator.generate(seed, &"saltmarket", {"objective": "pens"})
		var objective: Array = pens.cells.filter(func(c: Dictionary) -> bool: return c.kind == "objective")
		var cages := "".join(SectionTemplates.TEMPLATES[objective[0].template].rows).count("P") if objective.size() == 1 else 0
		if objective.size() != 1 or cages != 3 or objective[0].get("wave", []).size() != RaidGenerator.PENS_WAVE:
			failures.append("saltmarket/%d: the pens job didn't set up the pens and their wave" % seed)
			return
		if objective[0].template != &"saltmarket_salt_sheds":
			failures.append("saltmarket/%d: the prison break doesn't take its own route to the salt sheds" % seed)
			return
	# The Tallow grudge: two Tallow lads, both in one fight that isn't the yard.
	var plain := RaidGenerator.generate(7, &"saltmarket", {})
	var grudged := RaidGenerator.generate(7, &"saltmarket", {"tallow_toughs": 2})
	var grown: Array = []
	for i in plain.cells.size():
		var more: int = grudged.cells[i].enemies.size() - plain.cells[i].enemies.size()
		if more != 0:
			grown.append([more, grudged.cells[i].kind, grudged.cells[i].enemies.slice(-2)])
	_expect_true(grown.size() == 1 and grown[0][0] == 2 and grown[0][1] != "officer" and grown[0][2] == [&"tallow_lad", &"tallow_lad"],
		"the Tallow grudge puts two Tallow lads in one fight (%s)" % [grown])
	# While the Tallow deal stands, no Tallow lads in Candle Lane's ambushes (their pool has them).
	var lads := 0
	for s in 40:
		for cell: Dictionary in RaidGenerator.generate(500 + s, &"candle_lane", {"tallow_friends": true, "extra_per_ambush": 2}).cells:
			lads += cell.enemies.count(&"tallow_lad")
	_expect_true(lads == 0, "no Tallow lads fight you while the Tallow deal stands (%d)" % lads)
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
		enemy.take_damage(9999.0, enemy.global_position + Vector3.UP)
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
	# A quest job ends at the cellar rearguard: the officer waits for his district's third raid.
	_expect_true(not yard.enemy_ids.has(&"officer") and raid._encounter() == "rearguard", "the yard holds the rearguard, not the officer (%s)" % [yard.enemy_ids])
	raid._on_section_cleared(yard)
	_expect_true(raid.exit.active, "clearing the rearguard opens the cellar hatch")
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
	# A rich room's gold chest is a coffer that opens and pays a few coins, never scenery.
	var coffers: Array = raid.find_children("*", "StaticBody3D", true, false).filter(func(n: Node) -> bool: return n.get("prompt") == "Open the coffer")
	if not coffers.is_empty():
		var before: int = raid.coins_found
		coffers[0].interact(raid.player)
		await _frames(30)
		var lid: Node3D = coffers[0].find_child("chest_gold_lid", true, false)
		_expect_true(raid.coins_found > before and lid != null and lid.rotation.x < -1.5 and not coffers[0].can_interact(),
			"%s: a gold coffer opens and pays (%d coins, lid %s)" % [district, raid.coins_found - before, lid.rotation.x if lid else 0.0])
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
		enemy.take_damage(9999.0, enemy.global_position + Vector3.UP)
	await _frames(2)
	pen._lock.interact(player)
	await _frames(2)
	_expect_true(pen.open and job.holding, "the one lock starts the hold")
	line = story.tracker_entries().filter(func(e: Dictionary) -> bool: return e.id == &"lad_on_stair")
	_expect_true(line.size() == 1 and line[0].step == "Hold until he's through", "the tracker says to hold until he's through (%s)" % [line])
	# His run starts on a timer: give it up to half a second (it was flaky at four frames).
	for i in 30:
		await process_frame
		if pen.running:
			break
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
	_expect_true(DistrictOperation.at_hold(&"quays", 1).get("extra", 0) == 1 and DistrictOperation.at_hold(&"quays", 3).get("extra", 0) == 0
		and DistrictOperation.at_hold(&"shambles", 1).get("extra", 0) == 0, "the Waterside's last stage brings one more man an ambush")
	# Each district is led by its own people: footmen and crossbowmen are never the core, and
	# every district has its tier's own soldier.
	var own_soldier := {1: &"warden", 2: &"tallow_lad", 3: &"duellist", 4: &"pavisier"}
	var leaders := {}
	for district: StringName in DistrictData.DISTRICTS:
		var data := DistrictData.get_district(district)
		var pool: Dictionary = data.pool
		var total := 0
		var top := &""
		for id: StringName in pool:
			total += int(pool[id])
			if top == &"" or int(pool[id]) > int(pool[top]):
				top = id
		leaders[top] = true
		_expect_true(top not in [&"footman", &"crossbowman"] and int(pool.get(&"footman", 0)) * 4 <= total and pool.has(own_soldier[data.tier]),
			"%s is led by its own people, not footmen (%s)" % [district, pool])
	_expect_true(leaders.size() >= 7, "the districts are led by at least seven different kinds of soldier (%s)" % [leaders.keys()])
	root.get_node("Raid").end()  # outside the campaign: the stage comes from raid.stage
	# Every district but the Quays has a rebellion job among its three (scripts/raid/rebel_job.gd).
	for district: StringName in DistrictData.DISTRICTS:
		if district == &"quays":
			continue
		var rebel := [1, 2, 3].filter(func(stage: int) -> bool: return StringName(DistrictOperation.at_hold(district, 4 - stage).objective) in REBEL_JOBS)
		_expect_true(not rebel.is_empty(), "%s has a rebellion job in its operation" % district)
	root.get_node("Story").tips_seen.erase(&"lieutenant")
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = 77
	raid.district = &"candle_lane"
	raid.stage = 1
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
	_expect_true(lieutenant != null and line.step == "Kill Corporal Bollen" and raid.current_goal()[1] == "Corporal Bollen",
		"a target job: the lieutenant is up and the tracker names him (%s)" % [line])
	if lieutenant:
		lieutenant.take_damage(99999.0, raid.player.global_position)
		await _idle(2)
	_expect_true(raid.objective_done() and yard.gates.all(func(g: Node3D) -> bool: return not g.is_closed()),
		"his death does the job and opens the yard")
	raid.queue_free()
	await _frames(3)


## A stage of a district's operation built outside the campaign (raid.stage), with no event.
func _stage_raid(district: StringName, stage: int, seed := 77) -> Node3D:
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = seed
	raid.district = district
	raid.stage = stage
	raid.event = ""
	raid.show_card = false
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	return raid


## Downs everyone still standing in a section (shields and pavises don't turn it).
func _clear(section: Node3D) -> void:
	for enemy: Node3D in section.enemies.duplicate():
		if is_instance_valid(enemy) and enemy.is_alive():
			enemy.health = 0.0
			enemy._die()
	await _idle(2)


func _yard_open(raid: Node3D) -> bool:
	var yard: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
	# An open place on a hand-built map has no gates: its way on counts as open once the job is done.
	if yard.gates.is_empty() and yard.open:
		return raid.objective_done()
	return yard.gates.all(func(g: Node3D) -> bool: return not g.is_closed())


func _objective(raid: Node3D) -> Node3D:
	return raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "objective")[0]


## The gallows (Saltmarket's second raid): three named on the boards; walking in starts the
## hangman, his time passing drops the next one, ropes cut by E save the rest, and with the
## garrison down the yard opens.
func _check_gallows() -> void:
	var at: Array = REBEL_JOBS[&"gallows"]
	var raid: Node3D = await _stage_raid(at[0], at[1])
	var job: Node = raid.rebel_job
	var story: Node = root.get_node("Story")
	_expect_true(job != null and job.condemned.size() == 3 and job.condemned[0].name == "Agna Pruett",
		"the salt debt is a gallows with three named condemned (%s)" % [job.condemned.map(func(c: Dictionary) -> String: return c.name) if job else "no job"])
	if job == null:
		raid.queue_free()
		await _frames(3)
		return
	var line := func() -> Dictionary: return story.tracker_entries()[0]
	_expect_true(line.call().step == "Get to the salt gallows" and raid.current_goal()[1] == "Salt gallows" and raid.objective_label() == "Salt gallows",
		"first the gallows (%s, %s)" % [line.call(), raid.current_goal()])
	var section := _objective(raid)
	section._on_body_entered(raid.player)
	await _idle(2)
	_expect_true(job.started and job.waiting() == 3 and line.call().step == "Cut the debtors down" and "drop in" in String(line.call().progress)
		and raid.current_goal()[1] in ["Agna Pruett", "Tobin Shaw", "Cuddy Marl"],
		"walking in starts the hangman, and the tracker counts him down (%s)" % [line.call()])
	job._process(job.HANG_EVERY + 0.1)
	_expect_true(job.hanged() == ["Agna Pruett"] and job.waiting() == 2 and not job.condemned[0].cut.can_interact(),
		"his time passing drops the first, and she stays hanging (%s)" % [job.hanged()])
	for entry: Dictionary in job.condemned:
		if entry.cut.can_interact():
			entry.cut.interact(raid.player)
	_expect_true(job.saved() == ["Tobin Shaw", "Cuddy Marl"] and not job.complete and not _yard_open(raid),
		"the other two are cut down, but the garrison still holds the square (%s)" % [job.saved()])
	# On an open map the yard's rearguard can fall before the job is done: the hatch must still open.
	var yard: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
	yard._on_body_entered(raid.player)
	await _idle(2)
	await _clear(yard)
	_expect_true(yard.state == yard.State.CLEARED and not raid.exit.active, "the yard falls first, and the hatch stays shut while the job isn't done")
	await _clear(section)
	_expect_true(job.complete and raid.objective_done() and _yard_open(raid), "with the garrison down the job's done and the yard opens")
	_expect_true(raid.exit.active, "the yard already cleared, the hatch opens as the job is done")
	raid.queue_free()
	await _frames(3)


## The informer (Candle Lane's second raid): out of reach while his guards stand; then E on him
## opens the choice, its first option hangs him, and the yard opens.
func _check_collaborator() -> void:
	var at: Array = REBEL_JOBS[&"collaborator"]
	var raid: Node3D = await _stage_raid(at[0], at[1])
	var job: Node = raid.rebel_job
	if job == null or not job.has_method("choose"):
		failures.append("Candle Lane's second raid has no informer")
		raid.queue_free()
		await _frames(3)
		return
	var section := _objective(raid)
	section._on_body_entered(raid.player)
	await _idle(2)
	_expect_true(not job.talk.can_interact() and job.next_thing() == null, "the informer is out of reach while his guards stand")
	await _clear(section)
	_expect_true(job.talk.can_interact() and raid.current_goal()[1] == "Hobb Tarrant", "with his guards down, he's marked (%s)" % [raid.current_goal()])
	job.talk.interact(raid.player)
	await _idle(2)
	var screens: Array = raid.get_children().filter(func(n: Node) -> bool: return n is CanvasLayer and n.get_script() == load("res://scripts/ui/informer_choice.gd"))
	var buttons: Array = screens[0].find_children("*", "Button", true, false) if not screens.is_empty() else []
	_expect_true(paused and buttons.size() == 3 and "Hang him from his own sign" in buttons[0].text and "The people +1, Varn notice +1" in buttons[0].text
		and "Varn notice −1, the people −1" in buttons[1].text, "the choice pauses the raid: three options, their costs shown (%s)" % [buttons.map(func(b: Button) -> String: return b.text)])
	if not buttons.is_empty():
		buttons[0].emit_signal("pressed")
	await _idle(2)
	_expect_true(not paused and job.choice == &"hang" and job.complete and raid.objective_done() and _yard_open(raid), "choosing does the job and opens the yard")
	paused = false
	raid.queue_free()
	await _frames(3)


## The bread line (the Shambles' first raid) and the armoury (Tanners' Row's second): every store
## or rack broken open by E brings men; the armoury's keep coming on a timer till the last is open;
## with all open and the section clear, the yard opens.
func _check_stores(kind: StringName) -> void:
	var at: Array = REBEL_JOBS[kind]
	var raid: Node3D = await _stage_raid(at[0], at[1])
	var job: Node = raid.rebel_job
	var things: Array = (job.stores if kind == &"bread" else job.racks) if job else []
	_expect_true(job != null and things.size() == (3 if kind == &"bread" else 4), "%s: the %s job has its things (%d)" % [at[0], kind, things.size()])
	if things.is_empty():
		raid.queue_free()
		await _frames(3)
		return
	var section := _objective(raid)
	section._on_body_entered(raid.player)
	await _idle(2)
	await _clear(section)
	things[0].interact(raid.player)
	await _idle(1)
	_expect_true(job.opened == 1 and section.living_count() == job.WAVE and not job.complete, "%s: the first one open brings %d men (%d)" % [kind, job.WAVE, section.living_count()])
	if kind == &"armoury":
		job._process(job.WAVE_EVERY + 0.1)
		_expect_true(job.waves == 2 and section.living_count() == job.WAVE * 2, "the armoury: more come while racks are shut (%d waves)" % job.waves)
	for thing: Node3D in things:
		if thing.can_interact():
			thing.interact(raid.player)
			await _idle(1)
	_expect_true(job.opened == things.size() and not job.complete and not _yard_open(raid), "%s: all open, but the yard waits on the fight" % kind)
	await _clear(section)
	_expect_true(job.complete and raid.objective_done() and _yard_open(raid), "%s: all open and the section clear, the yard opens" % kind)
	raid.queue_free()
	await _frames(3)


## What the jobs cost on the campaign: the informer's three choices (the first made in a campaign
## raid through its screen), the gallows won and lost, bread and the armoury.
func _check_rebellion_outcomes() -> void:
	var campaign: Node = root.get_node("Campaign")
	var raid_state: Node = root.get_node("Raid")
	var save_path := "user://raid_test_rebellion_%d.json" % Time.get_ticks_usec()
	campaign.save_path = save_path
	campaign.new_campaign()
	campaign.hold[&"candle_lane"] = 2
	raid_state.begin(&"candle_lane", "brenner", 6262)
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
	var job: Node = raid.rebel_job
	_expect_true(job != null and raid_state.job.get("kind", "") == "collaborator" and raid_state.job.get("informer", "") == "Hobb Tarrant",
		"a campaign raid on Candle Lane's second stage records its informer (%s)" % [raid_state.job])
	if job:
		var section := _objective(raid)
		section._on_body_entered(raid.player)
		await _idle(2)
		await _clear(section)
		job.talk.interact(raid.player)
		await _idle(2)
		for screen: Node in raid.get_children():
			if screen is CanvasLayer and screen.get_script() == load("res://scripts/ui/informer_choice.gd"):
				screen.find_children("*", "Button", true, false)[0].emit_signal("pressed")
		await _idle(1)
	paused = false
	var morale: int = campaign.morale
	var notice: int = campaign.notice
	var report: Dictionary = campaign.finish_raid(true, 0, 0, false)
	_expect_true(raid_state.active == false and campaign.morale == morale + 1 and campaign.notice == notice + 2 and report.get("job", []).size() == 1
		and report.gazette.rumours.any(func(r: String) -> bool: return "Hobb Tarrant" in r),
		"hanging him: the people +1, Notice +1 on top of the raid's (%d -> %d, %d -> %d)" % [morale, campaign.morale, notice, campaign.notice])
	raid.queue_free()
	await _frames(3)
	var finish := func(job_record: Dictionary, won: bool) -> Dictionary:
		campaign.hold[job_record.district] = 2
		raid_state.begin(job_record.district, "brenner", 6263)
		raid_state.job = job_record.duplicate(true)
		return campaign.finish_raid(won, 0, 0, false)
	var informer := {"kind": "collaborator", "district": &"candle_lane", "informer": "Hobb Tarrant", "trade": "chandler", "hang_from": "his own sign"}
	morale = campaign.morale
	notice = campaign.notice
	finish.call(informer.merged({"choice": "run"}), true)
	_expect_true(campaign.morale == morale - 1 and campaign.notice == notice, "letting him run: the people −1, Notice −1 against the raid's +1 (%d, %d)" % [campaign.morale, campaign.notice])
	morale = campaign.morale
	notice = campaign.notice
	finish.call(informer.merged({"choice": "keep"}), true)
	_expect_true(campaign.morale == morale and campaign.notice == notice + 1 and campaign.informers() == ["Hobb Tarrant"],
		"keeping him: nothing now, and he's your informer (%s)" % [campaign.informers()])
	# The gallows: one hanged and two saved; then a lost raid, which hangs all three.
	var gallows := {"kind": "gallows", "district": &"saltmarket", "condemned": ["Agna Pruett", "Tobin Shaw", "Cuddy Marl"], "who": ["a widow", "a porter", "a net-mender"],
		"saved": ["Tobin Shaw", "Cuddy Marl"], "hanged": ["Agna Pruett"], "place": "the salt gallows", "crime": "for salt debts"}
	campaign.morale = 5
	report = finish.call(gallows, true)
	_expect_true(campaign.morale == 5 and report.gazette.headline == "One hanged at the salt gallows" and "Agna Pruett, a widow" in report.gazette.story
		and report.job.size() == 2, "the gallows: two saved lift the people, the one hanged costs them, and the Gazette names her (%s)" % report.gazette.headline)
	campaign.morale = 5
	report = finish.call(gallows, false)
	_expect_true(campaign.morale == 2 and report.gazette.headline == "Three hanged at the salt gallows" and "Tobin Shaw" in report.gazette.story,
		"a lost gallows: they all hang, the people −3, and next week's paper says so (%d, %s)" % [campaign.morale, report.gazette.headline])
	# Bread and the armoury, won.
	morale = campaign.morale
	notice = campaign.notice
	finish.call({"kind": "bread", "district": &"shambles", "opened": 3}, true)
	_expect_true(campaign.morale == morale + 1 and campaign.notice == notice + 2, "the bread line fed: the people +1, Notice +1 on top of the raid's")
	morale = campaign.morale
	finish.call({"kind": "armoury", "district": &"tanners_row", "opened": 4}, true)
	_expect_true(campaign.morale == morale + 1 and campaign.flags.get("armed_tanners_row", false), "the people armed: +1, and the Row's next reprisal is less likely")
	campaign.reprisal(&"tanners_row")
	_expect_true(not campaign.flags.has("armed_tanners_row"), "a reprisal there uses the arms up")
	raid_state.end()
	campaign.new_campaign()
	campaign.save_path = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))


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
				var men_before: int = yard.enemies.size()
				job._on_body_entered(raid.player)
				_expect_true(events.bell_left > 0.0 and raid.current_goal()[1] == "Bell-rope", "the bell rings at the job and marks its rope")
				_expect_true(&"bell" in story.tips_seen, "the bell brings its tip")
				events._process(BELL_SKIP)
				_expect_true(yard.enemy_ids.size() == before + events.REINFORCEMENTS or (yard.posted and yard.enemies.size() == men_before + events.REINFORCEMENTS), "the bell rung out sends men to the yard (%d -> %d)" % [before, yard.enemy_ids.size()])
			"patrol":
				await _teleport(raid.player, job.global_position)
				for enemy in job.enemies.duplicate():
					enemy.take_damage(99999.0, enemy.global_position + Vector3.UP)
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
				# A hand-built room's men were posted (and their elites rolled) when the raid began:
				# there the tip comes exactly when one of them is an elite.
				var has_elite: bool = held.enemies.any(func(e: Node) -> bool: return e.elite != &"")
				_expect_true((has_elite or held.posted) and (&"elite" in story.tips_seen) == has_elite, "an elite in the ambush brings the elite tip")
				var own: Array[StringName] = [&"warden", &"tallow_lad", &"duellist", &"pavisier"]
				for id: StringName in own:
					story.tips_seen.erase(id)
				held.spawn_wave(own, held.spawns)
				_expect_true(own.all(func(id: StringName) -> bool: return id in story.tips_seen), "each district's own man brings his tip the first time (%s)" % [story.tips_seen])
				var heard: Array = []
				events.prisoner_released.connect(func(body: Node3D, man: Node3D) -> void:
					heard.append([body, man, man.is_queued_for_deletion()]))
				events.thing.interact(raid.player)
				_expect_true(not events.thing.can_interact(), "cut loose once")
				_expect_true(heard.size() == 1 and heard[0][0] == events.thing and heard[0][1].name == "Man" and not heard[0][2],
					"cutting him loose sends prisoner_released once, with his post and Man, before Man goes (%s)" % [heard])
				events._free_prisoner(null)
				_expect_true(heard.size() == 1, "prisoner_released isn't sent twice")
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
	_expect_true(line.call().step == "Get out through the cellar hatch" and raid.current_goal()[1] == "Cellar hatch", "then the way out")
	raid.queue_free()
	await _frames(3)
	_expect_true(story.tracker_entries().all(func(e: Dictionary) -> bool: return e.id != &"raid"), "the raid's line goes with the raid")
	campaign.hold[&"quays"] = 1
	var last: Dictionary = campaign.raid_data(&"quays")
	_expect_true(last.encounter == "strand" and last.officer == "Captain Ebbe Strand", "Hold 1 brings Strand himself")


## The stores job (warehouse_fire.gd): one stack lit takes the rest, the way back burns, the way on
## opens with more men in the next ambush, and the warehouse goes up on whoever's still inside.
func _check_warehouse_fire() -> void:
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = 4242
	raid.district = &"saltmarket"
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	var fire: Node = raid.warehouse_fire
	if fire == null or fire.next_section == null or fire.back_gate == null or fire.next_gate == null:
		failures.append("the stores raid has no warehouse fire, or it can't find the ways in and out (%s)" % fire)
		raid.queue_free()
		await _frames(3)
		return
	var player: CharacterBody3D = raid.player
	var warehouse: Node3D = fire.section
	_expect_true(raid.depots.all(func(d: Node3D) -> bool: return d.can_interact() and d.prompt == "Set the warehouse alight"), "every stack offers to set the warehouse alight")
	await _teleport(player, warehouse.global_position)
	var waiting: int = fire.next_section.enemy_ids.size()
	var waiting_men: int = fire.next_section.enemies.size()
	raid.depots[1].interact(player)
	await _frames(2)
	_expect_true(fire.started and raid.depots[1].lit and not raid.depots[0].lit and not raid.depots[0].can_interact() and not raid.depots[2].can_interact(),
		"one stack lit starts the fire, and the others take no more lighting")
	_expect_true(fire.back_gate.is_closed() and not fire.next_gate.is_closed(), "the way back burns shut and the way on opens, even mid-fight")
	# A hand-built room's alarm men come through its door at once; a random room's join its ambush.
	var next_room: Node3D = fire.next_section
	_expect_true(next_room.enemy_ids.size() == waiting + fire.ALARM_MEN.size() or (next_room.posted and next_room.enemies.size() == waiting_men + fire.ALARM_MEN.size()),
		"the alarm puts more men in the next ambush")
	var line: Dictionary = root.get_node("Story").tracker_entries()[0]
	_expect_true(line.step == "Get clear before it goes up" and line.progress.ends_with(" s"), "the tracker counts down (%s, %s)" % [line.step, line.progress])
	# The fire takes the rest in turn; the job's done once all three burn.
	fire.elapsed = fire.CATCH_EVERY * 2.0 + 0.1
	await _frames(4)
	_expect_true(raid.depots.all(func(d: Node3D) -> bool: return d.lit) and raid.objective_done(), "the fire takes every stack and the job is done")
	_expect_true(fire.radius(raid.depots[1]) > fire.SPREAD_FROM, "the ground round a burning stack spreads")
	# Still inside when it goes up: a heavy hit, and the Varn in there with you die.
	player.health = player.max_health
	var varn: Array = raid.get_node("Enemies").get_children().filter(func(e: Node) -> bool: return e.has_method("take_damage") and e.has_method("is_alive") and e.is_alive() and fire.inside(e.global_position))
	await _teleport(player, warehouse.global_position + Vector3(0, 0, 9.0) if fire.inside(warehouse.global_position + Vector3(0, 0, 9.0)) else warehouse.global_position)
	var before: float = player.health
	# The lowest he gets: killing the Varn in there clears the ambush, and its breather follows.
	var lowest := [before]
	player.health_changed.connect(func(now: float, _most: float) -> void: lowest[0] = minf(lowest[0], now))
	fire.elapsed = fire.BLAST_AT - 0.01
	await _frames(3)
	var expected: float = fire.BLAST_DAMAGE * float(player.damage_taken_mult)
	_expect_true(fire.blown and before - lowest[0] >= expected * 0.85 - 0.5, "the warehouse goes up on whoever's still inside (%.1f lost of %.1f)" % [before - lowest[0], expected])
	_expect_true(varn.all(func(e: Node) -> bool: return not is_instance_valid(e) or not e.is_alive()), "the Varn caught inside die in it")
	_expect_true(fire.back_gate.is_closed(), "the way back stays burnt shut")
	raid.queue_free()
	await _frames(3)

	# Out ahead in time: no hit.
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = 4242
	raid.district = &"saltmarket"
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	fire = raid.warehouse_fire
	player = raid.player
	await _teleport(player, fire.section.global_position)
	raid.depots[0].interact(player)
	await _teleport(player, fire.next_section.global_position + (fire.next_section.global_position - fire.section.global_position).normalized() * 2.0)
	player.health = player.max_health
	fire.elapsed = fire.BLAST_AT - 0.01
	await _frames(3)
	_expect_true(fire.blown and player.health > player.max_health - fire.BLAST_DAMAGE + 0.5, "out ahead before it goes up, the blast misses you (%.1f)" % player.health)
	raid.queue_free()
	await _frames(3)


## A hand-built Quays raid's men are at their posts before you arrive (raid_section.post_guards):
## nobody alerted, nothing sprung; a man hears you close or sees you in front of him, not behind,
## and his whole room turns; walking in springs a room without anyone appearing; patrols walk;
## the fire's alarm men come in through the next room's door.
func _quays_raid(stage: int) -> Node3D:
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = 4242
	raid.district = &"quays"
	raid.stage = stage
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	return raid


func _check_posts() -> void:
	var raid: Node3D = await _quays_raid(1)
	var rooms: Array = raid.sections.filter(func(s: Node3D) -> bool: return s.kind in ["combat", "objective", "officer"])
	var waiting_ok := true
	for s: Node3D in rooms:
		waiting_ok = waiting_ok and s.posted and s.state == s.State.DORMANT and not s.enemies.is_empty()
		for e: Node in s.enemies:
			waiting_ok = waiting_ok and e.is_alive() and not e.alerted
	_expect_true(waiting_ok, "every Quays room's men are at their posts before you arrive, none alerted")
	# Still standing there a second later: men sharing a post once threw each other into the sky.
	await _frames(60)
	var grounded := true
	for s: Node3D in rooms:
		for e: Node3D in s.enemies:
			grounded = grounded and absf(e.global_position.y) < 0.6
	_expect_true(grounded, "posted men stay on the ground at their posts")
	var player: CharacterBody3D = raid.player
	var room: Node3D = rooms[1]
	var guard: Node3D = room.enemies.filter(func(e: Node) -> bool: return e.patrol.is_empty())[0]
	var ahead: Vector3 = guard.post_look
	await _teleport(player, guard.global_position - ahead * 7.0)
	_expect_true(not guard.senses_player(), "a man doesn't see you behind him (%s facing %s, move %s, %.1f m)" % [guard.get_script().resource_path.get_file(), guard.get("_face_dir"), guard.get("_move_dir"), guard.global_position.distance_to(player.global_position)])
	await _teleport(player, guard.global_position + ahead * 3.0)
	_expect_true(guard.senses_player(), "a man hears you close")
	guard._raise()
	_expect_true(room.enemies.all(func(e: Node) -> bool: return e.alerted), "one man raised turns his whole room on you")
	var next: Node3D = rooms[2]
	var count: int = next.enemies.size()
	await _teleport(player, next.global_position)
	var sprung: bool = next.state == next.State.FIGHTING and next.enemies.size() == count
	sprung = sprung and next.enemies.all(func(e: Node) -> bool: return e.alerted)
	# An open place has no gates to shut; a room with gates shuts them.
	sprung = sprung and ((next.open and next.gates.is_empty()) or next.gates.any(func(g: Node3D) -> bool: return g.is_closed()))
	_expect_true(sprung, "walking in springs a room, and nobody appears")
	# The fire: its alarm men come in through the wharf's door, and wait there.
	var fire: Node = raid.warehouse_fire
	var wharf: Node3D = fire.next_section
	var waiting: int = wharf.enemies.size()
	await _teleport(player, fire.section.global_position)
	raid.depots[0].interact(player)
	await _frames(2)
	var arrived: Array = wharf.enemies.slice(waiting)
	var through_door: bool = arrived.size() == fire.ALARM_MEN.size() and not wharf.doors.is_empty()
	for e: Node in arrived:
		through_door = through_door and e.global_position.distance_to(wharf.doors[0]) < 2.5
	_expect_true(through_door, "the fire's alarm men come in through the wharf's door (%d)" % arrived.size())
	# The ruin's strongbox: its lid swings up and stays up.
	var box: Node3D = raid.caches[0]
	box.interact(player)
	await _frames(30)
	var box_lid: Node3D = box.find_child("chest_lid", true, false)
	_expect_true(box_lid != null and box_lid.rotation.x < -1.5 and not box.can_interact(), "a strongbox's lid swings open (%s)" % [box_lid.rotation.x if box_lid else 0.0])
	# The camera draws back in an open street and comes in again indoors (quiet places: nobody to fight).
	var rig: Node = raid.get_node("PlayerRig/CameraRig")
	var street: Array = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "street" and s.open)
	var indoors: Array = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "street" and not s.open)
	if street.is_empty() or indoors.is_empty():
		failures.append("the whole Quays has no quiet open street and quiet building to test the camera in")
	else:
		player.health = player.max_health
		await _teleport(player, street[0].global_position)
		await create_timer(3.0).timeout
		var drawn_back: float = rig._open_pullback
		await _teleport(player, indoors[0].global_position)
		await create_timer(3.0).timeout
		_expect_true(drawn_back > rig.open_pullback * 0.8 and rig._open_pullback < 1.0,
			"the camera draws back in an open street (%.1f m) and comes in indoors (%.1f m)" % [drawn_back, rig._open_pullback])
	raid.queue_free()
	await _frames(3)

	# Raid 2: the fish market's patrols walk between their marks.
	raid = await _quays_raid(2)
	var market: Array = raid.sections.filter(func(s: Node3D) -> bool: return s.posted and s.patrol_marks.size() >= 2)
	var walker: Node3D = market[0].enemies.filter(func(e: Node) -> bool: return not e.patrol.is_empty())[0] if not market.is_empty() else null
	var from: Vector3 = walker.global_position if walker else Vector3.ZERO
	await _frames(90)
	_expect_true(walker != null and not walker.alerted and walker.global_position.distance_to(from) > 1.0, "a patrol walks its beat")
	raid.queue_free()
	await _frames(3)


## Opt-in open maps, on made-up squares (the real Quays untouched): two "open" squares meet with no
## gate, a room keeps its gates, an open fight with no gates still springs and clears; the backdrop
## builds only when asked and adds no floor or wall; a "whole" map builds its off-route squares as
## quiet streets after the route, open to each other and through a room's door, with no gates.
func _check_open_maps() -> void:
	var rows: Array = ["........", "........", "........", "...s....", "........", "........", "........", "........"]
	var quay_rows: Array = rows.slice(0, 7) + ["~~~~~~~~"]
	var templates := {&"t_open": {"map": true, "open": true, "floor": "town/road", "rows": rows},
		&"t_quay": {"map": true, "open": true, "floor": "town/road", "rows": quay_rows},
		&"t_room": {"map": true, "floor": "town/road", "rows": rows}}
	var e := Vector2i(1, 0)
	var w := Vector2i(-1, 0)
	var cells: Array[Dictionary] = [
		{"pos": Vector2i(0, 0), "kind": "start", "template": &"t_quay", "links": [e] as Array[Vector2i], "enemies": [] as Array[StringName], "map": true},
		{"pos": Vector2i(1, 0), "kind": "combat", "template": &"t_quay", "links": [w, e] as Array[Vector2i], "enemies": [&"footman"] as Array[StringName], "map": true},
		{"pos": Vector2i(2, 0), "kind": "combat", "template": &"t_room", "links": [w, e] as Array[Vector2i], "enemies": [] as Array[StringName], "map": true},
		{"pos": Vector2i(3, 0), "kind": "officer", "template": &"t_room", "links": [w] as Array[Vector2i], "enemies": [] as Array[StringName], "map": true}]
	var plain: Node3D = await _built_map({"seed": 5, "district": &"", "cells": cells}, templates)
	var s: Array = plain.get_meta(&"sections")
	var counts: Array = s.map(func(x: Node3D) -> int: return x.gates.size())
	_expect_true(counts == [0, 1, 2, 1] and s[1].open and not s[2].open, "two open squares meet with no gate, a room keeps its gates (%s)" % [counts])
	_expect_true(_walls_between(plain, Vector2i(0, 0), Vector2i(1, 0)) == 0, "an open street runs straight through")
	_expect_true(plain.get_tree().get_nodes_in_group(&"open_section").size() == 2, "open squares join the camera's group")
	# An open fight with no gates springs and clears.
	var fight: Node3D = s[1]
	var walker := Node3D.new()
	walker.add_to_group("player")
	plain.add_child(walker)
	walker.global_position = fight.global_position
	fight._on_body_entered(walker)
	for enemy: Node in fight.enemies:
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	var sprung: bool = fight.state == fight.State.FIGHTING and fight.enemies.size() == 1
	await _clear(fight)
	_expect_true(sprung and fight.state == fight.State.CLEARED, "an open fight with no gates springs and clears (state %d)" % fight.state)
	_expect_true(plain.get_node_or_null("Backdrop") == null, "no backdrop unless the map asks")
	var shapes := plain.find_children("*", "CollisionShape3D", true, false).filter(func(c: Node) -> bool: return c.get_parent() is StaticBody3D).size()
	walker.free()
	plain.queue_free()
	await _frames(2)
	var backed: Node3D = await _built_map({"seed": 5, "district": &"", "cells": cells, "backdrop": true}, templates)
	var backdrop: Node = backed.get_node_or_null("Backdrop")
	var backed_shapes := backed.find_children("*", "CollisionShape3D", true, false).filter(func(c: Node) -> bool: return c.get_parent() is StaticBody3D).size()
	_expect_true(backdrop != null and backdrop.find_children("*", "MultiMeshInstance3D", true, false).size() >= 2 and backdrop.get_node_or_null("Horizon") != null,
		"the backdrop builds roofs, and water to the horizon off a harbour edge")
	_expect_true(backdrop != null and backdrop.find_children("*", "CollisionShape3D", true, false).is_empty() and backed_shapes == shapes,
		"the backdrop adds no floor or wall (%d shapes, %d without)" % [backed_shapes, shapes])
	backed.queue_free()
	await _frames(2)

	# "whole": every square built, those off the route quiet streets after it.
	var maps: Script = load("res://scripts/raid/district_maps.gd")
	var map := {"whole": true, "cells": {Vector2i(0, 0): {"template": &"t_open"}, Vector2i(1, 0): {"template": &"t_open"}, Vector2i(2, 0): {"template": &"t_room"},
		Vector2i(0, 1): {"template": &"t_open"}, Vector2i(1, 1): {"template": &"t_room"}},
		"stages": {1: {"route": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "objective": Vector2i(1, 0), "sides": {}}}}
	var whole_cells: Array[Dictionary] = maps.cells_of(map, 1)
	var kinds: Array = whole_cells.map(func(c: Dictionary) -> String: return c.kind)
	var route_only := map.duplicate()
	route_only.erase("whole")
	_expect_true(kinds == ["start", "objective", "officer", "street", "street"] and whole_cells[3].links.is_empty() and whole_cells[3].enemies.is_empty() and maps.cells_of(route_only, 1).size() == 3,
		"a whole map builds its other squares as streets after the route (%s)" % [kinds])
	var whole: Node3D = await _built_map({"seed": 6, "district": &"", "cells": whole_cells, "whole": true}, templates)
	s = whole.get_meta(&"sections")
	counts = s.map(func(x: Node3D) -> int: return x.gates.size())
	_expect_true(counts == [0, 2, 1, 0, 0], "a whole map's streets hold no gates; a room's door onto one keeps its gate (%s)" % [counts])
	_expect_true(_walls_between(whole, Vector2i(0, 0), Vector2i(0, 1)) == 0 and _walls_between(whole, Vector2i(0, 1), Vector2i(1, 1)) == 0,
		"a whole map's open squares meet off the route")
	whole.queue_free()
	await _frames(2)
	var parted: Node3D = await _built_map({"seed": 6, "district": &"", "cells": whole_cells}, templates)
	_expect_true(_walls_between(parted, Vector2i(0, 0), Vector2i(0, 1)) > 0, "without whole, squares off the route stay walled")
	parted.queue_free()
	await _frames(2)


## Builds `layout` from `templates` under a bare raid node; its sections in meta "sections".
func _built_map(layout: Dictionary, templates: Dictionary) -> Node3D:
	var raid := Node3D.new()
	var enemies := Node3D.new()
	enemies.name = "Enemies"
	raid.add_child(enemies)
	root.add_child(raid)
	var built := RaidGenerator.build(layout, raid, templates)
	raid.set_meta(&"sections", built.sections)
	await _frames(2)
	return raid


## Wall colliders the generator put on the edge between squares `a` and `b`.
func _walls_between(raid: Node3D, a: Vector2i, b: Vector2i) -> int:
	var mid := (RaidGenerator.cell_center(a) + RaidGenerator.cell_center(b)) * 0.5
	var count := 0
	for body: Node in raid.get_children():
		if body is StaticBody3D:
			for shape: Node in body.get_children():
				var off: Vector3 = (shape as Node3D).position - mid
				var across := absf(off.x) if a.y == b.y else absf(off.z)
				if across < 0.5 and absf(off.x) < RaidGenerator.CELL * 0.5 and absf(off.z) < RaidGenerator.CELL * 0.5:
					count += 1
	return count


func _expect_true(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func _expect_closed(section: Node3D, closed: bool, what: String) -> void:
	# An open place on a hand-built map has no gates to bar or open (its fights hold by posts).
	if section.gates.is_empty() and section.get("open") == true:
		return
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
