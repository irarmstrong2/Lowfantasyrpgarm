@tool
extends BTAction
## Starts one of the agent's named actions (a melee profile, "shoot", "charge"…) at the target
## and waits until it has finished, recovery included.

@export var action: StringName = &"thrust"
@export var target_var: StringName = &"target"


func _generate_name() -> String:
	return "Perform \"%s\" at %s" % [action, LimboUtility.decorate_var(target_var)]


func _enter() -> void:
	agent.start_action(action, blackboard.get_var(target_var, null))


func _tick(_delta: float) -> Status:
	return RUNNING if agent.is_busy() else SUCCESS
