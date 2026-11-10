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
	return Vector3.ZERO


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
