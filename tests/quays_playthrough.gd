extends "res://tests/bot_playthrough.gd"
## Real-input balance runs of the campaign's three Quays jobs, not the generic depot raid.
## --stages=1,2,3 --seeds=6 --difficulty=recruit,sergeant,veteran
## --loadout=starter|campaign --arena=1 (isolated final yard, explicitly bypasses approach)
## --interrupt=1 reads Strand's tell and tries a normal shove; 0 is the uninformed baseline.
## --out=PATH writes the results; --screens=DIR captures live fights when rendering.

var stage := 1
var loadout := "campaign"
var arena := false
var interrupt_orders := false
var result_path := ""
var screen_dir := ""
var _sections_seen: Array[Dictionary] = []
var _yard_start := -1.0
var _yard_health := 0.0
var _yard_damage := 0.0
var _yard_dressings := 0
var _orders := 0
var _broken := 0
var _order_attempts := 0
var _shove_wait := 0.0
var _last_section := "approach"
var _next_shot := 0.0
var _timeout_detail: Dictionary = {}

func _run() -> void:
	raid_state = root.get_node("Raid")
	campaign = root.get_node("Campaign")
	campaign.save_path = "user://quays_playtest_%d.json" % OS.get_process_id()
	var options := {"stages": "1,2,3", "seeds": "6", "first": "1", "difficulty": "sergeant",
		"loadout": "campaign", "arena": "0", "interrupt": "0", "out": "", "screens": ""}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			options[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	loadout = options.loadout
	arena = options.arena == "1"
	interrupt_orders = options.interrupt == "1"
	result_path = options.out
	screen_dir = options.screens
	if screen_dir != "":
		DirAccess.make_dir_recursive_absolute(screen_dir)
	var started := Time.get_ticks_msec()
	for stage_name in options.stages.split(","):
		stage = int(stage_name)
		if stage < 1 or stage > 3:
			printerr("Stage must be 1, 2 or 3")
			quit(1)
			return
		for difficulty in options.difficulty.split(","):
			if not campaign.DIFFICULTIES.has(StringName(difficulty)):
				printerr("Unknown difficulty: " + difficulty)
				quit(1)
				return
			for i in int(options.seeds):
				var result := await _play(&"quays", int(options.first) + i, 1.0, StringName(difficulty))
				results.append(result)
				print("QUAYS_RESULT " + JSON.stringify(result))
	if result_path != "":
		var file := FileAccess.open(result_path, FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(results, "\t"))
		else:
			printerr("Cannot write results: " + result_path)
	_report(Time.get_ticks_msec() - started)
	var blocked := results.any(func(r: Dictionary) -> bool: return r.outcome in ["stuck", "timeout"])
	DirAccess.remove_absolute(campaign.save_path)
	quit(1 if blocked else 0)

func _play(district: StringName, run_seed: int, damage_scale: float, difficulty: StringName) -> Dictionary:
	# queue_free and navigation teardown happen at an idle boundary, not necessarily between
	# the accelerated physics ticks used by the base bot. Never overlap two raids' maps.
	await process_frame
	await physics_frame
	campaign.new_campaign(difficulty)
	campaign.hold[&"quays"] = 4 - stage
	if loadout == "campaign" and stage == 3:
		campaign.crew.brenner.level = 2
		campaign.crew.brenner.skills = [&"braced"]
		root.get_node("Items").worn.brenner.weapon = ItemData.gear(&"sword", 1)
	_sections_seen.clear()
	_yard_start = -1.0
	_yard_health = 0.0
	_yard_damage = 0.0
	_yard_dressings = 0
	_orders = 0
	_broken = 0
	_order_attempts = 0
	_shove_wait = 0.0
	_last_section = "approach"
	_next_shot = 0.0
	_timeout_detail.clear()
	raid_state.begin(district, crew, run_seed)
	var result: Dictionary = await super(district, run_seed, damage_scale, difficulty)
	result.merge({"stage": stage, "loadout": loadout, "arena": arena, "interrupt": interrupt_orders,
		"yard_reached": _yard_start >= 0.0, "yard_health": _yard_health,
		"yard_dressings": _yard_dressings, "yard_time": result.time - _yard_start if _yard_start >= 0.0 else 0.0,
		"yard_damage": result.damage - _yard_damage if _yard_start >= 0.0 else 0.0,
		"orders": _orders, "orders_broken": _broken, "order_attempts": _order_attempts,
		"last_section": _last_section, "encounters": _sections_seen.duplicate(true),
		"timeout_detail": _timeout_detail.duplicate(true)})
	raid_state.end()
	return result

func _add_extra_enemies(_district: StringName, _seed: int) -> void:
	# Campaign raid.gd already built the exact operation and difficulty, including extra enemies.
	for section: Node3D in raid.sections:
		section.entered.connect(func(s: Node3D) -> void:
			_last_section = s.kind
			_sections_seen.append({"kind": s.kind, "time": time, "health": player.health,
				"dressings": player.dressings, "enemies": s.enemy_ids.size()})
			if s.kind == "officer":
				_yard_start = time
				_yard_health = player.health
				_yard_damage = raw_damage
				_yard_dressings = player.dressings)

func _settle_navmesh() -> int:
	var nudges: int = await super()
	await process_frame
	await physics_frame
	var region_count := NavigationServer3D.map_get_regions(map).size()
	if region_count != 1:
		printerr("PLAYTEST NAV: expected one current region, got %d" % region_count)
	if arena:
		var yard: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]
		_plan = [yard]
		raid.checkpoint_cleared = true
		raid._open_yard()
		player.global_position = yard.global_position + Vector3(0, 0.1, 6)
		player.reset_physics_interpolation()
		raid.get_node("PlayerRig/PlayerCam").teleport_position.call_deferred()
	return nudges

func _next_goal() -> Dictionary:
	if not _plan.is_empty() and _plan[0].kind == "objective":
		var section: Node3D = _plan[0]
		if raid.dispatch_job:
			var job: Node = raid.dispatch_job
			if section.state == section.State.DORMANT:
				return {"at": _section_point(section), "label": "entering the counting house"}
			if not job.taken:
				return {"at": job.chest.global_position, "interact": job.chest, "label": "taking dispatches"}
			if not job.complete:
				return {"at": section.global_position, "label": "holding dispatches", "hold": true}
	return super()

func _walk_to(goal: Vector3) -> void:
	# The generic pilot skips waypoints within 0.6 m. That cuts tight checkpoint rail
	# corners and can leave it pushing into a barrier despite a valid, walkable route.
	var path := NavigationServer3D.map_get_path(map, player.global_position, goal, true)
	var target := goal
	for i in range(1, path.size()):
		if Vector2(path[i].x - player.global_position.x, path[i].z - player.global_position.z).length() > 0.12:
			target = path[i]
			break
	var dir := target - player.global_position
	dir.y = 0.0
	if dir.length() > 0.08 and player.damage_taken_mult > 0.0 and _in_fire(player.global_position + dir.normalized() * 0.8) and not _in_fire(player.global_position):
		dir = Vector3.ZERO
	_move(dir.normalized() if dir.length() > 0.08 else Vector3.ZERO)

func _tick(delta: float) -> String:
	if time > TIME_LIMIT - 1.0:
		_timeout_detail = {"player": str(player.global_position), "enemies": []}
		for section: Node3D in raid.sections:
			for enemy: Node3D in section.enemies:
				if enemy.is_alive():
					var path := NavigationServer3D.map_get_path(map, player.global_position, enemy.global_position, true)
					_timeout_detail.enemies.append({"type": enemy.scene_file_path.get_file(), "health": enemy.health,
						"at": str(enemy.global_position), "state": enemy.state, "action": String(enemy._action_name),
						"distance": player.global_position.distance_to(enemy.global_position), "path": str(path)})
	_shove_wait = maxf(0.0, _shove_wait - delta)
	for section: Node3D in raid.sections:
		for enemy: Node3D in section.enemies:
			if enemy.get("commands_enabled") == true:
				_orders = enemy.orders_issued
				_broken = enemy.orders_broken
				if interrupt_orders and enemy.is_alive() and enemy.is_busy() and enemy._action_name == &"command" and not enemy._sent:
					if player.state == player.State.FREE and player.stamina >= 20.0 and _shove_wait <= 0.0 and player.global_position.distance_to(enemy.global_position) < 2.0:
						player._set_lock_target(enemy)
						Input.action_release("block")
						_move(Vector3.ZERO)
						_tap("shove")
						_shove_wait = 0.7
						_order_attempts += 1
						return ""
	if screen_dir != "" and time > _next_shot and _last_section in ["objective", "officer"]:
		_next_shot = time + 3.0
		_capture.call_deferred()
	return super(delta)

func _capture() -> void:
	await RenderingServer.frame_post_draw
	if is_instance_valid(raid):
		root.get_texture().get_image().save_png(screen_dir.path_join("stage%d-%05d.png" % [stage, int(time * 10)]))
