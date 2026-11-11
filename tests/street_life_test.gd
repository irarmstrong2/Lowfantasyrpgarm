extends SceneTree
## Headless checks for a raid's street life (scripts/raid/street_life.gd): townsfolk and the
## occupation's dressing are placed, stand on reachable navmesh, leave every section reachable,
## and the townsfolk cower or run when their section's fight starts. A contested district has
## more people, who stay, and the uprising's banner and chalk mark instead of the gibbet.
## Run: godot --headless --path . -s res://tests/street_life_test.gd

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check_occupied(&"saltmarket", 4242)
	await _check_occupied(&"shambles", 77)
	await _check_freed(&"tanners_row", 4242)
	if failures.is_empty():
		print("STREET LIFE TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _check_occupied(district: StringName, seed: int) -> void:
	var raid := await _build(district, seed)
	if raid == null:
		return
	var street: Dictionary = raid.world.get("street", {})
	var folk: Array = street.get("townsfolk", [])
	_expect_true(not street.get("freed", true), "%s is occupied" % district)
	_expect_true(folk.size() >= 2 and folk.size() <= 4, "%s has two to four townsfolk (%d)" % [district, folk.size()])
	_expect_true(street.get("gibbet") != null, "%s has a gibbet" % district)
	_expect_true(street.get("helper") == null, "nobody throws stones for you in occupied %s" % district)
	_expect_true(raid.world.notice.begins_with(load("res://scripts/raid/world_things.gd").NOTICES[district][0]), "occupied %s's notice board has the Varn order" % district)
	var names: Array = street.get("dressing", []).map(func(n: Node) -> String: return String(n.name))
	_expect_true(names.any(func(n: String) -> bool: return n.begins_with("EdictBoard")), "%s has a Varn edict board (%s)" % [district, names])
	_expect_true(names.any(func(n: String) -> bool: return n.begins_with("Barricade") or n.begins_with("BurnedCart")), "%s has a barricade or burned cart (%s)" % [district, names])
	_check_ground(raid, street)

	# The fight starts: those set to run make for an opening and are gone; the rest cower.
	var section: Node3D = null
	for person: Node3D in folk:
		if person.section.kind == "combat":
			section = person.section
			break
	if section == null:
		failures.append("%s/%d: no townsfolk in a fight section" % [district, seed])
	else:
		var here: Array = folk.filter(func(p: Node3D) -> bool: return p.section == section)
		for i in here.size():
			here[i].flees = i == 0
		var runner: Node3D = here[0]
		var from: Vector3 = runner.global_position
		await _teleport(raid.player, section.global_position)
		_expect_true(section.state == section.State.FIGHTING, "%s: the fight started" % district)
		_expect_true(runner.state == &"fleeing", "%s: a townsperson runs when the fight starts (%s)" % [district, runner.state])
		for i in range(1, here.size()):
			_expect_true(here[i].state == &"cowering" and here[i].current_action() == "Sit_Floor_Down",
				"%s: a townsperson cowers when the fight starts (%s)" % [district, here[i].state])
		await _idle(20)
		_expect_true(not is_instance_valid(runner) or runner.global_position.distance_to(from) > 0.5, "%s: the runner moves" % district)
		for i in 600:
			if not is_instance_valid(runner):
				break
			await process_frame
		_expect_true(not is_instance_valid(runner), "%s: the runner is gone" % district)
		# Nobody takes part: no enemy targets them, and the fight is the soldiers' alone.
		_expect_true(section.enemies.size() == section.enemy_ids.size(), "%s: the townsfolk add nothing to the fight" % district)
	raid.queue_free()
	await _frames(2)


func _check_freed(district: StringName, seed: int) -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.contested[district] = 1
	var raid := await _build(district, seed)
	campaign.contested.erase(district)
	if raid == null:
		return
	var street: Dictionary = raid.world.get("street", {})
	var folk: Array = street.get("townsfolk", [])
	_expect_true(street.get("freed", false), "contested %s counts as freed" % district)
	_expect_true(folk.size() >= 4 and folk.size() <= 6, "freed %s has four to six townsfolk (%d)" % [district, folk.size()])
	_expect_true(street.get("gibbet") == null, "freed %s has no gibbet" % district)
	var names: Array = street.get("dressing", []).map(func(n: Node) -> String: return String(n.name))
	_expect_true("UprisingBanner" in names and "ChalkMark" in names, "freed %s has the banner and the chalk mark (%s)" % [district, names])
	_expect_true(folk.filter(func(p: Node3D) -> bool: return p.line != "").size() == 1, "one of freed %s's people has a word for you" % district)
	_check_ground(raid, street)
	var section: Node3D = null
	for person: Node3D in folk:
		if person.section.kind == "combat":
			section = person.section
			break
	if section == null:
		failures.append("freed %s/%d: no townsfolk in a fight section" % [district, seed])
	else:
		await _teleport(raid.player, section.global_position)
		var here: Array = folk.filter(func(p: Node3D) -> bool: return is_instance_valid(p) and p.section == section)
		_expect_true(here.all(func(p: Node3D) -> bool: return p.state == &"watching" and p.visible),
			"freed %s: the townsfolk stay when the fight starts (%s)" % [district, here.map(func(p: Node3D) -> StringName: return p.state)])
		await _check_stone(raid, street, section)
	# The notice board carries the uprising's broadsheet, not the Varn order.
	var sheets: Dictionary = load("res://scripts/raid/world_things.gd").BROADSHEETS
	var tier: int = DistrictData.get_district(district).tier
	_expect_true(sheets[tier].written.any(func(l: String) -> bool: return l in raid.world.notice) and not "LEVY" in raid.world.notice,
		"contested %s's notice board has the people's own words (%s)" % [district, raid.world.notice])
	raid.queue_free()
	await _frames(2)


## The contested district's helper: hurt below half near them and they throw a stone that
## staggers the nearest soldier, once a raid.
func _check_stone(raid: Node3D, street: Dictionary, section: Node3D) -> void:
	var helper: Node3D = street.get("helper")
	_expect_true(helper != null and helper.stone_line != "" and helper.section == section, "a contested district has a helper in a fight section")
	if helper == null:
		return
	var player: CharacterBody3D = raid.player
	player._invulnerable = true
	await _teleport(player, helper.global_position + Vector3(1.5, 0, 0))
	var enemy: Node3D = null
	for e: Node3D in section.enemies:
		if is_instance_valid(e) and e.is_alive():
			enemy = e
			break
	_expect_true(enemy != null, "the helper's section has a soldier to throw at")
	if enemy == null:
		return
	enemy.global_position = player.global_position + Vector3(2.0, 0, 0)
	enemy.reset_physics_interpolation()
	await _idle(3)
	_expect_true(not helper.thrown, "no stone while the player is above half health")
	player.health = player.max_health * 0.4
	await _idle(3)
	_expect_true(helper.thrown and enemy.state == enemy.State.STAGGER, "hurt below half, the helper's stone staggers the soldier (%s)" % enemy.state)
	for i in 600:
		if enemy.state != enemy.State.STAGGER:
			break
		await physics_frame
	player.health = player.max_health * 0.3
	await _idle(5)
	_expect_true(enemy.state != enemy.State.STAGGER, "the helper throws only once a raid (%s)" % enemy.state)
	player._invulnerable = false


## Every person and solid thing stands on (or right by) navmesh reachable from the start; the
## people have no colliders; the solid things are nav sources; every section is still reachable.
func _check_ground(raid: Node3D, street: Dictionary) -> void:
	var map: RID = raid.region.get_navigation_map()
	var start := NavigationServer3D.map_get_closest_point(map, raid.player.global_position)
	for person: Node3D in street.townsfolk:
		var at := NavigationServer3D.map_get_closest_point(map, person.global_position)
		var way := NavigationServer3D.map_get_path(map, start, at, true)
		_expect_true(not way.is_empty() and way[-1].distance_to(at) < 0.5 and at.distance_to(person.global_position) < 1.6,
			"a townsperson in %s stands on reachable floor (%.1f m off)" % [person.section.name, at.distance_to(person.global_position)])
		_expect_true(person.find_children("*", "CollisionObject3D", true, false).is_empty(), "townsfolk have no colliders")
	for thing: Node3D in street.dressing:
		if thing is StaticBody3D:
			_expect_true(thing.is_in_group("nav_source"), "%s is a nav source" % thing.name)
			var at := NavigationServer3D.map_get_closest_point(map, thing.global_position)
			var way := NavigationServer3D.map_get_path(map, start, at, true)
			_expect_true(not way.is_empty() and way[-1].distance_to(at) < 0.5 and at.distance_to(thing.global_position) < 2.5,
				"%s can be reached (%.1f m off)" % [thing.name, at.distance_to(thing.global_position)])
		else:
			var at := NavigationServer3D.map_get_closest_point(map, thing.global_position)
			_expect_true(Vector2(at.x - thing.global_position.x, at.z - thing.global_position.z).length() < 2.5,
				"%s is by the floor (%.1f m off)" % [thing.name, at.distance_to(thing.global_position)])
	for section: Node3D in raid.sections:
		var goal: Vector3 = section.global_position
		if not section.spawns.is_empty():
			goal = section.spawns[0]
		elif section.special_spot != Vector3.ZERO:
			goal = section.special_spot
		goal = NavigationServer3D.map_get_closest_point(map, goal)
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		_expect_true(not path.is_empty() and path[-1].distance_to(goal) < 0.5, "section %s still reachable" % section.name)


func _build(district: StringName, seed: int) -> Node3D:
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = seed
	raid.district = district
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	if not raid.nav_ready:
		failures.append("%s/%d: navmesh never finished baking" % [district, seed])
		raid.queue_free()
		return null
	await _nav_settled(raid)
	return raid


## The map takes a raid's baked floor a few frames after the bake: wait for it.
func _nav_settled(raid: Node3D) -> void:
	var map: RID = raid.region.get_navigation_map()
	for i in 120:
		if NavigationServer3D.map_get_iteration_id(map) > 0 \
				and NavigationServer3D.map_get_closest_point_owner(map, raid.player.global_position) == raid.region.get_rid():
			return
		await physics_frame


func _teleport(player: CharacterBody3D, at: Vector3) -> void:
	player.global_position = at + Vector3(0, 0.2, 0)
	player.reset_physics_interpolation()
	await _frames(4)


func _idle(count: int) -> void:
	for i in count:
		await process_frame


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect_true(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)
