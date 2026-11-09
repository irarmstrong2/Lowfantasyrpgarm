extends EnemyBase
## A Shambles butcher in the Varn's pay: two cleavers and no patience. His first cut is
## telegraphed; the next two follow fast, then he's open while he gets his breath. Light on
## his feet and light on poise: break the chain and he folds.

const LINES := ["Fresh meat!", "Hold still.", "I've cut bigger than you.", "Ha!"]
## Cuts that follow the first, each quicker.
const FOLLOW_UPS := 2

var _cuts_left := 0
var _chain := false
var _target: Node3D


func _init() -> void:
	melee_actions = {
		&"cut": {"windup": 0.42, "strike": 0.1, "recovery": 0.2, "damage": 8.0, "lunge": 4.0,
			"animation": "1H_Melee_Attack_Slice_Diagonal", "reach": 1.4, "width": 1.4},
		&"cut_quick": {"windup": 0.18, "strike": 0.1, "recovery": 0.2, "damage": 8.0, "lunge": 2.5,
			"animation": "1H_Melee_Attack_Slice_Horizontal", "reach": 1.4, "width": 1.4},
		&"cut_last": {"windup": 0.18, "strike": 0.1, "recovery": 0.75, "damage": 8.0, "lunge": 2.5,
			"animation": "1H_Melee_Attack_Chop", "reach": 1.4, "width": 1.4},
	}


func start_action(action_name: StringName, target: Node3D) -> void:
	if action_name == &"cut":
		_cuts_left = FOLLOW_UPS
		_target = target
		if randf() < 0.3:
			Fx.bark(global_position + Vector3.UP * 2.2, LINES.pick_random())
	super(action_name, target)


func _end_action() -> void:
	var was_cut := String(_action_name).begins_with("cut")
	super()
	_chain = was_cut and _cuts_left > 0


func stagger(push: Vector3, duration: float) -> void:
	_cuts_left = 0
	_chain = false
	super(push, duration)


func _physics_process(delta: float) -> void:
	super(delta)
	if _chain and state == State.ACTIVE:
		_chain = false
		if is_instance_valid(_target):
			_cuts_left -= 1
			super.start_action(&"cut_last" if _cuts_left == 0 else &"cut_quick", _target)
