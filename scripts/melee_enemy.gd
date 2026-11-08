extends CharacterBody3D
## Melee enemy. Its behavior tree (ai/trees/melee_enemy.tres) decides when to chase and attack;
## this script owns the body: movement, the telegraphed attack, poise/stagger, and death.

enum State { ACTIVE, ATTACK, STAGGER, DEAD }

@export var move_speed := 3.6
@export var turn_speed := 8.0
@export var max_health := 70.0
## Damage the enemy can absorb before staggering. Refills after a short pause without hits.
@export var max_poise := 30.0
@export var poise_regen := 15.0
@export var poise_regen_delay := 2.5
@export var stagger_time := 1.1
@export var attack_damage := 20.0
## The tell: the attack animation winds up, the body glows, and a marker grows on the ground.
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
var _telegraph_material: StandardMaterial3D

@onready var body: Node3D = $Body
@onready var model: Node3D = $Body/Model
@onready var hitbox: Area3D = $Body/Hitbox
@onready var telegraph: MeshInstance3D = $Body/Telegraph
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var bt_player: BTPlayer = $BTPlayer


func _ready() -> void:
	health = max_health
	poise = max_poise
	_home = global_position
	_telegraph_material = telegraph.get_active_material(0).duplicate()
	telegraph.material_override = _telegraph_material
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
	model.set_move_speed(Vector2(velocity.x, velocity.z).length() if state == State.ACTIVE else 0.0)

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
	model.play_action("1H_Melee_Attack_Stab", windup_time + strike_time + recovery_time * 0.5)


# --- Combat --------------------------------------------------------------------

func take_damage(amount: float, from_position: Vector3) -> void:
	if state == State.DEAD:
		return
	health -= amount
	poise -= amount
	_poise_wait = poise_regen_delay
	model.flash()
	Sfx.play("hit", global_position)
	Fx.hit(global_position + Vector3.UP * 1.1, from_position, amount >= 20.0)
	Fx.damage_number(global_position + Vector3.UP * 1.7, amount, "heavy" if amount >= 20.0 else "normal")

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
		_set_tell(p)
		return Vector3.ZERO

	if _state_time < strike_end:
		if telegraph.visible:
			Sfx.play("swing", global_position)
		telegraph.visible = false
		_set_tell(0.0)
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
	telegraph.visible = false
	_set_tell(0.0)


func _stagger(away: Vector3) -> void:
	_end_attack()
	state = State.STAGGER
	_state_time = 0.0
	poise = max_poise
	_knockback = away * 5.0
	model.play_action("Hit_B", stagger_time)
	Sfx.play("stagger", global_position)
	Fx.shake(0.5)
	bt_player.active = false


func _recover() -> void:
	state = State.ACTIVE
	bt_player.active = true
	bt_player.restart()


func _die() -> void:
	_end_attack()
	state = State.DEAD
	bt_player.active = false
	collision_layer = 0
	model.die()
	Sfx.play("death", global_position)
	if respawn_time <= 0.0:
		return
	await get_tree().create_timer(respawn_time).timeout
	global_position = _home
	reset_physics_interpolation()
	model.revive()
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
	model.set_glow(amount)
	_telegraph_material.albedo_color.a = amount * 0.55
	telegraph.scale = Vector3.ONE * lerpf(0.4, 1.0, amount)


func _turn_toward(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	body.rotation.y = lerp_angle(body.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-turn_speed * delta))

