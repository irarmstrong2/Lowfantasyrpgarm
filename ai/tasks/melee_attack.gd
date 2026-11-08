@tool
extends BTAction
## Performs the agent's telegraphed melee attack. RUNNING until the swing and recovery finish.

@export var target_var: StringName = &"target"


func _generate_name() -> String:
	return "MeleeAttack %s" % LimboUtility.decorate_var(target_var)


func _enter() -> void:
	agent.start_attack(blackboard.get_var(target_var, null))


func _tick(_delta: float) -> Status:
	return RUNNING if agent.is_attacking() else SUCCESS
