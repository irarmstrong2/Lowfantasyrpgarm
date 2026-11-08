@tool
extends BTAction
## Runs from the target while the agent is frightened (agent.is_frightened()).
## FAILURE as soon as it isn't, so the tree falls through to fighting again.

@export var target_var: StringName = &"target"


func _generate_name() -> String:
	return "Flee from %s" % LimboUtility.decorate_var(target_var)


func _tick(_delta: float) -> Status:
	if not agent.is_frightened():
		return FAILURE
	var target: Node3D = blackboard.get_var(target_var, null)
	if not is_instance_valid(target):
		return FAILURE
	agent.move_away_from(target.global_position)
	return RUNNING
