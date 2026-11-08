extends SceneTree
## Headless checks for the enemy roster (the Waterside's, and Low Town's grenadier) in the
## sandbox arena.
## Run: godot --headless --path . -s res://tests/roster_test.gd

var failures: Array[String] = []
var main: Node
var player: CharacterBody3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	main = load("res://scenes/sandbox.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	player = main.get_node("PlayerRig/Player")
	for enemy in main.get_node("Enemies").get_children():
		enemy.bt_player.active = false

	await _crossbowman()
	await _shock_trooper()
	await _gang_tough()
	await _officer()
	await _grenadier()
	await _burning_ground()

	if failures.is_empty():
		print("ROSTER TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _crossbowman() -> void:
	var cb: CharacterBody3D = _place("Crossbowman", player.global_position + Vector3(3.5, 0, 0))
	cb.bt_player.active = true
	var furthest := 0.0
	for i in 400:
		await physics_frame
		furthest = maxf(furthest, cb.global_position.distance_to(player.global_position))
		if cb.last_shot_direction != Vector3.ZERO:
			break
	if furthest < 5.5:
		failures.append("crossbowman did not back off (furthest %.1f m)" % furthest)
	if cb.last_shot_direction == Vector3.ZERO:
		failures.append("crossbowman never fired")
	elif cb.last_shot_direction.dot(cb.last_aim_direction) < 0.999:
		failures.append("bolt left the aim line (dot %.4f)" % cb.last_shot_direction.dot(cb.last_aim_direction))
	_retire(cb)


func _shock_trooper() -> void:
	# Charge straight down the x = 7 line into the pillar at (7, 0, -7).
	var trooper: CharacterBody3D = _place("ShockTrooper", Vector3(7, 0, -1))
	var mark := Marker3D.new()
	main.add_child(mark)
	mark.global_position = Vector3(7, 0, -12)
	trooper.start_action(&"charge", mark)
	if not trooper.lane.visible:
		failures.append("trooper charge lane not shown")
	for i in 150:
		await physics_frame
		if trooper.stunned_by_wall:
			break
	if not trooper.stunned_by_wall or trooper.state != trooper.State.STAGGER:
		failures.append("trooper was not stunned by the wall (at %s)" % trooper.global_position)
	elif trooper.stagger_duration < trooper.wall_stun_time:
		failures.append("wall stun shorter than wall_stun_time")
	_retire(trooper)


func _gang_tough() -> void:
	var tough: CharacterBody3D = _place("GangTough", player.global_position + Vector3(2, 0, 0))
	tough.bt_player.active = true
	await _frames(5)
	tough.take_damage(25.0, player.global_position)
	if not tough.fleeing:
		failures.append("tough did not lose his nerve at %.0f health" % tough.health)
	var start: float = tough.global_position.distance_to(player.global_position)
	await _frames(150)
	var later: float = tough.global_position.distance_to(player.global_position)
	if later < start + 2.0:
		failures.append("tough did not run (%.1f m -> %.1f m)" % [start, later])
	_retire(tough)


func _officer() -> void:
	var officer: CharacterBody3D = _place("Officer", player.global_position + Vector3(0, 0, -2))
	var before: float = player.health
	officer.bt_player.active = true
	var barked := false
	for i in 240:
		await physics_frame
		for label: Label3D in root.find_children("*", "Label3D", true, false):
			barked = barked or label.text in ["Back, you dogs!", "Give them room to die!", "Again!", "Hold still!", "There you are.", "For the Confederacy!"]
		if player.health < before:
			break
	if player.health >= before:
		failures.append("officer never landed a hit")
	if not barked:
		failures.append("officer never called out an attack")
	_retire(officer)


## The Varn grenadier (Low Town): backs off to his range and winds up a throw with a ring on the
## ground where the pot will land; the pot bursts there, hurting and staggering the player inside.
## Rolling out of the next ring leaves the player untouched.
func _grenadier() -> void:
	player.health = player.max_health
	var grenadier: CharacterBody3D = load("res://scenes/enemies/grenadier.tscn").instantiate()
	main.get_node("Enemies").add_child(grenadier)
	grenadier.global_position = player.global_position + Vector3(3.5, 0, 0)
	grenadier.reset_physics_interpolation()
	grenadier.bt_player.active = true
	if not is_equal_approx(grenadier.max_health, 50.0) or grenadier.max_poise > 20.0:
		failures.append("grenadier isn't the light 50-health thrower (%.0f health, %.0f poise)" % [grenadier.max_health, grenadier.max_poise])
	var furthest := 0.0
	var pot: Node3D = null
	for i in 600:
		await physics_frame
		furthest = maxf(furthest, grenadier.global_position.distance_to(player.global_position))
		if grenadier.winding_up() and is_instance_valid(grenadier.pot):
			pot = grenadier.pot
			break
	if furthest < 5.5:
		failures.append("grenadier did not back off (furthest %.1f m)" % furthest)
	if pot == null:
		failures.append("grenadier never wound up a throw")
		_retire(grenadier)
		return
	var flat := Vector2(pot.target.x - player.global_position.x, pot.target.z - player.global_position.z)
	if not (pot._ring.visible and flat.length() < 1.0):
		failures.append("no ring under the player when the throw winds up (%.1f m off)" % flat.length())
	if pot.lands_in < 0.9 or pot.lands_in > 1.3:
		failures.append("the ring should show about a second before the pot lands (%.2f s)" % pot.lands_in)
	# The burst: it hurts and knocks the player off balance.
	var before: float = player.health
	var hurt_seen := false
	for i in 120:
		await physics_frame
		if pot.landed:
			hurt_seen = player.state == player.State.HURT
			break
	if not pot.landed:
		failures.append("the pot never landed")
	elif player.health >= before or not hurt_seen:
		failures.append("the burst didn't hurt and stagger the player (health %.0f -> %.0f, hurt %s)" % [before, player.health, hurt_seen])

	# The next throw, away from the first fire: roll out of the ring as soon as it's down, and
	# nothing lands on you.
	await _frames(20)
	player.global_position = pot.global_position + Vector3(0, 0.1, 6.0)
	player.reset_physics_interpolation()
	await _frames(20)
	player.health = player.max_health
	var thrown: int = grenadier.throws
	var next: Node3D = null
	for i in 600:
		await physics_frame
		if grenadier.winding_up() and is_instance_valid(grenadier.pot) and grenadier.pot != pot:
			next = grenadier.pot
			break
	if next == null:
		failures.append("grenadier didn't throw again (%d throws)" % thrown)
		_retire(grenadier)
		return
	await _frames(1)
	var away: Vector3 = (player.global_position - grenadier.global_position).cross(Vector3.UP).normalized()
	player._start_dodge(away)
	before = player.health
	for i in 120:
		await physics_frame
		if next.landed:
			break
	var out := Vector2(next.global_position.x - player.global_position.x, next.global_position.z - player.global_position.z).length()
	if not next.landed or player.health < before or out <= 2.2:
		failures.append("rolling out of the ring didn't avoid the pot (landed %s, %.1f m out, health %.0f -> %.0f)" % [next.landed, out, before, player.health])
	# A grenadier knocked off balance mid-throw keeps the pot; its ring goes.
	await _frames(30)
	for i in 600:
		await physics_frame
		if grenadier.winding_up() and is_instance_valid(grenadier.pot) and grenadier.pot != next:
			break
	var held: Node3D = grenadier.pot
	if held == null or not grenadier.winding_up():
		failures.append("grenadier didn't wind up a third throw")
	else:
		grenadier.stagger(Vector3.ZERO, 0.5)
		await _frames(2)
		if is_instance_valid(held) and not held.is_queued_for_deletion():
			failures.append("a staggered grenadier still threw his pot")
	_retire(grenadier)


## Burning ground: each tick hurts whoever stands in the ring; Sorn's apron (the "burn_taken"
## meta the raid sets from the crew's gear) halves it.
func _burning_ground() -> void:
	await _frames(240)  # the last fires go out
	var ticks: Array[float] = []
	for mult: float in [1.0, 0.5]:
		player.set_meta(&"burn_taken", mult)
		var pot: Node3D = load("res://scripts/enemies/grenade.gd").new()
		main.add_child(pot)
		pot.aim(player.global_position, 0.05)
		pot.release(player.global_position + Vector3.UP * 2.0, 0.05)
		for i in 10:
			await physics_frame
			if pot.landed:
				break
		# After the burst, hold the player in the middle and take one tick of burning.
		var at := player.global_position
		await _frames(12)
		player.global_position = at
		player.health = player.max_health
		for i in 40:
			await physics_frame
			player.global_position = at
			if player.health < player.max_health:
				break
		ticks.append(player.max_health - player.health)
		await _frames(260)
	player.remove_meta(&"burn_taken")
	if ticks.size() != 2 or ticks[0] <= 0.0 or not is_equal_approx(ticks[1], ticks[0] * 0.5):
		failures.append("burning ground should hurt, and half as much in Sorn's apron (ticks %s)" % [ticks])


func _place(enemy_name: String, at: Vector3) -> CharacterBody3D:
	var enemy: CharacterBody3D = main.get_node("Enemies/" + enemy_name)
	enemy.global_position = at
	enemy.reset_physics_interpolation()
	return enemy


## Parks a tested enemy far away so it can't interfere with the next check.
func _retire(enemy: CharacterBody3D) -> void:
	enemy.bt_player.active = false
	enemy.global_position = Vector3(20, 0, 20) + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
	enemy.reset_physics_interpolation()
	await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
