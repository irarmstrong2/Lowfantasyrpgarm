extends SceneTree
## Headless checks for the moves skills unlock (docs/mockups/cycle9.html): the data (sixteen move
## nodes in place of the stat nodes they replace, each naming a CrewData move), the fixed order
## Player._pick_attack checks gestures in, and for each crew member every trigger firing its
## learned move, the same gestures doing what they always did unlearned, and a tap still starting
## the ordinary chain on time.
## Run: godot --headless --path . -s res://tests/moves_test.gd

const TRIGGERS := ["hold_attack", "after_parry", "roll_attack", "locked_f", "hold_block", "block_attack", "recovery_f", "after_powder"]
## Where each move node sits: crew, branch, index, id.
const PLACES := [
	["brenner", 0, 2, &"shield_bash"], ["brenner", 0, 4, &"guarded_thrust"], ["brenner", 1, 1, &"roll_cut"], ["brenner", 2, 2, &"overhand_chop"],
	["nell", 0, 0, &"nell_thrown_knife"], ["nell", 0, 1, &"nell_kick_in"], ["nell", 1, 3, &"nell_turn_the_blade"], ["nell", 1, 4, &"nell_slip"],
	["oddo", 0, 2, &"oddo_hook_the_shield"], ["oddo", 0, 4, &"oddo_overhead"], ["oddo", 1, 1, &"oddo_backstep_jab"], ["oddo", 1, 2, &"oddo_set_the_haft"],
	["ravel", 0, 3, &"ravel_bleeder"], ["ravel", 1, 2, &"ravel_powder_then_cut"], ["ravel", 2, 2, &"ravel_vitriol"], ["ravel", 2, 4, &"ravel_lunge"],
]

var failures: Array[String] = []
var main: Node
var player: CharacterBody3D
var campaign: Node
var foe: CharacterBody3D
var fired: Array[StringName] = []
var home := Vector3(0, 0, 1)
var ahead := Vector3(1, 0, -1).normalized()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	main = load("res://scenes/sandbox.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	player = main.get_node("PlayerRig/Player")
	campaign = root.get_node("Campaign")
	for enemy in main.get_node("Enemies").get_children():
		enemy.bt_player.active = false
	foe = main.get_node("Enemies/Footman1")
	player.move_used.connect(func(id: StringName) -> void: fired.append(id))

	_data()
	await _priority()
	await _brenner()
	await _nell()
	await _oddo()
	await _ravel()

	if failures.is_empty():
		print("MOVES TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


# --- The data --------------------------------------------------------------------------

func _data() -> void:
	var count := 0
	for crew_id: String in CrewData.CREW:
		var known: Dictionary = CrewData.get_crew(crew_id).get("moves", {})
		for id in known:
			_expect(known[id].get("trigger", "") in TRIGGERS, "%s's %s has no known trigger" % [crew_id, id])
		for branch: Dictionary in SkillData.branches(crew_id):
			for node: Dictionary in branch.nodes:
				if node.get("kind", "") != "move":
					continue
				count += 1
				_expect(node.id == node.move and known.has(node.move) and node.has("name") and node.has("text") and node.has("against") and not node.has("effect"),
					"%s's move node %s is shaped as the data says, naming a move of theirs" % [crew_id, node.id])
	_expect(count == 16, "sixteen move nodes (%d)" % count)
	for place: Array in PLACES:
		var node: Dictionary = SkillData.branches(place[0])[place[1]].nodes[place[2]]
		_expect(node.id == place[3] and int(node.get("cost", 1)) == 1, "%s stands where its stat node stood (%s)" % [place[3], node.id])
	var gone := ["Shoulder in", "Cleave", "Hold the line", "Ghost", "Keen edge", "Quick catch", "Nimble fingers", "Reaper", "Hook and pull",
		"Planted feet", "Footwork", "Caustic powder", "Open vein", "Composure"]
	for crew_id: String in CrewData.CREW:
		for branch: Dictionary in SkillData.branches(crew_id):
			for node: Dictionary in branch.nodes:
				_expect(not node.name in gone and not (node.name == "Light step"), "%s still has %s" % [crew_id, node.name])
	var effects := SkillData.effects("brenner", [&"braced", &"shield_bash", &"roll_cut"])
	_expect(effects.get("moves", []) == [&"shield_bash", &"roll_cut"] and is_equal_approx(effects.block_cost, 0.65), "effects() gathers moves beside stats (%s)" % [effects])
	campaign.add_crew("brenner")
	var kept: Array = campaign.crew.brenner.skills
	campaign.crew.brenner.skills = [&"overhand_chop"]
	_expect(campaign.crew_bonus("brenner").moves == [&"overhand_chop"], "crew_bonus passes the moves through")
	campaign.crew.brenner.skills = []
	_expect(campaign.crew_bonus("brenner").moves.is_empty(), "no move skills, no moves")
	campaign.crew.brenner.skills = kept


# --- The order gestures are checked in ---------------------------------------------------

func _priority() -> void:
	player.set_crew("brenner")
	var fake := {}
	for trigger in player.TRIGGER_ORDER:
		fake[trigger] = {"id": StringName(trigger), "trigger": trigger}
	await _stand(2.0)
	player._set_lock_target(foe)
	player.moves = fake
	player.stamina = player.max_stamina
	var pick := func(gesture: String) -> StringName: return player._pick_attack(gesture).get("id", &"")
	# Everything at once: in a roll's last part, riposte open, shield up, locked on, powder fresh.
	player.state = player.State.DODGE
	player._state_time = player.dodge_time * 0.8
	player._riposte_left = 1.0
	player._guard_up = true
	player._powder_left = 1.0
	_expect(pick.call("attack") == &"roll_attack", "roll window beats everything (%s)" % pick.call("attack"))
	_expect(pick.call("f") == &"after_parry", "riposte window beats locked-on F (%s)" % pick.call("f"))
	player._state_time = player.dodge_time * 0.3
	_expect(pick.call("attack") == &"after_powder", "early in a roll there's no roll move (%s)" % pick.call("attack"))
	player.state = player.State.FREE
	_expect(pick.call("attack") == &"block_attack", "block held beats the powder (%s)" % pick.call("attack"))
	player._riposte_left = 0.0
	_expect(pick.call("f") == &"locked_f", "locked-on F next (%s)" % pick.call("f"))
	player._cooldowns[&"locked_f"] = 1.0
	_expect(pick.call("f") == &"", "a move cooling down doesn't fire (%s)" % pick.call("f"))
	player._cooldowns.clear()
	player.state = player.State.ATTACK
	player._swing = player.combo[0]
	player._state_time = 0.3
	_expect(pick.call("f") == &"locked_f", "locked-on F beats a cut's recovery (%s)" % pick.call("f"))
	player._set_lock_target(null)
	_expect(pick.call("f") == &"recovery_f", "then a cut's recovery (%s)" % pick.call("f"))
	player._swing = player.f_move
	_expect(pick.call("f") == &"", "the recovery of F itself isn't a cut's")
	player.state = player.State.FREE
	player._guard_up = false
	_expect(pick.call("attack") == &"after_powder", "then the powder (%s)" % pick.call("attack"))
	player._powder_left = 0.0
	_expect(pick.call("attack") == &"" and pick.call("f") == &"", "nothing open: plain gestures")
	_expect(pick.call("hold") == &"hold_attack", "holding is checked last")
	player.stamina = 0.0
	_expect(pick.call("hold") == &"", "no stamina, no move")
	player.moves = {}
	player.stamina = player.max_stamina
	_expect(pick.call("hold") == &"" and pick.call("attack") == &"", "nothing learned, nothing fires")
	_reset()
	await _frames(2)


# --- Brenner ---------------------------------------------------------------------------

func _brenner() -> void:
	campaign.add_crew("brenner")
	var kept: Array = campaign.crew.brenner.skills
	player.set_crew("brenner")
	_learn("brenner", [])
	# Unlearned: every gesture does what it always did.
	var plain_tap: int = await _tap_attack_frames()
	_expect(fired.is_empty() and plain_tap > 0, "a tap cut lands (frame %d)" % plain_tap)
	await _stand(1.3)
	Input.action_press("attack")
	await _frames(2)
	_expect(not player._holding and player._swing == player.combo[0], "unlearned, holding attack doesn't wait for a hold move")
	await _frames(24)
	Input.action_release("attack")
	await _frames(30)
	await _late_roll_attack()
	_expect(player.state == player.State.DODGE, "unlearned, attack late in a roll does nothing (state %d)" % player.state)
	await _frames(30)
	await _stand(1.3)
	player._riposte_left = 1.0
	await _tap("shove")
	_expect(is_equal_approx(float(player._swing.damage), float(player.f_move.damage)), "unlearned, F after a parry is the shove")
	await _frames(40)
	await _stand(1.3)
	Input.action_press("block")
	await _frames(3)
	await _tap("attack")
	_expect(player._swing == player.combo[0], "unlearned, attack while blocking is the first cut")
	Input.action_release("block")
	await _frames(40)
	_expect(fired.is_empty(), "nothing fired unlearned (%s)" % [fired])

	_learn("brenner", [&"shield_bash", &"overhand_chop", &"roll_cut", &"guarded_thrust"])
	# A tap is never late, hold move learned or not.
	var tap: int = await _tap_attack_frames()
	_expect(fired.is_empty() and tap == plain_tap, "with Overhand chop learned a tap still cuts on time (frame %d, want %d; fired %s)" % [tap, plain_tap, fired])
	# Hold: the chop, for its own stamina only.
	await _stand(1.3)
	foe.health = 500.0
	player.stamina = player.max_stamina
	Input.action_press("attack")
	await _frames(int(player.HOLD_TIME * 60.0) + 4)
	var spent: float = player.max_stamina - player.stamina
	Input.action_release("attack")
	_expect(fired == [&"overhand_chop"] and absf(spent - 28.0) < 0.5, "hold attack: Overhand chop for 28 stamina (fired %s, spent %.1f)" % [fired, spent])
	await _frames(50)
	_expect(500.0 - foe.health >= 45.0, "the chop does 45 (%.1f)" % [500.0 - foe.health])
	fired.clear()
	# Roll cut: late in a roll; early, nothing.
	await _stand(1.3)
	await _tap("dodge")
	await _tap("attack")
	_expect(fired.is_empty() and player.state == player.State.DODGE, "attack early in a roll does nothing")
	await _frames(40)
	await _late_roll_attack()
	_expect(fired == [&"roll_cut"], "attack late in a roll: Roll cut (%s)" % [fired])
	await _frames(40)
	fired.clear()
	# Shield bash: F in the riposte window; he staggers whatever his poise.
	await _stand(1.3)
	foe.poise = 1000.0
	player._riposte_left = 1.0
	await _tap("shove")
	await _frames(14)
	_expect(fired == [&"shield_bash"] and foe.state == foe.State.STAGGER, "F after a parry: Shield bash, and he staggers (%s, state %d)" % [fired, foe.state])
	# The bash keeps the riposte for the next cut, once: a second F in the window is the plain shove.
	_expect(player._riposte_left > 0.0 and player._followed_up, "the bash leaves the riposte open for the next cut (%.2f)" % player._riposte_left)
	await _frames(30)
	fired.clear()
	# Guarded thrust: attack with the shield up; the guard holds through the wind-up.
	await _stand(1.3)
	Input.action_press("block")
	await _frames(3)
	await _tap("attack")
	var guarding: bool = player.is_guarding(foe.global_position)
	Input.action_release("block")
	_expect(fired == [&"guarded_thrust"] and guarding, "attack while blocking: Guarded thrust, guard up in the wind-up (%s, %s)" % [fired, guarding])
	await _frames(40)
	_expect(not player.is_guarding(foe.global_position), "and the guard comes down after")
	fired.clear()
	campaign.crew.brenner.skills = kept


## Frames from pressing attack (a one-frame tap) until the foe is hurt; -1 if he never is.
func _tap_attack_frames() -> int:
	await _stand(1.3)
	foe.health = 500.0
	player.stamina = player.max_stamina
	Input.action_press("attack")
	await physics_frame
	Input.action_release("attack")
	for i in 60:
		await physics_frame
		if foe.health < 500.0:
			await _frames(30)
			return i
	return -1


## Rolls (locked on and no direction held: back from him; `toward`: at him, "move_right" being
## `ahead` on the isometric camera) and attacks three quarters of the way through.
func _late_roll_attack(toward := false) -> void:
	if toward:
		Input.action_press("move_right")
	await _tap("dodge")
	while player.state == player.State.DODGE and player._state_time < player.dodge_time * 0.75:
		await physics_frame
	await _tap("attack")
	Input.action_release("move_right")


# --- Nell --------------------------------------------------------------------------------

func _nell() -> void:
	campaign.add_crew("nell")
	player.set_crew("nell")
	_learn("nell", [])
	await _stand(6.0)
	player._set_lock_target(foe)
	await _tap("shove")
	_expect(fired.is_empty() and player._swing == player.f_move, "unlearned, locked-on F is the kick")
	await _frames(40)
	_learn("nell", [&"nell_thrown_knife", &"nell_kick_in", &"nell_turn_the_blade", &"nell_slip"])
	# Thrown knife: locked on, over 4 m.
	await _stand(6.0)
	foe.health = 500.0
	player._set_lock_target(foe)
	await _tap("shove")
	await _frames(40)
	_expect(fired == [&"nell_thrown_knife"] and foe.health < 500.0, "locked-on F from 6 m: a thrown knife that hits (%s, %.1f)" % [fired, 500.0 - foe.health])
	await _tap("shove")
	_expect(fired.size() == 1 and player._swing == player.f_move, "a second within 3 s is the kick (%s)" % [fired])
	await _frames(40)
	await _stand(2.0)
	player._set_lock_target(foe)
	player._cooldowns.clear()
	await _tap("shove")
	_expect(fired.size() == 1, "inside 4 m, locked-on F is the kick")
	await _frames(40)
	# A crossbowman taking aim loses the shot.
	var cb: CharacterBody3D = main.get_node("Enemies/Crossbowman")
	cb.start_action(&"shoot", player)
	_expect(cb.state == cb.State.ACTION and cb.interrupt_aim() and cb.state == cb.State.ACTIVE and not cb.interrupt_aim(), "interrupt_aim spoils a shot being aimed, once")
	fired.clear()
	# Turn the blade: F after a catch.
	await _stand(1.3)
	foe.poise = 1000.0
	player._set_lock_target(foe)
	await _tap("block")
	player._catch_blow(foe.global_position, foe)
	await _tap("shove")
	await _frames(10)
	_expect(fired == [&"nell_turn_the_blade"] and foe.state == foe.State.STAGGER, "F after a catch: Turn the blade, he reels (%s, %d)" % [fired, foe.state])
	await _frames(40)
	fired.clear()
	# Kick-in: F in a cut's recovery; the chain carries on after it.
	await _stand(1.3)
	player._set_lock_target(foe)
	await _tap("attack")
	while player._state_time < float(player.combo[0].windup) + float(player.combo[0].active) + 0.02:
		await physics_frame
	await _tap("shove")
	var chain: int = int(player._swing.get("next", -1))
	await _frames(5)
	await _tap("attack")
	for i in 60:
		if not player._swing.has("keep_chain"):
			break
		await physics_frame
	_expect(fired == [&"nell_kick_in"] and chain == 1 and player._swing == player.combo[1], "F as a cut recovers: Kick-in, then the second cut (%s, %d)" % [fired, chain])
	await _frames(40)
	fired.clear()
	# Slip: late in a roll, a stab that counts as from behind.
	var behind := [0]
	var count := func(_t: Node3D) -> void: behind[0] += 1
	player.struck_from_behind.connect(count)
	await _stand(2.5)
	await _late_roll_attack(true)
	await _frames(20)
	player.struck_from_behind.disconnect(count)
	_expect(fired == [&"nell_slip"] and behind[0] == 1, "attack late in a roll: Slip, from behind (%s, %d)" % [fired, behind[0]])
	await _frames(30)
	fired.clear()


# --- Oddo --------------------------------------------------------------------------------

func _oddo() -> void:
	campaign.add_crew("oddo")
	player.set_crew("oddo")
	_learn("oddo", [&"oddo_overhead", &"oddo_hook_the_shield", &"oddo_set_the_haft", &"oddo_backstep_jab"])
	# Hook the shield: locked on to a man with a guard, in reach; pulled in, guard open.
	await _stand(2.0)
	var before: float = foe.global_position.distance_to(player.global_position)
	await _tap("shove")
	await _frames(20)
	var after: float = foe.global_position.distance_to(player.global_position)
	_expect(fired == [&"oddo_hook_the_shield"] and foe.guard_open_left > 0.0 and after < before - 0.5,
		"locked-on F at a footman: Hook the shield (%s, open %.2f, %.2f m to %.2f m)" % [fired, foe.guard_open_left, before, after])
	await _frames(40)
	fired.clear()
	# A man with no guard to open: the plain haft sweep.
	var tough: CharacterBody3D = main.get_node("Enemies/GangTough")
	_place(tough, home + ahead * 2.0)
	_place(foe, home - ahead * 8.0)
	await _frames(2)
	player._set_lock_target(tough)
	await _tap("shove")
	_expect(fired.is_empty() and player._swing == player.f_move, "locked on to a gang tough, F is the haft sweep")
	await _frames(40)
	_place(tough, Vector3(-6, 0, 21))
	# Overhead: hold attack.
	await _stand(1.6)
	Input.action_press("attack")
	await _frames(int(player.HOLD_TIME * 60.0) + 4)
	Input.action_release("attack")
	_expect(fired == [&"oddo_overhead"], "hold attack: Overhead (%s)" % [fired])
	await _frames(60)
	fired.clear()
	# Backstep jab: only out of a roll backwards (locked on, no direction held: back from him).
	await _stand(2.0)
	player._set_lock_target(foe)
	await _late_roll_attack()
	_expect(fired == [&"oddo_backstep_jab"], "attack late in a roll back: Backstep jab (%s)" % [fired])
	await _frames(50)
	fired.clear()
	player._set_lock_target(null)
	await _stand(2.0)
	player.body.rotation.y = atan2(-ahead.x, -ahead.z)
	await _late_roll_attack(true)
	_expect(fired.is_empty(), "a roll that isn't backwards: no jab (%s)" % [fired])
	await _frames(50)
	# Set the haft: right mouse held past the catch; a charging trooper is stunned and takes 30.
	var trooper: CharacterBody3D = main.get_node("Enemies/ShockTrooper")
	_place(foe, Vector3(-15, 0, 5))
	await _stand(1.3)
	_place(foe, Vector3(-15, 0, 5))
	_place(trooper, home + ahead * 6.0)
	trooper.body.rotation.y = atan2(ahead.x, ahead.z)
	player.body.rotation.y = atan2(-ahead.x, -ahead.z)
	player._set_lock_target(trooper)
	Input.action_press("block")
	await _frames(int((player.catch_window + player.catch_recovery) * 60.0) + 4)
	_expect(player._haft_set and player.haft_against(trooper.global_position) == 30.0, "right mouse held past the catch sets the haft")
	var trooper_health: float = trooper.health
	trooper.start_action(&"charge", player)
	for i in 180:
		await physics_frame
		if trooper.stunned_by_haft or not trooper.is_busy():
			break
	Input.action_release("block")
	_expect(trooper.stunned_by_haft and trooper.state == trooper.State.STAGGER and is_equal_approx(trooper_health - trooper.health, 30.0) and player.health == player.max_health,
		"a charge onto the set haft: stunned, 30 taken, nothing to Oddo (%s, %.1f, %.1f)" % [trooper.stunned_by_haft, trooper_health - trooper.health, player.health])
	await _frames(10)
	_expect(player.state == player.State.FREE, "letting go lifts the haft")
	trooper.bt_player.active = false
	_place(trooper, Vector3(18, 0, -18))
	await _frames(150)
	trooper.bt_player.active = false


# --- Ravel -------------------------------------------------------------------------------

func _ravel() -> void:
	campaign.add_crew("ravel")
	player.set_crew("ravel")
	_learn("ravel", [])
	await _stand(1.3)
	player._set_lock_target(foe)
	await _tap("shove")
	await _frames(6)
	await _tap("attack")
	await _frames(30)
	_expect(fired.is_empty(), "unlearned, a cut after the powder is just a cut")
	await _frames(30)
	_learn("ravel", [&"ravel_powder_then_cut", &"ravel_bleeder", &"ravel_vitriol", &"ravel_lunge"])
	# Powder, then cut: a click in the powder's recovery fires it once the powder's done.
	var behind := [0]
	var count := func(_t: Node3D) -> void: behind[0] += 1
	player.struck_from_behind.connect(count)
	await _stand(1.3)
	player._set_lock_target(foe)
	await _tap("shove")
	await _frames(10)
	await _tap("attack")
	await _frames(30)
	player.struck_from_behind.disconnect(count)
	_expect(fired == [&"ravel_powder_then_cut"] and behind[0] == 1, "attack within a second of the powder: the cut from behind (%s, %d)" % [fired, behind[0]])
	await _frames(30)
	fired.clear()
	# Vitriol: locked on, 3 to 6 m.
	await _stand(4.5)
	foe.health = 500.0
	player._set_lock_target(foe)
	await _tap("shove")
	await _frames(20)
	_expect(fired == [&"ravel_vitriol"] and foe.health < 500.0, "locked-on F at 4.5 m: Vitriol reaches him (%s, %.1f)" % [fired, 500.0 - foe.health])
	await _frames(40)
	fired.clear()
	# Bleeder: hold attack; its own wound, 4 a second for 4 seconds.
	await _stand(1.3)
	player._set_lock_target(foe)
	Input.action_press("attack")
	await _frames(int(player.HOLD_TIME * 60.0) + 4)
	Input.action_release("attack")
	await _frames(30)
	var wound: Dictionary = player._bleeding.get(foe, {})
	_expect(fired == [&"ravel_bleeder"] and is_equal_approx(float(wound.get("dps", 0.0)), 4.0) and int(wound.get("ticks", 0)) == 4,
		"hold attack: Bleeder, 4 a second for 4 seconds (%s, %s)" % [fired, wound])
	await _frames(40)
	fired.clear()
	# Lunge: late in a roll.
	await _stand(2.0)
	player._set_lock_target(foe)
	await _late_roll_attack()
	_expect(fired == [&"ravel_lunge"], "attack late in a roll: Lunge (%s)" % [fired])
	await _frames(40)
	fired.clear()
	player.set_crew("brenner")


# --- Helpers -------------------------------------------------------------------------------

func _learn(crew_id: String, ids: Array) -> void:
	campaign.crew[crew_id].skills = ids
	player.apply_loadout(campaign.crew_bonus(crew_id))
	fired.clear()


## The player back at home, on his feet with full stamina, the foe `distance` ahead facing him.
func _stand(distance: float) -> void:
	for i in 120:
		if foe.state != foe.State.STAGGER:
			break
		await physics_frame
	_reset()
	_place(player, home)
	_place(foe, home + ahead * distance)
	foe.body.rotation.y = atan2(ahead.x, ahead.z)
	player.body.rotation.y = atan2(-ahead.x, -ahead.z)
	# Locked on, every swing aims at him (the headless cursor points anywhere).
	player._set_lock_target(foe)
	await _frames(2)


func _reset() -> void:
	for action in ["attack", "block", "shove", "dodge"]:
		Input.action_release(action)
	foe.bt_player.active = false
	foe._end_action()
	foe._walk_velocity = Vector3.ZERO
	foe._knockback = Vector3.ZERO
	foe.health = 500.0
	foe.guard_open_left = 0.0
	player._set_lock_target(null)
	player._guard_up = false
	player._enter_state(player.State.FREE)
	player.health = player.max_health
	player.stamina = player.max_stamina
	player._riposte_left = 0.0
	player._powder_left = 0.0
	player._cooldowns.clear()
	player._dodges_left = player.dodge_charges


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame


func _place(body: CharacterBody3D, at: Vector3) -> void:
	body.global_position = at
	body.velocity = Vector3.ZERO
	body.reset_physics_interpolation()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
