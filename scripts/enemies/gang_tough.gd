extends EnemyBase
## A dockside tough the Varn pay in drink: quick jabs, no stomach for a real fight.
## Below a third of his health he runs for a few seconds; caught or rested, he fights again.

const PLEAS := ["Not worth it!", "Enough! Enough!", "I've got children!", "They paid me, that's all!"]

@export var flee_below := 0.34
@export var flee_time := 4.0

var fleeing := false
## The rush: from this far, a short tell standing still, then headlong at this pace.
const RUSH_FROM := 3.5
const RUSH_TO := 8.0
const RUSH_TELL := 0.45
const RUSH_TIME := 1.2
const RUSH_SPEED := 1.7
const RUSH_COOLDOWN := 4.5
const RUSH_LINES := ["Have him!", "Get in there!", "Now, lads!", "He's mine!"]
var rushes := 0
var _rush_wait := 1.0
var _rush_tell := 0.0
var _rush_left := 0.0

var _flee_left := 0.0


func _init() -> void:
	melee_actions = {
		&"jab": {"windup": 0.35, "strike": 0.1, "recovery": 0.35, "damage": 10.0, "lunge": 4.0,
			"animation": "1H_Melee_Attack_Stab", "reach": 1.4, "width": 1.2},
	}


func is_frightened() -> bool:
	return fleeing


func _on_damaged() -> void:
	if not fleeing and health < max_health * flee_below * (1.6 if dread else 1.0):
		fleeing = true
		_flee_left = flee_time
		Fx.bark(global_position + Vector3.UP * 2.2, PLEAS.pick_random())


## Picks his moment from a few metres off, squares up and shouts, then rushes you headlong
## into a jab. Stand aside from the rush, or meet it with a blow.
func _tick_rush(delta: float) -> void:
	_rush_wait -= delta
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or not player.has_method("is_alive") or not player.is_alive():
		_rush_tell = 0.0
		_rush_left = 0.0
		return
	var away := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
	if _rush_tell > 0.0:
		_rush_tell -= delta
		_move_dir = Vector3.ZERO
		face_point(player.global_position)
		if _rush_tell <= 0.0:
			_rush_left = RUSH_TIME
	elif _rush_left > 0.0:
		_rush_left -= delta
		if away < 1.8:
			_rush_left = 0.0
			start_action(&"jab", player)
			return
		move_toward_point(player.global_position)
		_move_dir *= RUSH_SPEED
	elif _rush_wait <= 0.0 and away >= RUSH_FROM and away <= RUSH_TO:
		_rush_wait = RUSH_COOLDOWN
		_rush_tell = RUSH_TELL * windup_mult
		rushes += 1
		Fx.bark(global_position + Vector3.UP * 2.2, RUSH_LINES.pick_random())


func is_rushing() -> bool:
	return _rush_tell > 0.0 or _rush_left > 0.0


func _physics_process(delta: float) -> void:
	# The rush overrides the tree's footwork (it's set before the body moves this frame).
	if state == State.ACTIVE and alerted and not fleeing:
		_tick_rush(delta)
	else:
		_rush_tell = 0.0
		_rush_left = 0.0
	super(delta)
	if fleeing:
		_flee_left -= delta
		if _flee_left <= 0.0:
			fleeing = false
