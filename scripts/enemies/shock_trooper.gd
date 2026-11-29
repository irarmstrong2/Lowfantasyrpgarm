extends EnemyBase
## Varn shock trooper: heavy armour and a shield. Shows his charge lane on the ground, then
## shoulder-charges in a straight line. Running into a wall stuns him: the big punish window.

@export var charge_telegraph := 1.0
@export var charge_speed := 14.0
@export var charge_distance := 9.0
@export var charge_damage := 21.0
@export var wall_stun_time := 2.0

## True after a charge ended against a wall (cleared when the next charge starts).
var stunned_by_wall := false
## True after a charge ended on a set haft (Oddo's Set the haft; cleared like stunned_by_wall).
var stunned_by_haft := false

var _charging := false
var _charge_dir := Vector3.ZERO
var _travelled := 0.0
var _lane_material: StandardMaterial3D

@onready var lane: MeshInstance3D = $Body/ChargeLane


func _init() -> void:
	melee_actions = {
		&"bash": {"windup": 0.5, "strike": 0.15, "recovery": 0.6, "damage": 13.0, "lunge": 4.0,
			"animation": "Block_Attack", "reach": 1.5, "width": 1.7},
	}


func _ready() -> void:
	super()
	charge_telegraph *= windup_mult
	_lane_material = lane.get_active_material(0).duplicate()
	lane.material_override = _lane_material
	lane.visible = false


func _begin_custom_action(action_name: StringName, _target: Node3D) -> void:
	if action_name != &"charge":
		_end_action()
		return
	_charging = false
	_travelled = 0.0
	stunned_by_wall = false
	stunned_by_haft = false
	_hit_shape.size = Vector3(1.6, 1.4, 1.2)
	hitbox.position.z = -0.9
	lane.visible = true
	model.play_action("Blocking", charge_telegraph)


func _process_custom_action(delta: float) -> Vector3:
	if not _charging:
		var p := _state_time / charge_telegraph
		if p < 0.7 and is_instance_valid(_action_target):
			_turn_toward(_action_target.global_position - global_position, delta * 3.0)
		_lane_material.albedo_color = Settings.telegraph_color(p * 0.5)
		model.set_glow(p)
		if p >= 1.0:
			_charging = true
			_charge_dir = -body.global_basis.z
			lane.visible = false
			model.set_glow(0.0)
			model.play_action("Running_A", charge_distance / charge_speed)
			Sfx.play("swing", global_position)
		return Vector3.ZERO

	_travelled += charge_speed * delta
	if not _hit_landed:
		for target in hitbox.get_overlapping_bodies():
			if target.is_in_group("player"):
				# Run onto a set haft: he takes the point, and he's stunned as against a wall.
				var haft: float = target.haft_against(global_position) if target.has_method("haft_against") else 0.0
				if haft > 0.0:
					stunned_by_haft = true
					Sfx.play("wall_slam", global_position)
					Fx.shake(0.6)
					take_damage(haft, target.global_position)
					if is_alive():
						stagger(-_charge_dir * 2.0, wall_stun_time)
					return Vector3.ZERO
				target.take_damage(charge_damage, global_position, self)
				_hit_landed = true
	if _travelled >= charge_distance:
		_end_action()
	return _charge_dir * charge_speed


func _after_custom_move() -> void:
	if not _charging:
		return
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		if collision.get_collider() is StaticBody3D and absf(collision.get_normal().y) < 0.5:
			stunned_by_wall = true
			Sfx.play("wall_slam", global_position)
			Fx.shake(0.6)
			stagger(collision.get_normal() * 2.0, wall_stun_time)
			return


func _end_custom_action() -> void:
	_charging = false
	if lane:
		lane.visible = false
