extends SceneTree
## Real scenes: operation gates, dispatch counterattack, Strand's command and campaign results.
var failures: Array[String] = []
var campaign: Node
var raid_state: Node
var items: Node
var screens := ""

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func frames(count := 2) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screens="):
			screens = arg.trim_prefix("--screens=")
			DirAccess.make_dir_recursive_absolute(screens)
	campaign = root.get_node("Campaign")
	raid_state = root.get_node("Raid")
	items = root.get_node("Items")
	campaign.save_path = "user://quays_test_save.json"
	campaign.new_campaign()
	_check_veteran_squad()
	for stage in 3:
		await _stage(stage)
	check(campaign.flags.get("strand_defeated", false), "liberation records Strand's death")
	check(campaign.has_service(&"smith"), "liberation unlocks the smith")
	check(campaign.quays_operation().encounter == "rearguard", "a liberated Quays never resurrects Strand")
	campaign.hold[&"quays"] = 1
	check(campaign.quays_operation().encounter == "rearguard", "reprisals use replacement troops")
	DirAccess.remove_absolute(campaign.save_path)
	for failure in failures:
		printerr("FAIL: " + failure)
	print("QUAYS TEST %s" % ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _stage(stage: int) -> void:
	check(campaign.hold[&"quays"] == 3 - stage, "each victory advances exactly one stage")
	var operation: Dictionary = campaign.quays_operation()
	var story: Node = root.get_node("Story")
	if stage == 0:
		story.start_after_prologue()
		story.talked_to("pell")
	else:
		story.start_quest(&"free_quays")
	if screens != "":
		var briefing: UiScreen = load("res://scripts/ui/raid_briefing.gd").new()
		root.add_child(briefing)
		briefing.open(&"quays")
		await shot("%d-briefing" % stage)
		briefing.close()
		await frames()
	check(operation.objective == [&"depot", &"dispatches", &"checkpoint"][stage], "correct objective at stage %d" % stage)
	# A lost raid must not skip its operation.
	raid_state.begin(&"quays", "brenner", 4242 + stage)
	campaign.finish_raid(false, 0, 0, false)
	check(campaign.quays_operation() == operation, "failure keeps the same operation")
	campaign.crew.brenner.wounded = 0
	raid_state.begin(&"quays", "brenner", 4242 + stage)
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.show_card = false
	root.add_child(raid)
	current_scene = raid
	raid.player.damage_taken_mult = 0.0
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	check(raid.nav_ready, "stage %d navmesh builds" % stage)
	await frames(3)
	var objective: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "objective")[0]
	var yard: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
	check(yard.gates.all(func(g: Node3D) -> bool: return g.is_closed()), "yard is gated before objective")
	check(not raid.objective_done(), "objective starts incomplete")
	# Navmesh must connect the start to both the objective and the final yard.
	var map: RID = raid.region.get_navigation_map()
	for destination: Vector3 in [objective.special_spot if stage == 1 else objective.spawns[0], yard.officer_spawn]:
		var start := NavigationServer3D.map_get_closest_point(map, raid.player.global_position)
		var goal := NavigationServer3D.map_get_closest_point(map, destination)
		# The server syncs a fresh bake over a few physics frames: give it a moment before judging.
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		for i in 60:
			if not path.is_empty():
				break
			await physics_frame
			start = NavigationServer3D.map_get_closest_point(map, raid.player.global_position)
			goal = NavigationServer3D.map_get_closest_point(map, destination)
			path = NavigationServer3D.map_get_path(map, start, goal, true)
		check(not path.is_empty(), "operation destination reachable")
	objective._on_body_entered(raid.player)
	if screens != "":
		raid.player.global_position = objective.global_position + Vector3(0, 0.1, 5)
		raid.player.reset_physics_interpolation()
		await frames(45)
	for enemy: CharacterBody3D in objective.enemies:
		enemy.take_damage(9999, raid.player.global_position)
	if stage == 0:
		check(raid.depots.size() == 3, "first raid has three stores")
		for depot in raid.depots:
			depot.interact(raid.player)
	elif stage == 1:
		var job: Node = raid.dispatch_job
		check(not raid.objective_done(), "clearing the counting house alone is insufficient")
		job.chest.interact(raid.player)
		await shot("dispatch-counterattack")
		check(objective.living_count() == 3, "taking dispatches triggers exactly three counterattack troops")
		job._process(16.0)
		check(not raid.objective_done(), "waiting alone cannot bypass the counterattack")
		for enemy: CharacterBody3D in objective.enemies:
			if enemy.is_alive():
				enemy.take_damage(9999, raid.player.global_position)
		job.remaining = job.HOLD
		job._process(0.1)
		check(not raid.objective_done(), "killing the counterattack alone cannot skip the hold")
		job._process(16.0)
	check(raid.objective_done(), "stage %d objective completes" % stage)
	check(yard.gates.all(func(g: Node3D) -> bool: return not g.is_closed()), "objective opens the yard")
	yard._on_body_entered(raid.player)
	# Plus any the week adds (a curfew patrol: Campaign.raid_options), except to Strand's squad.
	var extra := 0 if stage == 2 else int(campaign.raid_options(&"quays").extra_per_ambush)
	check(yard.enemies.size() == 3 + extra, "three soldiers in the final encounter (%d, stage %d)" % [yard.enemies.size(), stage])
	var officers: Array = yard.enemies.filter(func(e: CharacterBody3D) -> bool: return e.scene_file_path.ends_with("officer.tscn"))
	check(officers.size() == (1 if stage == 2 else 0), "Strand only appears in the final raid")
	if stage == 2 and not officers.is_empty():
		if screens != "":
			raid.player.global_position = yard.global_position + Vector3(0, 0.1, 5)
			raid.player.reset_physics_interpolation()
			await frames(45)
		await _command(officers[0], raid.player)
	for enemy: CharacterBody3D in yard.enemies:
		if enemy.is_alive():
			enemy.take_damage(9999, raid.player.global_position)
			for child in raid.get_children():
				if child is UiScreen:
					child.close()
			await frames()
	check(raid.exit.active, "clearing the yard opens extraction")
	if stage < 2:
		check(&"duty_roster" not in items.keepsakes, "rearguards never drop Strand's evidence")
	else:
		check(&"duty_roster" in items.keepsakes, "Strand drops his duty roster")
		check(&"quays" in items.named_dropped, "Strand drops his Named item")
	raid.queue_free()
	await frames()
	campaign.finish_raid(true, 30, 1, false)

func _command(strand: CharacterBody3D, player: Node3D) -> void:
	check(is_equal_approx(strand.max_health, 300.0 * strand.STRAND_HEALTH_MULT * DistrictData.get_district(&"quays").officer_health),
		"Strand has a first-tier health budget (%.0f)" % strand.max_health)
	strand.bt_player.active = false
	strand.set_physics_process(false)
	for guard in strand.escort:
		guard.bt_player.active = false
		guard.set_physics_process(false)
	strand.order_cooldown = 0.0
	strand.start_action(&"sweep", player)
	await shot("strand-command")
	check(strand._action_name == &"command", "Strand substitutes an order for an ordinary attack")
	check(strand._order_ring.visible and strand._order_words.visible and not strand.telegraph.visible, "orders have their own ring and instruction rather than a false attack marker")
	strand.break_poise(25.0)
	check(strand.state == strand.State.STAGGER and strand.orders_broken == 1, "shield shove interrupts the order")
	check(not strand._order_ring.visible and not strand._order_words.visible, "interruption removes the order tell")
	check(strand.escort.all(func(g: CharacterBody3D) -> bool: return not g.bt_player.active), "breaking the count briefly holds the ordered guards")
	await create_timer(strand.BROKEN_ORDER_HESITATION + 0.1).timeout
	check(strand.escort.all(func(g: CharacterBody3D) -> bool: return g.bt_player.active), "hesitating guards resume without being permanently disabled")
	strand._recover()
	strand.bt_player.active = false
	for guard in strand.escort:
		guard.state = guard.State.ACTION
	strand.order_cooldown = 0.0
	strand.start_action(&"sweep", player)
	check(strand._action_name == &"cut_one", "busy guards do not trigger an empty order")
	strand._end_action()
	for guard in strand.escort:
		guard.state = guard.State.ACTIVE
	strand.order_cooldown = 0.0
	strand.start_action(&"sweep", player)
	strand._state_time = strand.ORDER_WINDUP * strand.windup_mult + 0.01
	strand._process_custom_action(0.1)
	check(strand.orders_issued == 1, "uninterrupted order issues one coordinated strike")
	strand._end_action()
	for guard in strand.escort:
		guard.take_damage(9999, player.global_position)
	check(not strand.get_parent().get_parent().exit.active, "killing escorts leaves exit closed while Strand lives")
	strand.order_cooldown = 0.0
	strand.start_action(&"sweep", player)
	check(strand._action_name == &"cut_one", "without guards Strand returns to swordplay")

func _check_veteran_squad() -> void:
	for stage in 3:
		var operation: Dictionary = load("res://scripts/raid/quays_operation.gd").at_hold(3 - stage)
		var normal := RaidGenerator.generate(42, &"quays", operation)
		var options := operation.duplicate(true)
		options.extra_per_ambush = 1
		var veteran := RaidGenerator.generate(42, &"quays", options)
		for i in normal.cells.size():
			var before: Dictionary = normal.cells[i]
			var after: Dictionary = veteran.cells[i]
			if before.kind == "officer" and stage == 2:
				check(after.enemies.size() == 3, "Veteran Strand keeps two bodyguards")
			elif not before.enemies.is_empty():
				check(after.enemies.size() == before.enemies.size() + 1, "Veteran retains the extra approach and rearguard enemies")

func shot(filename: String) -> void:
	if screens == "":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(screens.path_join(filename + ".png")) == OK, "saved visual check " + filename)
