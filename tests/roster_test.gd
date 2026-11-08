extends SceneTree
## Headless checks for the tier 1 enemy roster in the sandbox arena.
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
