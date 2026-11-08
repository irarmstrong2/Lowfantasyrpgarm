extends EnemyBase
## Garrison officer: the elite at the end of every raid. Calls out his attacks: a wide sweep
## up close, and a long lunge that covers ground when you keep your distance.


func _init() -> void:
	melee_actions = {
		&"sweep": {"windup": 0.6, "strike": 0.2, "recovery": 0.7, "damage": 28.0, "lunge": 2.0,
			"animation": "2H_Melee_Attack_Slice", "reach": 2.2, "width": 3.4,
			"bark": ["Back, you dogs!", "Give them room to die!", "Again!"]},
		&"lunge": {"windup": 0.8, "strike": 0.25, "recovery": 0.9, "damage": 32.0, "lunge": 16.0,
			"animation": "2H_Melee_Attack_Stab", "reach": 1.6, "width": 1.2, "marker": 5.5,
			"bark": ["Hold still!", "There you are.", "For the Confederacy!"]},
	}
