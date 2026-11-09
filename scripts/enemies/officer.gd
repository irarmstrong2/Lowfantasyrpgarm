extends EnemyBase
## Garrison officer: the elite at the end of every raid. Calls out his attacks: a wide sweep
## up close, and a long lunge that covers ground when you keep your distance.

const ORDER_WINDUP := 1.6
const ORDER_RECOVERY := 1.2
const ORDER_COOLDOWN := 8.0
var commands_enabled := false
var escort: Array[EnemyBase] = []
var order_cooldown := 2.0
var orders_issued := 0
var orders_broken := 0
var _ordered: Array[EnemyBase] = []
var _sent := false
var _command_pending := false


func _physics_process(delta: float) -> void:
	order_cooldown = maxf(0.0, order_cooldown - delta)
	super(delta)


func start_action(action_name: StringName, target: Node3D) -> void:
	if commands_enabled and state == State.ACTIVE and order_cooldown <= 0.0 and escort.any(func(guard: EnemyBase) -> bool: return is_instance_valid(guard) and guard.is_alive()):
		super(&"command", target)
	else:
		super(action_name, target)


func _begin_custom_action(action_name: StringName, _target: Node3D) -> void:
	if action_name != &"command":
		super(action_name, _target)
		return
	_sent = false
	_command_pending = true
	_ordered.clear()
	order_cooldown = ORDER_COOLDOWN
	for guard in escort:
		if is_instance_valid(guard) and guard.state == State.ACTIVE:
			guard.bt_player.active = false
			_ordered.append(guard)
	Fx.bark(global_position + Vector3.UP * 2.8, "By the count! Ready!")
	telegraph.visible = true
	_set_tell(0.25)


func _process_custom_action(delta: float) -> Vector3:
	var windup := ORDER_WINDUP * windup_mult
	if _state_time < windup:
		_set_tell(_state_time / windup)
		if is_instance_valid(_action_target):
			_turn_toward(_action_target.global_position - global_position, delta)
			for guard in _ordered:
				if is_instance_valid(guard) and guard.state == State.ACTIVE:
					guard.face_point(_action_target.global_position)
					if guard.melee_actions.has(&"thrust"):
						guard.move_toward_point(_action_target.global_position)
		return Vector3.ZERO
	if not _sent:
		_sent = true
		orders_issued += 1
		telegraph.visible = false
		_set_tell(0.0)
		Fx.bark(global_position + Vector3.UP * 2.8, "One. Strike!")
		for guard in _ordered:
			if is_instance_valid(guard) and guard.state == State.ACTIVE and is_instance_valid(_action_target):
				if guard.melee_actions.has(&"thrust"):
					if guard.global_position.distance_to(_action_target.global_position) < 3.0:
						guard.start_action(&"thrust", _action_target)
				else:
					guard.start_action(&"shoot", _action_target)
		_release_guards()
	if _state_time >= windup + ORDER_RECOVERY:
		_end_action()
	return Vector3.ZERO


func break_poise(amount: float) -> void:
	# A deliberate shield shove breaks the order; ordinary sword blows can stagger him too.
	super(amount * 4.0 if state == State.ACTION and _action_name == &"command" else amount)


func _end_custom_action() -> void:
	if _command_pending and not _sent:
		orders_broken += 1
		Fx.bark(global_position + Vector3.UP * 2.8, "The count is broken!")
	_release_guards()
	_command_pending = false


func _release_guards() -> void:
	for guard in _ordered:
		if is_instance_valid(guard) and guard.state in [State.ACTIVE, State.ACTION]:
			guard.bt_player.active = true
			guard.bt_player.restart()
	_ordered.clear()


func _init() -> void:
	melee_actions = {
		&"sweep": {"windup": 0.6, "strike": 0.2, "recovery": 0.7, "damage": 23.0, "lunge": 2.0,
			"animation": "2H_Melee_Attack_Slice", "reach": 2.2, "width": 3.4,
			"bark": ["Back, you dogs!", "Give them room to die!", "Again!"]},
		&"lunge": {"windup": 0.8, "strike": 0.25, "recovery": 0.9, "damage": 27.0, "lunge": 16.0,
			"animation": "2H_Melee_Attack_Stab", "reach": 1.6, "width": 1.2, "marker": 5.5,
			"bark": ["Hold still!", "There you are.", "For the Confederacy!"]},
	}
