extends CharacterBody3D
## Player controller for an isometric action RPG: WASD moves (camera-relative),
## left click attacks toward the cursor (3-hit combo), Space dodges with i-frames,
## Q / middle mouse locks on to the enemy nearest the cursor, E uses the nearest interactable
## (any node in the "interactable" group with can_interact(), interact(player) and `prompt`),
## R binds wounds with a field dressing.

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal died
signal lock_target_changed(target: Node3D)
signal interact_target_changed(target: Node3D)
signal dressings_changed(count: int)

enum State { FREE, ATTACK, DODGE, HURT, BIND, DEAD }

## The isometric camera looks down a 45-degree diagonal, so input is rotated to match.
const ISO_YAW := PI / 4.0

## One entry per combo step. Times are in seconds; the animation is stretched to fit the swing.
const COMBO := [
	{"windup": 0.10, "active": 0.10, "recovery": 0.28, "damage": 12.0, "lunge": 3.0, "animation": "1H_Melee_Attack_Slice_Diagonal"},
	{"windup": 0.08, "active": 0.10, "recovery": 0.30, "damage": 14.0, "lunge": 3.5, "animation": "1H_Melee_Attack_Slice_Horizontal"},
	{"windup": 0.22, "active": 0.14, "recovery": 0.55, "damage": 26.0, "lunge": 6.0, "animation": "1H_Melee_Attack_Chop"},
]

@export var move_speed := 5.5
@export var turn_speed := 14.0
@export var max_health := 100.0
@export var max_stamina := 100.0
@export var stamina_regen := 30.0
@export var stamina_regen_delay := 0.7
@export var attack_cost := 14.0
@export var dodge_cost := 25.0
@export var dodge_speed := 13.0
@export var dodge_time := 0.32
## Hit-stun: being struck interrupts attacks and pushes the player back.
@export var hurt_time := 0.3
## Enemies within this distance can be locked on to; the lock breaks beyond lock_break_range.
@export var lock_range := 15.0
@export var lock_break_range := 20.0
@export var interact_range := 2.4
## Binding a wound: rooted for bind_time while bind_heal health comes back. A hit stops it.
@export var bind_time := 1.0
@export var bind_heal := 40.0

var health := 0.0
var stamina := 0.0
var state := State.FREE
## Raid modifiers from crew level, gear and Advantages.
var damage_mult := 1.0
var damage_taken_mult := 1.0
var lock_target: Node3D
var interact_target: Node3D
## Field dressings left this raid.
var dressings := 2

var _state_time := 0.0
var _combo_step := 0
var _attack_queued := false
var _hit_this_swing: Array[Node] = []
var _regen_wait := 0.0
var _dodge_dir := Vector3.ZERO
var _invulnerable := false
var _hurt_push := Vector3.ZERO
var _swing_sounded := false
var _step_timer := 0.0
var _bind_healed := 0.0

@onready var body: Node3D = $Body
@onready var model: Node3D = $Body/Model
@onready var hitbox: Area3D = $Body/Hitbox
@onready var lock_marker: Node3D = $LockMarker


func _ready() -> void:
	health = max_health
	stamina = max_stamina


func _physics_process(delta: float) -> void:
	_state_time += delta
	if not is_on_floor():
		velocity += get_gravity() * delta

	_update_lock_on()
	_update_interact()
	match state:
		State.FREE:
			_process_free(delta)
		State.ATTACK:
			_process_attack(delta)
		State.DODGE:
			_process_dodge()
		State.HURT:
			_process_hurt(delta)
		State.BIND:
			_process_bind()
		State.DEAD:
			_set_planar_velocity(Vector3.ZERO)

	move_and_slide()
	model.set_move_speed(Vector2(velocity.x, velocity.z).length() if state == State.FREE else 0.0)
	_process_stamina(delta)


func is_alive() -> bool:
	return state != State.DEAD


func is_invulnerable() -> bool:
	return _invulnerable


func heal(amount: float) -> void:
	health = minf(health + amount, max_health)
	health_changed.emit(health, max_health)


func set_dressings(count: int) -> void:
	dressings = count
	dressings_changed.emit(dressings)


## Applies a crew member's raid stats (Campaign.crew_bonus) at full health.
func apply_loadout(bonus: Dictionary) -> void:
	max_health = bonus.max_health
	health = max_health
	damage_mult = bonus.damage_mult
	health_changed.emit(health, max_health)


func take_damage(amount: float, from_position: Vector3) -> void:
	if _invulnerable or state == State.DEAD:
		return
	amount *= damage_taken_mult
	if amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	model.flash()
	Fx.shake(0.7)
	Fx.hit(global_position + Vector3.UP * 1.1, from_position)
	Fx.damage_number(global_position + Vector3.UP * 1.7, amount, "player")
	Sfx.play("hurt", global_position)
	if health <= 0.0:
		state = State.DEAD
		model.die()
		Sfx.play("death", global_position)
		died.emit()
		return
	var away := global_position - from_position
	away.y = 0.0
	_hurt_push = away.normalized() * 5.0
	state = State.HURT
	_state_time = 0.0
	model.play_action("Hit_A", hurt_time + 0.2)


func _process_free(delta: float) -> void:
	var dir := _input_direction()
	_set_planar_velocity(dir * move_speed)
	if lock_target:
		_turn_toward(_flat_direction_to(lock_target), delta)
	elif dir != Vector3.ZERO:
		_turn_toward(dir, delta)
	_step_timer -= delta
	if dir != Vector3.ZERO and _step_timer <= 0.0:
		_step_timer = 0.33
		Sfx.play("step", global_position, -12.0)

	if Input.is_action_just_pressed("dodge") and stamina >= dodge_cost:
		_start_dodge(dir)
	elif Input.is_action_just_pressed("attack") and stamina > 0.0:
		_start_attack(0)
	elif Input.is_action_just_pressed("bind") and dressings > 0 and health < max_health:
		_start_bind()


func _start_attack(step: int) -> void:
	state = State.ATTACK
	_state_time = 0.0
	_combo_step = step
	_attack_queued = false
	_hit_this_swing.clear()
	_swing_sounded = false
	_spend_stamina(attack_cost)
	var aim := _flat_direction_to(lock_target) if lock_target else _mouse_aim_direction()
	if aim != Vector3.ZERO:
		body.rotation.y = _yaw_for(aim)
	var swing: Dictionary = COMBO[step]
	model.play_action(swing.animation, swing.windup + swing.active + swing.recovery)


func _process_attack(delta: float) -> void:
	var swing: Dictionary = COMBO[_combo_step]
	var active_start: float = swing.windup
	var active_end: float = swing.windup + swing.active
	var total: float = active_end + swing.recovery
	var forward := -body.global_basis.z

	if _state_time < active_start:
		_set_planar_velocity(Vector3.ZERO)
	elif _state_time < active_end:
		if not _swing_sounded:
			_swing_sounded = true
			Sfx.play("swing", global_position)
		_set_planar_velocity(forward * swing.lunge)
		_apply_hits(swing.damage)
	else:
		_set_planar_velocity(Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, 30.0 * delta))

	if Input.is_action_just_pressed("attack") and _state_time > active_start:
		_attack_queued = true

	if _state_time >= active_end:
		if Input.is_action_just_pressed("dodge") and stamina >= dodge_cost:
			_start_dodge(_input_direction())
			return
		if _attack_queued and _combo_step < COMBO.size() - 1 and stamina > 0.0:
			_start_attack(_combo_step + 1)
			return

	if _state_time >= total:
		state = State.FREE


func _apply_hits(damage: float) -> void:
	for target in hitbox.get_overlapping_bodies():
		if target in _hit_this_swing or not target.has_method("take_damage"):
			continue
		_hit_this_swing.append(target)
		target.take_damage(damage * damage_mult, global_position)
		var heavy := _combo_step == COMBO.size() - 1
		Fx.shake(0.45 if heavy else 0.2)
		_hitstop(0.09 if heavy else 0.05)


func _start_dodge(dir: Vector3) -> void:
	if dir == Vector3.ZERO:
		dir = -body.global_basis.z
	_dodge_dir = dir.normalized()
	state = State.DODGE
	_state_time = 0.0
	_invulnerable = true
	_spend_stamina(dodge_cost)
	body.rotation.y = _yaw_for(_dodge_dir)
	model.play_action("Dodge_Forward", dodge_time)
	Sfx.play("dodge", global_position)


func _process_dodge() -> void:
	var t := _state_time / dodge_time
	_set_planar_velocity(_dodge_dir * lerpf(dodge_speed, move_speed * 0.5, t))
	# Invulnerable for the first 75% of the roll; the tail end is punishable.
	_invulnerable = t < 0.75
	if t >= 1.0:
		_invulnerable = false
		state = State.FREE


func _start_bind() -> void:
	state = State.BIND
	_state_time = 0.0
	_bind_healed = 0.0
	set_dressings(dressings - 1)
	model.play_action("Use_Item", bind_time)
	Sfx.play("dodge", global_position)


## Healing arrives over the whole binding, so being interrupted early wastes most of it.
func _process_bind() -> void:
	_set_planar_velocity(Vector3.ZERO)
	var due := bind_heal * minf(_state_time / bind_time, 1.0)
	if due > _bind_healed:
		heal(due - _bind_healed)
		_bind_healed = due
	if _state_time >= bind_time:
		state = State.FREE


func _process_hurt(delta: float) -> void:
	_set_planar_velocity(_hurt_push)
	_hurt_push = _hurt_push.move_toward(Vector3.ZERO, 25.0 * delta)
	if _state_time >= hurt_time:
		state = State.FREE


func _update_lock_on() -> void:
	if state == State.DEAD:
		_set_lock_target(null)
		return
	if Input.is_action_just_pressed("lock_on"):
		_set_lock_target(null if lock_target else _find_lock_candidate(_mouse_aim_point()))
	if lock_target == null:
		return
	if not lock_target.is_alive():
		# Target fell: hop to the next nearest enemy, if any.
		_set_lock_target(_find_lock_candidate(global_position))
	elif global_position.distance_to(lock_target.global_position) > lock_break_range:
		_set_lock_target(null)


func _update_interact() -> void:
	var best: Node3D = null
	var best_distance := interact_range
	if state != State.DEAD:
		for node: Node3D in get_tree().get_nodes_in_group("interactable"):
			var distance := global_position.distance_to(node.global_position)
			if distance < best_distance and node.can_interact():
				best = node
				best_distance = distance
	if best != interact_target:
		interact_target = best
		interact_target_changed.emit(best)
	if best and state == State.FREE and Input.is_action_just_pressed("interact"):
		best.interact(self)


func _find_lock_candidate(near_point: Vector3) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_alive() or global_position.distance_to(enemy.global_position) > lock_range:
			continue
		var distance := near_point.distance_to(enemy.global_position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best


func _set_lock_target(target: Node3D) -> void:
	if target == lock_target:
		return
	if is_instance_valid(lock_target):
		lock_target.targeted = false
	lock_target = target
	if target:
		target.targeted = true
	lock_marker.visible = target != null
	lock_target_changed.emit(target)


func _process(_delta: float) -> void:
	if lock_target:
		var bob := sin(Time.get_ticks_msec() * 0.005) * 0.1
		lock_marker.global_position = lock_target.global_position + Vector3(0.0, 3.0 + bob, 0.0)
		lock_marker.rotate_y(0.04)


func _process_stamina(delta: float) -> void:
	if state == State.ATTACK or state == State.DODGE:
		return
	if _regen_wait > 0.0:
		_regen_wait -= delta
	elif stamina < max_stamina:
		stamina = minf(stamina + stamina_regen * delta, max_stamina)
		stamina_changed.emit(stamina, max_stamina)


func _spend_stamina(amount: float) -> void:
	stamina = maxf(stamina - amount, 0.0)
	_regen_wait = stamina_regen_delay
	stamina_changed.emit(stamina, max_stamina)


func _hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func _input_direction() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, ISO_YAW)


func _mouse_aim_direction() -> Vector3:
	var offset := _mouse_aim_point() - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > 0.2 else Vector3.ZERO


## Where the cursor meets waist height; the player's own position if it can't be resolved.
func _mouse_aim_point() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return global_position
	var mouse := get_viewport().get_mouse_position()
	var ground := Plane(Vector3.UP, global_position.y + 1.0)
	var hit: Variant = ground.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	return hit if hit != null else global_position


func _flat_direction_to(target: Node3D) -> Vector3:
	var offset := target.global_position - global_position
	offset.y = 0.0
	return offset.normalized()


func _turn_toward(dir: Vector3, delta: float) -> void:
	body.rotation.y = lerp_angle(body.rotation.y, _yaw_for(dir), 1.0 - exp(-turn_speed * delta))


func _yaw_for(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func _set_planar_velocity(v: Vector3) -> void:
	velocity.x = v.x
	velocity.z = v.z
