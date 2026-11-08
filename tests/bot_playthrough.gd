extends SceneTree
## A bot that plays whole raids through the real input actions (move, attack, dodge, interact),
## to find soft-locks, stuck spots and unwinnable layouts across many seeds.
## The one shortcut: with no mouse in headless runs, it aims by locking on to its target.
##
## Each seed is played at normal damage first. If the bot dies, the same seed is replayed with
## the player invulnerable: a pure check that the raid can be finished at all (no soft-locks).
##
## Run (fixed fps makes game time run as fast as the CPU allows):
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot_playthrough.gd -- --seeds=10
## Options: --seeds=N (per district), --first=S (first seed), --districts=quays,saltmarket,
## --scale=X (damage taken; 0 plays invulnerable only)

const TIME_LIMIT := 420.0  # game seconds per raid
const STUCK_TIME := 6.0
const ATTACK_RANGE := 2.0

var results: Array[Dictionary] = []
var raid_state: Node

# Per-raid state
var raid: Node3D
var player: CharacterBody3D
var map: RID
var outcome := ""
var time := 0.0
var raw_damage := 0.0
var kills := 0
var damage_by := {}
var death_note := ""
var log_lines: Array[String] = []
var _plan: Array = []  # sections to visit, in order
var _last_progress_pos := Vector3.ZERO
var _last_progress_time := 0.0
var _attack_cooldown := 0.0
var _dodge_cooldown := 0.0
var _taps: Array[String] = []
## Actions released this frame; re-pressing them now would cancel the press, so they wait a frame.
var _resting: Array[String] = []
var _health_seen := 0.0
var _goal_label := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	raid_state = root.get_node("Raid")
	var options := {"seeds": "6", "first": "1", "districts": "quays,saltmarket,tanners_row", "scale": "1.0"}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			options[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	var started := Time.get_ticks_msec()
	for district in options.districts.split(","):
		for i in int(options.seeds):
			var seed := int(options.first) + i
			var result := await _play(StringName(district), seed, float(options.scale))
			if result.outcome == "died" and float(options.scale) > 0.0:
				var sturdy := await _play(StringName(district), seed, 0.0)
				result.sturdy = sturdy.outcome
				result.sturdy_note = "%s %.0fs kills %d %s" % [sturdy.note, sturdy.time, sturdy.kills, sturdy.death]
			results.append(result)
			print(_row(result))
	_report(Time.get_ticks_msec() - started)
	quit()


# --- One raid ------------------------------------------------------------------

func _play(district: StringName, seed: int, damage_scale: float) -> Dictionary:
	raid_state.advantages.clear()
	# Seed everything that uses the global RNG (spawn jitter, coin, barks) so runs repeat exactly.
	seed(hash([district, seed, damage_scale]))
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = seed
	outcome = ""
	raid.finished.connect(func(won: bool) -> void: outcome = "won" if won else "died")
	root.add_child(raid)
	current_scene = raid
	player = raid.player
	player.damage_taken_mult = damage_scale
	map = raid.region.get_navigation_map()
	time = 0.0
	raw_damage = 0.0
	kills = 0
	damage_by = {}
	death_note = ""
	log_lines.clear()
	_attack_cooldown = 0.0
	_dodge_cooldown = 0.0
	_health_seen = player.health
	player.health_changed.connect(func(current: float, _max: float) -> void:
		if current < _health_seen:
			var amount := (_health_seen - current) / damage_scale
			raw_damage += amount
			var source := _blame()
			damage_by[source] = damage_by.get(source, 0.0) + amount
			if current <= 0.0:
				death_note = "killed by %s while %s, %d alive nearby" % [source, _goal_label, _alive_near(8.0)]
		_health_seen = current)
	for section in raid.sections:
		section.enemy_defeated.connect(func(_e: Node) -> void: kills += 1)
	_plan = _visit_order()

	while not raid.nav_ready:
		await physics_frame
	await physics_frame
	_last_progress_pos = player.global_position
	_last_progress_time = 0.0

	var note := ""
	while outcome == "":
		await physics_frame
		var delta := 1.0 / 60.0
		if not paused:
			time += delta
		_release_taps()
		_answer_choice_screen()
		if paused:
			continue
		if not player.is_alive():
			_move(Vector3.ZERO)
			continue
		note = _tick(delta)
		if note != "":
			outcome = "stuck"
			break
		if time > TIME_LIMIT:
			outcome = "timeout"
			note = "still on: " + _goal_label
			break

	_move(Vector3.ZERO)
	for action in ["attack", "dodge", "interact"]:
		Input.action_release(action)
	var result := {"district": district, "seed": seed, "outcome": outcome, "time": time,
		"damage": raw_damage, "kills": kills, "advantages": raid_state.advantages.size(),
		"sections": raid.sections.size(), "note": note, "sturdy": "", "sturdy_note": "",
		"scale": damage_scale, "damage_by": damage_by.duplicate(), "death": death_note}
	paused = false
	raid.queue_free()
	current_scene = null
	await physics_frame
	await physics_frame
	return result


## Main path in order, each side room visited right after the section it hangs off.
func _visit_order() -> Array:
	var by_pos := {}
	for section in raid.sections:
		by_pos[_cell_of(section)] = section
	var cells: Array = raid.layout.cells
	var order: Array = []
	for cell: Dictionary in cells:
		if cell.kind in ["quiet", "cache"]:
			continue
		order.append(by_pos[cell.pos])
		for side: Dictionary in cells:
			if side.kind in ["quiet", "cache"] and side.pos + side.links[0] == cell.pos:
				order.append(by_pos[side.pos])
	return order


func _cell_of(section: Node3D) -> Vector2i:
	return Vector2i(roundi(section.global_position.x / RaidGenerator.CELL), roundi(section.global_position.z / RaidGenerator.CELL))


# --- Decisions, every physics frame --------------------------------------------------

## Returns a note when the bot is stuck; empty otherwise.
func _tick(delta: float) -> String:
	_attack_cooldown -= delta
	_dodge_cooldown -= delta

	# Bind wounds when hurt and nobody is close enough to interrupt.
	if player.dressings > 0 and player.health < 50.0 and _alive_near(6.0) == 0 and player.state == player.State.FREE:
		_move(Vector3.ZERO)
		_tap("bind")
		return ""
	if player.state == player.State.BIND:
		return ""

	var enemy := _nearest_threat()
	if enemy:
		_goal_label = "fighting %s" % enemy.name
		if OS.get_environment("BOT_DEBUG") != "" and int(time * 60) % 120 == 0:
			print("  t=%.0f fighting %s at %s alive %s player %s" % [time, enemy.name, _v(enemy.global_position), enemy.is_alive(), _v(player.global_position)])
		_fight(enemy)
		_last_progress_time = time  # fights don't count as being stuck
		_last_progress_pos = player.global_position
		return ""

	var goal := _next_goal()
	if goal.is_empty():
		_move(Vector3.ZERO)
		return ""
	_goal_label = goal.label
	if OS.get_environment("BOT_DEBUG") != "" and int(time * 60) % 120 == 0:
		print("  t=%.0f %s player %s goal %s dist %.2f target %s paused %s state %d" % [time, goal.label, _v(player.global_position), _v(goal.at), player.global_position.distance_to(goal.at), player.interact_target, paused, player.state])
	if goal.has("interact") and player.interact_target == goal.interact:
		_move(Vector3.ZERO)
		_tap("interact")
		return ""
	_walk_to(goal.at)
	if OS.get_environment("BOT_TRACE") != "" and time < 3.0:
		print("  f %.2f pos %s vel %s input %s raw %s state %d" % [time, _v(player.global_position), Vector2(player.velocity.x, player.velocity.z).length(), player._input_direction(), Input.get_vector("move_left", "move_right", "move_up", "move_down"), player.state])

	if player.global_position.distance_to(_last_progress_pos) > 1.0:
		_last_progress_pos = player.global_position
		_last_progress_time = time
	elif time - _last_progress_time > STUCK_TIME:
		return "stuck at %s while %s" % [_v(player.global_position), goal.label]
	return ""


func _next_goal() -> Dictionary:
	while not _plan.is_empty():
		var section: Node3D = _plan[0]
		match section.kind:
			"objective":
				if section.state != section.State.CLEARED:
					return {"at": _section_point(section), "label": "entering the depot section"}
				for depot in raid.depots:
					if not depot.lit:
						return {"at": depot.global_position, "interact": depot, "label": "firing a depot"}
			"quiet":
				for corner in raid.quiet_corners:
					if corner.can_interact():
						return {"at": corner.global_position, "interact": corner, "label": "sitting in the quiet room"}
			"cache":
				for cache in raid.caches:
					if cache.can_interact():
						return {"at": cache.global_position, "interact": cache, "label": "opening the strongbox"}
			"officer":
				if section.state != section.State.CLEARED and not raid.exit.can_interact():
					return {"at": _section_point(section), "label": "entering the officer's yard"}
				if raid.exit.can_interact():
					return {"at": raid.exit.global_position, "interact": raid.exit, "label": "leaving by the cellars"}
				return {}
			_:
				if section.state == section.State.DORMANT:
					return {"at": _section_point(section), "label": "entering %s" % section.kind}
		_plan.pop_front()
	return {}


func _section_point(section: Node3D) -> Vector3:
	if not section.spawns.is_empty():
		return section.spawns[0]
	if section.officer_spawn != Vector3.ZERO:
		return section.officer_spawn
	return section.global_position


func _nearest_threat() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for section in raid.sections:
		for enemy in section.enemies:
			if not is_instance_valid(enemy) or not enemy.is_alive():
				continue
			var d: float = enemy.global_position.distance_to(player.global_position)
			var engaged: bool = section.state == section.State.FIGHTING
			if (engaged or d < 9.0) and d < best_d:
				best = enemy
				best_d = d
	return best


func _fight(enemy: Node3D) -> void:
	if player.lock_target != enemy:
		player._set_lock_target(enemy)
	var to_enemy := enemy.global_position - player.global_position
	to_enemy.y = 0.0
	var distance := to_enemy.length()

	var danger := _incoming(enemy)
	if danger != Vector3.ZERO and _dodge_cooldown <= 0.0 and player.stamina >= player.dodge_cost:
		_move(danger)
		_tap("dodge")
		_dodge_cooldown = 0.7
		return

	# Winded: step back out of reach until stamina returns, rather than trading blows.
	if player.stamina < player.attack_cost * 2.0 and distance < 3.5:
		_move(-to_enemy.normalized())
		return
	if distance > ATTACK_RANGE:
		_walk_to(enemy.global_position)
		return
	_move(Vector3.ZERO)
	if _attack_cooldown <= 0.0 and player.stamina > player.attack_cost:
		_tap("attack")
		_attack_cooldown = 0.18


## A sideways escape direction if some enemy's attack is about to land on the bot.
func _incoming(_target: Node3D) -> Vector3:
	for section in raid.sections:
		for enemy in section.enemies:
			if not is_instance_valid(enemy) or not enemy.is_alive() or not enemy.is_busy():
				continue
			var offset: Vector3 = player.global_position - enemy.global_position
			offset.y = 0.0
			var threatened := false
			var windup: float = enemy._action.get("windup", 0.0)
			if enemy.telegraph.visible and offset.length() < 4.5 and enemy._state_time > windup * 0.78:
				# Wide sweeps are escaped by backing out, narrow thrusts by stepping aside.
				if enemy._action.get("width", 1.4) >= 3.0:
					return offset.normalized()
				threatened = true
			elif enemy.has_node("Body/AimLine") and enemy.aim_line.visible and enemy._state_time > enemy.aim_time * 0.8:
				var forward: Vector3 = -enemy.body.global_basis.z
				threatened = offset.dot(forward) > 0.0 and (offset - forward * offset.dot(forward)).length() < 1.0
			elif enemy.has_node("Body/ChargeLane") and enemy.lane.visible and enemy._state_time > enemy.charge_telegraph * 0.7:
				var forward: Vector3 = -enemy.body.global_basis.z
				threatened = offset.dot(forward) > 0.0 and (offset - forward * offset.dot(forward)).length() < 1.4
			if threatened:
				return offset.normalized().cross(Vector3.UP)
	return Vector3.ZERO


func _walk_to(goal: Vector3) -> void:
	# A fresh path every frame starts where the player stands, so the next point is always ahead.
	var path := NavigationServer3D.map_get_path(map, player.global_position, goal, true)
	var target := goal
	for i in range(1, path.size()):
		if Vector2(path[i].x - player.global_position.x, path[i].z - player.global_position.z).length() > 0.6:
			target = path[i]
			break
	var dir := target - player.global_position
	dir.y = 0.0
	_move(dir.normalized() if dir.length() > 0.15 else Vector3.ZERO)
	if OS.get_environment("BOT_PATH") != "" and time > 90.0 and int(time * 60) % 60 == 0:
		print("  path from %s: %s  target %s  closest-on-mesh %s" % [_v(player.global_position), Array(path).map(_v), _v(target), _v(NavigationServer3D.map_get_closest_point(map, player.global_position))])
		for i in player.get_slide_collision_count():
			var c := player.get_slide_collision(i)
			var who: Object = c.get_collider()
			print("    touching %s (%s) at %s normal %s vel %s" % [who, who.get_parent().name if who is Node else "", _v(c.get_position()), c.get_normal().snapped(Vector3.ONE * 0.01), player.velocity.snapped(Vector3.ONE * 0.01)])


# --- Input ---------------------------------------------------------------------

## Holds the move keys that walk the player along a world direction (undoing the camera's 45°).
func _move(world_dir: Vector3) -> void:
	var v := Vector2.ZERO
	if world_dir.length() > 0.01:
		var d := world_dir.rotated(Vector3.UP, -PI / 4.0)
		v = Vector2(d.x, d.z).normalized()
	_axis("move_left", "move_right", v.x)
	_axis("move_up", "move_down", v.y)


func _axis(negative: String, positive: String, value: float) -> void:
	Input.action_release(negative)
	Input.action_release(positive)
	if value > 0.05:
		Input.action_press(positive, value)
	elif value < -0.05:
		Input.action_press(negative, -value)


## A key press: down this frame, up the next (a press made now registers on the next frame).
func _tap(action: String) -> void:
	if action in _resting or action in _taps:
		return
	Input.action_press(action)
	_taps.append(action)


func _release_taps() -> void:
	_resting = _taps.duplicate()
	for action in _taps:
		Input.action_release(action)
	_taps.clear()


## Picks the first offered Advantage when the quiet-room screen is up.
func _answer_choice_screen() -> void:
	if not paused:
		return
	for node in raid.get_children():
		if node is CanvasLayer and node.has_method("open"):
			var buttons := node.find_children("*", "Button", true, false)
			if not buttons.is_empty():
				buttons[0].emit_signal("pressed")
				return


## Which enemy most likely dealt the damage just taken (the nearest one mid-attack, else the nearest).
func _blame() -> String:
	var best := ""
	var best_d := INF
	for section in raid.sections:
		for enemy in section.enemies:
			if not is_instance_valid(enemy) or not enemy.is_alive():
				continue
			var d: float = enemy.global_position.distance_to(player.global_position) - (10.0 if enemy.is_busy() else 0.0)
			if d < best_d:
				best_d = d
				best = enemy.scene_file_path.get_file().get_basename()
	return best if best != "" else "?"


func _alive_near(radius: float) -> int:
	var count := 0
	for section in raid.sections:
		for enemy in section.enemies:
			if is_instance_valid(enemy) and enemy.is_alive() and enemy.global_position.distance_to(player.global_position) < radius:
				count += 1
	return count


func _v(at: Vector3) -> String:
	return "(%.1f, %.1f)" % [at.x, at.z]


# --- Reporting -----------------------------------------------------------------

func _row(r: Dictionary) -> String:
	var extra := ""
	if r.sturdy != "":
		extra = "  | invulnerable replay: %s %s" % [r.sturdy, r.sturdy_note]
	return "%-12s seed %-4d %-8s %5.0fs  dmg taken %4.0f  kills %2d  adv %d  %s%s
      damage by %s  %s" % [
		r.district, r.seed, r.outcome, r.time, r.damage, r.kills, r.advantages, r.note, extra, r.damage_by, r.death]


func _report(ms: int) -> void:
	var won := results.filter(func(r: Dictionary) -> bool: return r.outcome == "won").size()
	var died := results.filter(func(r: Dictionary) -> bool: return r.outcome == "died")
	var broken := results.filter(func(r: Dictionary) -> bool:
		return r.outcome in ["stuck", "timeout"] or r.sturdy in ["stuck", "timeout"])
	var times := results.filter(func(r: Dictionary) -> bool: return r.outcome == "won").map(func(r: Dictionary) -> float: return r.time)
	var damage := results.map(func(r: Dictionary) -> float: return r.damage)
	print("")
	print("BOT SUMMARY: %d raids  ·  won %d  ·  died %d  ·  stuck/timeout %d  ·  %.0f s real time" % [results.size(), won, died.size(), broken.size(), ms / 1000.0])
	if not times.is_empty():
		print("  raid length (won): min %.0f s, avg %.0f s, max %.0f s" % [times.min(), times.reduce(func(a, b): return a + b) / times.size(), times.max()])
	print("  damage taken per raid: avg %.0f, max %.0f (Brenner has 100 health)" % [damage.reduce(func(a, b): return a + b) / damage.size(), damage.max()])
	for r in died:
		print("  died: %s seed %d (%s); invulnerable replay %s" % [r.district, r.seed, r.death, r.sturdy])
	for r in broken:
		print("  BROKEN: %s" % _row(r))
