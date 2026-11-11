extends Node3D
## A grenadier's fire pot (scripts/enemies/grenadier.gd), as frame 12 of the cycle 4 mockups
## draws it. From the start of his wind-up a ring in the telegraph colour (Settings: red, or
## amber for colour-blind players) marks where it will land and how wide it burns, the same
## ring the crew's own pots show when aimed. Its middle fills as the pot comes, and the pot
## bursts when the fill reaches the edge. The pot arcs over with its shadow under it and its
## fuse alight, then bursts as the crew's do (scripts/items/fire_pot.gd: the same burst, burn
## and flames): the burst hurts and staggers, and the ground burns for a few seconds. It burns
## the player, not the Varn. The player's "burn_taken" meta scales the burning (Sorn's apron
## halves it; the raid sets it).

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
var _halo: MeshInstance3D
var _shadow: MeshInstance3D
var _fire: Node3D
var _ring: MeshInstance3D
var _area: MeshInstance3D
var _fill: MeshInstance3D
var _ring_material: StandardMaterial3D
var _area_material: StandardMaterial3D
var _fill_material: StandardMaterial3D


## Puts the ring down at `at`; the pot lands `time` seconds from now.
func aim(at: Vector3, time: float) -> void:
	target = at
	lands_in = time
	global_position = at
	var colour := Settings.telegraph_color(1.0)
	# The ring: the crew's aim ring (player.gd), in the telegraph colour.
	var torus := TorusMesh.new()
	torus.inner_radius = FIRE_POT.RADIUS - 0.13
	torus.outer_radius = FIRE_POT.RADIUS
	torus.rings = 48
	_ring_material = _material(Color(colour.r, colour.g, colour.b, 0.75), null)
	torus.material = _ring_material
	_ring = _flat(torus, 0.05)
	_ring.scale = Vector3(1, 0.05, 1)
	# How wide it burns: a faint wash, stronger toward the edge.
	_area_material = _material(colour, _radial([[0.0, 0.05], [0.55, 0.06], [0.97, 0.24], [1.0, 0.0]]))
	_area = _flat(_plane(FIRE_POT.RADIUS), 0.03)
	_area.mesh.material = _area_material
	# The fill: grows from the middle to the ring as the pot comes, and the pot lands when it's full.
	_fill_material = _material(colour, _radial([[0.0, 0.42], [0.7, 0.26], [1.0, 0.0]]))
	_fill = _flat(_plane(FIRE_POT.RADIUS), 0.04)
	_fill.mesh.material = _fill_material
	_fill.scale = Vector3(0.01, 1, 0.01)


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
	# Its fuse alight: a warm glow around it and a little light, so it can be followed against
	# the night (the glow doesn't spin with the pot).
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.1
	var hot := _material(Color(1.0, 0.62, 0.25), _radial([[0.0, 0.75], [0.35, 0.4], [1.0, 0.0]]))
	hot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hot.no_depth_test = false
	quad.material = hot
	halo.mesh = quad
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.top_level = true
	add_child(halo)
	halo.global_position = from
	_halo = halo
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.25)
	glow.light_energy = 1.6
	glow.omni_range = 3.2
	halo.add_child(glow)
	# Its shadow on the ground, under it all the way down.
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


## True while the ground burns.
func burning() -> bool:
	return landed and _burn_left > 0.0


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
			_halo.global_position = _pot.global_position
			# The shadow sharpens as the pot comes down.
			_shadow.global_position = Vector3(ground.x, target.y + 0.035, ground.z)
			var near := 1.0 - (_pot.global_position.y - target.y) / (FIRE_POT.ARC + 2.0)
			_shadow.scale = Vector3.ONE * lerpf(1.3, 0.8, clampf(near, 0.0, 1.0))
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
	if _shadow:
		_shadow.queue_free()
		_shadow = null
	if _halo:
		_halo.queue_free()
		_halo = null
	_fill.visible = false
	_area.visible = false
	# The ring stays bright while the ground burns, so you can see where it hurts.
	_ring_material.albedo_color.a = 0.8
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
