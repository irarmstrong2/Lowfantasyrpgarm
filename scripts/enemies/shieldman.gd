extends EnemyBase
## Varn shieldman: a tower shield and a short blade. Blows from the front land on the shield
## (no wound, but they wear his guard down), and he answers with a bash. Hit him from behind,
## or break his guard with a shove or a kick, and he's a man like any other.

const LINES := ["Shields!", "Hold the line!", "Come on, then.", "Is that all?"]
## How wide the shield covers, as the dot of his facing and the way to the blow (0.3: about 70°).
const FRONT := 0.3
## Share of a blocked blow that still wears down his guard (his poise).
const GUARD_WEAR := 0.6

var _riposte := false


func _init() -> void:
	melee_actions = {
		&"bash": {"windup": 0.45, "strike": 0.12, "recovery": 0.55, "damage": 12.0, "lunge": 3.0,
			"animation": "1H_Melee_Attack_Slice_Horizontal", "reach": 1.4, "width": 1.6},
		&"thrust": {"damage": 16.0, "animation": "1H_Melee_Attack_Stab"},
	}


func take_damage(amount: float, from_position: Vector3) -> void:
	if not _blocks(from_position):
		super(amount, from_position)
		return
	Sfx.play("parry", global_position)
	Fx.hit(global_position + Vector3.UP * 1.1, from_position, false)
	if randf() < 0.25:
		Fx.bark(global_position + Vector3.UP * 2.2, LINES.pick_random())
	_riposte = true
	break_poise(amount * GUARD_WEAR)


## True when his shield is up and toward the blow: on his feet, not mid-swing, facing it.
func is_guarding_against(from_position: Vector3) -> bool:
	return _blocks(from_position)


## Hook the shield: the shield hauled aside for `seconds`, and nothing turned meanwhile.
func open_guard(seconds: float) -> void:
	guard_open_left = seconds
	Sfx.play("hit_armour", global_position)


func _blocks(from_position: Vector3) -> bool:
	if state != State.ACTIVE or guard_open_left > 0.0:
		return false
	var toward := from_position - global_position
	toward.y = 0.0
	# From straight above (fire, a building coming down): no shield turns that.
	if toward.length_squared() < 0.0001:
		return false
	return (-body.global_basis.z).dot(toward.normalized()) > FRONT


func _physics_process(delta: float) -> void:
	super(delta)
	if _riposte and state == State.ACTIVE:
		_riposte = false
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player and global_position.distance_to(player.global_position) < 2.2:
			start_action(&"bash", player)
