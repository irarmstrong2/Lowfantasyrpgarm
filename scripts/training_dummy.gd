extends CharacterBody3D
## Target for testing combat feel: flashes and staggers back when hit, collapses, then respawns.

@export var max_health := 60.0
@export var respawn_time := 3.0

var health := 0.0

var _knockback := Vector3.ZERO
var _home := Vector3.ZERO
var _material: StandardMaterial3D

@onready var mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	health = max_health
	_home = global_position
	_material = mesh.get_active_material(0).duplicate()
	_material.emission_enabled = true
	_material.emission = Color(0.9, 0.12, 0.05)
	_material.emission_energy_multiplier = 0.0
	mesh.material_override = _material


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	velocity.x = _knockback.x
	velocity.z = _knockback.z
	_knockback = _knockback.move_toward(Vector3.ZERO, 30.0 * delta)
	move_and_slide()


func take_damage(amount: float, from_position: Vector3) -> void:
	if health <= 0.0:
		return
	health -= amount
	var away := global_position - from_position
	away.y = 0.0
	_knockback = away.normalized() * 6.0
	Sfx.play("hit", global_position)
	Fx.hit(global_position + Vector3.UP * 1.1, from_position, amount >= 20.0)
	Fx.damage_number(global_position + Vector3.UP * 1.7, amount, "heavy" if amount >= 20.0 else "normal")

	_material.emission_energy_multiplier = 4.0
	create_tween().tween_property(_material, "emission_energy_multiplier", 0.0, 0.25)

	if health <= 0.0:
		_collapse()


func _collapse() -> void:
	collision_layer = 0
	var fall := create_tween()
	fall.tween_property(mesh, "rotation:x", -PI / 2.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(respawn_time).timeout
	global_position = _home
	reset_physics_interpolation()
	mesh.rotation = Vector3.ZERO
	health = max_health
	collision_layer = 4
