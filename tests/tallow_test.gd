extends SceneTree
## The Tallow lad and his grease pot: the pot comes in on a ring like a fire pot, leaves the
## ground slick for six seconds and hurts nobody; on the slick the player moves at half speed
## and can't roll.
##   godot --headless --path . -s res://tests/tallow_test.gd

const POT_PATH := "res://scripts/enemies/grease_pot.gd"

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _lad()
	await _patch()
	await _player()
	if failures.is_empty():
		print("TALLOW TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


## The scene: a frail lad whose throw puts a grease pot down on a ring under his target.
func _lad() -> void:
	var lad: Node3D = load("res://scenes/enemies/tallow_lad.tscn").instantiate()
	lad.respawn_time = 0.0
	root.add_child(lad)
	lad.global_position = Vector3(6, 0, 0)
	lad.bt_player.active = false
	var mark := _stand_in(Vector3.ZERO)
	await _frames(2)
	_expect(lad.max_health == 45.0 and lad.health == 45.0, "a Tallow lad has 45 health (%.0f)" % lad.health)
	lad.start_action(&"throw", mark)
	var pot: Node3D = lad.pot
	_expect(pot != null and pot.get_script().resource_path == POT_PATH and lad.winding_up(), "his throw is a grease pot, ring down from the wind-up")
	for i in 120:
		await physics_frame
		if pot and pot.landed:
			break
	_expect(pot != null and pot.landed and pot.slick() and Vector2(pot.global_position.x, pot.global_position.z).length() < 0.5,
		"his pot lands on the ring under the target and leaves it slick")
	await physics_frame
	_expect(_slick(mark), "his pot's slick takes the target's feet")
	lad.queue_free()
	mark.queue_free()
	if is_instance_valid(pot):
		pot.queue_free()
	await _frames(3)


## (a) A pot landed under a stand-in sets its slick, not one outside the ring's; (c) the slick
## lasts six seconds, lapses a moment after, and the patch fades away.
func _patch() -> void:
	var inside := _stand_in(Vector3(0.6, 0, 0.4))
	var outside := _stand_in(Vector3(3.0, 0, 0))
	var pot: Node3D = load(POT_PATH).new()
	root.add_child(pot)
	pot.aim(Vector3.ZERO, 0.3)
	_expect(not pot.slick(), "nothing is slick while the pot is coming")
	pot.release(Vector3(5, 1.7, 0), 0.2)
	for i in 60:
		await physics_frame
		if pot.landed:
			break
	await _frames(2, true)
	_expect(pot.landed and pot.slick(), "the pot lands and the ground is slick")
	_expect(_slick(inside), "standing in the patch sets slick")
	_expect(not outside.has_meta(&"slick_until"), "standing outside the ring stays dry")
	_expect(pot._slick_left > load(POT_PATH).SLICK_TIME - 0.2 and is_equal_approx(load(POT_PATH).SLICK_TIME, 6.0), "the slick is set to last six seconds (%.2f left)" % pot._slick_left)
	# Five more seconds of the patch, stepped by hand rather than waited out.
	for i in 5:
		pot._physics_process(1.0)
	_expect(pot.slick() and _slick(inside), "still slick five seconds on")
	pot._physics_process(1.0)
	_expect(not pot.slick(), "the slick is gone after six seconds")
	var last := float(inside.get_meta(&"slick_until"))
	await create_timer(0.3).timeout
	_expect(not _slick(inside) and float(inside.get_meta(&"slick_until")) == last, "once it's gone the stand-in's feet come back and stay back")
	await create_timer(0.5).timeout
	_expect(is_instance_valid(pot) and pot._ring_material.albedo_color.a < 0.05 and pot._slick_material.albedo_color.a < 0.05,
		"the ring and the fat fade out")
	await create_timer(1.0).timeout
	_expect(not is_instance_valid(pot), "the spent patch clears itself away")
	inside.queue_free()
	outside.queue_free()
	await _frames(2)


## (b) The real player: a pot under them sets slick and does no harm; on the slick they run at
## half speed and a roll is refused; off it, both come back.
func _player() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(60, 1, 60)
	ground.add_child(shape)
	ground.position = Vector3(0, -0.5, 0)
	root.add_child(ground)
	var player: CharacterBody3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	await _frames(10, true)

	var pot: Node3D = load(POT_PATH).new()
	root.add_child(pot)
	pot.aim(player.global_position, 0.3)
	pot.release(player.global_position + Vector3(5, 1.7, 0), 0.2)
	for i in 60:
		await physics_frame
		if pot.landed:
			break
	await _frames(2, true)
	_expect(player.is_slick(), "a pot landed under the player makes them slick")
	_expect(player.health == player.max_health, "the grease does no harm (health %.0f)" % player.health)
	pot.queue_free()
	player.set_meta(&"slick_until", 0.0)

	var dry := await _run_speed(player)
	player.set_meta(&"slick_until", Time.get_ticks_msec() / 1000.0 + 100.0)
	var greased := await _run_speed(player)
	_expect(dry > player.move_speed * 0.95 and absf(greased - dry * 0.5) < 0.1,
		"on the slick the player runs at half speed (%.2f m/s, %.2f dry)" % [greased, dry])

	var stamina: float = player.stamina
	var rolls: int = player.rolls_ready()
	await _tap("dodge")
	_expect(player.state != player.State.DODGE and player.stamina >= stamina and player.rolls_ready() == rolls,
		"on the slick the dodge key starts no roll and costs nothing")
	player._start_dodge(Vector3.RIGHT)
	_expect(player.state != player.State.DODGE, "on the slick a roll is refused however it's asked for")

	player.set_meta(&"slick_until", 0.0)
	await _tap("dodge")
	_expect(player.state == player.State.DODGE, "off the slick the roll comes back")
	await _frames(30, true)
	player.queue_free()
	ground.queue_free()
	await _frames(2)


## The player's planar speed after holding a direction long enough to reach full run, then let go.
func _run_speed(player: CharacterBody3D) -> float:
	await _frames(40, true)
	Input.action_press("move_up")
	await _frames(40, true)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	Input.action_release("move_up")
	return speed


## A key press and release; returns once the player has acted on it (a press registers on the
## frame after it's made).
func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame


## A bare node in the "player" group, standing where a player would.
func _stand_in(at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.add_to_group("player")
	root.add_child(node)
	node.global_position = at
	return node


func _slick(node: Node) -> bool:
	return Time.get_ticks_msec() / 1000.0 < float(node.get_meta(&"slick_until", 0.0))


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func _frames(count: int, physics := false) -> void:
	for i in count:
		if physics:
			await physics_frame
		else:
			await process_frame
