extends Node
## Game-feel effects anyone can trigger: camera shake, hit sparks and blood, dust, parry flashes,
## floating damage numbers and barks. The sparks and blood themselves are made in
## scripts/fx/impact_fx.gd.

const FONT := preload("res://assets/fonts/IMFellEnglishSC-Regular.ttf")
const IMPACT := preload("res://scripts/fx/impact_fx.gd")
const NUMBER_COLORS := {
	"normal": Color(0.92, 0.88, 0.8),
	"heavy": Color(1.0, 0.6, 0.2),
	"player": Color(0.9, 0.15, 0.1),
}

var _shaker: Node3D
var _dust_mesh := QuadMesh.new()
var _dust_fade := Gradient.new()
var _dust_growth := Curve.new()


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
	IMPACT.warm_up(self)

	# Dust: soft round billboards in the colour of wet grit, lit by the scene, that swell and fade.
	var puff := GradientTexture2D.new()
	puff.width = 64
	puff.height = 64
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	puff.gradient = Gradient.new()
	puff.gradient.set_color(0, Color(1, 1, 1, 1))
	puff.gradient.set_color(1, Color(1, 1, 1, 0))
	var dust := StandardMaterial3D.new()
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust.vertex_color_use_as_albedo = true
	dust.albedo_texture = puff
	dust.roughness = 1.0
	_dust_mesh.size = Vector2.ONE * 0.6
	_dust_mesh.material = dust
	_dust_fade.set_color(0, Color(0.34, 0.33, 0.32, 0.6))
	_dust_fade.set_color(1, Color(0.34, 0.33, 0.32, 0.0))
	_dust_growth.max_value = 2.0
	_dust_growth.add_point(Vector2(0.0, 0.5))
	_dust_growth.add_point(Vector2(1.0, 1.6))


## strength 0..1: a light tap (~0.2) up to a heavy blow (~1).
func shake(strength: float) -> void:
	strength *= Settings.shake
	if strength <= 0.0:
		return
	_shaker.noise.amplitude = 2.5 * strength
	_shaker.noise.positional_multiplier_x = 0.06 * strength
	_shaker.noise.positional_multiplier_y = 0.06 * strength
	_shaker.noise.positional_multiplier_z = 0.06 * strength
	_shaker.emit()


## A wound: a few sparks off the armour, and blood thrown away from `from_position` that
## splashes on the floor.
func hit(at: Vector3, from_position: Vector3, heavy := false) -> void:
	var away := _away(at, from_position)
	IMPACT.sparks(_world_root(), at, away + Vector3.UP * 0.6, 6 if heavy else 3, false, 0.7 if heavy else 0.0)
	IMPACT.blood(_world_root(), at, away + Vector3.UP * 0.45, heavy)


## Sparks only (a blow caught on a shield), thrown away from `from_position`, with a flash.
func sparks(at: Vector3, from_position: Vector3, amount := 8) -> void:
	var away := _away(at, from_position)
	IMPACT.sparks(_world_root(), at, away + Vector3.UP * 0.6, amount, false, clampf(amount / 8.0, 0.6, 1.6))


## A parry: bright sparks thrown every way at once and a quick flash of light.
func parry(at: Vector3) -> void:
	IMPACT.sparks(_world_root(), at, Vector3.UP, 26, true, 0.0)
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.85, 0.55)
	flash.light_energy = 4.0
	flash.omni_range = 5.0
	_world_root().add_child(flash)
	flash.global_position = at
	var tween := flash.create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.18)
	tween.tween_callback(flash.queue_free)


## A puff of dust kicked up at someone's feet, drifting along `direction`.
func dust(at: Vector3, direction: Vector3, amount := 8) -> void:
	var particles := CPUParticles3D.new()
	particles.mesh = _dust_mesh
	particles.amount = amount
	particles.lifetime = 0.75
	particles.one_shot = true
	particles.explosiveness = 0.85
	var flat := Vector3(direction.x, 0.0, direction.z)
	particles.direction = flat.normalized() + Vector3.UP * 0.35 if flat.length() > 0.01 else Vector3.UP
	particles.spread = 40.0
	particles.initial_velocity_min = 0.8
	particles.initial_velocity_max = 2.2
	particles.damping_min = 2.5
	particles.damping_max = 4.0
	particles.gravity = Vector3.UP * 0.25
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.2
	particles.scale_amount_min = 0.7
	particles.scale_amount_max = 1.3
	particles.scale_amount_curve = _dust_growth
	particles.color_ramp = _dust_fade
	particles.finished.connect(particles.queue_free)
	_world_root().add_child(particles)
	particles.global_position = at + Vector3.UP * 0.15
	particles.emitting = true


func damage_number(at: Vector3, amount: float, style := "normal") -> void:
	if not Settings.damage_numbers:
		return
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


## Flat direction from `from_position` to `at`; straight up when they're on top of each other.
func _away(at: Vector3, from_position: Vector3) -> Vector3:
	var away := at - from_position
	away.y = 0.0
	return away.normalized() if away.length() > 0.01 else Vector3.UP


func _world_root() -> Node:
	return get_tree().current_scene if get_tree().current_scene else get_tree().root
