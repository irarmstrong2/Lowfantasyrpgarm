extends Node
## Game-feel effects anyone can trigger: camera shake, hit particles, floating damage numbers.

const FONT := preload("res://assets/fonts/IMFellEnglishSC-Regular.ttf")
const NUMBER_COLORS := {
	"normal": Color(0.92, 0.88, 0.8),
	"heavy": Color(1.0, 0.6, 0.2),
	"player": Color(0.9, 0.15, 0.1),
}

var _shaker: Node3D
var _spark_mesh := BoxMesh.new()
var _blood_mesh := BoxMesh.new()


func _ready() -> void:
	_shaker = preload("res://addons/phantom_camera/scripts/phantom_camera/phantom_camera_noise_emitter_3d.gd").new()
	var noise := preload("res://addons/phantom_camera/scripts/resources/phantom_camera_noise_3d.gd").new()
	noise.frequency = 12.0
	noise.rotational_noise = true
	noise.positional_noise = true
	_shaker.noise = noise
	_shaker.duration = 0.12
	_shaker.decay_time = 0.18
	add_child(_shaker)

	_spark_mesh.size = Vector3.ONE * 0.05
	_spark_mesh.material = _unshaded(Color(1.0, 0.7, 0.3), 3.0)
	_blood_mesh.size = Vector3.ONE * 0.07
	_blood_mesh.material = _unshaded(Color(0.35, 0.02, 0.02), 0.0)


## strength 0..1: a light tap (~0.2) up to a heavy blow (~1).
func shake(strength: float) -> void:
	_shaker.noise.amplitude = 2.5 * strength
	_shaker.noise.positional_multiplier_x = 0.06 * strength
	_shaker.noise.positional_multiplier_y = 0.06 * strength
	_shaker.noise.positional_multiplier_z = 0.06 * strength
	_shaker.emit()


## Sparks and blood bursting away from `from_position`.
func hit(at: Vector3, from_position: Vector3, heavy := false) -> void:
	var away := at - from_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.UP
	_burst(at, away, _spark_mesh, 10 if heavy else 6, 6.0, 0.25, 4.0)
	_burst(at, away, _blood_mesh, 14 if heavy else 8, 3.5, 0.5, 12.0)


func damage_number(at: Vector3, amount: float, style := "normal") -> void:
	var label := Label3D.new()
	label.text = str(roundi(amount))
	label.font = FONT
	label.font_size = 64 if style == "heavy" else 48
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = NUMBER_COLORS.get(style, NUMBER_COLORS.normal)
	label.outline_modulate = Color(0, 0, 0, 0.85)
	label.outline_size = 10
	_world_root().add_child(label)
	label.global_position = at + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "global_position:y", label.global_position.y + 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.35)
	tween.chain().tween_callback(label.queue_free)


## A shouted line above someone's head.
func bark(at: Vector3, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = FONT
	label.font_size = 40
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color(0.85, 0.8, 0.7)
	label.outline_modulate = Color(0, 0, 0, 0.85)
	label.outline_size = 8
	_world_root().add_child(label)
	label.global_position = at
	var tween := label.create_tween()
	tween.tween_property(label, "global_position:y", at.y + 0.4, 1.4)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4).set_delay(1.0)
	tween.tween_callback(label.queue_free)


func _burst(at: Vector3, direction: Vector3, mesh: Mesh, amount: int, speed: float, lifetime: float, gravity: float) -> void:
	var particles := CPUParticles3D.new()
	particles.mesh = mesh
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = direction + Vector3.UP * 0.6
	particles.spread = 50.0
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.gravity = Vector3.DOWN * gravity
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.4
	particles.finished.connect(particles.queue_free)
	_world_root().add_child(particles)
	particles.global_position = at
	particles.emitting = true


func _world_root() -> Node:
	return get_tree().current_scene if get_tree().current_scene else get_tree().root


func _unshaded(color: Color, glow: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material
