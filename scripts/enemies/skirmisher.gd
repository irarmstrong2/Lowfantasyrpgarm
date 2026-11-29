extends EnemyBase
## A Varn skirmisher: hooded, quick, a long knife. He won't come at you from the front. He
## circles round to your back and strikes from there, then slips off and does it again. Keep
## turning, or keep a wall behind you.

const LINES := ["Behind you.", "Look this way.", "Turn around.", "Too slow."]
## How far behind you he wants to be before he strikes.
const BEHIND := 2.0
## Seconds he'll spend circling before he strikes from wherever he is.
const PATIENCE := 3.5

var _circling := 0.0


func _init() -> void:
	melee_actions = {
		&"stab": {"windup": 0.35, "strike": 0.1, "recovery": 0.5, "damage": 14.0, "lunge": 5.0,
			"animation": "1H_Melee_Attack_Stab", "reach": 1.5, "width": 1.1},
	}


func _ready() -> void:
	super()
	bt_player.active = false


func _recover() -> void:
	super()
	bt_player.active = false


func _physics_process(delta: float) -> void:
	super(delta)
	# At his post he waits (EnemyBase._tick_post) until he's raised.
	if state != State.ACTIVE or not alerted:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var spot := behind(player)
	_circling += delta
	var there := Vector2(global_position.x - spot.x, global_position.z - spot.z).length() < 0.9
	if (there or _circling > PATIENCE) and global_position.distance_to(player.global_position) < 2.6:
		_circling = 0.0
		if randf() < 0.3:
			Fx.bark(global_position + Vector3.UP * 2.2, LINES.pick_random())
		face_point(player.global_position)
		start_action(&"stab", player)
	else:
		move_toward_point(spot)


## Where he wants to stand: BEHIND metres at your back.
func behind(player: Node3D) -> Vector3:
	var facing: Node3D = player.get("body") if player.get("body") is Node3D else player
	var back := facing.global_basis.z
	back.y = 0.0
	return player.global_position + back.normalized() * BEHIND
