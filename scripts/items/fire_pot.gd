extends Node3D
## A thrown fire pot (G, frame 5): it arcs to where you aimed and bursts, staggering anyone
## close, then the ground burns for a few seconds and hurts whoever stands in it. The flames
## are the art pass's coded fire (scripts/fx/fire_fx.gd).

const FLIGHT := 0.55
const ARC := 2.2
const RADIUS := 2.2
## How wide this one burns (Ravel's Wildfire makes it wider).
var radius := RADIUS
const BURST_DAMAGE := 12.0
const BURST_POISE := 35.0
const BURN_DPS := 7.0
const BURN_TIME := 4.0
const TICK := 0.5

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _time := 0.0
var _landed := false
var _burn_left := 0.0
var _tick_left := 0.0
var _pot: Node3D
var _fire: Node3D


func launch(start: Vector3, target: Vector3) -> void:
	_from = start
	_to = target
	global_position = start
	_pot = ItemModel.build(&"fire_pot")
	_pot.scale = Vector3.ONE * 0.3
	add_child(_pot)


func _physics_process(delta: float) -> void:
	if not _landed:
		_time += delta
		var t := minf(_time / FLIGHT, 1.0)
		global_position = _from.lerp(_to, t) + Vector3.UP * sin(t * PI) * ARC
		_pot.rotate_x(delta * 9.0)
		if t >= 1.0:
			_burst()
		return
	_burn_left -= delta
	_tick_left -= delta
	if _tick_left <= 0.0 and _burn_left > 0.0:
		_tick_left = TICK
		for enemy in _enemies_within(radius):
			enemy.take_damage(BURN_DPS * TICK, global_position)
	if _burn_left <= 0.0 and _fire:
		_fire.emitting = false
		_fire = null
		get_tree().create_timer(1.5).timeout.connect(queue_free)


func _burst() -> void:
	_landed = true
	global_position = _to
	_pot.queue_free()
	_burn_left = BURN_TIME
	_tick_left = TICK
	var fire_script: Script = load("res://scripts/fx/fire_fx.gd")
	if fire_script:
		_fire = fire_script.new()
		_fire.size = 0.9
		_fire.area = Vector3(radius * 0.75, 0.05, radius * 0.75)
		add_child(_fire)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.18)
	light.light_energy = 2.5
	light.omni_range = radius * 3.0
	light.position = Vector3.UP * 0.8
	add_child(light)
	create_tween().tween_property(light, "light_energy", 0.0, BURN_TIME + 1.0)
	Sfx.play("wall_slam", global_position)
	Fx.shake(0.45)
	Fx.sparks(global_position + Vector3.UP * 0.4, global_position + Vector3.DOWN, 18)
	for enemy in _enemies_within(radius):
		enemy.take_damage(BURST_DAMAGE, global_position)
		if enemy.has_method("break_poise"):
			enemy.break_poise(BURST_POISE)


func _enemies_within(radius: float) -> Array:
	var scene := get_tree().current_scene
	var holder := scene.get_node_or_null("Enemies") if scene else null
	if holder == null:
		return []
	return holder.get_children().filter(func(enemy: Node) -> bool:
		return enemy is EnemyBase and enemy.is_alive() and enemy.global_position.distance_to(global_position) <= radius)
