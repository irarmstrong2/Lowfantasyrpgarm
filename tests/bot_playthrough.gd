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
## With no shield (--crew=nell) it rolls and catches instead: a blow whose timing it reads inside
## the catch window it catches (pressed at that lead, like a parry); the rest it rolls clear of at
## ROLL_LEAD. Mid-roll it spends the second roll when a blow it has seen would land after the
## roll's i-frames, or to get clear of two men at once. It keeps a roll's stamina in hand.
##
## Each seed is played at normal damage first. If the bot dies, the same seed is replayed with
## the player invulnerable: a pure check that the raid can be finished at all (no soft-locks).
## The crew member (Brenner unless --crew says) goes in as a new campaign's level 1 crew member at
## the chosen difficulty: its damage taken, enemy wind-ups and (Veteran) extra enemies, and the
## campaign's dressings.
##
## Run (fixed fps makes game time run as fast as the CPU allows):
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot_playthrough.gd -- --seeds=10
## Options: --seeds=N (per district), --first=S (first seed), --districts=quays,saltmarket,
## --difficulty=sergeant (or several: recruit,sergeant,veteran), --scale=X (damage taken, on top
## of the difficulty's; 0 plays invulnerable only), --objective=pens (the pens job instead of the
## stores: break the three locks, then hold the sheds until the prisoners are through; or
## cold_cellar, the Shambles' one lock; or a rebellion job: gallows, collaborator, bread, armoury),
## --encounter=haldt (an officer's squad fight), --level=N (the crew member's level), --crew=nell (who goes: a CrewData id, Brenner by default)
## --gear=N (the tier of gear worn; by default the district's tier less one: the best found the
## part of the city before), --weeks=off (every raid in a quiet week; by default each raid falls in
## a week drawn from its seed, with that week's condition), --calls=off (no call-in; by default
## the whole crew is at home and the bot calls when hurt with men close, or with three on it),
## --grudge=on (the Tallow Men's grudge: two of their lads in one fight, Waterside and Low Town),
## --notice=N (the campaign's Notice: from 6, a heavier garrison and the Commission's hunter),
## --stage=N (a stage of the district's operation, 1-3: its job, and the rearguard or officer;
## 0, the default, plays the plain stores raid), --event=bell (a raid event: bell, patrol or
## prisoner; "?" from the seed; none by default), --moves=all (the crew member learns every move
## their skills unlock, and the bot uses them when they fit; --moves=<id>[,<id>] only those; "none",
## the default, the old moveset).
## Moves the bot uses, through the same inputs a player would (_use_moves and friends): after a
## parry or a catch, F (Shield bash, Turn the blade); attack held on a staggered man or a slow
## heavy one with his guard down (Overhand chop, Overhead, Bleeder); attack late in a roll with a
## man in reach (Roll cut, Slip, Lunge, Backstep jab); F at a crossbowman aiming from over 4 m
## (Thrown knife); F at a man guarding in the haft's reach (Hook the shield); right mouse held
## into a shock trooper's charge (Set the haft); attack with the shield up on a warden or a
## duellist (Guarded thrust); F at 3-6 m (Vitriol); F then attack (Powder, then cut). Each raid
## records each move's uses and hits.
## A grenadier's pot is read like a blow: the bot steps out of its ring, or rolls out as it lands.
## Burning ground and a Tallow lad's grease come before the fight: it finishes the swing under way,
## then walks out by the shortest way to clear ground. An enemy it hasn't got closer to for 3 s that
## no path reaches, it leaves for a while for the others. A route is held for a few seconds (two
## ways round a prop of near-equal length made it dither), and pressing a direction without moving
## gets a sidestep.
## Traces: BOT_DEBUG=1 (every 2 s), BOT_PATH=T (the path and what the player touches, each second
## from game time T), BOT_GUARD=1 (each shield press, roll and hit, with what the bot
## made of the attacks around it), BOT_FRAMES=T (every frame a seen blow is near, for 40 s from
## game time T), BOT_STUCK=1 (moments without progress).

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
## Without a shield, a roll from a swing goes this many degrees off the line to the swordsman:
## past his shoulder rather than away.
const FLANK_ANGLE := 50.0
## Further than this from the navmesh, the bot walks back onto it before following a path.
const OFF_MESH := 0.35
## A route is kept this long unless a fresh one is clearly shorter (ROUTE_GAIN of its length).
const ROUTE_HOLD := 3.0
const ROUTE_GAIN := 0.85
## Pressing a direction and moving less than this in UNSTICK_TIME seconds: it sidesteps.
const UNSTICK_MOVE := 0.3
const UNSTICK_TIME := 0.8
## An enemy it hasn't got closer to for this long, that no path reaches, it leaves for GIVE_UP s.
const NO_GAIN_TIME := 3.0
const GIVE_UP := 5.0

var results: Array[Dictionary] = []
var raid_state: Node
var campaign: Node
var items: Node
## The objective section's job for every raid ("" leaves the raid's own: the stores).
var objective: StringName = &""
## An officer's squad fight for every raid (--encounter=haldt: the Keep's last raid).
var options_encounter := ""
var bot_level := 1
## Who goes (a CrewData id).
var crew := "brenner"
## The tier of gear worn (-1: the district's tier less one), weeks with conditions, call-ins.
var gear_tier := -1
var bot_stage := 0
var bot_event := ""
var weeks := true
var calls_on := true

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
## Rolls started, and second rolls out of a first.
var rolls := 0
var chained := 0
## The raid's call-in (scripts/raid/crew_call.gd), and how often the bot used it.
var _call: Node = null
var calls := 0
## The Commission's hunter this raid: "", "met" or "killed".
var hunter := ""
## The route being walked, held for up to ROUTE_HOLD seconds, so two near-equal ways round an
## obstacle don't flip it back and forth every frame (the navmesh's paths aren't always shortest).
var _route := PackedVector3Array()
var _route_goal := Vector3.INF
var _route_since := 0.0
## Pressing a direction without getting anywhere: where it was when the check began, and a
## sidestep under way.
var _walk_from := Vector3.ZERO
var _walk_checked := 0.0
var _sidestep := Vector3.ZERO
var _sidestep_until := 0.0
var _sidesteps := 0
## The enemy it's fighting, the closest it has got to him, and when; enemies it gave up on
## (instance id -> until when).
var _target: Node3D = null
var _target_best := INF
var _target_gained := 0.0
var _given_up := {}
## The way out of burning ground or grease, and when it was worked out.
var _exit := Vector3.INF
var _exit_at := -INF
## --moves=all: every move learned. Per raid: move id -> [uses, hits], and the uses being watched
## for a hit ({id, until, foes: {enemy: health}}).
var learn_moves := false
var move_log := {}
var _watches: Array[Dictionary] = []
## Attack held down until then (a hold move); a lock held on someone until then (a throw, the
## haft); the shield raised for a Guarded thrust; Set the haft held until then, against whom;
## when Vitriol and the powder may next be used.
var _hold_until := -INF
var _aim_at: Node3D = null
var _aim_until := -INF
var _thrust_pending := false
var _haft_until := -INF
var _haft_from: Node3D = null
var _haft_was_set := false
var _vitriol_wait := 0.0
var _powder_wait := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	raid_state = root.get_node("Raid")
	campaign = root.get_node("Campaign")
	items = root.get_node("Items")
	var options := {"seeds": "6", "first": "1", "districts": "quays,saltmarket,tanners_row", "scale": "1.0",
		"difficulty": "sergeant", "objective": "", "crew": "brenner", "encounter": "", "level": "1",
		"gear": "-1", "weeks": "on", "calls": "on", "grudge": "off", "notice": "0", "stage": "0", "event": "", "moves": "none"}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			options[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	objective = StringName(options.objective)
	options_encounter = options.encounter
	bot_level = maxi(int(options.level), 1)
	crew = options.crew
	bot_stage = int(options.stage)
	bot_event = options.event
	gear_tier = int(options.gear)
	weeks = options.weeks != "off"
	calls_on = options.calls != "off"
	if CrewData.get_crew(crew).is_empty():
		printerr("Unknown crew member '%s' (one of %s)" % [crew, CrewData.CREW.keys()])
		quit(1)
		return
	# Brenner is always in; anyone else joins the bot's campaign first. With call-ins, the whole
	# crew is in, so somebody's at home to answer.
	campaign.add_crew(crew)
	if calls_on:
		for id: String in CrewData.CREW:
			campaign.add_crew(id)
	# --moves=all: every move node of their tree learned (the skill points aren't checked).
	# --moves=<id>[,<id>]: only those (a move node's id is its move id).
	learn_moves = options.moves != "none" and options.moves != ""
	var wanted: PackedStringArray = options.moves.split(",")
	if learn_moves:
		for branch: Dictionary in SkillData.branches(crew):
			for node: Dictionary in branch.nodes:
				if node.get("kind", "") == "move" and (options.moves == "all" or String(node.id) in wanted) \
						and not node.id in campaign.crew[crew].skills:
					campaign.crew[crew].skills.append(node.id)
	campaign.rng_seed = 1
	campaign.notice = int(options.notice)
	if options.grudge == "on":
		campaign.flags["tallow_grudge"] = true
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
	# The week it falls in, and so its condition (rain, fog, curfew, a feast day, or none).
	campaign.week = 2 + absi(hash([district, seed, "week"])) % 30 if weeks else 1
	# Gear: their own lines at the tier a player would bring here.
	var tier := gear_tier if gear_tier >= 0 else int(DistrictData.get_district(district).tier) - 1
	for id: String in campaign.crew:
		var start: Dictionary = CrewData.get_crew(id).get("start_gear", {})
		for slot: String in start:
			items.wearing(id)[slot] = ItemData.gear(start[slot], clampi(tier, 0, 3))
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = seed
	raid.objective = objective
	raid.encounter = options_encounter
	raid.stage = bot_stage
	# The named enemies' scenes play as in the campaign (RaidScenes); the bot waits them out.
	raid.story_scenes = true
	raid.event = bot_event
	outcome = ""
	raid.finished.connect(func(won: bool) -> void: outcome = "won" if won else "died")
	root.add_child(raid)
	current_scene = raid
	player = raid.player
	# What a campaign raid hands the crew member at level 1, with damage_scale on top.
	player.set_crew(crew)
	# --level=N: the crew member's level, as a player would have it by that part of the city.
	for id: String in campaign.crew:
		campaign.crew[id].level = bot_level
	# What raid.gd does for a campaign raid: loadout, traits, dread, the week, the call-in.
	var bonus: Dictionary = campaign.crew_bonus(crew)
	player.apply_loadout(bonus)
	raid.apply_traits(bonus)
	load("res://scripts/enemies/enemy_base.gd").dread = bonus.get("dread", false)
	raid._apply_condition()
	player.damage_taken_mult *= damage_scale
	player.set_dressings(campaign.dressings_for_raid(crew))
	_call = null
	calls = 0
	if calls_on:
		_call = load("res://scripts/raid/crew_call.gd").new()
		_call.player = player
		_call.helper = _call.pick(crew, campaign.crew)
		_call.left = int(bonus.get("call_ins", 1))
		raid.add_child(_call)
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
	rolls = 0
	chained = 0
	_route = PackedVector3Array()
	_route_goal = Vector3.INF
	_sidestep_until = 0.0
	_sidesteps = 0
	_walk_checked = 0.0
	_target = null
	_given_up.clear()
	_exit = Vector3.INF
	_exit_at = -INF
	move_log = {}
	_watches.clear()
	_hold_until = -INF
	_aim_at = null
	_aim_until = -INF
	_thrust_pending = false
	_haft_until = -INF
	_haft_from = null
	_haft_was_set = false
	_vitriol_wait = 0.0
	_powder_wait = 0.0
	player.move_used.connect(_on_move_used)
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
	hunter = "met" if raid.layout.cells.any(func(c: Dictionary) -> bool: return &"hunter" in c.enemies) else ""
	for section in raid.sections:
		section.enemy_defeated.connect(func(e: Node) -> void:
			kills += 1
			if e.get("hunter") == true:
				hunter = "killed")
	_plan = _visit_order()

	while not raid.nav_ready:
		await physics_frame
	await physics_frame
	var nudges: int = await _settle_navmesh()
	_last_progress_pos = player.global_position
	_last_progress_time = 0.0

	var note := ""
	while outcome == "":
		await physics_frame
		var delta := 1.0 / 60.0
		# A scene (an officer's entrance or fall) freezes the fight: hands off, and no time passes.
		var in_scene: bool = raid.scenes != null and raid.scenes.playing()
		if not paused and not in_scene:
			time += delta
		_release_taps()
		_answer_choice_screen()
		if paused:
			continue
		if in_scene:
			_move(Vector3.ZERO)
			_last_progress_time = time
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
	for action in ["attack", "dodge", "interact", "block", "shove"]:
		Input.action_release(action)
	_hold_until = -INF
	_haft_until = -INF
	var result := {"moves": move_log.duplicate(true),"district": district, "seed": seed, "difficulty": difficulty, "outcome": outcome,
		"time": time, "damage": raw_damage, "kills": kills, "coin": int(raid.coins_found), "condition": String(raid.condition), "calls": calls, "hunter": hunter, "advantages": raid_state.advantages.size(),
		"sections": raid.sections.size(), "note": note, "sturdy": "", "sturdy_note": "",
		"scale": damage_scale, "damage_by": damage_by.duplicate(), "death": death_note,
		"blocks": blocks, "parries": parries, "dressings": player.dressings, "crew": crew, "rolls": rolls, "chained": chained, "nudges": nudges,
		"pens": raid.pens_job != null, "freed": raid.pens_job != null and raid.pens_job.freed,
		"died_holding": outcome == "died" and raid.pens_job != null and raid.pens_job.holding and not raid.pens_job.freed,
		"rebel": String(raid.rebel_job._kind()) if raid.rebel_job else "", "rebel_done": raid.rebel_job != null and raid.rebel_job.complete,
		"saved": raid.rebel_job.saved().size() if raid.rebel_job and raid.rebel_job.has_method("saved") else 0,
		"hanged": raid.rebel_job.hanged().size() if raid.rebel_job and raid.rebel_job.has_method("hanged") else 0}
	paused = false
	raid.queue_free()
	current_scene = null
	await physics_frame
	await physics_frame
	return result


## Waits for the navigation map to take up the raid's freshly baked navmesh. Across back-to-back
## raids in one run it sometimes never does (the map stays empty: no paths, and the closest point
## is the origin), so after half a second the region is handed its navmesh again. Returns how
## many times that was needed; BOT_NAV=1 prints it.
func _settle_navmesh() -> int:
	var nudges := 0
	for attempt in 4:
		for i in 30:
			var near := NavigationServer3D.map_get_closest_point(map, player.global_position)
			if near.distance_to(player.global_position) < 2.0:
				if OS.get_environment("BOT_NAV") != "":
					print("  nav: ready after %d nudge(s), %d frames" % [nudges, attempt * 30 + i])
				return nudges
			await physics_frame
		nudges += 1
		NavigationServer3D.region_set_navigation_mesh(raid.region.get_rid(), raid.region.navigation_mesh)
	printerr("  nav: the map never took up the navmesh")
	return nudges


## The difficulty's extra enemies per ambush (Veteran), as RaidGenerator.generate() lays them out
## with Campaign.raid_options(). Nobody has entered a section yet, so nothing has spawned.
## (A no-op once the raid scene passes those options itself.)
## Main path in order, each side room visited right after the section it hangs off.
func _visit_order() -> Array:
	var by_pos := {}
	for section in raid.sections:
		by_pos[_cell_of(section)] = section
	var cells: Array = raid.layout.cells
	var order: Array = []
	for cell: Dictionary in cells:
		# Side rooms come after their room; a quiet street (DistrictMaps "whole") is no stop at all.
		if cell.kind in ["quiet", "cache", "street"]:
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
	_watch_moves()
	# A hold move's attack, let go once held long enough.
	if _hold_until > -INF and time >= _hold_until:
		Input.action_release("attack")
		_resting.append("attack")
		_hold_until = -INF

	# Bind wounds when nobody is close enough to interrupt: below half health, or between fights
	# once a whole dressing's worth is missing (topping up before the next ambush).
	var between_fights: bool = not raid.sections.any(func(s: Node3D) -> bool: return s.state == s.State.FIGHTING)
	var hurt: bool = player.health < player.max_health * 0.5 or (between_fights and player.health <= player.max_health - player.bind_heal)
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
	if learn_moves and not sturdy and _quick_moves():
		_last_progress_time = time
		_last_progress_pos = player.global_position
		return ""
	# BOT_FRAMES=T traces each frame a seen blow is near, for 40 s from game time T.
	var frames_from := float(OS.get_environment("BOT_FRAMES")) if OS.get_environment("BOT_FRAMES") != "" else INF
	if time >= frames_from and time < frames_from + 40.0 and not _blow.is_empty() and _blow.in < 0.6:
		print("    f t=%.3f state %d st %.2f queued %s blow %s %s in %.3f lead %.2f commit %.2f guard %s" % [time, player.state, player._state_time, player._attack_queued, _blow.enemy.name, _blow.enemy._action_name, _blow.in, _blow.lead, _swing_commitment(), player.is_guard_up()])
	if _defend():
		_last_progress_time = time  # waiting out a blow isn't being stuck
		_last_progress_pos = player.global_position
		return ""

	var enemy := _nearest_threat()
	if not sturdy and _call and not _call.used and _call.helper != "":
		var close := _alive_near(5.0)
		if (player.health < player.max_health * 0.4 and close >= 1) or close >= 3:
			if _call.call_in():
				calls += 1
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
		var on_mesh := NavigationServer3D.map_get_closest_point(map, player.global_position)
		return "stuck at %s while %s (%.2f m off the navmesh of %d polygons, state %d, time scale %.2f)" % [_v(player.global_position), goal.label,
			Vector2(on_mesh.x - player.global_position.x, on_mesh.z - player.global_position.z).length(),
			raid.region.navigation_mesh.get_polygon_count(), player.state, Engine.time_scale]
	elif OS.get_environment("BOT_STUCK") != "" and time - _last_progress_time > 2.0 and int(time * 60) % 30 == 0:
		var path := NavigationServer3D.map_get_path(map, player.global_position, goal.at, true)
		print("  t=%.1f no progress: at %s goal %s state %d vel %s path %s" % [time, _v(player.global_position), _v(goal.at), player.state,
			Vector2(player.velocity.x, player.velocity.z).snapped(Vector2.ONE * 0.01), Array(path).slice(0, 4).map(_v)])
		print("    overlapping: %s  (physics %s, on floor %s, real vel %s)" % [_overlapping(), player.is_physics_processing(), player.is_on_floor(), player.get_real_velocity().snapped(Vector3.ONE * 0.01)])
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
				elif raid.rebel_job:
					# A rebellion job (the gallows, the informer, the stores, the racks): in, then each
					# of its things in turn (the informer's choice takes its first option), and wait
					# out the fights they bring.
					var rebel: Node = raid.rebel_job
					if section.state == section.State.DORMANT:
						return {"at": _section_point(section), "label": "entering the job"}
					if not rebel.complete:
						var thing: Node3D = rebel.next_thing(player.global_position)
						if thing:
							return {"at": thing.global_position, "interact": thing, "label": rebel.doing()}
						return {"at": section.global_position, "label": "waiting on the job", "hold": true}
				else:
					if section.state != section.State.CLEARED and not raid.dispatch_job:
						return {"at": _section_point(section), "label": "entering the objective section"}
					# The dispatches (an operation's stage): take the chest, then hold till it's done.
					var job: Node = raid.dispatch_job
					if job and not job.complete:
						if not job.taken:
							if job.chest.visible and job.chest.can_interact():
								return {"at": job.chest.global_position, "interact": job.chest, "label": "taking the chest"}
							return {"at": _section_point(section), "label": "clearing the counting house"}
						return {"at": section.global_position, "label": "holding the chest", "hold": true}
					# The stores: light one, and the fire does the rest. Then out ahead, before it goes up.
					var fire: Node = raid.get("warehouse_fire")
					if not (fire and fire.started):
						for depot in raid.depots:
							if depot.can_interact():
								return {"at": depot.global_position, "interact": depot, "label": "firing the warehouse"}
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


## The nearest enemy in a fight (or close), leaving out any it has given up reaching while there
## are others. It sticks with the one it's fighting unless another is a metre closer.
func _nearest_threat() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var fallback: Node3D = null
	var fallback_d := INF
	for section in raid.sections:
		for enemy in section.enemies:
			if not is_instance_valid(enemy) or not enemy.is_alive():
				continue
			var d: float = enemy.global_position.distance_to(player.global_position)
			var engaged: bool = section.state == section.State.FIGHTING
			if not (engaged or d < 9.0):
				continue
			# A man still at his post (perhaps through a wall) is no threat until he's raised.
			if enemy.get("alerted") == false and not engaged:
				continue
			if enemy == _target:
				d -= 1.0
			if _given_up.get(enemy.get_instance_id(), -INF) > time:
				if d < fallback_d:
					fallback = enemy
					fallback_d = d
			elif d < best_d:
				best = enemy
				best_d = d
	return best if best else fallback


func _fight(enemy: Node3D) -> void:
	# Faces a blow that's nearly here; otherwise the enemy it's fighting.
	var face: Node3D = _blow.enemy if not _blow.is_empty() and _blow.in < FACE_TIME else enemy
	# A throw or the haft aimed at someone else keeps the lock on him a moment.
	if is_instance_valid(_aim_at) and _aim_at.is_alive() and time < _aim_until:
		face = _aim_at
	if player.lock_target != face:
		player._set_lock_target(face)
	var to_enemy := enemy.global_position - player.global_position
	to_enemy.y = 0.0
	var distance := to_enemy.length()

	# Without a shield, a roll's worth of stamina stays in hand.
	var reserve: float = 0.0 if player.has_shield else player.dodge_cost
	# Getting closer to him? (Fresh target, or backing off winded: the clock starts again.)
	if enemy != _target or distance < _target_best - 0.3:
		_target = enemy
		_target_best = distance
		_target_gained = time
	# Winded: step back out of reach until stamina returns, rather than trading blows.
	if player.stamina < player.attack_cost * 2.0 + reserve and distance < 3.5:
		_target_best = distance
		_target_gained = time
		_move(-to_enemy.normalized())
		return
	if distance > ATTACK_RANGE and learn_moves and _vitriol(enemy, distance, reserve):
		return
	if distance > ATTACK_RANGE:
		# No closer for a while (behind a pavisier, across a prop, up on something): if no path
		# reaches him, leave him for whoever else is about. Either way, keep walking the path.
		if time - _target_gained > NO_GAIN_TIME:
			_target_gained = time
			if not _reaches(enemy):
				_given_up[enemy.get_instance_id()] = time + GIVE_UP
				if OS.get_environment("BOT_STUCK") != "":
					print("  t=%.1f giving up on %s at %s (%.1f m, no path reaches)" % [time, enemy.name, _v(enemy.global_position), distance])
		_walk_to(enemy.global_position)
		return
	_move(Vector3.ZERO)
	# Holding attack for a hold move: nothing else until it's let go.
	if _hold_until > -INF:
		return
	if learn_moves and _fight_moves(enemy, distance, reserve):
		return
	# Only a swing it can finish (and so have the shield back) before a blow it has seen lands.
	var safe: bool = _blow.get("in", INF) > _swing_commitment() + 0.05
	if safe and player.lock_target == enemy and _attack_cooldown <= 0.0 and player.stamina > player.attack_cost + reserve:
		# A duellist turns blows from the front (duellist.gd), and his riposte gives him his guard
		# back: break it with the shove (or the kick) first, as a player learns to. Without this a
		# bot that can't be hurt traded parries with one in a corner for good.
		if enemy.has_method("is_guarding_against") and enemy.is_guarding_against(player.global_position):
			_tap("shove")
			_attack_cooldown = 0.35
			return
		_tap("attack")
		_attack_cooldown = 0.18


## Seconds a click now would tie the bot up in swings: a fresh swing, or the rest of this one and
## the next in the combo. INF when a click would do nothing.
func _swing_commitment() -> float:
	if player.state == player.State.FREE:
		return _swing_length(player.combo[0])
	if player.state != player.State.ATTACK:
		return INF
	var swing: Dictionary = player._swing
	var next: int = swing.get("next", -1)
	if next < 0:
		return INF
	var hit_ends: float = swing.windup + swing.active
	return maxf(hit_ends - player._state_time, 0.0) + _swing_length(player.combo[next])


func _swing_length(swing: Dictionary) -> float:
	return swing.windup + swing.active + swing.recovery


# --- Learned moves (--moves=all) -------------------------------------------------

## The learned move a trigger fires, or {} (unlearned, or on its cooldown).
func _known(trigger: String) -> Dictionary:
	# The invulnerable replay only checks the raid can be finished: the old moveset.
	if not learn_moves or player.damage_taken_mult <= 0.0:
		return {}
	var move: Dictionary = player.moves.get(trigger, {})
	if move.is_empty() or float(player._cooldowns.get(move.id, 0.0)) > 0.0:
		return {}
	return move


## Stamina for the move and still `cuts` ordinary cuts after it (the bot backs off winded below two),
## on top of a roll's worth without a shield.
func _affords(move: Dictionary, reserve: float, cuts := 2.0) -> bool:
	return player.stamina > float(move.get("cost", player.attack_cost)) + player.attack_cost * cuts + reserve


## A move it could finish before a blow it has seen lands.
func _safe_for(move: Dictionary, extra := 0.0) -> bool:
	return _blow.get("in", INF) > _swing_length(move) + extra + 0.05


## Which enemy script he is ("footman", "shock_trooper").
func _kind(enemy: Node3D) -> String:
	var script: Script = enemy.get_script()
	return script.resource_path.get_file().get_basename() if script else ""


## His guard turns blows from the bot: a shieldman's, pavisier's or duellist's shield toward it,
## or a footman's in the line.
func _guarding(enemy: Node3D) -> bool:
	if enemy.get("in_line") == true:
		return float(enemy.guard_open_left) <= 0.0
	return enemy.has_method("is_guarding_against") and enemy.is_guarding_against(player.global_position)


## Moves that come before blocking and the fight: Set the haft into a charge (held), the cut out of a
## roll, Turn the blade out of a catch, a knife at a crossbowman taking aim. True when it acted.
func _quick_moves() -> bool:
	var reserve: float = 0.0 if player.has_shield else player.dodge_cost
	if _set_the_haft():
		return true
	var roll := _known("roll_attack")
	if not roll.is_empty() and player.state == player.State.DODGE and not player._dodge_queued and not "dodge" in _taps \
			and player._state_time >= player.dodge_time * (1.0 - player.ROLL_WINDOW) \
			and (player._rolled_back or not roll.get("backward", false)) \
			and _affords(roll, reserve, 1.0) and _safe_for(roll) and _roll_target(roll):
		_tap("attack")
		return true
	var turn := _known("after_parry")
	# Only on a man in reach (not a caught bolt from across the yard), with a roll still in hand after it
	# and the cut, and no other blow due before it's over.
	var caught_from: Node3D = player.lock_target
	if not turn.is_empty() and player.state == player.State.CATCH and player._caught and _affords(turn, reserve, 1.0) \
			and _safe_for(turn) and is_instance_valid(caught_from) and caught_from.is_alive() \
			and caught_from.global_position.distance_to(player.global_position) <= ATTACK_RANGE:
		_tap("shove")
		return true
	var knife := _known("locked_f")
	if knife.get("throw", false) and player.state == player.State.FREE and _affords(knife, reserve) and _safe_for(knife) \
			and not "shove" in _resting:
		for section in raid.sections:
			for enemy in section.enemies:
				if not is_instance_valid(enemy) or not enemy.is_alive() or _kind(enemy) != "crossbowman":
					continue
				var d: float = enemy.global_position.distance_to(player.global_position)
				if not enemy.is_busy() or enemy._action_name != &"shoot" or enemy._shot or d < knife.min_range + 0.2 or d > 14.0:
					continue
				if _judge(enemy).miss:
					continue
				player._set_lock_target(enemy)
				_aim_at = enemy
				_aim_until = time + 0.3
				_tap("shove")
				return true
	return false


## Someone the roll move would catch: anyone in a sweep's ring, or the man it faces in reach.
func _roll_target(move: Dictionary) -> bool:
	if move.has("sweep"):
		return _alive_near(float(move.sweep) + 0.3) > 0
	var target: Node3D = player.lock_target
	if not is_instance_valid(target) or not target.is_alive():
		return false
	return target.global_position.distance_to(player.global_position) <= 2.0 + float(move.lunge) * float(move.active) * 1.5


## Set the haft (Oddo): right mouse held into a shock trooper's charge aimed at him, pressed early
## enough that the catch's recovery is over (and the haft set) before he arrives; let go once the
## charge is over. True while it's holding.
func _set_the_haft() -> bool:
	var haft := _known("hold_block")
	if haft.is_empty():
		return false
	if _haft_until > -INF:
		if player._haft_set and not _haft_was_set:
			_haft_was_set = true
			_log_move(haft.id, true, false)
		var foe := _haft_from
		var landed: bool = is_instance_valid(foe) and foe.stunned_by_haft
		if landed and _haft_was_set:
			_log_move(haft.id, false, true)
		if landed or time >= _haft_until or not is_instance_valid(foe) or not foe.is_alive() or not foe.is_busy() \
				or (player.state != player.State.CATCH and player.state != player.State.FREE):
			Input.action_release("block")
			_resting.append("block")
			_haft_until = -INF
			_haft_from = null
			_haft_was_set = false
			return false
		Input.action_press("block")
		if player.lock_target != foe:
			player._set_lock_target(foe)
		_aim_at = foe
		_aim_until = time + 0.1
		_move(Vector3.ZERO)
		return true
	if player.state != player.State.FREE or "block" in _resting:
		return false
	var ready_in: float = player.catch_window + player.catch_recovery + 0.08
	for section in raid.sections:
		for enemy in section.enemies:
			if not is_instance_valid(enemy) or not enemy.is_alive() or not enemy.is_busy() or enemy._action_name != &"charge" \
					or not enemy.has_node("Body/ChargeLane") or enemy._charging or _judge(enemy).miss:
				continue
			var eta := _impact_in(enemy)
			if eta < ready_in or eta > 1.6:
				continue
			player._set_lock_target(enemy)
			Input.action_press("block")
			_haft_from = enemy
			_haft_until = time + eta + 0.6
			_move(Vector3.ZERO)
			return true
	return false


## In reach of the man it's fighting, before the ordinary cut: F in the riposte window (Shield
## bash, Turn the blade), the cut after the powder, Hook the shield on a guard, Guarded thrust on
## a warden or duellist, a hold move on a staggered or slow heavy man, the powder to open. True
## when it acted.
func _fight_moves(enemy: Node3D, distance: float, reserve: float) -> bool:
	# Powder, then cut: the click straight after the powder.
	var after := _known("after_powder")
	if not after.is_empty() and player._powder_left > 0.0 and (player.state == player.State.FREE \
			or (player.state == player.State.ATTACK and not player._swing.has("id") and player._state_time > player._swing.windup)):
		_tap("attack")
		_attack_cooldown = 0.18
		return true
	if player.lock_target != enemy or _attack_cooldown > 0.0 or player.state != player.State.FREE:
		return false
	var riposte := _known("after_parry")
	# With others close, the extra half second of the follow-up is time their blows (the unseen ones)
	# land in: then the riposte cut straight away, as without the move.
	if not riposte.is_empty() and player._riposte_left > 0.0 and _affords(riposte, reserve, 1.0) and _safe_for(riposte) \
			and _alive_near(3.5) <= 1:
		_tap("shove")
		_attack_cooldown = 0.3
		return true
	var hook := _known("locked_f")
	if hook.get("needs", "") == "open_guard" and enemy.has_method("open_guard") and distance <= float(hook.max_range) \
			and _guarding(enemy) and _affords(hook, reserve) and _safe_for(hook):
		_tap("shove")
		_attack_cooldown = 0.3
		return true
	var guarded := _known("block_attack")
	if not guarded.is_empty() and _kind(enemy) in ["warden", "duellist"] and not _guarding(enemy) \
			and _affords(guarded, reserve) and _safe_for(guarded) and not "block" in _resting:
		Input.action_press("block")
		_guard_from = enemy
		_guard_until = time + 0.15
		_shield_landed = false
		_thrust_pending = true
		_attack_cooldown = 0.3
		return true
	var hold := _known("hold_attack")
	if not hold.is_empty() and (enemy.is_open() or (_kind(enemy) in ["shock_trooper", "pavisier", "shieldman"] and not _guarding(enemy))) \
			and _alive_near(3.5) <= 1 and _affords(hold, reserve) and _safe_for(hold, player.HOLD_TIME) and not "attack" in _resting:
		Input.action_press("attack")
		_hold_until = time + player.HOLD_TIME + 0.08
		_attack_cooldown = 0.5
		return true
	if not after.is_empty() and time >= _powder_wait and not enemy.is_open() \
			and _affords(player.f_move, reserve) and _safe_for(player.f_move, _swing_length(after)):
		_tap("shove")
		_powder_wait = time + 4.0
		_attack_cooldown = 0.15
		return true
	return false


## Vitriol (Ravel): F at the man it's closing on, 3-6 m off, with stamina left to fight.
func _vitriol(enemy: Node3D, distance: float, reserve: float) -> bool:
	var spray := _known("locked_f")
	if not spray.has("cone") or player.lock_target != enemy or player.state != player.State.FREE or time < _vitriol_wait:
		return false
	if distance < float(spray.min_range) + 0.1 or distance > float(spray.max_range) - 0.2:
		return false
	if not _affords(spray, reserve) or not _safe_for(spray):
		return false
	_move(Vector3.ZERO)
	_tap("shove")
	_vitriol_wait = time + 3.0
	return true


## A move fired: one use, watched for a hit until its swing is over (a knife until it could have
## flown its way; a spray on whoever was in front).
func _on_move_used(id: StringName) -> void:
	_log_move(id, true, false)
	if OS.get_environment("BOT_GUARD") != "":
		print("  t=%.2f MOVE %s  state %d  stamina %.0f  blow %s in %.2f" % [time, id, player.state, player.stamina,
			_blow.enemy.name if not _blow.is_empty() else "-", _blow.get("in", -1.0)])
	var move := {}
	for trigger: String in player.moves:
		if player.moves[trigger].id == id:
			move = player.moves[trigger]
	var foes := {}
	if move.get("throw", false) and is_instance_valid(player.lock_target):
		foes[player.lock_target] = player.lock_target.health
	elif move.has("cone"):
		for section in raid.sections:
			for enemy in section.enemies:
				if is_instance_valid(enemy) and enemy.is_alive() and enemy.global_position.distance_to(player.global_position) < float(move.cone) + 0.5:
					foes[enemy] = enemy.health
	var length: float = _swing_length(move) if move.has("windup") else 0.5
	_watches.append({"id": id, "until": time + length + (1.2 if move.get("throw", false) else 0.1), "foes": foes})


func _watch_moves() -> void:
	for w: Dictionary in _watches.duplicate():
		var hit: bool = player.state == player.State.ATTACK and player._swing.get("id", &"") == w.id and not player._hit_this_swing.is_empty()
		for foe: Node3D in w.foes:
			if is_instance_valid(foe) and (float(foe.health) < float(w.foes[foe]) or not foe.is_alive()):
				hit = true
		if hit:
			_log_move(w.id, false, true)
			_watches.erase(w)
		elif time > w.until:
			_watches.erase(w)


func _log_move(id: StringName, used: bool, hit: bool) -> void:
	var entry: Array = move_log.get(String(id), [0, 0])
	entry[0] += 1 if used else 0
	entry[1] += 1 if hit else 0
	move_log[String(id)] = entry


## Raises the shield into the next blow it has seen coming, pressed `lead` seconds before impact
## (a parry inside the parry window, a block before it), and lowers it once the blow has landed.
## Caught mid-swing, it rolls clear instead. Returns true while it's busy defending.
func _defend() -> bool:
	if not player.has_shield:
		return _defend_unshielded()
	if Input.is_action_pressed("block"):
		var next_in: float = _blow.get("in", INF)
		var resolved := _shield_landed or time >= _guard_until
		# A fresh press couldn't parry a blow this close (the parry hasn't re-armed): keep blocking.
		var keep: bool = not resolved or (next_in < 0.12 and player._parry_rearm_left > 0.0)
		if not keep or player.state != player.State.FREE:
			Input.action_release("block")
			_resting.append("block")
			_thrust_pending = false
			return false
		var facing: Node3D = _blow.enemy if not _blow.is_empty() else _guard_from
		if is_instance_valid(facing) and player.lock_target != facing:
			player._set_lock_target(facing)
		_move(Vector3.ZERO)
		# Guarded thrust: the shield is up, now the attack.
		if _thrust_pending and player.is_guard_up():
			_tap("attack")
			_thrust_pending = false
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
		rolls += 1
		return true
	return false


## No shield (Nell): a blow whose timing it reads inside the catch window, it catches, pressed that
## `lead` before impact; the rest it rolls clear of at ROLL_LEAD, as when caught mid-swing. While
## catching it stands still; while rolling it may spend the second roll (_chain_roll).
func _defend_unshielded() -> bool:
	if player.state == player.State.CATCH:
		_move(Vector3.ZERO)
		return true
	if player.state == player.State.DODGE:
		_chain_roll()
		return true
	if _blow.is_empty():
		return false
	if _blow.lead <= player.catch_window and player.state == player.State.FREE:
		if _blow.in > _blow.lead or "block" in _resting:
			return false
		if player.lock_target != _blow.enemy:
			player._set_lock_target(_blow.enemy)
		_move(Vector3.ZERO)
		_tap("block")
		if OS.get_environment("BOT_GUARD") != "":
			print("  t=%.2f catch for %s %s, due in %.2f s" % [time, _blow.enemy.name, _blow.enemy._action_name, _blow.in])
		return true
	if _blow.in <= ROLL_LEAD and _can_roll():
		if OS.get_environment("BOT_GUARD") != "":
			print("  t=%.2f roll from %s %s, due in %.2f s" % [time, _blow.enemy.name, _blow.enemy._action_name, _blow.in])
		_move(_flank_roll(_blow.enemy))
		_tap("dodge")
		_dodge_cooldown = 0.5
		rolls += 1
		return true
	return false


## Which way to roll from a blow without a shield: past a swordsman's shoulder (forward and to one
## side, so the roll's i-frames take the blow and she comes up beside him while he recovers), on
## the side with fewer of his friends; square to the line of a bolt or a charge.
func _flank_roll(from: Node3D) -> Vector3:
	var to_him: Vector3 = from.global_position - player.global_position
	to_him.y = 0.0
	to_him = to_him.normalized()
	var side := to_him.cross(Vector3.UP)
	if from.has_node("Body/AimLine") or (from.has_node("Body/ChargeLane") and from._action.is_empty()):
		return side if _crowding(side) <= _crowding(-side) else -side
	var left := to_him.rotated(Vector3.UP, deg_to_rad(FLANK_ANGLE))
	var right := to_him.rotated(Vector3.UP, -deg_to_rad(FLANK_ANGLE))
	return left if _crowding(left) <= _crowding(right) else right


## How many other living enemies stand within 4 m of where a roll along `dir` ends.
func _crowding(dir: Vector3) -> int:
	var lands := player.global_position + dir * 2.5
	var count := 0
	for section in raid.sections:
		for enemy in section.enemies:
			if is_instance_valid(enemy) and enemy.is_alive() and enemy.global_position.distance_to(lands) < 4.0:
				count += 1
	return count


## Mid-roll with a roll in hand: the second roll, away from trouble, when a blow it has seen would
## land after this roll's i-frames run out, or when two men are still within reach.
func _chain_roll() -> void:
	if player._dodges_left <= 0 or player._dodge_queued or player.stamina < player.dodge_cost or "dodge" in _resting or "dodge" in _taps:
		return
	var into: float = player._state_time
	if into < player.dodge_time * 0.25:
		return
	var cover_left: float = player.dodge_time * 0.75 - into
	# A swing or a charge (a bolt's line is left behind by the first roll anyway).
	var late_blow: bool = not _blow.is_empty() and not _blow.enemy.has_node("Body/AimLine") \
		and _blow.in > cover_left - 0.03 and _blow.in < cover_left + 0.12
	if not late_blow and _alive_near(2.5) < 2:
		return
	var from: Node3D = _blow.enemy if late_blow else _nearest_threat()
	if from == null:
		return
	var away: Vector3 = player.global_position - from.global_position
	away.y = 0.0
	# As with the first roll: back out of a wide sweep, step aside from anything else.
	_move(away.normalized() if not late_blow or _blow.wide else away.normalized().cross(Vector3.UP))
	_tap("dodge")
	chained += 1
	if OS.get_environment("BOT_GUARD") != "":
		print("  t=%.2f second roll away from %s (%s)" % [time, from.name, "a late blow" if late_blow else "a crowd"])
## A grenadier's or Tallow lad's pot coming down on the bot (its ring on the ground), or burning
## ground or grease under it: it stops swinging (the swing under way finishes), walks out by the
## shortest way to clear ground (round a wall or a prop, not into it), and rolls out when a pot is
## about to land. Getting out comes before the fight: no new swing, no shield. Like blows, each
## pot is judged once as it appears, and MISS_CHANCE of them go unseen. True while it's getting
## clear.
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
		_exit = Vector3.INF
		return false
	var out := _way_out(away.normalized())
	if OS.get_environment("BOT_GUARD") != "" and int(time * 60) % 6 == 0:
		print("  t=%.2f fire: lands in %.2f, state %d, way out %s" % [time, landing_in, player.state, _v(_exit) if _exit != Vector3.INF else "-"])
	# The shield is no use against fire, and it slows the walk out.
	if Input.is_action_pressed("block"):
		Input.action_release("block")
		_resting.append("block")
	# (No rolling on grease: the player slips instead.)
	if landing_in <= ROLL_LEAD + 0.05 and _can_roll() and not player.is_slick():
		_move(away.normalized())
		_tap("dodge")
		_dodge_cooldown = 0.5
		return true
	if player.state == player.State.FREE:
		_move(out)
		return true
	# Mid-swing, staggered or binding in it: no next blow in the chain, no shield; walk out as soon
	# as it's free. (Mid-roll, the defence may still spend the second roll.)
	return player.state != player.State.DODGE


## Which way to walk out of the rings and fires it's in: along the path to the nearest clear spot
## on the navmesh (worked out a few times a second); straight away from them if there's none.
func _way_out(away: Vector3) -> Vector3:
	if _exit == Vector3.INF or time - _exit_at > 0.4 or _in_fire(_exit, 0.3):
		_exit = _clear_spot()
		_exit_at = time
	if _exit == Vector3.INF:
		return away
	var path := NavigationServer3D.map_get_path(map, player.global_position, _exit, true)
	var dir := _next_waypoint(path, _exit, 0.3) - player.global_position
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.1 else away


## The nearest spot clear of every ring and fire it has seen (by the walk there, not as the crow
## flies), on rings of growing size around it; INF if none.
func _clear_spot() -> Vector3:
	var from := player.global_position
	for reach: float in [1.2, 2.0, 2.8, 3.8, 5.0]:
		var best := Vector3.INF
		var best_cost := INF
		for k in 16:
			var spot := from + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0) * reach
			var on := NavigationServer3D.map_get_closest_point(map, spot)
			if Vector2(on.x - spot.x, on.z - spot.z).length() > 0.3 or _in_fire(on, 0.5):
				continue
			var path := NavigationServer3D.map_get_path(map, from, on, true)
			if path.is_empty():
				continue
			var length := _route_length(path, from)
			if length > reach * 1.5 + 0.5:
				continue
			# A little wary of ending up among them (_crowding looks 2.5 m along its direction).
			var cost := length + 0.4 * _crowding((on - from) / 2.5)
			if cost < best_cost:
				best = on
				best_cost = cost
		if best != Vector3.INF:
			return best
	return Vector3.INF


## The grenadiers' and Tallow lads' pots the bot has seen: coming down (it misses some rings, as it
## misses some blows), or burning or slick (nobody misses standing in a fire or on grease).
func _pots_seen() -> Array:
	var seen := []
	var holder: Node = raid.get_node_or_null("Enemies")
	if holder == null:
		return seen
	for pot: Node in holder.get_children():
		var fire: bool = pot.has_method("burning")
		if not (fire or pot.has_method("slick")) or pot.cancelled:
			continue
		if pot.landed and not (pot.burning() if fire else pot.slick()):
			continue
		var id := pot.get_instance_id()
		if not _judged.has(id):
			_judged[id] = {"miss": _rng.randf() < MISS_CHANCE, "t": 0.0}
		if pot.landed or not _judged[id].miss:
			seen.append(pot)
	return seen


## True when `point` is on ground the bot has seen burning or slick (or about to be), with
## `margin` to spare.
func _in_fire(point: Vector3, margin := 0.2) -> bool:
	var radius: float = load("res://scripts/items/fire_pot.gd").RADIUS
	for pot: Node in _pots_seen():
		if Vector2(point.x - pot.global_position.x, point.z - pot.global_position.z).length() <= radius + margin:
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
	# Rolls that come back only a while after the last (Nell's): none left, none until then.
	if player._dodges_left <= 0 and player.dodge_refill > 0.0:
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
	var path := _route_to(goal)
	var target := _next_waypoint(path, goal, 0.6)
	# Knocked off the navmesh (into the slot behind a corner tree, or between two crates against a
	# wall): get out of the gap first, toward the middle of the room it's in. (The mesh's nearest
	# point can be on the far side of the wall, and a path from off the mesh runs into the prop.)
	var on_mesh := NavigationServer3D.map_get_closest_point(map, player.global_position)
	if Vector2(on_mesh.x - player.global_position.x, on_mesh.z - player.global_position.z).length() > OFF_MESH:
		var cell := RaidGenerator.CELL
		var middle := Vector3(roundf(player.global_position.x / cell) * cell, player.global_position.y, roundf(player.global_position.z / cell) * cell)
		target = player.global_position + (middle - player.global_position).normalized() * 1.5
	var dir := target - player.global_position
	dir.y = 0.0
	# Burning ground ahead: wait for it to go out rather than walk into it.
	if dir.length() > 0.15 and player.damage_taken_mult > 0.0 and _in_fire(player.global_position + dir.normalized() * 0.8) and not _in_fire(player.global_position):
		dir = Vector3.ZERO
	dir = _unstick(dir.normalized() if dir.length() > 0.15 else Vector3.ZERO)
	_move(dir)
	if OS.get_environment("BOT_PATH") != "" and time > float(OS.get_environment("BOT_PATH")) and int(time * 60) % 60 == 0:
		print("  path from %s: %s  target %s  closest-on-mesh %s" % [_v(player.global_position), Array(path).map(_v), _v(target), _v(NavigationServer3D.map_get_closest_point(map, player.global_position))])
		for i in player.get_slide_collision_count():
			var c := player.get_slide_collision(i)
			var who: Object = c.get_collider()
			print("    touching %s (%s) at %s normal %s vel %s" % [who, who.get_parent().name if who is Node else "", _v(c.get_position()), c.get_normal().snapped(Vector3.ONE * 0.01), player.velocity.snapped(Vector3.ONE * 0.01)])


## The path to `goal`. The route already being walked is kept (for up to ROUTE_HOLD seconds, while
## the goal stays put and the bot stays on it) unless a fresh path is clearly shorter.
func _route_to(goal: Vector3) -> PackedVector3Array:
	var fresh := NavigationServer3D.map_get_path(map, player.global_position, goal, true)
	if not _route.is_empty() and time - _route_since < ROUTE_HOLD and _route_goal.distance_to(goal) < 0.75:
		var on := _along(_route)
		if on.off < 0.8 and on.left * ROUTE_GAIN <= _route_length(fresh, player.global_position):
			return _route
	_route = fresh
	_route_goal = goal
	_route_since = time
	return fresh


## The point `ahead` metres or more along `path` beyond where the bot stands on it (its last point
## if none is that far; `goal` if there's no path).
func _next_waypoint(path: PackedVector3Array, goal: Vector3, ahead: float) -> Vector3:
	if path.is_empty():
		return goal
	var from := player.global_position
	for i in range(_along(path).segment + 1, path.size()):
		if Vector2(path[i].x - from.x, path[i].z - from.z).length() > ahead:
			return path[i]
	return path[path.size() - 1]


## Where the bot stands against `path`: the segment it's nearest, how far off it (flat), and the
## walk left from there to the end.
func _along(path: PackedVector3Array) -> Dictionary:
	var at := Vector2(player.global_position.x, player.global_position.z)
	var best := {"segment": 0, "off": INF, "left": INF}
	if path.size() < 2:
		if path.size() == 1:
			best.off = at.distance_to(Vector2(path[0].x, path[0].z))
			best.left = best.off
		return best
	for i in path.size() - 1:
		var a := Vector2(path[i].x, path[i].z)
		var b := Vector2(path[i + 1].x, path[i + 1].z)
		var near := Geometry2D.get_closest_point_to_segment(at, a, b)
		var off := at.distance_to(near)
		if off < best.off - 0.001:
			best = {"segment": i, "off": off, "left": off + near.distance_to(b)}
	for i in range(best.segment + 1, path.size() - 1):
		best.left += Vector2(path[i].x, path[i].z).distance_to(Vector2(path[i + 1].x, path[i + 1].z))
	return best


## The flat length of a walk from `from` along `path`.
func _route_length(path: PackedVector3Array, from: Vector3) -> float:
	if path.is_empty():
		return INF
	var length := Vector2(from.x, from.z).distance_to(Vector2(path[0].x, path[0].z))
	for i in path.size() - 1:
		length += Vector2(path[i].x, path[i].z).distance_to(Vector2(path[i + 1].x, path[i + 1].z))
	return length


## Whether a navmesh path from the bot ends close enough to `enemy` to hit him.
func _reaches(enemy: Node3D) -> bool:
	var path := NavigationServer3D.map_get_path(map, player.global_position, enemy.global_position, true)
	if path.is_empty():
		return false
	var end := path[path.size() - 1]
	return Vector2(end.x - enemy.global_position.x, end.z - enemy.global_position.z).length() <= ATTACK_RANGE - 0.2


## Pressing `dir` without getting anywhere (a prop's corner, a body in the way, a collider the
## navmesh doesn't know): a short sidestep, alternating sides and backing off a little from the
## third, then a fresh route. Returns the direction to press.
func _unstick(dir: Vector3) -> Vector3:
	if time < _sidestep_until:
		_walk_from = player.global_position
		_walk_checked = time
		return _sidestep
	var at := player.global_position
	if dir == Vector3.ZERO or player.state != player.State.FREE or Vector2(at.x - _walk_from.x, at.z - _walk_from.z).length() > UNSTICK_MOVE:
		_walk_from = at
		_walk_checked = time
		if dir != Vector3.ZERO and player.state == player.State.FREE:
			_sidesteps = 0
		return dir
	if time - _walk_checked < UNSTICK_TIME:
		return dir
	_sidesteps += 1
	var side := dir.cross(Vector3.UP) * (1.0 if _sidesteps % 2 == 1 else -1.0)
	_sidestep = (side - dir * 0.6).normalized() if _sidesteps >= 3 else side
	_sidestep_until = time + minf(0.3 + 0.1 * _sidesteps, 0.8)
	_route = PackedVector3Array()
	if OS.get_environment("BOT_STUCK") != "":
		print("  t=%.1f pressing %s at %s without moving: sidestep %d  overlapping %s" % [time, _v(dir), _v(at), _sidesteps, _overlapping()])
	return _sidestep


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


## BOT_STUCK trace: what the player's collision shape overlaps (bodies it is pressed into), and
## where each sits.
func _overlapping() -> String:
	var shape_node: CollisionShape3D = player.get_node("Collision")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape_node.shape
	query.transform = shape_node.global_transform
	query.collision_mask = player.collision_mask
	query.margin = 0.05
	query.exclude = [player.get_rid()]
	var parts: Array[String] = []
	for hit: Dictionary in player.get_world_3d().direct_space_state.intersect_shape(query, 8):
		var who: Object = hit.collider
		if who is Node3D:
			parts.append("%s/%s at %s" % [who.get_parent().name, who.name, _v(who.global_position)])
	return ", ".join(parts)


func _v(at: Vector3) -> String:
	return "(%.1f, %.1f)" % [at.x, at.z]


# --- Reporting -----------------------------------------------------------------

func _row(r: Dictionary) -> String:
	var extra := ""
	if r.sturdy != "":
		extra = "  | invulnerable replay: %s %s" % [r.sturdy, r.sturdy_note]
	if not r.get("moves", {}).is_empty():
		extra += "\n      moves (used/hit): %s" % ", ".join(r.moves.keys().map(func(id: String) -> String: return "%s %d/%d" % [id, r.moves[id][0], r.moves[id][1]]))
	return "%-12s seed %-4d %-9s %-8s %-7s calls %d %5.0fs  dmg taken %4.0f  kills %2d  coin %3d  adv %d  blocked %d  parried %d  rolled %d (+%d)  dressings left %d  %s%s
      damage by %s  %s" % [
		r.district, r.seed, r.difficulty, r.outcome, r.condition if r.condition != "" else "quiet", r.calls, r.time, r.damage, r.kills, r.get("coin", 0), r.advantages, r.blocks, r.parries, r.rolls, r.chained, r.dressings, r.note, extra, r.damage_by, r.death]


func _report(ms: int) -> void:
	var broken := results.filter(func(r: Dictionary) -> bool:
		return r.outcome in ["stuck", "timeout"] or r.sturdy in ["stuck", "timeout"])
	print("")
	print("BOT SUMMARY (%s): %d raids  ·  stuck/timeout %d  ·  %.0f s real time" % [CrewData.display_name(crew), results.size(), broken.size(), ms / 1000.0])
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
		print("    damage taken per raid: avg %.0f, max %.0f (%s has %.0f health)" % [_sum(damage) / damage.size(), damage.max(),
			CrewData.short_name(crew), CrewData.get_crew(crew).max_health])
		var by := {}
		for r in mine:
			for source: String in r.damage_by:
				by[source] = by.get(source, 0.0) + r.damage_by[source]
		var sources := by.keys()
		sources.sort_custom(func(a: String, b: String) -> bool: return by[a] > by[b])
		print("    of it, per raid: %s" % ", ".join(sources.map(func(s: String) -> String: return "%s %.0f" % [s, by[s] / mine.size()])))
		if not died.is_empty():
			print("    kills before dying: avg %.1f" % (_sum(died.map(func(r: Dictionary) -> float: return r.kills)) / died.size()))
		print("    blows taken on the shield or caught: %d (parried or caught %d)  ·  rolls %d (second rolls %d)" % [
			_sum(mine.map(func(r: Dictionary) -> float: return r.blocks + r.parries)),
			_sum(mine.map(func(r: Dictionary) -> float: return r.parries)),
			_sum(mine.map(func(r: Dictionary) -> float: return r.rolls)),
			_sum(mine.map(func(r: Dictionary) -> float: return r.chained))])
		# By the week's condition, and the call-ins used.
		var by_week := {}
		for r in mine:
			var key: String = r.condition if r.condition != "" else "quiet"
			by_week[key] = by_week.get(key, [0, 0])
			by_week[key][0] += 1
			by_week[key][1] += 1 if r.outcome == "won" else 0
		var hunted := mine.filter(func(r: Dictionary) -> bool: return r.hunter != "")
		if not hunted.is_empty():
			print("    the hunter: in %d raids, won %d, killed him %d" % [hunted.size(), hunted.filter(func(r: Dictionary) -> bool: return r.outcome == "won").size(),
				hunted.filter(func(r: Dictionary) -> bool: return r.hunter == "killed").size()])
		if learn_moves:
			var used := {}
			for r in mine:
				for id: String in r.moves:
					used[id] = used.get(id, [0, 0])
					used[id][0] += r.moves[id][0]
					used[id][1] += r.moves[id][1]
			var words: Array[String] = []
			for move_id in CrewData.get_crew(crew).get("moves", {}):
				var u: Array = used.get(String(move_id), [0, 0])
				words.append("%s %.1f/%.1f (%d%%)" % [move_id, float(u[0]) / mine.size(), float(u[1]) / mine.size(), roundi(100.0 * u[1] / u[0]) if u[0] > 0 else 0])
			print("    moves per raid, used/hit (hit rate): %s" % ", ".join(words))
		print("    by week: %s  ·  call-ins used %d" % [", ".join(by_week.keys().map(func(k: String) -> String: return "%s %d/%d" % [k, by_week[k][1], by_week[k][0]])),
			_sum(mine.map(func(r: Dictionary) -> float: return r.calls))])
	var pens := results.filter(func(r: Dictionary) -> bool: return r.pens)
	if not pens.is_empty():
		print("  the pens: %d raids  ·  prisoners freed %d  ·  died during the hold %d" % [pens.size(),
			pens.filter(func(r: Dictionary) -> bool: return r.freed).size(),
			pens.filter(func(r: Dictionary) -> bool: return r.died_holding).size()])
	var rebels := results.filter(func(r: Dictionary) -> bool: return r.rebel != "")
	if not rebels.is_empty():
		var kinds: Array[String] = []
		for r: Dictionary in rebels:
			if not r.rebel in kinds:
				kinds.append(r.rebel)
		print("  rebellion jobs (%s): %d raids  ·  done %d  ·  at the gallows %d cut down, %d hanged" % [", ".join(kinds),
			rebels.size(), rebels.filter(func(r: Dictionary) -> bool: return r.rebel_done).size(),
			_sum(rebels.map(func(r: Dictionary) -> float: return r.saved)), _sum(rebels.map(func(r: Dictionary) -> float: return r.hanged))])
	for r in results.filter(func(r: Dictionary) -> bool: return r.outcome == "died"):
		print("  died: %s seed %d %s (%s)%s; invulnerable replay %s" % [r.district, r.seed, r.difficulty, r.death,
			" during the hold" if r.died_holding else "", r.sturdy])
	for r in broken:
		print("  BROKEN: %s" % _row(r))


func _sum(values: Array) -> float:
	return values.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
