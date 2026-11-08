extends EnemyBase
## Varn footman: shield and sword, one committed thrust. The backbone of every garrison.


func _init() -> void:
	melee_actions = {
		&"thrust": {"damage": 18.0, "animation": "1H_Melee_Attack_Stab"},
	}
