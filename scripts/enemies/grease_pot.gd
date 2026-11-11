extends Node3D
## A Tallow lad's grease pot (scripts/enemies/tallow_lad.gd). It comes in exactly as a
## grenadier's fire pot does (scripts/enemies/grenade.gd), so the warning reads the same: from
## the start of his wind-up a ring in the telegraph colour marks where it lands and how wide it
## spreads, and its middle fills as the pot comes. It doesn't burst or burn. It breaks into a
## slick of rendered fat, a dark glossy disc inside the ring, for SLICK_TIME seconds. While the
## player stands in it this keeps the "slick_until" meta (engine seconds) just ahead of now, and
## player.gd halves their speed and refuses a roll until it runs out: they slip. It hurts
## nobody; it holds them still for the grenadiers and the crossbows.

const FIRE_POT := preload("res://scripts/items/fire_pot.gd")
## How long the fat lies on the ground.
const SLICK_TIME := 6.0
## Each frame inside sets the meta this far ahead, so it lapses a moment after stepping out.
const HOLD := 0.15

## Where it lands (set by aim()).
var target := Vector3.ZERO
## Seconds from the ring going down to the pot landing, and how long the ring has been down.
var lands_in := 1.0
var shown := 0.0
var flying := false
var landed := false
var cancelled := false

var _from := Vector3.ZERO
var _flight := 0.55
var _time := 0.0
var _slick_left := 0.0
var _pot: Node3D
var _shadow: MeshInstance3D
var _ring: MeshInstance3D
var _area: MeshInstance3D
var _fill: MeshInstance3D
var _slick: MeshInstance3D
var _ring_material: StandardMaterial3D
var _area_material: StandardMaterial3D
var _fill_material: StandardMaterial3D
var _slick_material: StandardMaterial3D


## Puts the ring down at `at`; the pot lands `time` seconds from now.
func aim(at: Vector3, time: float) -> void:
	target = at
	lands_in = time
	global_position = at
	var colour := Settings.telegraph_color(1.0)
	# The ring: the same as the fire pot's, so the player learns one warning.
	var torus := TorusMesh.new()
	torus.inner_radius = FIRE_POT.RADIUS - 0.13
	torus.outer_radius = FIRE_POT.RADIUS
	torus.rings = 48
	_ring_material = _material(Color(colour.r, colour.g, colour.b, 0.75), null)
	torus.material = _ring_material
	_ring = _flat(torus, 0.05)
	_ring.scale = Vector3(1, 0.05, 1)
	# How wide it spreads: a faint wash, stronger toward the edge.
	_area_material = _material(colour, _radial([[0.0, 0.05], [0.55, 0.06], [0.97, 0.24], [1.0, 0.0]]))
	_area = _flat(_plane(FIRE_POT.RADIUS), 0.03)
	_area.mesh.material = _area_material
	# The fill: grows from the middle to the ring as the pot comes, and the pot lands when it's full.
	_fill_material = _material(colour, _radial([[0.0, 0.42], [0.7, 0.26], [1.0, 0.0]]))
	_fill = _flat(_plane(FIRE_POT.RADIUS), 0.04)
	_fill.mesh.material = _fill_material
	_fill.scale = Vector3(0.01, 1, 0.01)


## The pot leaves the lad's hand at `from` and lands on the ring after `flight` seconds.
func release(from: Vector3, flight: float) -> void:
	if cancelled or landed:
		return
	_from = from
	_flight = maxf(flight, 0.05)
	_time = 0.0
	flying = true
	# No fuse to light it: just the pot and its shadow under it all the way down.
	_pot = ItemModel.build(&"fire_pot")
	_pot.scale = Vector3.ONE * 0.3
	add_child(_pot)
	_pot.global_position = from
	var blot := _plane(0.45)
	blot.material = _material(Color(0, 0, 0), _radial([[0.0, 0.8], [0.6, 0.55], [1.0, 0.0]]))
	_shadow = _flat(blot, 0.035)
	_shadow.top_level = true
	_shadow.global_position = Vector3(from.x, target.y + 0.035, from.z)


## The throw never happened (he was staggered or killed with the pot in hand).
func cancel() -> void:
	if landed or flying:
		return
	cancelled = true
	queue_free()


## True while the fat lies on the ground.
func slick() -> bool:
	return landed and _slick_left > 0.0


func _physics_process(delta: float) -> void:
	if cancelled:
		return
	if not landed:
		shown += delta
		var p := clampf(shown / lands_in, 0.0, 1.0)
		var grow := maxf(p, 0.01)
		_fill.scale = Vector3(grow, 1, grow)
		_ring_material.albedo_color.a = lerpf(0.75, 1.0, p)
		if flying:
			_time += delta
			var t := minf(_time / _flight, 1.0)
			var ground := _from.lerp(target, t)
			_pot.global_position = ground + Vector3.UP * sin(t * PI) * FIRE_POT.ARC
			_pot.rotate_x(delta * 9.0)
			# The shadow sharpens as the pot comes down.
			_shadow.global_position = Vector3(ground.x, target.y + 0.035, ground.z)
			var near := 1.0 - (_pot.global_position.y - target.y) / (FIRE_POT.ARC + 2.0)
			_shadow.scale = Vector3.ONE * lerpf(1.3, 0.8, clampf(near, 0.0, 1.0))
			if t >= 1.0:
				_spill()
		elif shown > lands_in + 1.0:
			# Nobody threw it after all.
			cancel()
		return
	if _slick_left <= 0.0:
		return
	_slick_left -= delta
	if _slick_left > 0.0:
		var player := _player_inside()
		if player:
			player.set_meta(&"slick_until", Time.get_ticks_msec() / 1000.0 + HOLD)
	else:
		# Trodden in and gone: the disc and the ring fade together.
		create_tween().tween_property(_ring_material, "albedo_color:a", 0.0, 0.6)
		create_tween().tween_property(_slick_material, "albedo_color:a", 0.0, 0.6)
		get_tree().create_timer(1.5).timeout.connect(queue_free)


func _spill() -> void:
	landed = true
	flying = false
	if _pot:
		_pot.queue_free()
		_pot = null
	if _shadow:
		_shadow.queue_free()
		_shadow = null
	_fill.visible = false
	_area.visible = false
	# The ring stays bright while the fat lies there, so you can see where you'll slip.
	_ring_material.albedo_color.a = 0.8
	_slick_left = SLICK_TIME
	# The slick: dark amber fat, lit (not flat) so it catches the light like a wet floor, with a
	# soft edge. Depth-tested, unlike the ring, so it never draws over the player's legs.
	_slick_material = StandardMaterial3D.new()
	_slick_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slick_material.albedo_color = Color(0.3, 0.19, 0.06, 0.88)
	_slick_material.albedo_texture = _radial([[0.0, 1.0], [0.8, 0.95], [0.96, 0.5], [1.0, 0.0]])
	_slick_material.roughness = 0.12
	_slick_material.metallic_specular = 1.0
	# A little of its own colour, so it still shows in an unlit alley.
	_slick_material.emission_enabled = true
	_slick_material.emission = Color(0.45, 0.28, 0.08)
	_slick_material.emission_energy_multiplier = 0.25
	var disc := _plane(FIRE_POT.RADIUS - 0.08)
	disc.material = _slick_material
	_slick = _flat(disc, 0.03)
	# The same pot breaking as a fire pot, quieter: no burst behind it.
	Sfx.play("wall_slam", global_position, -6.0)
	Fx.dust(global_position, Vector3.UP, 10)


## The living player if they stand inside the ring (their middle within the radius). Anything in
## the "player" group without is_alive() counts as living.
func _player_inside() -> Node3D:
	for node in get_tree().get_nodes_in_group("player"):
		if node is Node3D and (not node.has_method("is_alive") or node.is_alive()):
			var flat := Vector2(node.global_position.x - global_position.x, node.global_position.z - global_position.z)
			if flat.length() <= FIRE_POT.RADIUS:
				return node
	return null


## An unshaded, see-through material drawn over the floor; `texture` shapes its alpha.
func _material(colour: Color, texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = colour
	material.albedo_texture = texture
	material.no_depth_test = true
	return material


## A round falloff: [offset, alpha] stops from the middle (0) to the edge (1).
func _radial(stops: Array) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(stops.map(func(s: Array) -> float: return s[0]))
	gradient.colors = PackedColorArray(stops.map(func(s: Array) -> Color: return Color(1, 1, 1, s[1])))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	return texture


## A square on the ground `radius` out from the middle each way (the round texture fills it).
func _plane(radius: float) -> PlaneMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	return plane


## A mesh lying on the floor at `lift`, casting no shadow.
func _flat(mesh: Mesh, lift: float) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position.y = lift
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance
