extends EnemyBase
## Varn grenadier: hangs back 6 to 9 m and lobs fire pots. From the start of his wind-up a
## red-amber ring on the ground shows where the pot will land and how wide it burns, about a
## second before it does (scripts/enemies/grenade.gd): step or roll out of it. After each throw
## he reaches into his satchel for the next pot, which is the time to close in; up close he
## has only his fists. Staggered or killed mid-wind-up, he never lets go of the pot.

const POT := preload("res://scripts/enemies/grenade.gd")
const BARKS := ["Catch!", "Keep still.", "Warm yourself, then.", "Here's one for you."]

## From the start of the wind-up to the pot leaving his hand. The ring is down from the start.
## Long enough to read the ring and step clear of it (it was 0.45: fire was the top killer).
@export var windup := 0.6
## Seconds the pot is in the air.
@export var flight := 0.55
## After the throw: reaching into the satchel for the next pot.
@export var recovery := 0.75
## He won't throw further than this; a target beyond it gets the pot this far out.
@export var throw_range := 10.0
## How far ahead of a moving target he aims, in seconds of its movement.
@export var lead := 0.2

## The throw under way: its pot (and the ring on the ground). Null between throws.
var pot: Node3D
## Where the last throw was aimed, and how many pots he has let go of.
var last_target := Vector3.ZERO
var throws := 0

var _thrown := false


func _init() -> void:
	# Point-blank: a shove to make room for the next throw.
	melee_actions = {
		&"shove": {"windup": 0.35, "strike": 0.1, "recovery": 0.45, "damage": 7.0, "lunge": 3.0,
			"animation": "Unarmed_Melee_Attack_Punch_A", "reach": 1.3, "width": 1.3},
	}


func _ready() -> void:
	super()
	windup *= windup_mult


## True from the start of a wind-up until the pot leaves his hand (the ring is already down).
func winding_up() -> bool:
	return state == State.ACTION and _action_name == &"throw" and not _thrown


func _begin_custom_action(action_name: StringName, target: Node3D) -> void:
	if action_name != &"throw" or not is_instance_valid(target):
		_end_action()
		return
	_thrown = false
	var aim := target.global_position
	var moving = target.get("velocity")
	if moving is Vector3:
		aim += Vector3(moving.x, 0.0, moving.z) * lead
	aim.y = target.global_position.y
	var offset := aim - global_position
	offset.y = 0.0
	if offset.length() > throw_range:
		aim = global_position + offset.normalized() * throw_range
		aim.y = target.global_position.y
	last_target = aim
	pot = POT.new()
	get_parent().add_child(pot)
	pot.aim(aim, windup + flight)
	model.play_action("Throw", windup + 0.35)
	if randf() < 0.35:
		Fx.bark(global_position + Vector3.UP * 2.4, BARKS.pick_random())


func _process_custom_action(delta: float) -> Vector3:
	if not _thrown:
		_turn_toward(last_target - global_position, delta * 3.0)
		if _state_time >= windup:
			_release()
		return Vector3.ZERO
	if _state_time >= windup + recovery:
		_end_action()
	return Vector3.ZERO


func _release() -> void:
	_thrown = true
	throws += 1
	if is_instance_valid(pot):
		pot.release(global_position + Vector3.UP * 1.7 - body.global_basis.z * 0.3, flight)
	Sfx.play("swing", global_position)


func _end_custom_action() -> void:
	# Staggered or killed mid-wind-up: the pot stays in his hand and the ring goes. A pot
	# already in the air lands regardless.
	if not _thrown and is_instance_valid(pot):
		pot.cancel()
	pot = null
