@tool
extends BTAction
## Walks toward the target along the navmesh. SUCCESS once within approach_distance;
## FAILURE if the target is lost or gets beyond give_up_distance.

@export var target_var: StringName = &"target"
@export var approach_distance := 1.7
@export var give_up_distance := 18.0


func _generate_name() -> String:
	return "Pursue %s" % LimboUtility.decorate_var(target_var)


func _tick(_delta: float) -> Status:
	var target: Node3D = blackboard.get_var(target_var, null)
	if not is_instance_valid(target) or not target.is_alive():
		return FAILURE
	var offset: Vector3 = target.global_position - agent.global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance > give_up_distance:
		return FAILURE
	if distance <= approach_distance:
		agent.face_point(target.global_position)
		return SUCCESS
	agent.move_toward_point(target.global_position)
	return RUNNING
