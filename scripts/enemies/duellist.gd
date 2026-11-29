extends EnemyBase
## A Commission duellist (the Terraces): no shield, a fencer's blade. He turns the first blows that
## come at him from the front (PARRIES of them) and answers each with a quick riposte; after that
## his guard is spent and he can be hurt until he's struck himself or caught his breath (GUARD_BACK
## seconds). From behind, or once his guard is broken by a shove or a kick, he's a man like any
## other. Wait out his guard, or get round him.

const LINES := ["En garde.", "Clumsy.", "Again?", "You telegraph."]
const SPENT_LINES := ["Hm. Not bad.", "Lucky.", "Enough of that."]
## How many blows from the front he turns before his guard is spent.
const PARRIES := 2
## Seconds after his guard is spent before it comes back (an attack of his own resets it too).
const GUARD_BACK := 3.0
## How wide he covers, as for the shieldman (the dot of his facing and the way to the blow).
const FRONT := 0.3

var parries_left := PARRIES
var _guard_wait := 0.0
var _riposte := false


func _init() -> void:
	melee_actions = {
		&"thrust": {"windup": 0.32, "strike": 0.1, "recovery": 0.5, "damage": 15.0, "lunge": 6.0,
			"animation": "1H_Melee_Attack_Stab", "reach": 1.6, "width": 1.0},
		&"riposte": {"windup": 0.2, "strike": 0.1, "recovery": 0.45, "damage": 12.0, "lunge": 4.0,
			"animation": "1H_Melee_Attack_Slice_Diagonal", "reach": 1.5, "width": 1.2},
	}


func take_damage(amount: float, from_position: Vector3) -> void:
	if not is_guarding_against(from_position):
		super(amount, from_position)
		return
	parries_left -= 1
	Sfx.play("parry", global_position)
	Fx.hit(global_position + Vector3.UP * 1.1, from_position, false)
	if parries_left <= 0:
		_guard_wait = GUARD_BACK
		Fx.bark(global_position + Vector3.UP * 2.2, SPENT_LINES.pick_random())
	elif randf() < 0.35:
		Fx.bark(global_position + Vector3.UP * 2.2, LINES.pick_random())
	_riposte = true


## True while he'd turn a blow from there: on his feet, not mid-attack, guard not spent, facing it.
func is_guarding_against(from_position: Vector3) -> bool:
	if state != State.ACTIVE or parries_left <= 0:
		return false
	var toward := from_position - global_position
	toward.y = 0.0
	# From straight above (fire, a building coming down): no shield turns that.
	if toward.length_squared() < 0.0001:
		return false
	return (-body.global_basis.z).dot(toward.normalized()) > FRONT


## Hook the shield (his blade, here): his guard is spent for `seconds`.
func open_guard(seconds: float) -> void:
	guard_open_left = seconds
	parries_left = 0
	_guard_wait = maxf(_guard_wait, seconds)


## A shove or a kick breaks his guard outright.
func break_poise(amount: float) -> void:
	parries_left = 0
	_guard_wait = GUARD_BACK
	super(amount)


func start_action(action_name: StringName, target: Node3D) -> void:
	super(action_name, target)
	# Committing to an attack of his own: his guard is up again after.
	if state == State.ACTION:
		parries_left = PARRIES


func _physics_process(delta: float) -> void:
	super(delta)
	if parries_left <= 0 and state == State.ACTIVE:
		_guard_wait -= delta
		if _guard_wait <= 0.0:
			parries_left = PARRIES
	if _riposte and state == State.ACTIVE:
		_riposte = false
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player and global_position.distance_to(player.global_position) < 2.4:
			start_action(&"riposte", player)
