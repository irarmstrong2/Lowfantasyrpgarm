@tool
extends BTAction
## Stores the living player on the blackboard. FAILURE if there is none.

@export var group: StringName = &"player"
@export var output_var: StringName = &"target"


func _generate_name() -> String:
	return "GetPlayer  ➜%s" % LimboUtility.decorate_var(output_var)


func _tick(_delta: float) -> Status:
	# A man still at his post (EnemyBase.alerted) hasn't seen anyone yet: the tree idles.
	if agent.get("alerted") == false:
		return FAILURE
	for node in agent.get_tree().get_nodes_in_group(group):
		if node.is_alive():
			blackboard.set_var(output_var, node)
			return SUCCESS
	return FAILURE
