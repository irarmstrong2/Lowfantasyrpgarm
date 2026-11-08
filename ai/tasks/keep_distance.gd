@tool
extends BTAction
## Backs away when the target is closer than distance_min and closes in beyond distance_max.
## SUCCESS (facing the target) once inside that band.

@export var distance_min := 6.0
@export var distance_max := 10.0
@export var target_var: StringName = &"target"


func _generate_name() -> String:
	return "KeepDistance (%.0f, %.0f) from %s" % [distance_min, distance_max, LimboUtility.decorate_var(target_var)]


func _tick(_delta: float) -> Status:
	var target: Node3D = blackboard.get_var(target_var, null)
	if not is_instance_valid(target) or not target.is_alive():
		return FAILURE
	var offset: Vector3 = target.global_position - agent.global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance < distance_min:
		agent.move_away_from(target.global_position)
		return RUNNING
	if distance > distance_max:
		agent.move_toward_point(target.global_position)
		return RUNNING
	agent.face_point(target.global_position)
	return SUCCESS
