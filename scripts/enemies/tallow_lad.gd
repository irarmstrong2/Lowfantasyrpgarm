extends EnemyBase
## A Tallow lad: one of Mother Grist's Tallow Men, Low Town's own, out with the Varn for their
## coin. He hangs back 6 to 9 m like a grenadier and lobs pots of rendered fat. From the start
## of his wind-up the same ring a fire pot shows marks where it will land (scripts/enemies/
## grease_pot.gd), but it doesn't burn: it leaves the ground slick for a few seconds, and on the
## slick you move at half speed and can't roll. It's there to hold you still for the grenadiers'
## pots and the crossbows. After each throw he reaches for the next pot; up close he has only a
## feeble shove, and he goes down easily. Staggered or killed mid-wind-up, he keeps the pot.

const POT := preload("res://scripts/enemies/grease_pot.gd")
const BARKS := ["Mind your feet.", "Mother Grist's compliments.", "Dance, then.", "Hold still for the soldiers."]

## From the start of the wind-up to the pot leaving his hand. The ring is down from the start.
## As long as the grenadier's, so the two read the same.
@export var windup := 0.6
## Seconds the pot is in the air.
@export var flight := 0.55
## After the throw: reaching into his bag for the next pot.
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
	# Point-blank: a weak shove to make room, not to hurt. He's no fighter.
	melee_actions = {
		&"shove": {"windup": 0.35, "strike": 0.1, "recovery": 0.5, "damage": 4.0, "lunge": 2.5,
			"animation": "Unarmed_Melee_Attack_Punch_A", "reach": 1.2, "width": 1.2},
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
