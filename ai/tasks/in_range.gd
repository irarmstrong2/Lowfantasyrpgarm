@tool
extends BTCondition
## SUCCESS if the target is within [distance_min, distance_max] on the ground plane.

@export var distance_min := 0.0
@export var distance_max := 2.0
@export var target_var: StringName = &"target"


func _generate_name() -> String:
	return "InRange (%.1f, %.1f) of %s" % [distance_min, distance_max, LimboUtility.decorate_var(target_var)]


func _tick(_delta: float) -> Status:
	var target: Node3D = blackboard.get_var(target_var, null)
	if not is_instance_valid(target):
		return FAILURE
	var offset: Vector3 = target.global_position - agent.global_position
	offset.y = 0.0
	var distance := offset.length()
	return SUCCESS if distance >= distance_min and distance <= distance_max else FAILURE
