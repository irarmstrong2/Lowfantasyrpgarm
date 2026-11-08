extends SceneTree
## Headless smoke test: loads the main scene, swings at a dummy, dodges, and checks the results:
## momentum, combat, enemies, lock-on with strafing and rolls, the shield, binding and sprinting.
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
