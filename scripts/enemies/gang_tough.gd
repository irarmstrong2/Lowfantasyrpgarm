extends EnemyBase
## A dockside tough the Varn pay in drink: quick jabs, no stomach for a real fight.
## Below a third of his health he runs for a few seconds; caught or rested, he fights again.

const PLEAS := ["Not worth it!", "Enough! Enough!", "I've got children!", "They paid me, that's all!"]

@export var flee_below := 0.34
@export var flee_time := 4.0

var fleeing := false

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


func _physics_process(delta: float) -> void:
	super(delta)
	if fleeing:
		_flee_left -= delta
		if _flee_left <= 0.0:
			fleeing = false
