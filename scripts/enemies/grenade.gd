extends Node3D
## A grenadier's fire pot (scripts/enemies/grenadier.gd). From the start of his wind-up a
## red-amber ring marks where it will land and how wide it burns, the same ring the crew's own
## pots show when aimed, filling in as the pot comes. Then the pot arcs over and bursts as the
## crew's do (scripts/items/fire_pot.gd: the same burst, burn and flames): the burst hurts and
## staggers, and the ground burns for a few seconds. It burns the player, not the Varn. The
## player's "burn_taken" meta scales the burning (Sorn's apron halves it; the raid sets it).

const FIRE_POT := preload("res://scripts/items/fire_pot.gd")
const FIRE_FX := "res://scripts/fx/fire_fx.gd"
## The ground burns the player once a second, at the crew's pots' rate (BURN_DPS). Every hit
## knocks the player off balance, so ticking twice a second as the crew's do would pin them in
## the flames; once a second leaves time to walk out.
const TICK := 1.0

## Where it lands (set by aim()).
var target := Vector3.ZERO
## Seconds from the ring going down to the pot landing, and how long the ring has been down.
var lands_in := 1.0
var shown := 0.0
var flying := false
var landed := false
var cancelled := false
## The physics frame it last hurt the player on (-1: never), so whoever's watching can tell
## its hits from the blows landing around them.
var hurt_frame := -1

var _from := Vector3.ZERO
var _flight := 0.55
var _time := 0.0
var _burn_left := 0.0
var _tick_left := 0.0
var _pot: Node3D
var _fire: Node3D
var _ring: MeshInstance3D
var _fill: MeshInstance3D
var _ring_material: StandardMaterial3D
var _fill_material: StandardMaterial3D


## Puts the ring down at `at`; the pot lands `time` seconds from now.
func aim(at: Vector3, time: float) -> void:
	target = at
	lands_in = time
	global_position = at
	# Red-amber: between the Varn's red telegraphs and the crew's own gold aim ring.
	var colour := Color(0.95, 0.6, 0.08) if Settings.amber_telegraphs else Color(0.9, 0.18, 0.05)
	# The ring: the crew's aim ring (player.gd), in the Varn's colours.
	var torus := TorusMesh.new()
	torus.inner_radius = FIRE_POT.RADIUS - 0.15
	torus.outer_radius = FIRE_POT.RADIUS
	torus.rings = 48
	_ring_material = _material(Color(colour.r, colour.g, colour.b, 0.6))
	torus.material = _ring_material
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.scale = Vector3(1, 0.05, 1)
	_ring.position.y = 0.05
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	# Inside it, a disc that grows to the ring as the pot comes: how long is left.
	var disc := CylinderMesh.new()
	disc.top_radius = FIRE_POT.RADIUS - 0.1
	disc.bottom_radius = FIRE_POT.RADIUS - 0.1
	disc.height = 0.02
	disc.radial_segments = 40
	_fill_material = _material(Color(colour.r, colour.g, colour.b, 0.1))
	disc.material = _fill_material
	_fill = MeshInstance3D.new()
	_fill.mesh = disc
	_fill.position.y = 0.04
	_fill.scale = Vector3(0.15, 1, 0.15)
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fill)


## The pot leaves the grenadier's hand at `from` and lands on the ring after `flight` seconds.
func release(from: Vector3, flight: float) -> void:
	if cancelled or landed:
		return
	_from = from
	_flight = maxf(flight, 0.05)
	_time = 0.0
	flying = true
	_pot = ItemModel.build(&"fire_pot")
	_pot.scale = Vector3.ONE * 0.3
	add_child(_pot)
	_pot.global_position = from


## The throw never happened (he was staggered or killed with the pot in hand).
func cancel() -> void:
	if landed or flying:
		return
	cancelled = true
	queue_free()


## True while the ground burns.
func burning() -> bool:
	return landed and _burn_left > 0.0


func _physics_process(delta: float) -> void:
	if cancelled:
		return
	if not landed:
		shown += delta
		var p := clampf(shown / lands_in, 0.0, 1.0)
		var grow := lerpf(0.15, 1.0, p)
		_fill.scale = Vector3(grow, 1, grow)
		_fill_material.albedo_color.a = lerpf(0.1, 0.3, p)
		_ring_material.albedo_color.a = lerpf(0.6, 0.95, p)
		if flying:
			_time += delta
			var t := minf(_time / _flight, 1.0)
			_pot.global_position = _from.lerp(target, t) + Vector3.UP * sin(t * PI) * FIRE_POT.ARC
			_pot.rotate_x(delta * 9.0)
			if t >= 1.0:
				_burst()
		elif shown > lands_in + 1.0:
			# Nobody threw it after all.
			cancel()
		return
	_burn_left -= delta
	_tick_left -= delta
	if _tick_left <= 0.0 and _burn_left > 0.0:
		_tick_left = TICK
		var player := _player_inside()
		if player:
			hurt_frame = Engine.get_physics_frames()
			player.take_damage(FIRE_POT.BURN_DPS * TICK * float(player.get_meta(&"burn_taken", 1.0)), global_position)
	if _burn_left <= 0.0 and _fire:
		_fire.emitting = false
		_fire = null
		create_tween().tween_property(_ring_material, "albedo_color:a", 0.0, 0.6)
		get_tree().create_timer(1.5).timeout.connect(queue_free)


func _burst() -> void:
	landed = true
	flying = false
	if _pot:
		_pot.queue_free()
		_pot = null
	_fill.visible = false
	_ring_material.albedo_color.a = 0.35
	_burn_left = FIRE_POT.BURN_TIME
	_tick_left = TICK
	var fire_script: Script = load(FIRE_FX)
	if fire_script:
		_fire = fire_script.new()
		_fire.size = 0.9
		_fire.area = Vector3(FIRE_POT.RADIUS * 0.75, 0.05, FIRE_POT.RADIUS * 0.75)
		add_child(_fire)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.18)
	light.light_energy = 2.5
	light.omni_range = FIRE_POT.RADIUS * 3.0
	light.position = Vector3.UP * 0.8
	add_child(light)
	create_tween().tween_property(light, "light_energy", 0.0, FIRE_POT.BURN_TIME + 1.0)
	Sfx.play("wall_slam", global_position)
	Fx.shake(0.45)
	Fx.sparks(global_position + Vector3.UP * 0.4, global_position + Vector3.DOWN, 18)
	# The burst: it hurts and knocks the player off balance (a roll's opening is still safe).
	var player := _player_inside()
	if player:
		hurt_frame = Engine.get_physics_frames()
		player.take_damage(FIRE_POT.BURST_DAMAGE, global_position)


## The living player if they stand inside the ring (their middle within the radius).
func _player_inside() -> Node3D:
	for node in get_tree().get_nodes_in_group("player"):
		if node is Node3D and node.has_method("is_alive") and node.is_alive():
			var flat := Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z)
			if flat.length() <= FIRE_POT.RADIUS:
				return node
	return null


func _material(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = colour
	material.no_depth_test = true
	return material
