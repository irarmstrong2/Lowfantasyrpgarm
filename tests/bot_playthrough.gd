extends SceneTree
## A bot that plays whole raids through the real input actions (move, attack, dodge, block,
## interact), to find soft-locks, stuck spots and unwinnable layouts across many seeds, and to
## measure how hard raids are at each difficulty.
## The one shortcut: with no mouse in headless runs, it aims by locking on to its target.
## It reads blows like an attentive player: it turns to face a swing, charge or bolt coming at
## it and raises the shield timed for a parry, with a human-sized timing error (so some are only
## blocks). It misses some blows altogether, rolls clear when caught mid-swing, and doesn't start
## a swing it couldn't finish before a blow it has seen lands. It binds wounds when nobody is
## close: below half health, or between fights once a whole dressing's worth is missing.
##
## Each seed is played at normal damage first. If the bot dies, the same seed is replayed with
## the player invulnerable: a pure check that the raid can be finished at all (no soft-locks).
## Brenner goes in as a new campaign's level 1 crew member at the chosen difficulty: its damage
## taken, enemy wind-ups and (Veteran) extra enemies, and the campaign's dressings.
##
## Run (fixed fps makes game time run as fast as the CPU allows):
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot_playthrough.gd -- --seeds=10
## Options: --seeds=N (per district), --first=S (first seed), --districts=quays,saltmarket,
## --difficulty=sergeant (or several: recruit,sergeant,veteran), --scale=X (damage taken, on top
## of the difficulty's; 0 plays invulnerable only), --objective=pens (the pens job instead of the
## stores: break the three locks, then hold the sheds until the prisoners are through; or
## cold_cellar, the Shambles' one lock)
## A grenadier's pot is read like a blow: the bot steps out of its ring, or rolls out as it lands.
## Traces: BOT_DEBUG=1 (every 2 s), BOT_GUARD=1 (each shield press, roll and hit, with what the bot
## made of the attacks around it), BOT_FRAMES=T (every frame a seen blow is near, for 40 s from
## game time T), BOT_STUCK=1 (the navmesh as each raid starts, and moments without progress).

const TIME_LIMIT := 420.0  # game seconds per raid
const STUCK_TIME := 6.0
const ATTACK_RANGE := 2.0
## How well the bot reads a blow, judged once per blow as it starts: it doesn't see MISS_CHANCE
## of them; for the rest it presses block LEAD_MIN to LEAD_MAX seconds before impact (uniformly).
## Inside the player's parry_window (0.15 s) that parries; earlier, it only blocks. So it parries
## about half the blows it sees, and blocks the rest.
const MISS_CHANCE := 0.2
const LEAD_MIN := 0.02
const LEAD_MAX := 0.3
## The shield stays up this long past the expected impact, in case the blow comes late.
const GUARD_HOLD := 0.2
## A blow this close turns the bot to face whoever is throwing it.
const FACE_TIME := 0.4
## Rolls are pressed no earlier than this before impact: the i-frames last 0.24 s.
const ROLL_LEAD := 0.18

var results: Array[Dictionary] = []
var raid_state: Node
var campaign: Node
## The objective section's job for every raid ("" leaves the raid's own: the stores).
var objective: StringName = &""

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
var blocks := 0
var parries := 0
## The bot's own dice (how it reads blows), apart from the game's random numbers.
var _rng := RandomNumberGenerator.new()
## Enemy instance id -> the bot's read of its current attack: {t, miss, lead}.
var _judged := {}
## The soonest blow the bot has seen coming, this frame: {enemy, in, lead, wide}; empty if none.
var _blow := {}
var _guard_from: Node3D = null
var _guard_until := 0.0
var _shield_landed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	raid_state = root.get_node("Raid")
	campaign = root.get_node("Campaign")
	var options := {"seeds": "6", "first": "1", "districts": "quays,saltmarket,tanners_row", "scale": "1.0",
		"difficulty": "sergeant", "objective": ""}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			options[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	objective = StringName(options.objective)
	var difficulties: Array[StringName] = []
	for name in options.difficulty.split(","):
		if not campaign.DIFFICULTIES.has(StringName(name)):
			printerr("Unknown difficulty '%s' (one of %s)" % [name, campaign.DIFFICULTIES.keys()])
			quit(1)
			return
		difficulties.append(StringName(name))
	var scale := float(options.scale)
	var started := Time.get_ticks_msec()
	for district in options.districts.split(","):
		for i in int(options.seeds):
			var seed := int(options.first) + i
			for difficulty in difficulties:
				var result := await _play(StringName(district), seed, scale, difficulty)
				if result.outcome == "died" and scale > 0.0:
					var sturdy := await _play(StringName(district), seed, 0.0, difficulty)
					result.sturdy = sturdy.outcome
					result.sturdy_note = "%s %.0fs kills %d %s" % [sturdy.note, sturdy.time, sturdy.kills, sturdy.death]
				results.append(result)
				print(_row(result))
	_report(Time.get_ticks_msec() - started)
	quit()


# --- One raid ------------------------------------------------------------------

func _play(district: StringName, seed: int, damage_scale: float, difficulty: StringName) -> Dictionary:
	raid_state.advantages.clear()
	campaign.difficulty = difficulty
	# Seed everything that uses the global RNG (spawn jitter, coin, barks) so runs repeat exactly.
	# The same seeds at every difficulty, so a seed's runs differ only by the difficulty.
	seed(hash([district, seed, damage_scale]))
	_rng.seed = hash([district, seed, "bot"])
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = seed
	raid.objective = objective
	outcome = ""
	raid.finished.connect(func(won: bool) -> void: outcome = "won" if won else "died")
	root.add_child(raid)
	current_scene = raid
	player = raid.player
	# What a campaign raid hands Brenner at level 1, with damage_scale on top.
	player.apply_loadout(campaign.crew_bonus("brenner"))
	player.damage_taken_mult *= damage_scale
	player.set_dressings(campaign.dressings_for_raid())
	_add_extra_enemies(district, seed)
	map = raid.region.get_navigation_map()
	time = 0.0
	raw_damage = 0.0
	kills = 0
	damage_by = {}
	death_note = ""
	log_lines.clear()
	_attack_cooldown = 0.0
	_dodge_cooldown = 0.0
	blocks = 0
	parries = 0
	_judged.clear()
	_blow = {}
	_guard_from = null
	_guard_until = 0.0
	_shield_landed = false
	player.blocked.connect(func(parried: bool) -> void:
		_shield_landed = true
		if parried:
			parries += 1
		else:
			blocks += 1)
	_health_seen = player.health
	player.health_changed.connect(func(current: float, _max: float) -> void:
		if current < _health_seen:
			var amount := (_health_seen - current) / damage_scale
			raw_damage += amount
			var source := _blame()
			damage_by[source] = damage_by.get(source, 0.0) + amount
			if OS.get_environment("BOT_GUARD") != "":
				print("  t=%.2f HIT %.0f from %s  state %d guard %s stamina %.0f lock %s  read %s" % [time, amount, source, player.state, player.is_guard_up(), player.stamina, player.lock_target.name if player.lock_target else "-", _reads_near()])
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
	if OS.get_environment("BOT_STUCK") != "":
		var far: Node3D = raid.sections[-1]
		var check := NavigationServer3D.map_get_path(map, player.global_position, far.global_position, true)
		print("  nav: %d polygons, %d regions on the map, floor at the start is this raid's: %s, path to the last section %d points" % [
			raid.region.navigation_mesh.get_polygon_count(), NavigationServer3D.map_get_regions(map).size(),
			NavigationServer3D.map_get_closest_point_owner(map, player.global_position) == raid.region.get_rid(), check.size()])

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
	for action in ["attack", "dodge", "interact", "block"]:
		Input.action_release(action)
	var result := {"district": district, "seed": seed, "difficulty": difficulty, "outcome": outcome,
		"time": time, "damage": raw_damage, "kills": kills, "advantages": raid_state.advantages.size(),
		"sections": raid.sections.size(), "note": note, "sturdy": "", "sturdy_note": "",
		"scale": damage_scale, "damage_by": damage_by.duplicate(), "death": death_note,
		"blocks": blocks, "parries": parries, "dressings": player.dressings,
		"pens": raid.pens_job != null, "freed": raid.pens_job != null and raid.pens_job.freed,
		"died_holding": outcome == "died" and raid.pens_job != null and raid.pens_job.holding and not raid.pens_job.freed}
	paused = false
	raid.queue_free()
	current_scene = null
	await physics_frame
	await physics_frame
	return result


## The difficulty's extra enemies per ambush (Veteran), as RaidGenerator.generate() lays them out
## with Campaign.raid_options(). Nobody has entered a section yet, so nothing has spawned.
## (A no-op once the raid scene passes those options itself.)
func _add_extra_enemies(district: StringName, seed: int) -> void:
	var layout := RaidGenerator.generate(seed, district, campaign.raid_options())
	var by_pos := {}
	for section in raid.sections:
		by_pos[_cell_of(section)] = section
	for cell: Dictionary in layout.cells:
		by_pos[cell.pos].enemy_ids.assign(cell.enemies)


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

	# Bind wounds when nobody is close enough to interrupt: below half health, or between fights
	# once a whole dressing's worth is missing (topping up before the next ambush).
	var between_fights: bool = not raid.sections.any(func(s: Node3D) -> bool: return s.state == s.State.FIGHTING)
	var hurt: bool = player.health < 50.0 or (between_fights and player.health <= player.max_health - player.bind_heal)
	# A grenadier in range would land a pot on a man standing still to bind.
	if player.dressings > 0 and hurt and _alive_near(6.0) == 0 and _grenadiers_near(11.0) == 0 and player.state == player.State.FREE:
		_move(Vector3.ZERO)
		_tap("bind")
		return ""
	if player.state == player.State.BIND:
		return ""
	# The invulnerable replay only checks the raid can be finished: nothing to dodge or block,
	# and a bot that rolls from every blow can trade rolls with a shock trooper forever.
	var sturdy: bool = player.damage_taken_mult <= 0.0
	if not sturdy and _dodge_fire():
		_last_progress_time = time  # getting out of a fire isn't being stuck
		_last_progress_pos = player.global_position
		return ""

	_blow = {} if sturdy else _next_blow()
	# BOT_FRAMES=T traces each frame a seen blow is near, for 40 s from game time T.
	var frames_from := float(OS.get_environment("BOT_FRAMES")) if OS.get_environment("BOT_FRAMES") != "" else INF
	if time >= frames_from and time < frames_from + 40.0 and not _blow.is_empty() and _blow.in < 0.6:
		print("    f t=%.3f state %d st %.2f queued %s blow %s %s in %.3f lead %.2f commit %.2f guard %s" % [time, player.state, player._state_time, player._attack_queued, _blow.enemy.name, _blow.enemy._action_name, _blow.in, _blow.lead, _swing_commitment(), player.is_guard_up()])
	if _defend():
		_last_progress_time = time  # waiting out a blow isn't being stuck
		_last_progress_pos = player.global_position
		return ""

	var enemy := _nearest_threat()
	if enemy:
		_goal_label = "fighting %s" % enemy.name
		if OS.get_environment("BOT_DEBUG") != "" and int(time * 60) % 120 == 0:
			print("  t=%.0f fighting %s at %s alive %s player %s | enemy state %d %s t%.1f | bot state %d stamina %.0f blow %s | time scale %.2f, bot in state for %.2f s (roll %.2f s), processing %s" % [time, enemy.name, _v(enemy.global_position), enemy.is_alive(), _v(player.global_position),
				enemy.state, enemy._action_name, enemy._state_time, player.state, player.stamina, _blow.get("in", -1.0), Engine.time_scale,
				player._state_time, player.dodge_time, player.is_physics_processing()])
		_fight(enemy)
		_last_progress_time = time  # fights don't count as being stuck
		_last_progress_pos = player.global_position
		return ""

	var goal := _next_goal()
	if goal.is_empty():
		_move(Vector3.ZERO)
		return ""
	_goal_label = goal.label
	# Holding the sheds: standing guard isn't being stuck.
	if goal.get("hold", false):
		_last_progress_time = time
		_last_progress_pos = player.global_position
		if player.global_position.distance_to(goal.at) < 2.5:
			_move(Vector3.ZERO)
			return ""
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
	elif OS.get_environment("BOT_STUCK") != "" and time - _last_progress_time > 2.0 and int(time * 60) % 30 == 0:
		var path := NavigationServer3D.map_get_path(map, player.global_position, goal.at, true)
		print("  t=%.1f no progress: at %s goal %s state %d vel %s path %s | map: %d regions, %d agents, iteration %d, floor here is this raid's %s" % [
			time, _v(player.global_position), _v(goal.at), player.state, Vector2(player.velocity.x, player.velocity.z).snapped(Vector2.ONE * 0.01),
			Array(path).slice(0, 4).map(_v), NavigationServer3D.map_get_regions(map).size(), NavigationServer3D.map_get_agents(map).size(),
			NavigationServer3D.map_get_iteration_id(map), NavigationServer3D.map_get_closest_point_owner(map, player.global_position) == raid.region.get_rid()])
	return ""


func _next_goal() -> Dictionary:
	while not _plan.is_empty():
		var section: Node3D = _plan[0]
		match section.kind:
			"objective":
				if raid.pens_job:
					var job: Node = raid.pens_job
					if section.state == section.State.DORMANT:
						return {"at": _section_point(section), "label": "entering the pens"}
					for pen: Node3D in job.pens:
						if not pen.open:
							return {"at": pen.lock_position(), "interact": pen._lock, "label": "breaking a lock"}
					if not job.freed:
						return {"at": section.global_position, "label": "holding the sheds", "hold": true}
				else:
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
	# Faces a blow that's nearly here; otherwise the enemy it's fighting.
	var face: Node3D = _blow.enemy if not _blow.is_empty() and _blow.in < FACE_TIME else enemy
	if player.lock_target != face:
		player._set_lock_target(face)
	var to_enemy := enemy.global_position - player.global_position
	to_enemy.y = 0.0
	var distance := to_enemy.length()

	# Winded: step back out of reach until stamina returns, rather than trading blows.
	if player.stamina < player.attack_cost * 2.0 and distance < 3.5:
		_move(-to_enemy.normalized())
		return
	if distance > ATTACK_RANGE:
		_walk_to(enemy.global_position)
		return
	_move(Vector3.ZERO)
	# Only a swing it can finish (and so have the shield back) before a blow it has seen lands.
	var safe: bool = _blow.get("in", INF) > _swing_commitment() + 0.05
	if safe and player.lock_target == enemy and _attack_cooldown <= 0.0 and player.stamina > player.attack_cost:
		_tap("attack")
		_attack_cooldown = 0.18


## Seconds a click now would tie the bot up in swings: a fresh swing, or the rest of this one and
## the next in the combo. INF when a click would do nothing.
func _swing_commitment() -> float:
	if player.state == player.State.FREE:
		return _swing_length(player.COMBO[0])
	if player.state != player.State.ATTACK:
		return INF
	var swing: Dictionary = player._swing
	var next: int = swing.get("next", -1)
	if next < 0:
		return INF
	var hit_ends: float = swing.windup + swing.active
	return maxf(hit_ends - player._state_time, 0.0) + _swing_length(player.COMBO[next])


func _swing_length(swing: Dictionary) -> float:
	return swing.windup + swing.active + swing.recovery


## Raises the shield into the next blow it has seen coming, pressed `lead` seconds before impact
## (a parry inside the parry window, a block before it), and lowers it once the blow has landed.
## Caught mid-swing, it rolls clear instead. Returns true while it's busy defending.
func _defend() -> bool:
	if Input.is_action_pressed("block"):
		var next_in: float = _blow.get("in", INF)
		var resolved := _shield_landed or time >= _guard_until
		# A fresh press couldn't parry a blow this close (the parry hasn't re-armed): keep blocking.
		var keep: bool = not resolved or (next_in < 0.12 and player._parry_rearm_left > 0.0)
		if not keep or player.state != player.State.FREE:
			Input.action_release("block")
			_resting.append("block")
			return false
		var facing: Node3D = _blow.enemy if not _blow.is_empty() else _guard_from
		if is_instance_valid(facing) and player.lock_target != facing:
			player._set_lock_target(facing)
		_move(Vector3.ZERO)
		return true

	if _blow.is_empty() or _blow.in > _blow.lead:
		return false
	if player.state == player.State.FREE and player.stamina > 0.0 and not "block" in _resting:
		if player.lock_target != _blow.enemy:
			player._set_lock_target(_blow.enemy)
		Input.action_press("block")
		_guard_from = _blow.enemy
		_guard_until = time + _blow.in + GUARD_HOLD
		_shield_landed = false
		_move(Vector3.ZERO)
		if OS.get_environment("BOT_GUARD") != "":
			print("  t=%.2f shield up for %s %s, due in %.2f s" % [time, _blow.enemy.name, _blow.enemy._action_name, _blow.in])
		return true
	if _blow.in <= ROLL_LEAD and _can_roll():
		if OS.get_environment("BOT_GUARD") != "":
			print("  t=%.2f roll from %s %s, due in %.2f s" % [time, _blow.enemy.name, _blow.enemy._action_name, _blow.in])
		# Wide sweeps are escaped by backing out, everything else by stepping aside.
		var away: Vector3 = player.global_position - _blow.enemy.global_position
		away.y = 0.0
		_move(away.normalized() if _blow.wide else away.normalized().cross(Vector3.UP))
		_tap("dodge")
		_dodge_cooldown = 0.5
		return true
	return false


## A grenadier's pot coming down on the bot (its ring on the ground), or burning ground under it:
## it stops swinging, steps out of the ring (away from every ring it's in), and rolls out when a
## pot is about to land. Like blows, each pot is judged once as it appears, and MISS_CHANCE of
## them go unseen. True while it's getting clear.
func _dodge_fire() -> bool:
	var radius: float = load("res://scripts/items/fire_pot.gd").RADIUS
	var away := Vector3.ZERO
	var landing_in := INF
	for pot: Node in _pots_seen():
		var off: Vector3 = player.global_position - pot.global_position
		off.y = 0.0
		var coming: bool = not pot.landed
		# A ring coming down: clear it with a margin. Burning ground: just get out.
		if off.length() > radius + (0.6 if coming else 0.1):
			continue
		if off.length() < 0.1:
			off = (player.global_position - _nearest_enemy_position()).cross(Vector3.UP)
			off.y = 0.0
		away += off.normalized() * (2.0 if coming else 1.0)
		if coming:
			landing_in = minf(landing_in, pot.lands_in - pot.shown)
	if away.length() < 0.01:
		return false
	if OS.get_environment("BOT_GUARD") != "" and int(time * 60) % 6 == 0:
		print("  t=%.2f fire: lands in %.2f, state %d" % [time, landing_in, player.state])
	# The shield is no use against fire, and it slows the walk out.
	if Input.is_action_pressed("block"):
		Input.action_release("block")
		_resting.append("block")
	if landing_in <= ROLL_LEAD + 0.05 and _can_roll():
		_move(away.normalized())
		_tap("dodge")
		_dodge_cooldown = 0.5
		return true
	if player.state == player.State.FREE:
		_move(away.normalized())
		return true
	# Mid-swing in a ring: don't chain the next blow; get out once the swing is done.
	return player.state == player.State.ATTACK


## The grenadiers' pots the bot has seen: coming down (it misses some rings, as it misses some
## blows), or burning (nobody misses standing in a fire).
func _pots_seen() -> Array:
	var seen := []
	var holder: Node = raid.get_node_or_null("Enemies")
	if holder == null:
		return seen
	for pot: Node in holder.get_children():
		if not pot.has_method("burning") or pot.cancelled or (pot.landed and not pot.burning()):
			continue
		var id := pot.get_instance_id()
		if not _judged.has(id):
			_judged[id] = {"miss": _rng.randf() < MISS_CHANCE, "t": 0.0}
		if pot.landed or not _judged[id].miss:
			seen.append(pot)
	return seen


## True when `point` is on ground the bot has seen burning (or about to).
func _in_fire(point: Vector3) -> bool:
	var radius: float = load("res://scripts/items/fire_pot.gd").RADIUS
	for pot: Node in _pots_seen():
		if Vector2(point.x - pot.global_position.x, point.z - pot.global_position.z).length() <= radius + 0.2:
			return true
	return false


func _nearest_enemy_position() -> Vector3:
	var enemy := _nearest_threat()
	return enemy.global_position if enemy else player.global_position + Vector3.FORWARD


## Whether a dodge press now would roll: when free, or once a swing's hit is done (a roll cuts
## its recovery short).
func _can_roll() -> bool:
	if _dodge_cooldown > 0.0 or player.stamina < player.dodge_cost:
		return false
	if player.state == player.State.FREE:
		return true
	return player.state == player.State.ATTACK and player._state_time >= player._swing.windup + player._swing.active


## The soonest blow coming at the bot that it has seen: {enemy, in (seconds to impact), lead (when
## it will press block), wide}. Empty if none.
func _next_blow() -> Dictionary:
	var best := {}
	for section in raid.sections:
		for enemy in section.enemies:
			if not is_instance_valid(enemy) or not enemy.is_alive() or not enemy.is_busy():
				continue
			var read := _judge(enemy)
			var eta := _impact_in(enemy)
			if eta == INF or read.miss or (not best.is_empty() and eta >= best.in):
				continue
			best = {"enemy": enemy, "in": eta, "lead": read.lead, "wide": enemy._action.get("width", 0.0) >= 3.0}
	return best


## The bot's read of an enemy's current attack, rolled once per attack as it starts (watched every
## frame the enemy is busy, so a restarted clock means a new attack).
func _judge(enemy: Node3D) -> Dictionary:
	var id := enemy.get_instance_id()
	var read: Dictionary = _judged.get(id, {})
	if read.is_empty() or enemy._state_time < read.t:
		read = {"miss": _rng.randf() < MISS_CHANCE, "lead": _rng.randf_range(LEAD_MIN, LEAD_MAX)}
		_judged[id] = read
	read.t = enemy._state_time
	return read


## Seconds until the enemy's current attack lands on the bot if it stays where it is; INF if it
## won't reach. Swings land at the end of the wind-up (plus a lunge's travel), bolts after the aim
## and the flight, charges after the tell and the run-up.
func _impact_in(enemy: Node3D) -> float:
	var offset: Vector3 = player.global_position - enemy.global_position
	offset.y = 0.0
	var forward: Vector3 = -enemy.body.global_basis.z
	var along := offset.dot(forward)
	var across := (offset - forward * along).length()
	var t: float = enemy._state_time
	if not enemy._action.is_empty():
		var swing: Dictionary = enemy._action
		if enemy._hit_landed or t >= swing.windup + swing.strike:
			return INF
		if t < swing.windup * 0.7:
			along = offset.length()  # still turning to follow the bot
		elif along < 0.0 or across > swing.width * 0.5 + 0.4:
			return INF
		# The hitbox reaches 0.35 m + reach in front of him, and the bot is 0.4 m wide.
		var gap := maxf(along - (0.75 + swing.reach), 0.0)
		if gap > swing.lunge * swing.strike:
			return INF
		return maxf(swing.windup - t, 0.0) + (gap / swing.lunge if gap > 0.0 else 0.0)
	if enemy.has_node("Body/AimLine"):
		if t < enemy.aim_time * enemy.aim_lock:
			along = offset.length()  # the aim still follows the bot
		elif along < 0.0 or across > 0.9:
			return INF
		var eta: float = enemy.aim_time + maxf(along - 0.8, 0.0) / enemy.bolt_speed - t
		return eta if eta > -0.05 else INF
	if enemy.has_node("Body/ChargeLane"):
		if enemy._hit_landed:
			return INF
		if not enemy._charging and t < enemy.charge_telegraph * 0.7:
			along = offset.length()  # still turning to follow the bot
		elif along < 0.0 or across > 1.3:
			return INF
		# Contact once his shoulder (1.5 m ahead of him) meets the bot.
		var gap := maxf(along - 1.9, 0.0)
		var run_left: float = enemy.charge_distance - (enemy._travelled if enemy._charging else 0.0)
		if gap > run_left:
			return INF
		var tell_left: float = 0.0 if enemy._charging else maxf(enemy.charge_telegraph - t, 0.0)
		return tell_left + gap / enemy.charge_speed
	return INF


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
	# Burning ground ahead: wait for it to go out rather than walk into it.
	if dir.length() > 0.15 and player.damage_taken_mult > 0.0 and _in_fire(player.global_position + dir.normalized() * 0.8) and not _in_fire(player.global_position):
		dir = Vector3.ZERO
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


## Which enemy most likely dealt the damage just taken (the nearest one mid-attack, else the
## nearest); a grenadier's pot that hurt the bot this frame is "fire".
func _blame() -> String:
	var holder: Node = raid.get_node_or_null("Enemies")
	if holder:
		for pot: Node in holder.get_children():
			if pot.has_method("burning") and pot.hurt_frame == Engine.get_physics_frames():
				return "fire"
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


## BOT_GUARD trace: what the bot made of each busy enemy within 8 m.
func _reads_near() -> String:
	var parts: Array[String] = []
	for section in raid.sections:
		for enemy in section.enemies:
			if is_instance_valid(enemy) and enemy.is_alive() and enemy.is_busy() and enemy.global_position.distance_to(player.global_position) < 8.0:
				var read: Dictionary = _judged.get(enemy.get_instance_id(), {})
				parts.append("%s %s t%.2f eta %.2f%s d%.1f" % [enemy.name, enemy._action_name, enemy._state_time, _impact_in(enemy), " MISSED" if read.get("miss", false) else "", enemy.global_position.distance_to(player.global_position)])
	return "; ".join(parts)


func _grenadiers_near(radius: float) -> int:
	var count := 0
	for section in raid.sections:
		for enemy in section.enemies:
			if is_instance_valid(enemy) and enemy.is_alive() and enemy.has_method("winding_up") \
					and enemy.global_position.distance_to(player.global_position) < radius:
				count += 1
	return count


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
	return "%-12s seed %-4d %-9s %-8s %5.0fs  dmg taken %4.0f  kills %2d  adv %d  blocked %d  parried %d  dressings left %d  %s%s
      damage by %s  %s" % [
		r.district, r.seed, r.difficulty, r.outcome, r.time, r.damage, r.kills, r.advantages, r.blocks, r.parries, r.dressings, r.note, extra, r.damage_by, r.death]


func _report(ms: int) -> void:
	var broken := results.filter(func(r: Dictionary) -> bool:
		return r.outcome in ["stuck", "timeout"] or r.sturdy in ["stuck", "timeout"])
	print("")
	print("BOT SUMMARY: %d raids  ·  stuck/timeout %d  ·  %.0f s real time" % [results.size(), broken.size(), ms / 1000.0])
	var difficulties: Array = []
	for r in results:
		if r.difficulty not in difficulties:
			difficulties.append(r.difficulty)
	for difficulty in difficulties:
		var mine := results.filter(func(r: Dictionary) -> bool: return r.difficulty == difficulty)
		var won := mine.filter(func(r: Dictionary) -> bool: return r.outcome == "won")
		var died := mine.filter(func(r: Dictionary) -> bool: return r.outcome == "died")
		var damage := mine.map(func(r: Dictionary) -> float: return r.damage)
		print("  %s: %d raids  ·  won %d (%.0f%%)  ·  died %d" % [difficulty, mine.size(), won.size(), 100.0 * won.size() / mine.size(), died.size()])
		if not won.is_empty():
			var times := won.map(func(r: Dictionary) -> float: return r.time)
			print("    raid length (won): min %.0f s, avg %.0f s, max %.0f s" % [times.min(), _sum(times) / times.size(), times.max()])
		print("    damage taken per raid: avg %.0f, max %.0f (Brenner has 100 health)" % [_sum(damage) / damage.size(), damage.max()])
		var by := {}
		for r in mine:
			for source: String in r.damage_by:
				by[source] = by.get(source, 0.0) + r.damage_by[source]
		var sources := by.keys()
		sources.sort_custom(func(a: String, b: String) -> bool: return by[a] > by[b])
		print("    of it, per raid: %s" % ", ".join(sources.map(func(s: String) -> String: return "%s %.0f" % [s, by[s] / mine.size()])))
		if not died.is_empty():
			print("    kills before dying: avg %.1f" % (_sum(died.map(func(r: Dictionary) -> float: return r.kills)) / died.size()))
		print("    blows taken on the shield: %d (parried %d)" % [
			_sum(mine.map(func(r: Dictionary) -> float: return r.blocks + r.parries)),
			_sum(mine.map(func(r: Dictionary) -> float: return r.parries))])
	var pens := results.filter(func(r: Dictionary) -> bool: return r.pens)
	if not pens.is_empty():
		print("  the pens: %d raids  ·  prisoners freed %d  ·  died during the hold %d" % [pens.size(),
			pens.filter(func(r: Dictionary) -> bool: return r.freed).size(),
			pens.filter(func(r: Dictionary) -> bool: return r.died_holding).size()])
	for r in results.filter(func(r: Dictionary) -> bool: return r.outcome == "died"):
		print("  died: %s seed %d %s (%s)%s; invulnerable replay %s" % [r.district, r.seed, r.difficulty, r.death,
			" during the hold" if r.died_holding else "", r.sturdy])
	for r in broken:
		print("  BROKEN: %s" % _row(r))


func _sum(values: Array) -> float:
	return values.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
