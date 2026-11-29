extends EnemyBase
## Varn crossbowman: keeps his distance and shows exactly where the bolt will fly with a red
## aim line. The aim locks before he shoots, so stepping off the line dodges it; then he
## needs a long reload, which is the opening to close in.

const BOLT := preload("res://scenes/enemies/bolt.tscn")
const RAIN_MISFIRE := 0.35

@export var aim_time := 1.0
## Fraction of aim_time during which he still tracks the target; after that the line is fixed.
@export var aim_lock := 0.75
@export var reload_time := 2.5
@export var bolt_damage := 25.0
@export var bolt_speed := 24.0

## Direction the aim line pointed when it locked, and the direction the last bolt flew.
var last_aim_direction := Vector3.ZERO
var last_shot_direction := Vector3.ZERO

var _shot := false
var _reloading := false
var _aim_material: StandardMaterial3D

@onready var aim_line: MeshInstance3D = $Body/AimLine
@onready var muzzle: Marker3D = $Body/Muzzle


## After each shot and reload he moves: a few metres to one side, to a spot that still sees you,
## so he isn't where you were closing on. No shot while he moves.
const SHIFT := 3.5
const SHIFT_TIME := 1.6
const SHIFT_LINES := ["Moving!", "New mark!", "Shifting!"]
var shifts := 0
var _shift_to := Vector3.ZERO
var _shift_left := 0.0


func _init() -> void:
	# Point-blank shove if someone gets right on top of him.
	melee_actions = {
		&"shove": {"windup": 0.35, "strike": 0.1, "recovery": 0.4, "damage": 8.0, "lunge": 3.0,
			"animation": "Unarmed_Melee_Attack_Punch_A", "reach": 1.3, "width": 1.3},
	}


func _ready() -> void:
	super()
	aim_time *= windup_mult
	_aim_material = aim_line.get_active_material(0).duplicate()
	aim_line.material_override = _aim_material
	aim_line.visible = false


func _begin_custom_action(action_name: StringName, _target: Node3D) -> void:
	if action_name != &"shoot":
		_end_action()
		return
	_shot = false
	_reloading = false
	aim_line.visible = true
	model.play_action("2H_Ranged_Aiming", aim_time)


func _process_custom_action(delta: float) -> Vector3:
	if not _shot:
		var p := _state_time / aim_time
		if p < aim_lock and is_instance_valid(_action_target):
			_turn_toward(_action_target.global_position - global_position, delta * 3.0)
			last_aim_direction = -body.global_basis.z
		# Brightens as the shot approaches; once locked it stays solid.
		_aim_material.albedo_color = Settings.telegraph_color(lerpf(0.15, 0.8, minf(p / aim_lock, 1.0)))
		if p >= 1.0:
			_fire()
		return Vector3.ZERO

	if not _reloading and _state_time >= aim_time + 0.3:
		_reloading = true
		model.play_action("2H_Ranged_Reload", reload_time - 0.3)
	if _state_time >= aim_time + reload_time:
		_end_action()
		_plan_shift()
	return Vector3.ZERO


## Somewhere a few metres to the side, on the navmesh, from where he can still see the target.
func _plan_shift() -> void:
	if not is_instance_valid(_action_target) or not is_inside_tree():
		return
	var to_me := global_position - _action_target.global_position
	to_me.y = 0.0
	if to_me.length() < 0.1:
		return
	var across := Vector3(-to_me.z, 0.0, to_me.x).normalized()
	var side := 1.0 if randf() < 0.5 else -1.0
	var map := get_world_3d().navigation_map
	for spot: Vector3 in [global_position + across * SHIFT * side, global_position - across * SHIFT * side,
			global_position + across * SHIFT * 0.6 * side + to_me.normalized() * 1.5]:
		var on_foot := NavigationServer3D.map_get_closest_point(map, spot)
		if NavigationServer3D.map_get_iteration_id(map) == 0 or Vector2(on_foot.x - spot.x, on_foot.z - spot.z).length() > 1.0:
			continue
		var query := PhysicsRayQueryParameters3D.create(on_foot + Vector3.UP * 1.5, _action_target.global_position + Vector3.UP * 1.2, 1)
		query.exclude = [get_rid()]
		if _action_target is CollisionObject3D:
			query.exclude.append(_action_target.get_rid())
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		_shift_to = on_foot
		_shift_left = SHIFT_TIME
		shifts += 1
		bark("", SHIFT_LINES.pick_random())
		return


## Nell's thrown knife: a knife in him while he's still aiming spoils the shot (no bolt; he has to
## start again). True when there was a shot to spoil.
func interrupt_aim() -> bool:
	if state != State.ACTION or _action_name != &"shoot" or _shot:
		return false
	bark("", "Agh! My arm!")
	_end_action()
	return true


func start_action(action_name: StringName, target: Node3D) -> void:
	if action_name == &"shoot" and _shift_left > 0.0:
		return
	super(action_name, target)


func _physics_process(delta: float) -> void:
	# Moving to his new mark: this overrides the tree's footwork until he's there.
	if _shift_left > 0.0:
		_shift_left -= delta
		if state != State.ACTIVE or Vector2(_shift_to.x - global_position.x, _shift_to.z - global_position.z).length() < 0.4:
			_shift_left = 0.0
		else:
			move_toward_point(_shift_to)
	super(delta)


func _fire() -> void:
	_shot = true
	aim_line.visible = false
	# Rain: a slack string, about one shot in three.
	if condition == &"rain" and randf() < RAIN_MISFIRE:
		Fx.bark(global_position + Vector3.UP * 2.2, "Damn this string!")
		Sfx.play("swing", global_position)
		return
	last_shot_direction = -body.global_basis.z
	var bolt := BOLT.instantiate()
	bolt.direction = last_shot_direction
	bolt.speed = bolt_speed
	bolt.damage = bolt_damage
	get_parent().add_child(bolt)
	bolt.global_position = muzzle.global_position
	model.play_action("2H_Ranged_Shoot", 0.3)
	Sfx.play("swing", global_position)


func _end_custom_action() -> void:
	if aim_line:
		aim_line.visible = false
