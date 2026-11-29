extends EnemyBase
## A harbour warden (the Waterside): a boathook on a long haft. He keeps a few metres off and casts
## the hook along a long, thin line (its mark on the ground like any blow's). If it lands, it drags
## you in to his feet, among his men; blocked or rolled through, it doesn't. Up close he jabs with
## the butt. Get inside his reach, or keep moving across his line.

const LINES := ["Hook him!", "Reel him in!", "Got one!", "Off the quay with you."]
## The hook: cast at anyone between these distances, then not again for a while.
const HOOK_FROM := 3.0
const HOOK_TO := 6.0
const HOOK_COOLDOWN := 4.0
## The drag: this long, stopping this far from him.
const PULL_TIME := 0.25
const PULL_STOP := 1.6
const JAB_RANGE := 2.4
const KEEP := 4.5

const ORBIT_PACE := 0.7
## Which way round you he works (1 or -1), from where he started.
var _orbit := 1.0 if randf() < 0.5 else -1.0
var _hook_wait := 1.5
var _jab_wait := 0.0
var _pulled := false
var _health_at_cast := 0.0


func _init() -> void:
	melee_actions = {
		&"hook": {"windup": 0.75, "strike": 0.12, "recovery": 0.7, "damage": 5.0, "lunge": 0.0,
			"animation": "2H_Melee_Attack_Stab", "reach": 6.0, "width": 0.9, "bark": LINES},
		&"jab": {"windup": 0.35, "strike": 0.1, "recovery": 0.5, "damage": 12.0, "lunge": 2.0,
			"animation": "2H_Melee_Attack_Stab", "reach": 2.2, "width": 1.2},
	}


func _ready() -> void:
	super()
	bt_player.active = false


func _recover() -> void:
	super()
	bt_player.active = false


func start_action(action_name: StringName, target: Node3D) -> void:
	super(action_name, target)
	if state == State.ACTION:
		_pulled = false
		_health_at_cast = float(target.get("health")) if target and target.get("health") != null else 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	# The hook landed (it drew blood: not blocked, not rolled through): drag them in.
	if state == State.ACTION and _action_name == &"hook" and _hit_landed and not _pulled:
		_pulled = true
		var target := _action_target
		if is_instance_valid(target) and target.get("health") != null and float(target.health) < _health_at_cast:
			_pull(target)
	# At his post he waits (EnemyBase._tick_post) until he's raised.
	if state != State.ACTIVE or not alerted:
		return
	_hook_wait -= delta
	_jab_wait -= delta
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var distance := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
	face_point(player.global_position)
	if distance >= HOOK_FROM and distance <= HOOK_TO and _hook_wait <= 0.0:
		_hook_wait = HOOK_COOLDOWN
		start_action(&"hook", player)
	elif distance < JAB_RANGE and _jab_wait <= 0.0:
		_jab_wait = 1.2
		start_action(&"jab", player)
	elif distance > KEEP + 1.0:
		move_toward_point(player.global_position)
	elif distance >= JAB_RANGE:
		_swing_wide(player, distance)


## Between casts he works round your side at his distance, so the hook comes from your flank
## while his men are at your front. A wall turns him the other way.
func _swing_wide(player: Node3D, distance: float) -> void:
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if is_on_wall():
		_orbit = -_orbit
	var across := Vector3(-to_player.z, 0.0, to_player.x).normalized() * _orbit
	move_toward_point(global_position + across * 2.0 + to_player.normalized() * (distance - KEEP) * 0.5)
	_move_dir *= ORBIT_PACE
	face_point(player.global_position)


## Drags `target` (a CharacterBody3D) toward him over PULL_TIME, sliding along whatever's in the way.
func _pull(target: Node3D) -> void:
	if not target is CharacterBody3D:
		return
	var to_me := global_position - target.global_position
	to_me.y = 0.0
	var distance := to_me.length() - PULL_STOP
	if distance <= 0.0:
		return
	var steps := maxi(int(PULL_TIME * 60.0), 1)
	for i in steps:
		await get_tree().physics_frame
		if not is_instance_valid(target) or (target.has_method("is_alive") and not target.is_alive()):
			return
		(target as CharacterBody3D).move_and_collide(to_me.normalized() * distance / steps)
