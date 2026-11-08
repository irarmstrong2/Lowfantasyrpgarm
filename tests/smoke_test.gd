extends SceneTree
## Headless smoke test: loads the main scene, swings at a dummy, dodges, and checks the results.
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

	# Animation: bones must actually move (a broken AnimationTree leaves everyone in bind pose).
	var footman: Node3D = main.get_node("Enemies/Footman1")
	for who: Node3D in [player, footman]:
		if _arm_from_rest(who.model) < 10.0:
			failures.append("%s is stuck in its bind pose (arm %.1f deg from rest)" % [who.name, _arm_from_rest(who.model)])
	var before_run := _arm_rotation(player.model)
	Input.action_press("move_up")
	await _frames(12)
	Input.action_release("move_up")
	if rad_to_deg(_arm_rotation(player.model).angle_to(before_run)) < 5.0:
		failures.append("running did not animate the player")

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

	if failures.is_empty():
		print("SMOKE TEST PASSED (dummy health %s, player health %s, navmesh polys %d)" % [
			dummy.health, player.health, region.navigation_mesh.get_polygon_count()])
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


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
