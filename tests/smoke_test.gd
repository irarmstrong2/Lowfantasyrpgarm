extends SceneTree
## Headless smoke test: loads the main scene, swings at a dummy, dodges, and checks the results:
## momentum, combat, enemies, lock-on with strafing and rolls, the shield, binding and sprinting;
## then Nell on the same player: her chain, cuts from behind, the double roll, the catch and the kick.
## Run: godot --headless --path . -s res://tests/smoke_test.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/sandbox.tscn").instantiate()
	root.add_child(main)
	await _frames(30)

	var player: CharacterBody3D = main.get_node("PlayerRig/Player")
	var dummy: CharacterBody3D = main.get_node("Dummies/Dummy1")
	var failures: Array[String] = []
	# Only the two footmen take part here; the rest of the roster stands down so nobody wanders in.
	for other in ["Crossbowman", "ShockTrooper", "GangTough", "Officer"]:
		main.get_node("Enemies/" + other).bt_player.active = false

	# Animation: bones must actually move (a broken AnimationTree leaves everyone in bind pose).
	var footman: Node3D = main.get_node("Enemies/Footman1")
	for who: Node3D in [player, footman]:
		if _arm_from_rest(who.model) < 10.0:
			failures.append("%s is stuck in its bind pose (arm %.1f deg from rest)" % [who.name, _arm_from_rest(who.model)])
	var before_run := _arm_rotation(player.model)
	# Momentum: speed builds over several frames rather than snapping to full, and bleeds off when let go.
	var speeds: Array[float] = []
	Input.action_press("move_up")
	for i in 12:
		await physics_frame
		speeds.append(_planar_speed(player))
	Input.action_release("move_up")
	if rad_to_deg(_arm_rotation(player.model).angle_to(before_run)) < 5.0:
		failures.append("running did not animate the player")
	await physics_frame
	var coasting := _planar_speed(player)
	if speeds[0] > player.move_speed * 0.4 or speeds.max() < player.move_speed * 0.95:
		failures.append("movement did not ramp up to speed (m/s by frame: %s)" % _round_all(speeds))
	if coasting < player.move_speed * 0.5:
		failures.append("movement stopped dead when the key was let go (%.2f m/s a frame later)" % coasting)
	await _frames(20)
	if _planar_speed(player) > 0.05:
		failures.append("player never came to rest (%.2f m/s)" % _planar_speed(player))

	# Put the dummy wherever the (headless) cursor aims so the swing is pointed at it.
	var aim: Vector3 = player._mouse_aim_direction()
	if aim == Vector3.ZERO:
		aim = Vector3.FORWARD
	dummy.global_position = player.global_position + aim * 1.3
	await _frames(5)

	var before_swing := _arm_rotation(player.model)
	Input.action_press("attack")
	await _frames(1)
	Input.action_release("attack")
	await _frames(8)
	if not player.model._tree.get("parameters/shot/active") or rad_to_deg(_arm_rotation(player.model).angle_to(before_swing)) < 5.0:
		failures.append("the attack did not play a swing animation")
	await _frames(32)
	if dummy.health >= dummy.max_health:
		failures.append("attack did not damage the dummy (health %s)" % dummy.health)
	if player.stamina >= player.max_stamina:
		failures.append("attack did not spend stamina")
	if root.find_children("*", "Label3D", true, false).is_empty():
		failures.append("no damage number appeared")

	# An opening: a blow on a staggered dummy does x1.5; a riposte (just after a parry) x2 on top.
	if dummy.has_method("is_open"):
		dummy.global_position = player.global_position + player._body_forward() * 1.0
		var watching: bool = player.hitbox.monitoring
		player.hitbox.monitoring = true
		for i in 4:
			await physics_frame
		player._swing = {"damage": 4.0}
		player._hit_this_swing.clear()
		dummy.stagger(Vector3.ZERO, 3.0)
		var before: float = dummy.health
		player._apply_hits()
		var opening: float = before - dummy.health
		player._riposte_left = player.RIPOSTE_TIME
		player._hit_this_swing.clear()
		before = dummy.health
		player._apply_hits()
		var riposte: float = before - dummy.health
		var unit: float = 4.0 * player.damage_mult
		if not is_equal_approx(opening, unit * 1.5) or not is_equal_approx(riposte, unit * 3.0) or player._riposte_left > 0.0:
			failures.append("an opening does x1.5 and a riposte x2 more, once (opening %.1f, riposte %.1f, unit %.1f)" % [opening, riposte, unit])
		# The label over him says what's live: a riposte ready, then him reeling.
		var labels: Array = root.find_children("*", "CanvasLayer", true, false).filter(func(n: Node) -> bool: return n.has_method("_nearest"))
		player._riposte_left = 1.0
		await process_frame
		await process_frame
		var says_riposte: bool = not labels.is_empty() and labels[0]._words.text == "Riposte ×2"
		player._riposte_left = 0.0
		dummy.stagger(Vector3.ZERO, 2.0)
		await process_frame
		await process_frame
		var says_open: bool = not labels.is_empty() and labels[0]._words.text == "Open ×1.5"
		if not says_riposte or not says_open:
			failures.append("the label shows a ready riposte and an opening (riposte %s, open %s)" % [says_riposte, says_open])

		# The sixth skills: Iron wall's parry staggers every man close.
		player.iron_wall = true
		dummy._recover()
		dummy.global_position = player.global_position + player._body_forward() * 2.0
		player._parry_left = 0.2
		player._take_on_shield(10.0, dummy.global_position, null)
		var walled: bool = dummy.state == dummy.State.STAGGER
		player.iron_wall = false
		dummy._recover()
		if not walled:
			failures.append("Iron wall: a parry staggers the men close")

		# A smoke bomb: every man near reels; a bitter draught: all your wind back.
		dummy._recover()
		dummy.global_position = player.global_position + Vector3(2.0, 0, 0)
		var kit_items: Node = root.get_node("Items")
		var belt_before: Array = kit_items.belt.duplicate()
		kit_items.belt = [&"smoke_bomb", &"draught"]
		player._smoke()
		player.stamina = 10.0
		player._draught()
		if dummy.state != dummy.State.STAGGER or not is_equal_approx(player.stamina, player.max_stamina) or kit_items.belt != [&"", &""]:
			failures.append("a smoke bomb staggers the man near you and a draught fills your stamina (state %d, stamina %.0f)" % [dummy.state, player.stamina])
		kit_items.belt = belt_before
		dummy._recover()

		# Brenner's axe: its own heavier chain while he carries it, his sword's back after.
		var crew_before: String = player.crew_id
		player.set_crew("brenner")
		player.apply_loadout({"max_health": 100.0, "damage_mult": 1.0, "weapon_line": &"axe"})
		var axe_ok: bool = is_equal_approx(float(player.combo[0].damage), 21.0) and player.combo.size() == 3 and is_equal_approx(player.attack_cost, 18.0)
		player.apply_loadout({"max_health": 100.0, "damage_mult": 1.0, "weapon_line": &"sword"})
		if not axe_ok or not is_equal_approx(float(player.combo[0].damage), 15.0) or not is_equal_approx(player.attack_cost, 14.0):
			failures.append("the axe swaps in its own chain and the sword's comes back (axe %s, now %.0f)" % [axe_ok, player.combo[0].damage])
		player.set_crew(crew_before)

		# Call-ins: who answers, and Nell's stone turns everyone near round, once.
		var calls: GDScript = load("res://scripts/raid/crew_call.gd")
		var crew := {"brenner": {"level": 3}, "nell": {"level": 2}, "ravel": {"level": 4}}
		if calls.pick("brenner", crew) != "ravel" or calls.pick("ravel", crew) != "brenner" or calls.pick("brenner", {"brenner": {}}) != "":
			failures.append("a call-in goes to the highest level at home (%s, %s)" % [calls.pick("brenner", crew), calls.pick("ravel", crew)])
		var call: Node = calls.new()
		call.player = player
		call.helper = "nell"
		root.add_child(call)
		dummy.global_position = player.global_position + player._body_forward() * 3.0
		await physics_frame
		var first: bool = call.call_in()
		var second: bool = call.call_in()
		if not first or second or not dummy.is_open():
			failures.append("Nell's call-in staggers those near, once (first %s, second %s, open %s)" % [first, second, dummy.is_open()])
		call.queue_free()

		# Cleave: the heavy blow reaches a man off to the side, outside the sword's own reach.
		var side: Vector3 = player._body_forward().rotated(Vector3.UP, deg_to_rad(70.0))
		dummy.global_position = player.global_position + side * 1.9
		for i in 4:
			await physics_frame
		player._swing = {"damage": 4.0, "heavy": true}
		player._hit_this_swing.clear()
		before = dummy.health
		player._apply_hits()
		var missed: bool = is_equal_approx(before, dummy.health)
		player.cleave = true
		player._hit_this_swing.clear()
		player._apply_hits()
		player.cleave = false
		if not missed or is_equal_approx(before, dummy.health):
			failures.append("Cleave reaches the side only with the skill (without: missed %s; with: %.1f -> %.1f)" % [missed, before, dummy.health])
		player.hitbox.monitoring = watching
		player._swing = {}

	Input.action_press("dodge")
	await _frames(1)
	Input.action_release("dodge")
	await _frames(2)
	if player.state != player.State.DODGE:
		failures.append("dodge did not start (state %s)" % player.state)
	player.take_damage(50.0, Vector3.ZERO)
	if player.health < player.max_health:
		failures.append("player took damage during dodge i-frames")
	await _frames(30)

	var region: NavigationRegion3D = main.get_node("NavigationRegion3D")
	if region.navigation_mesh.get_polygon_count() == 0:
		failures.append("navmesh did not bake")

	# Enemy: dropped near the idle player, it should chase, telegraph, and land a hit.
	var enemy: CharacterBody3D = main.get_node("Enemies/Footman1")
	enemy.global_position = player.global_position + Vector3(5, 0, 0)
	var saw_telegraph := false
	for i in 300:
		await physics_frame
		saw_telegraph = saw_telegraph or enemy.telegraph.visible
		if player.health < player.max_health:
			break
	if not saw_telegraph:
		failures.append("enemy never telegraphed an attack")
	if player.health >= player.max_health:
		failures.append("enemy never hit the player (enemy at %s)" % enemy.global_position)
	await _frames(2)
	var vignette: ShaderMaterial = main.get_node("PlayerRig/HUD/Vignette").material
	if vignette.get_shader_parameter("intensity") <= 0.1:
		failures.append("hurt vignette did not show")

	# Poise break: one big hit staggers and pauses the behavior tree, then it recovers.
	enemy.take_damage(35.0, player.global_position)
	if enemy.state != enemy.State.STAGGER or enemy.bt_player.active:
		failures.append("enemy did not stagger (state %s)" % enemy.state)
	await _frames(int(enemy.stagger_time * 60) + 10)
	if enemy.state == enemy.State.STAGGER or not enemy.bt_player.active:
		failures.append("enemy did not recover from stagger")

	enemy.respawn_time = 0.0  # stays down: the checks below run longer than its respawn
	enemy.take_damage(999.0, player.global_position)
	if enemy.state != enemy.State.DEAD or enemy.collision_layer != 0:
		failures.append("enemy did not die")

	# Lock-on: with the first enemy dead, the second is the only candidate. Its AI is paused
	# so it can't stun the player mid-check.
	var enemy2: CharacterBody3D = main.get_node("Enemies/Footman2")
	var lock_cam: Node3D = main.get_node("PlayerRig/LockCam")
	var bars: Control = enemy2.get_node("Overhead/Bars")
	enemy2.bt_player.active = false
	enemy2.global_position = player.global_position + Vector3(0, 0, -6)
	await _frames(3)
	Input.action_press("lock_on")
	await _frames(1)
	Input.action_release("lock_on")
	await _frames(30)
	if player.lock_target != enemy2:
		failures.append("lock-on did not pick the nearby enemy")
	if lock_cam.priority <= main.get_node("PlayerRig/PlayerCam").priority or not lock_cam.is_active():
		failures.append("lock-on camera did not take over")
	if not player.lock_marker.visible:
		failures.append("lock marker not shown")
	if not bars.visible:
		failures.append("overhead bars hidden while locked on")
	var facing: Vector3 = -player.body.global_basis.z
	if facing.dot(player._flat_direction_to(enemy2)) < 0.9:
		failures.append("player does not face the lock target")

	await _locked_on_movement(player, enemy2, failures)
	await _shield(player, enemy2, failures)

	enemy2.take_damage(10.0, player.global_position)
	await _frames(2)
	if bars.get_node("Health").value >= 100.0:
		failures.append("health bar did not drop")

	enemy2.take_damage(999.0, player.global_position)
	await _frames(2)
	if player.lock_target != null or lock_cam.priority != 0:
		failures.append("lock did not release when the last target died")
	if bars.visible:
		failures.append("overhead bars still shown on a dead enemy")

	# Binding wounds: heals over a second, rooted; a hit cuts it short and the dressing is gone.
	await _frames(30)
	player.health = 50.0
	var dressings_before: int = player.dressings
	Input.action_press("bind")
	await _frames(1)
	Input.action_release("bind")
	await _frames(31)
	if player.state != player.State.BIND or player.dressings != dressings_before - 1:
		failures.append("binding did not start or use a dressing (state %s, dressings %d)" % [player.state, player.dressings])
	if player.health < 60.0 or player.health > 75.0:
		failures.append("binding should be about half done after half a second (health %.1f)" % player.health)
	player.take_damage(5.0, player.global_position + Vector3(1, 0, 0))
	var after_hit: float = player.health
	await _frames(40)
	if player.state == player.State.BIND or player.health > after_hit + 0.01:
		failures.append("a hit did not stop the binding (health %.1f -> %.1f)" % [after_hit, player.health])

	await _sprint(player, failures)
	await _nell(main, player, failures)
	_oddo(player, failures)

	if failures.is_empty():
		print("SMOKE TEST PASSED (dummy health %s, player health %s, navmesh polys %d)" % [
			dummy.health, player.health, region.navigation_mesh.get_polygon_count()])
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


## Locked on: holding sideways strafes while facing the target, and a roll picks its direction's clip.
func _locked_on_movement(player: CharacterBody3D, target: CharacterBody3D, failures: Array[String]) -> void:
	# Open floor (clear of the braziers, dummies and pillars, and out of lock range of the parked
	# roster), with the target straight up-screen so screen-left is square to the player's facing.
	var up_screen := Vector3(0, 0, -1).rotated(Vector3.UP, player.ISO_YAW)
	_place(player, Vector3(-1, 0, 16))
	_place(target, player.global_position + up_screen * 6.0)
	await _frames(20)
	Input.action_press("move_left")
	await _frames(14)
	var blend: Vector2 = player.model._tree.get("parameters/loco/blend_position")
	Input.action_release("move_left")
	if blend.x > -0.6 or absf(blend.y) > 0.35:
		failures.append("moving sideways while locked on did not blend to the left strafe (blend %s)" % blend)
	if player._body_forward().dot(player._flat_direction_to(target)) < 0.9:
		failures.append("player turned away from the lock target while strafing")
	await _frames(15)

	Input.action_press("move_right")
	Input.action_press("dodge")
	await _frames(1)
	Input.action_release("dodge")
	await _frames(3)
	var rolling: bool = player.state == player.State.DODGE
	var clip: String = player.model.current_action()
	var facing_mid_roll: float = player._body_forward().dot(player._flat_direction_to(target))
	Input.action_release("move_right")
	if not rolling or clip != "Dodge_Right":
		failures.append("a locked-on roll to the right played %s (rolling %s)" % [clip, rolling])
	if facing_mid_roll < 0.9:
		failures.append("player stopped facing the lock target mid-roll (dot %.2f)" % facing_mid_roll)
	await _frames(30)


## The shield: blocking costs stamina instead of health (frontal only), the guard breaks at 0
## stamina, the shove drives a footman back, and a timed parry staggers him.
func _shield(player: CharacterBody3D, footman: CharacterBody3D, failures: Array[String]) -> void:
	_place(footman, player.global_position + player._flat_direction_to(footman) * 1.4)
	player.stamina = player.max_stamina
	var heard := {"guard": [], "broken": 0}
	player.guard_changed.connect(func(up: bool) -> void: heard.guard.append(up))
	player.guard_broken.connect(func() -> void: heard.broken += 1)
	await _frames(10)
	Input.action_press("block")
	await _frames(20)  # well past the parry window
	var health: float = player.health
	var stamina: float = player.stamina
	if not player.is_guard_up() or heard.guard != [true]:
		failures.append("holding block did not raise the shield (guard_changed heard %s)" % [heard.guard])
	player.take_damage(20.0, footman.global_position, footman)
	if player.health != health or absf((stamina - player.stamina) - 16.0) > 0.5:
		failures.append("a blocked 20-damage blow cost %.1f health and %.1f stamina (want 0 and 16)" % [health - player.health, stamina - player.stamina])
	player.take_damage(10.0, player.global_position - player._body_forward() * 2.0)
	if player.health > health - 9.0:
		failures.append("a blow from behind was blocked (health %.1f -> %.1f)" % [health, player.health])
	Input.action_release("block")
	await _frames(40)

	# Guard break: a blow the stamina can't pay for drops it to 0 and staggers for 0.8 s, no health lost.
	Input.action_press("block")
	await _frames(20)
	player.stamina = 8.0
	health = player.health
	player.take_damage(20.0, footman.global_position, footman)
	var broke: bool = player.state == player.State.HURT and player.stamina <= 0.01 and player.health == health and heard.broken == 1
	Input.action_release("block")
	if not broke:
		failures.append("the guard did not break at 0 stamina (state %s, stamina %.1f, health %.1f -> %.1f)" % [player.state, player.stamina, health, player.health])
	await _frames(int(player.guard_break_time * 60.0) - 6)
	if player.state != player.State.HURT:
		failures.append("guard-break stagger ended early")
	await _frames(12)
	if player.state != player.State.FREE:
		failures.append("guard-break stagger never ended (state %s)" % player.state)

	# Shove: little damage, a lot of poise, and about 2 m of push.
	player.stamina = player.max_stamina
	_place(footman, player.global_position + player._flat_direction_to(footman) * 1.3)
	await _frames(15)
	var gap: float = player.global_position.distance_to(footman.global_position)
	var poise: float = footman.poise
	var foe_health: float = footman.health
	Input.action_press("shove")
	await _frames(1)
	Input.action_release("shove")
	await _frames(45)
	var pushed: float = player.global_position.distance_to(footman.global_position) - gap
	if pushed < 1.5:
		failures.append("the shove only opened the gap by %.2f m" % pushed)
	if poise - footman.poise < 24.0 or foe_health - footman.health < 4.0:
		failures.append("the shove did %.1f poise and %.1f health damage (want 25 and 5)" % [poise - footman.poise, foe_health - footman.health])
	if player.stamina > player.max_stamina - 15.0:
		failures.append("the shove cost no stamina (%.1f left)" % player.stamina)

	# Parry: raise the shield just before his thrust lands. No damage, no stamina, and he reels.
	player.stamina = player.max_stamina
	_place(footman, player.global_position + player._flat_direction_to(footman) * 1.4)
	await _frames(15)
	health = player.health
	stamina = player.stamina
	footman.start_action(&"thrust", player)
	await _frames(int(footman._action.windup * 60.0) - 6)
	Input.action_press("block")
	for i in 30:
		await physics_frame
		if footman.state == footman.State.STAGGER:
			break
	Input.action_release("block")
	if footman.state != footman.State.STAGGER:
		failures.append("a timed parry did not stagger the footman (state %s)" % footman.state)
	if player.health < health or player.stamina < stamina - 0.01:
		failures.append("the parried thrust still cost %.1f health and %.1f stamina" % [health - player.health, stamina - player.stamina])
	await _frames(5)


## Sprint: faster, 12 stamina a second with no regeneration, a running thrust, and no start when winded.
func _sprint(player: CharacterBody3D, failures: Array[String]) -> void:
	await _frames(40)
	_place(player, Vector3(0, 0, 8))
	player.stamina = player.max_stamina
	Input.action_press("sprint")
	Input.action_press("move_up")
	await _frames(60)
	var speed := _planar_speed(player)
	var drained: float = player.max_stamina - player.stamina
	if not player.is_sprinting() or speed < player.move_speed * 1.35:
		failures.append("sprint did not speed up (%.2f m/s, sprinting %s)" % [speed, player.is_sprinting()])
	if drained < 10.0 or drained > 14.0:
		failures.append("a second of sprinting drained %.1f stamina (want about 12)" % drained)

	Input.action_press("attack")
	await _frames(1)
	Input.action_release("attack")
	var fastest := 0.0
	for i in 15:
		await physics_frame
		fastest = maxf(fastest, _planar_speed(player))
	if player.model.current_action() != "1H_Melee_Attack_Stab" or fastest < 8.5:
		failures.append("attacking out of a sprint did not lunge into a running thrust (%s, %.1f m/s)" % [player.model.current_action(), fastest])
	Input.action_release("sprint")
	Input.action_release("move_up")
	await _frames(60)

	# Running dry ends the sprint, and holding Shift won't start it again.
	_place(player, Vector3(0, 0, 8))
	var spent := {"count": 0}
	player.sprint_spent.connect(func() -> void: spent.count += 1)
	player.stamina = player.max_stamina
	Input.action_press("sprint")
	Input.action_press("move_up")
	await _frames(5)
	player.stamina = 0.05
	await _frames(60)
	if spent.count != 1 or player.is_sprinting():
		failures.append("running dry did not end the sprint for good (sprint_spent %d, sprinting %s, stamina %.1f)" % [spent.count, player.is_sprinting(), player.stamina])
	Input.action_release("sprint")
	Input.action_release("move_up")
	await _frames(20)

	player._spend_stamina(player.stamina - 5.0)  # winded, and regeneration paused for 0.7 s
	Input.action_press("sprint")
	Input.action_press("move_up")
	await _frames(20)
	if player.is_sprinting() or _planar_speed(player) > player.move_speed * 1.05:
		failures.append("sprint started below %.0f stamina" % player.sprint_min_stamina)
	Input.action_release("sprint")
	Input.action_release("move_up")
	await _frames(10)


## Nell (CrewData, put on the same player with set_crew): the Rogue with two knives and her
## numbers, the four-cut chain, a cut from behind, the double roll, the catch (a parry, one
## pressed too early, and a bolt knocked away) and the kick. First, Brenner's entry in CrewData
## must match the player's own moves and numbers, so sending him through set_crew changes nothing.
## Oddo: no shield, a three-step chain ending in the heavy spin, and his polearm reaches further;
## back on Brenner the reach is a sword's again.
func _oddo(player: CharacterBody3D, failures: Array[String]) -> void:
	player.set_crew("oddo")
	var shape: BoxShape3D = (player.hitbox.get_child(0) as CollisionShape3D).shape
	if player.has_shield or player.combo.size() != 3 or not player.combo[2].get("heavy", false) or shape.size.z <= player.HIT_DEPTH * 1.2:
		failures.append("Oddo: no shield, three strikes ending heavy, long reach (depth %.2f)" % shape.size.z)
	# Ravel: no shield, two more belt slots, and his brews.
	player.set_crew("ravel")
	var campaign: Node = player.get_node("/root/Campaign")
	if player.has_shield or int(campaign.crew_bonus("ravel").belt_slots) < 2 or CrewData.get_crew("ravel").get("brews", {}).is_empty():
		failures.append("Ravel: no shield, two more belt slots and his brews")
	player.set_crew("brenner")
	if not is_equal_approx(shape.size.z, player.HIT_DEPTH):
		failures.append("Brenner's reach is a sword's again (%.2f)" % shape.size.z)


func _nell(main: Node, player: CharacterBody3D, failures: Array[String]) -> void:
	var brenner: Dictionary = CrewData.get_crew("brenner")
	var same: bool = brenner.combo == player.COMBO and brenner.thrust == player.SPRINT_THRUST and brenner.f_move == player.SHOVE \
		and is_equal_approx(brenner.max_health, 100.0) and is_equal_approx(brenner.max_stamina, 100.0) \
		and is_equal_approx(brenner.attack_cost, player.attack_cost) and is_equal_approx(brenner.dodge_cost, player.dodge_cost) \
		and brenner.has_shield and brenner.dodge_charges == 1 and is_equal_approx(brenner.speed_mult, 1.0) \
		and player.model.model.resource_path == brenner.model and player.model.gear == PackedStringArray(brenner.gear) \
		and player.model.hidden_parts == PackedStringArray(brenner.hidden) and player.model.tint.is_equal_approx(brenner.tint)
	if not same:
		failures.append("CrewData's Brenner no longer matches the player's own moves, numbers and model")
	var heard := {"parried": 0, "guard": 0}
	player.blocked.connect(func(parried: bool) -> void: heard.parried += (1 if parried else 0))
	player.guard_changed.connect(func(_up: bool) -> void: heard.guard += 1)
	var frame: Control = main.get_node("PlayerRig/HUD").frame
	if frame._rolls.visible:
		failures.append("Brenner's HUD shows roll pips")

	await _frames(30)
	_place(player, Vector3(-1, 0, 16))
	player.set_crew("nell")
	await _frames(10)
	# Her HUD (cycle 4 frame 3): two roll pips under the stamina bar, both lit.
	var pips: Array = frame._rolls.get_children()
	if not frame._rolls.visible or pips.size() != 2 or not pips.all(func(pip: Control) -> bool: return pip.lit):
		failures.append("Nell's HUD lacks two lit roll pips (%d)" % pips.size())
	var knives: Array = player.model.find_children("Knife*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.is_visible_in_tree())
	var shields: Array = player.model.find_children("Round_Shield", "MeshInstance3D", true, false)
	var nell: Dictionary = CrewData.get_crew("nell")
	if player.crew_id != "nell" or player.has_shield or not is_equal_approx(player.max_health, nell.max_health) or not is_equal_approx(player.health, nell.max_health) \
			or not is_equal_approx(player.move_speed, 5.5 * nell.speed_mult) or player.dodge_charges != 2:
		failures.append("set_crew did not give Nell her numbers (health %.0f, speed %.2f, shield %s, rolls %d)" % [player.max_health, player.move_speed, player.has_shield, player.dodge_charges])
	if knives.size() != 2 or not shields.is_empty() or player.model.model.resource_path != "res://assets/characters/Rogue.glb":
		failures.append("Nell's model is not the Rogue with two knives (knives %d, shields %d)" % [knives.size(), shields.size()])
	if _arm_from_rest(player.model) < 10.0:
		failures.append("Nell's rebuilt model is stuck in its bind pose")
	var hud_names: Array = main.get_node("PlayerRig/HUD").find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == "Nell Quarry")
	if hud_names.is_empty():
		failures.append("the HUD does not show Nell's name")

	# A footman to cut at, standing still (no behaviour tree) with health to spare.
	var foe: CharacterBody3D = load("res://scenes/enemies/footman.tscn").instantiate()
	main.get_node("Enemies").add_child(foe)
	foe.bt_player.active = false
	foe.respawn_time = 0.0
	var ahead := Vector3(0, 0, -1).rotated(Vector3.UP, player.ISO_YAW)
	await _stand(foe, player, ahead * 1.3, true)
	player._set_lock_target(foe)
	await _frames(10)

	# The chain: four cuts, the fourth the heavy one; each click lands while the cut before is still going.
	# (Openings off while the base numbers are measured: the chain staggers him partway.)
	foe.health = 500.0
	player.stamina = player.max_stamina
	player.opening_mult = 1.0
	var clips: Array[String] = await _chain_cuts(player)
	player.opening_mult = 1.5
	var want: Array[String] = ["Dualwield_Melee_Attack_Slice", "Dualwield_Melee_Attack_Stab", "Dualwield_Melee_Attack_Slice", "Dualwield_Melee_Attack_Chop"]
	if clips != want:
		failures.append("Nell's chain played %s (want %s)" % [clips, want])
	var chain_damage: float = nell.combo.reduce(func(sum: float, cut: Dictionary) -> float: return sum + cut.damage, 0.0)
	if absf((500.0 - foe.health) - chain_damage) > 0.01 or absf((player.max_stamina - player.stamina) - 4.0 * nell.attack_cost) > 1.0:
		failures.append("Nell's four cuts did %.1f damage for %.1f stamina (want %.0f, for %.0f)" % [500.0 - foe.health, player.max_stamina - player.stamina, chain_damage, 4.0 * nell.attack_cost])

	# From behind: half as much again (within 60 degrees of his back). The faint "From behind"
	# shows over him first, and the strike is counted towards it fading for good.
	var campaign: Node = root.get_node("Campaign")
	campaign.flags.erase("behind_strikes")
	await _stand(foe, player, ahead * 1.3, false)
	await _frames(30)
	var labels: Array = frame.find_children("*", "CanvasLayer", true, false).filter(func(n: Node) -> bool: return n.has_method("_target"))
	var shown: bool = not labels.is_empty() and labels[0]._box.visible and labels[0]._words.text == "From behind ×1.5"
	var before: float = foe.health
	await _tap("attack")
	await _frames(30)
	var behind_cut: float = before - foe.health
	if not shown or int(campaign.flags.get("behind_strikes", 0)) != 1:
		failures.append("the From behind label was not shown or the strike not counted (shown %s, counted %s)" % [shown, campaign.flags.get("behind_strikes", 0)])
	campaign.flags["behind_strikes"] = 5
	await _frames(30)
	# (It may still say "Open" or "Riposte" over him: those are live, not a lesson.)
	if labels.is_empty() or (labels[0]._box.visible and labels[0]._words.text.begins_with("From behind")):
		failures.append("the From behind label still shows after a handful of strikes")
	await _stand(foe, player, ahead * 1.3, true)
	before = foe.health
	await _tap("attack")
	await _frames(30)
	var front_cut: float = before - foe.health
	var first_cut: float = nell.combo[0].damage
	if not is_equal_approx(behind_cut, first_cut * 1.5) or not is_equal_approx(front_cut, first_cut):
		failures.append("a cut from behind did %.1f and from the front %.1f (want %.1f and %.1f)" % [behind_cut, front_cut, first_cut * 1.5, first_cut])

	_place(foe, Vector3(-1, 0, 16) + Vector3(7, 0, 7))  # out of the way of the rolls
	await _double_roll(player, failures)
	await _catch(main, player, foe, ahead, heard, failures)

	# The kick: a scratch, but it knocks the wind out of a footman and puts about a metre between you.
	await _stand(foe, player, ahead * 1.3, true)
	player.stamina = player.max_stamina
	player._riposte_left = 0.0  # the catch just before would make the kick a riposte
	var gap: float = player.global_position.distance_to(foe.global_position)
	before = foe.health
	await _tap("shove")
	var kicked: String = player.model.current_action()
	var kick_cost: float = player.max_stamina - player.stamina
	var reeled := false
	for i in 45:
		await physics_frame
		reeled = reeled or foe.state == foe.State.STAGGER
	var pushed: float = player.global_position.distance_to(foe.global_position) - gap
	if kicked != "Unarmed_Melee_Attack_Kick" or not reeled or absf((before - foe.health) - nell.f_move.damage) > 0.01:
		failures.append("the kick (%s) did %.1f damage, staggered %s (want %.0f and a stagger)" % [kicked, before - foe.health, reeled, nell.f_move.damage])
	if pushed < 0.5 or pushed > 1.8:
		failures.append("the kick opened the gap by %.2f m (want about 1)" % pushed)
	if absf(kick_cost - nell.f_move.cost) > 0.5:
		failures.append("the kick cost %.1f stamina (want %.0f)" % [kick_cost, nell.f_move.cost])
	if heard.guard != 0 or player.is_guard_up():
		failures.append("Nell raised a shield she doesn't have")
	await _nell_skills(player, foe, ahead, failures)
	player._set_lock_target(null)
	foe.queue_free()
	await _frames(5)


## The whole chain: clicks once each cut's wind-up is past, so the next is queued. Returns the
## clips played, in order.
func _chain_cuts(player: CharacterBody3D) -> Array[String]:
	var clips: Array[String] = []
	var swing: Dictionary = {}
	await _tap("attack")
	for i in 240:
		if player.state == player.State.ATTACK:
			if not is_same(player._swing, swing):
				swing = player._swing
				clips.append(player.model.current_action())
			if swing.has("next") and not player._attack_queued and player._state_time > swing.windup:
				await _tap("attack")
				continue
		elif not clips.is_empty():
			break
		await physics_frame
	return clips


## Her skills, learned in the campaign and put on the player by apply_loadout(): Quick hands and
## Flurry, Red ribbon, Blind side and Ghost, and Long roll.
func _nell_skills(player: CharacterBody3D, foe: CharacterBody3D, ahead: Vector3, failures: Array[String]) -> void:
	var campaign: Node = root.get_node("Campaign")
	var base: Dictionary = CrewData.get_crew("nell")
	campaign.add_crew("nell")
	var nell: Dictionary = campaign.crew.nell
	var learn := func(ids: Array) -> void:
		nell.skills = ids
		player.apply_loadout(campaign.crew_bonus("nell"))

	# Flurry, with cuts 3 cheaper: the fourth lands twice. (Nimble fingers is a move now, Kick-in;
	# a Light-tempered blade still takes 3 off a swing.)
	learn.call([&"nell_flurry"])
	player.swing_discount = 3.0
	await _stand(foe, player, ahead * 1.3, true)
	player._set_lock_target(foe)
	await _frames(5)
	foe.health = 500.0
	player.stamina = player.max_stamina
	player.opening_mult = 1.0
	player._riposte_left = 0.0
	await _chain_cuts(player)
	player.opening_mult = 1.5
	var want: float = base.combo.reduce(func(sum: float, cut: Dictionary) -> float: return sum + cut.damage, 0.0) + base.combo[3].damage
	if absf((500.0 - foe.health) - want) > 0.01 or absf((player.max_stamina - player.stamina) - 4.0 * (base.attack_cost - 3.0)) > 1.0:
		failures.append("with Nimble fingers and Flurry the chain did %.1f for %.1f stamina (want %.0f for %.0f)" % [500.0 - foe.health, player.max_stamina - player.stamina, want, 4.0 * (base.attack_cost - 3.0)])

	# Red ribbon: a cut, then 2 a second for three seconds, and no more.
	learn.call([&"nell_red_ribbon"])
	await _stand(foe, player, ahead * 1.3, true)
	foe.health = 500.0
	await _tap("attack")
	await _frames(205)
	var bled: float = 500.0 - foe.health
	await _frames(70)
	if absf(bled - (base.combo[0].damage + 6.0)) > 0.01 or not is_equal_approx(500.0 - foe.health, bled):
		failures.append("with Red ribbon a cut did %.1f in all, then %.1f (want %.0f: the cut and 3 x 2)" % [bled, 500.0 - foe.health, base.combo[0].damage + 6.0])

	# Blind side and Ghost: from behind is three quarters more; a blow rolled through sets up the next
	# cut the same way, even from the front, once.
	# (Slip has Ghost's place in her tree; Ghost's code stays, set here by hand.)
	learn.call([&"nell_blind_side"])
	player.ghost = true
	await _stand(foe, player, ahead * 1.3, false)
	var before: float = foe.health
	await _tap("attack")
	await _frames(30)
	var behind_cut: float = before - foe.health
	await _stand(foe, player, ahead * 1.3, true)
	await _tap("dodge")
	var health: float = player.health
	player.take_damage(10.0, foe.global_position, foe)
	var primed: bool = player._ghost_ready and player.health == health
	await _frames(40)
	await _stand(foe, player, ahead * 1.3, true)
	before = foe.health
	await _tap("attack")
	await _frames(30)
	var ghost_cut: float = before - foe.health
	before = foe.health
	await _tap("attack")
	await _frames(30)
	var plain_cut: float = before - foe.health
	var first: float = base.combo[0].damage
	if not is_equal_approx(behind_cut, first * 1.75) or not primed or not is_equal_approx(ghost_cut, first * 1.75) or not is_equal_approx(plain_cut, first):
		failures.append("Blind side and Ghost: behind %.1f, primed %s, after the roll %.1f, then %.1f (want %.2f, true, %.2f, %.1f)" % [behind_cut, primed, ghost_cut, plain_cut, first * 1.75, first * 1.75, first])

	# Long roll: a fifth further.
	_place(foe, Vector3(-1, 0, 16) + Vector3(7, 0, 7))
	learn.call([])
	var plain_roll: float = await _roll_distance(player)
	learn.call([&"nell_long_roll"])
	var long_roll: float = await _roll_distance(player)
	if absf(long_roll / maxf(plain_roll, 0.01) - 1.2) > 0.06:
		failures.append("Long roll carried her %.2f m against %.2f m (want a fifth further)" % [long_roll, plain_roll])
	learn.call([])


func _roll_distance(player: CharacterBody3D) -> float:
	player._set_lock_target(null)
	_place(player, Vector3(-1, 0, 16))
	# Up the screen, over the open floor the lock-on checks use.
	player.body.rotation.y = player._yaw_for(Vector3(0, 0, -1).rotated(Vector3.UP, player.ISO_YAW))
	await _frames(60)
	var from: Vector3 = player.global_position
	await _tap("dodge")
	for i in 40:
		if player.state != player.State.DODGE:
			break
		await physics_frame
	return Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length()


## The double roll: a second may start once the first is past halfway, both cost stamina, a third
## has to wait, and the rolls come back 0.8 s after the last one.
func _double_roll(player: CharacterBody3D, failures: Array[String]) -> void:
	player._set_lock_target(null)
	_place(player, Vector3(-1, 0, 16))
	await _frames(60)
	player.stamina = player.max_stamina
	await _tap("dodge")
	var first_ran := 0.0
	var chained := false
	for i in 30:
		if i == 6:
			Input.action_press("dodge")
		elif i == 7:
			Input.action_release("dodge")
		var t: float = player._state_time
		await physics_frame
		if player.state == player.State.DODGE and player._state_time < t:
			chained = true
			first_ran = t
			break
	if not chained or first_ran < player.dodge_time * 0.5 - 0.02:
		failures.append("Nell's second roll did not follow the first past halfway (chained %s after %.2f s)" % [chained, first_ran])
	if absf((player.max_stamina - player.stamina) - 2.0 * player.dodge_cost) > 1.0:
		failures.append("two rolls cost %.1f stamina (want %.0f each)" % [player.max_stamina - player.stamina, player.dodge_cost])
	# A third press, mid-roll, with nothing left: no third roll.
	await _frames(8)
	await _tap("dodge")
	var third := false
	for i in 20:
		var t: float = player._state_time
		await physics_frame
		third = third or (player.state == player.State.DODGE and player._state_time < t)
	if third:
		failures.append("a third roll started with both spent")
	# Landed: nothing until 0.8 s after the last roll.
	await _frames(5)
	await _tap("dodge")
	await _frames(2)
	if player.state == player.State.DODGE:
		failures.append("a roll started straight after both were spent")
	await _frames(50)
	await _tap("dodge")
	await _frames(2)
	if player.state != player.State.DODGE:
		failures.append("the rolls never came back (state %s, %d left)" % [player.state, player._dodges_left])
	await _frames(40)


## The catch: right mouse just before a thrust lands turns it aside and staggers the footman, at
## no cost; pressed too early it has gone by the time the blow lands. A bolt caught is knocked away.
func _catch(main: Node, player: CharacterBody3D, foe: CharacterBody3D, ahead: Vector3, heard: Dictionary, failures: Array[String]) -> void:
	await _stand(foe, player, ahead * 1.4, true)
	player._set_lock_target(foe)
	await _frames(10)
	var health: float = player.health
	var stamina: float = player.stamina
	var parried: int = heard.parried
	foe.start_action(&"thrust", player)
	await _frames(int(foe._action.windup * 60.0) - 6)
	await _tap("block")
	var reeled := false
	for i in 30:
		await physics_frame
		reeled = reeled or foe.state == foe.State.STAGGER
	if not reeled or player.health < health or player.stamina < stamina - 0.01 or heard.parried != parried + 1:
		failures.append("a timed catch did not turn the thrust aside (staggered %s, health %.1f -> %.1f, caught %d)" % [reeled, health, player.health, heard.parried - parried])

	# Too early: the window has shut and she's still recovering when the point arrives.
	await _stand(foe, player, ahead * 1.4, true)
	await _frames(10)
	health = player.health
	foe.start_action(&"thrust", player)
	await _frames(int(foe._action.windup * 60.0) - 27)
	await _tap("block")
	var hurt := false
	for i in 40:
		await physics_frame
		hurt = hurt or player.state == player.State.HURT
	if player.health >= health or not hurt:
		failures.append("a catch pressed 0.45 s early still stopped the thrust (health %.1f -> %.1f)" % [health, player.health])
	await _frames(40)

	# A bolt flying into the window is knocked away.
	await _stand(foe, player, ahead * 6.0, true)
	await _frames(10)
	health = player.health
	parried = heard.parried
	var facing: Vector3 = player._body_forward()
	await _tap("block")
	var bolt: Area3D = load("res://scenes/enemies/bolt.tscn").instantiate()
	bolt.direction = -facing
	main.add_child(bolt)
	bolt.global_position = player.global_position + Vector3.UP * 1.1 + facing * 2.2
	await _frames(12)
	if player.health < health or heard.parried != parried + 1 or is_instance_valid(bolt):
		failures.append("a bolt caught in the window was not knocked away (health %.1f -> %.1f)" % [health, player.health])
	await _frames(40)


## Stands `foe` at `offset` from the player, square on to her (or turned away), once it's done
## reeling. A stagger restarts its behaviour tree, so that goes off again.
func _stand(foe: CharacterBody3D, player: CharacterBody3D, offset: Vector3, facing_her: bool) -> void:
	for i in 120:
		if foe.state != foe.State.STAGGER:
			break
		await physics_frame
	foe.bt_player.active = false
	foe._end_action()  # whatever the restarted tree began
	foe._walk_velocity = Vector3.ZERO
	foe._knockback = Vector3.ZERO
	_place(foe, player.global_position + offset)
	var look: Vector3 = -offset if facing_her else offset
	foe.body.rotation.y = atan2(-look.x, -look.z)
	await _frames(2)


## A key press and release; returns once the player has acted on it (a press registers on the
## frame after it's made).
func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame


func _place(body: CharacterBody3D, at: Vector3) -> void:
	body.global_position = at
	body.velocity = Vector3.ZERO
	body.reset_physics_interpolation()


func _planar_speed(body: CharacterBody3D) -> float:
	return Vector2(body.velocity.x, body.velocity.z).length()


func _round_all(values: Array[float]) -> String:
	return ", ".join(values.map(func(v: float) -> String: return "%.1f" % v))


func _arm_rotation(model: Node3D) -> Quaternion:
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	return skeleton.get_bone_pose_rotation(skeleton.find_bone("upperarm.r"))


func _arm_from_rest(model: Node3D) -> float:
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var bone := skeleton.find_bone("upperarm.r")
	return rad_to_deg(skeleton.get_bone_pose_rotation(bone).angle_to(skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()))


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
