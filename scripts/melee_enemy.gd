extends CharacterBody3D
## Melee enemy. Its behavior tree (ai/trees/melee_enemy.tres) decides when to chase and attack;
## this script owns the body: movement, the telegraphed attack, poise/stagger, and death.

enum State { ACTIVE, ATTACK, STAGGER, DEAD }

const RAISED := 1.92  # blade overhead, ~110 degrees
const FOLLOW_THROUGH := -0.35  # past horizontal, ~-20 degrees

@export var move_speed := 3.6
@export var turn_speed := 8.0
@export var max_health := 70.0
## Damage the enemy can absorb before staggering. Refills after a short pause without hits.
@export var max_poise := 30.0
@export var poise_regen := 15.0
@export var poise_regen_delay := 2.5
@export var stagger_time := 1.1
@export var attack_damage := 20.0
## The tell: the blade rises, eyes flare, and a marker grows on the ground.
@export var windup_time := 0.7
@export var strike_time := 0.15
## Punish window after the swing.
@export var recovery_time := 0.75
@export var strike_lunge := 6.0
## Seconds before a dead enemy returns to its start point; 0 keeps it dead.
@export var respawn_time := 8.0

var health := 0.0
var poise := 0.0
var state := State.ACTIVE
## Set by the player while locked on to this enemy (keeps the overhead bars visible).
var targeted := false

var _state_time := 0.0
var _move_dir := Vector3.ZERO
var _face_dir := Vector3.ZERO
var _knockback := Vector3.ZERO
var _poise_wait := 0.0
var _attack_target: Node3D
var _hit_landed := false
var _home := Vector3.ZERO
var _flesh_material: StandardMaterial3D
var _eyes_material: StandardMaterial3D
var _telegraph_material: StandardMaterial3D

@onready var body: Node3D = $Body
@onready var weapon_pivot: Node3D = $Body/WeaponPivot
@onready var hitbox: Area3D = $Body/Hitbox
@onready var telegraph: MeshInstance3D = $Body/Telegraph
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var bt_player: BTPlayer = $BTPlayer


func _ready() -> void:
	health = max_health
	poise = max_poise
	_home = global_position
	_flesh_material = _own_material($Body/Mesh)
	_flesh_material.emission_enabled = true
	_flesh_material.emission = Color(0.9, 0.12, 0.05)
	_flesh_material.emission_energy_multiplier = 0.0
	_eyes_material = _own_material($Body/Eyes)
	_telegraph_material = _own_material(telegraph)
	_set_tell(0.0)


func _physics_process(delta: float) -> void:
	_state_time += delta
	if not is_on_floor():
		velocity += get_gravity() * delta

	var planar := Vector3.ZERO
	match state:
		State.ACTIVE:
			planar = _move_dir * move_speed
			if _move_dir != Vector3.ZERO:
				_turn_toward(_move_dir, delta)
			elif _face_dir != Vector3.ZERO:
				_turn_toward(_face_dir, delta)
		State.ATTACK:
			planar = _process_attack(delta)
		State.STAGGER:
			if _state_time >= stagger_time:
				_recover()

	planar += _knockback
	_knockback = _knockback.move_toward(Vector3.ZERO, 25.0 * delta)
	velocity.x = planar.x
	velocity.z = planar.z
	move_and_slide()

	# Behavior tree tasks set these every tick they want movement.
	_move_dir = Vector3.ZERO
	_face_dir = Vector3.ZERO
	_process_poise(delta)


# --- Called by behavior tree tasks -------------------------------------------

func is_alive() -> bool:
	return state != State.DEAD


func is_attacking() -> bool:
	return state == State.ATTACK


func move_toward_point(point: Vector3) -> void:
	nav_agent.target_position = point
	var dir := nav_agent.get_next_path_position() - global_position
	dir.y = 0.0
	if dir.length() < 0.05:
		# No path yet (navmesh still baking): head straight for it.
		dir = point - global_position
		dir.y = 0.0
	_move_dir = dir.normalized()


func face_point(point: Vector3) -> void:
	_face_dir = point - global_position
	_face_dir.y = 0.0


func start_attack(target: Node3D) -> void:
	if state != State.ACTIVE:
		return
	state = State.ATTACK
	_state_time = 0.0
	_attack_target = target
	_hit_landed = false
	telegraph.visible = true


# --- Combat --------------------------------------------------------------------

func take_damage(amount: float, from_position: Vector3) -> void:
	if state == State.DEAD:
		return
	health -= amount
	poise -= amount
	_poise_wait = poise_regen_delay
	_flesh_material.emission_energy_multiplier = 4.0
	create_tween().tween_property(_flesh_material, "emission_energy_multiplier", 0.0, 0.25)

	var away := global_position - from_position
	away.y = 0.0
	away = away.normalized()
	if health <= 0.0:
		_die()
	elif poise <= 0.0:
		_stagger(away)
	else:
		_knockback = away * 1.5


func _process_attack(delta: float) -> Vector3:
	var strike_end := windup_time + strike_time
	if _state_time < windup_time:
		var p := _state_time / windup_time
		# Tracks the target early in the windup, then commits so it can be dodged.
		if p < 0.7 and is_instance_valid(_attack_target):
			_turn_toward(_attack_target.global_position - global_position, delta * 2.0)
		weapon_pivot.rotation.x = lerpf(0.0, RAISED, ease(p, 0.4))
		_set_tell(p)
		return Vector3.ZERO

	if _state_time < strike_end:
		telegraph.visible = false
		_set_tell(0.0)
		weapon_pivot.rotation.x = lerpf(RAISED, FOLLOW_THROUGH, (_state_time - windup_time) / strike_time)
		if not _hit_landed:
			for target in hitbox.get_overlapping_bodies():
				if target.is_in_group("player"):
					target.take_damage(attack_damage, global_position)
					_hit_landed = true
		return -body.global_basis.z * strike_lunge

	if _state_time >= strike_end + recovery_time:
		_end_attack()
	return Vector3.ZERO


func _end_attack() -> void:
	state = State.ACTIVE
	weapon_pivot.rotation.x = 0.0
	telegraph.visible = false
	_set_tell(0.0)


func _stagger(away: Vector3) -> void:
	_end_attack()
	state = State.STAGGER
	_state_time = 0.0
	poise = max_poise
	_knockback = away * 5.0
	body.rotation.x = deg_to_rad(18.0)
	bt_player.active = false


func _recover() -> void:
	state = State.ACTIVE
	body.rotation.x = 0.0
	bt_player.active = true
	bt_player.restart()


func _die() -> void:
	_end_attack()
	state = State.DEAD
	bt_player.active = false
	collision_layer = 0
	_eyes_material.emission_energy_multiplier = 0.0
	create_tween().tween_property(body, "rotation:x", -PI / 2.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if respawn_time <= 0.0:
		return
	await get_tree().create_timer(respawn_time).timeout
	global_position = _home
	reset_physics_interpolation()
	body.rotation = Vector3.ZERO
	health = max_health
	poise = max_poise
	collision_layer = 4
	_recover()


func _process_poise(delta: float) -> void:
	if _poise_wait > 0.0:
		_poise_wait -= delta
	elif poise < max_poise:
		poise = minf(poise + poise_regen * delta, max_poise)


func _set_tell(amount: float) -> void:
	_eyes_material.emission_energy_multiplier = 1.0 + amount * 7.0
	_telegraph_material.albedo_color.a = amount * 0.55
	telegraph.scale = Vector3.ONE * lerpf(0.4, 1.0, amount)


func _turn_toward(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	body.rotation.y = lerp_angle(body.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-turn_speed * delta))


func _own_material(mesh: MeshInstance3D) -> StandardMaterial3D:
	var material: StandardMaterial3D = mesh.get_active_material(0).duplicate()
	mesh.material_override = material
	return material
