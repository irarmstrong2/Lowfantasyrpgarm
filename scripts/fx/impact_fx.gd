extends RefCounted
## Sparks and blood made in code, for Fx (scripts/autoload/fx.gd).
## Sparks: hot streaks that fly along their own paths and cool from white to red as they fall,
## with a glint and a quick flash of light where steel met steel.
## Blood: droplets that arc and fall, a puff of fine red mist, and splashes that land on the floor
## where the drops come down, dark and wet, fading after a while.
## Textures are drawn once (Fx calls warm_up() at startup); nothing is loaded from disk.

## How long a splash stays on the floor, how long it takes to fade, and how many can lie about at once.
const SPLASH_LIFE := 50.0
const SPLASH_FADE := 4.0
const MAX_SPLASHES := 60
## Physics layer 1, "world": the floors splashes land on.
const WORLD_MASK := 1
## Long enough for the slowest droplet to land; each burst's nodes are freed after this.
const BURST_LIFE := 1.2

static var _spark_process: ParticleProcessMaterial
static var _ring_process: ParticleProcessMaterial
static var _glint_process: ParticleProcessMaterial
static var _drop_process: ParticleProcessMaterial
static var _mist_process: ParticleProcessMaterial
static var _streak_mesh: QuadMesh
static var _glint_mesh: QuadMesh
static var _big_glint_mesh: QuadMesh
static var _drop_mesh: QuadMesh
static var _mist_mesh: QuadMesh
static var _splash_textures: Array[Texture2D] = []
static var _spatter_textures: Array[Texture2D] = []
static var _wet_texture: Texture2D
static var _splashes: Array = []


## Draws the textures (about 30 ms) and builds the materials, once.
static func prepare() -> void:
	if _streak_mesh:
		return
	_spark_process = _sparks_process(false)
	_ring_process = _sparks_process(true)

	_glint_process = ParticleProcessMaterial.new()
	_glint_process.gravity = Vector3.ZERO
	_glint_process.initial_velocity_min = 0.0
	_glint_process.initial_velocity_max = 0.0
	_glint_process.angle_min = -45.0
	_glint_process.angle_max = 45.0
	_glint_process.scale_curve = _curve([[0.0, 0.4], [0.2, 1.0], [1.0, 0.55]])
	_glint_process.color_ramp = _ramp([
		[0.0, Color(1.0, 0.97, 0.9, 1.0)], [0.4, Color(1.0, 0.82, 0.55, 0.75)], [1.0, Color(1.0, 0.55, 0.2, 0.0)]])

	_drop_process = _thrown(30.0, 1.6, 5.0, 13.0)
	_drop_process.emission_sphere_radius = 0.1
	_drop_process.damping_min = 0.2
	_drop_process.damping_max = 0.8
	_drop_process.lifetime_randomness = 0.35
	_drop_process.scale_min = 0.45
	_drop_process.scale_max = 1.3
	_drop_process.color_ramp = _ramp([
		[0.0, Color(0.62, 0.05, 0.04, 1.0)], [0.75, Color(0.45, 0.03, 0.025, 1.0)], [1.0, Color(0.38, 0.02, 0.02, 0.0)]])

	_mist_process = _thrown(26.0, 0.5, 1.9, 1.2)
	_mist_process.emission_sphere_radius = 0.12
	_mist_process.damping_min = 2.0
	_mist_process.damping_max = 3.5
	_mist_process.angle_min = -180.0
	_mist_process.angle_max = 180.0
	_mist_process.scale_min = 0.6
	_mist_process.scale_max = 1.1
	_mist_process.scale_curve = _curve([[0.0, 0.35], [1.0, 1.0]])
	_mist_process.color_ramp = _ramp([
		[0.0, Color(0.6, 0.05, 0.04, 0.0)], [0.12, Color(0.52, 0.04, 0.03, 0.5)], [1.0, Color(0.32, 0.02, 0.02, 0.0)]])

	_streak_mesh = _quad(Vector2(0.05, 0.34), _glowing(_draw_streak(16, 64), 1.7, false))
	_glint_mesh = _quad(Vector2.ONE * 0.6, _glowing(_draw_star(64), 1.7, true))
	_big_glint_mesh = _quad(Vector2.ONE * 1.15, _glint_mesh.material)
	_drop_mesh = _quad(Vector2(0.065, 0.13), _liquid(_draw_drop(32, 64), false))
	_mist_mesh = _quad(Vector2.ONE * 0.55, _liquid(_draw_puff(64), true))
	for variant in 3:
		_splash_textures.append(_draw_splash(128, variant, false))
		_spatter_textures.append(_draw_splash(128, variant, true))
	var wet := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	wet.fill(Color(1.0, 0.22, 0.0, 1.0))  # occlusion, roughness (wet), metal
	_wet_texture = ImageTexture.create_from_image(wet)


## Fires one of each burst far out of sight, so the particle shaders are built while the game starts
## rather than on the first blow (which otherwise shows nothing for a moment).
static func warm_up(parent: Node) -> void:
	prepare()
	var burst := _burst(parent, Vector3(0.0, -500.0, 0.0))
	_emit(burst, _spark_process, _streak_mesh, 1, Vector3.UP, 0.1, true)
	_emit(burst, _ring_process, _streak_mesh, 1, Vector3.UP, 0.1, true)
	_emit(burst, _glint_process, _glint_mesh, 1, Vector3.UP, 0.1, false)
	_emit(burst, _drop_process, _drop_mesh, 1, Vector3.UP, 0.1, true)
	_emit(burst, _mist_process, _mist_mesh, 1, Vector3.UP, 0.1, false)


## Hot sparks off steel. They fan out around `direction`, or every way at once for a `ring` (a parry).
## `flash` lights the spot for an instant (0 for no light).
static func sparks(root: Node, at: Vector3, direction: Vector3, amount: int, ring := false, flash := 1.0) -> void:
	prepare()
	var burst := _burst(root, at)
	_emit(burst, _ring_process if ring else _spark_process, _streak_mesh, amount, direction, 0.6, true)
	_emit(burst, _glint_process, _big_glint_mesh if ring else _glint_mesh, 1, Vector3.UP, 0.13, false)
	if flash > 0.0:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.72, 0.42)
		light.light_energy = 1.6 * flash
		light.omni_range = 2.5 + flash
		burst.add_child(light)
		light.create_tween().tween_property(light, "light_energy", 0.0, 0.14)


## A wound: droplets thrown along `direction` that arc and fall, a puff of fine red mist, and
## splashes on the floor where the drops come down. `heavy` for a big blow: more of everything.
static func blood(root: Node, at: Vector3, direction: Vector3, heavy: bool) -> void:
	prepare()
	var burst := _burst(root, at)
	_emit(burst, _drop_process, _drop_mesh, 24 if heavy else 13, direction, 0.8, true)
	_emit(burst, _mist_process, _mist_mesh, 6 if heavy else 4, direction, 0.5, false)
	_splash_under(root, at, direction, heavy)


# --- Bursts -------------------------------------------------------------------------------

## A holder at `at` for one burst's particles and light, freed once they're spent.
static func _burst(root: Node, at: Vector3) -> Node3D:
	var burst := Node3D.new()
	root.add_child(burst)
	burst.global_position = at
	root.get_tree().create_timer(BURST_LIFE, false).timeout.connect(burst.queue_free)
	return burst


## One shot of particles thrown along `direction`. Streaks are drawn along their own flight.
static func _emit(burst: Node3D, process: ParticleProcessMaterial, mesh: Mesh, amount: int, direction: Vector3, lifetime: float, streak: bool) -> void:
	var system := GPUParticles3D.new()
	system.amount = maxi(amount, 1)
	system.lifetime = lifetime
	system.one_shot = true
	system.explosiveness = 1.0
	system.fixed_fps = 0
	system.process_material = process
	system.draw_pass_1 = mesh
	if streak:
		system.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	system.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	system.visibility_aabb = AABB(Vector3(-4.0, -4.0, -4.0), Vector3(8.0, 8.0, 8.0))
	system.basis = _aim(direction)
	burst.add_child(system)
	system.emitting = true


## A basis whose -Z, the way the particles are thrown, points along `direction`.
static func _aim(direction: Vector3) -> Basis:
	var forward := direction.normalized() if direction.length() > 0.001 else Vector3.UP
	var up := Vector3.UP if absf(forward.y) < 0.95 else Vector3.BACK
	return Basis.looking_at(forward, up)


# --- Splashes on the floor ----------------------------------------------------------------

## Where the thrown drops come down: a splash by the wound, spatters further along.
static func _splash_under(root: Node, at: Vector3, direction: Vector3, heavy: bool) -> void:
	var viewport := root.get_viewport()
	var world := viewport.find_world_3d() if viewport else null
	var space := world.direct_space_state if world else null
	if space == null:
		return
	var along := Vector3(direction.x, 0.0, direction.z)
	along = along.normalized() if along.length() > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var side := along.cross(Vector3.UP)
	for i in (3 if heavy else 2):
		var reach := randf_range(0.25, 0.55) if i == 0 else randf_range(0.6, 1.4)
		var start := at + along * reach + side * randf_range(-0.3, 0.3)
		var query := PhysicsRayQueryParameters3D.create(start + Vector3.UP * 0.2, start + Vector3.DOWN * 3.0, WORLD_MASK)
		var hit := space.intersect_ray(query)
		if hit.is_empty() or hit.normal.y < 0.6:
			continue
		var texture: Texture2D = _splash_textures.pick_random() if i == 0 else _spatter_textures.pick_random()
		var size := randf_range(0.6, 0.9) if i == 0 else randf_range(0.55, 0.8)
		_splash(root, texture, hit.position, hit.normal, along, size * (1.3 if heavy else 1.0), 0.1 + reach * 0.25)


## One splash on the floor, its spray pointing `along`. It lands after `delay`, spreads a little,
## lies wet for SPLASH_LIFE seconds, then soaks away.
static func _splash(root: Node, texture: Texture2D, position: Vector3, normal: Vector3, along: Vector3, size: float, delay: float) -> void:
	var decal := Decal.new()
	decal.texture_albedo = texture
	decal.texture_orm = _wet_texture
	decal.size = Vector3(size * 1.25, 0.4, size)
	decal.normal_fade = 0.5
	decal.modulate = Color(1.0, 1.0, 1.0, 0.0)
	root.add_child(decal)
	var x := (along - normal * along.dot(normal)).normalized().rotated(normal, randf_range(-0.35, 0.35))
	decal.global_transform = Transform3D(Basis(x, normal, x.cross(normal)), position)
	var full := decal.size
	var tween := decal.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(decal, "modulate:a", 1.0, 0.06)
	tween.parallel().tween_property(decal, "size", full, 0.25).from(full * Vector3(0.7, 1.0, 0.7)).set_ease(Tween.EASE_OUT)
	tween.tween_interval(SPLASH_LIFE)
	tween.tween_property(decal, "modulate:a", 0.0, SPLASH_FADE)
	tween.tween_callback(decal.queue_free)
	decal.set_meta(&"tween", tween)
	_splashes.append(decal)
	_trim_splashes()


## Past MAX_SPLASHES, the oldest soak away early.
static func _trim_splashes() -> void:
	_splashes = _splashes.filter(func(decal: Variant) -> bool: return is_instance_valid(decal) and not decal.is_queued_for_deletion())
	while _splashes.size() > MAX_SPLASHES:
		var oldest: Decal = _splashes.pop_front()
		(oldest.get_meta(&"tween") as Tween).kill()
		var fade := oldest.create_tween()
		fade.tween_property(oldest, "modulate:a", 0.0, 0.6)
		fade.tween_callback(oldest.queue_free)


# --- Materials ----------------------------------------------------------------------------

## Sparks thrown in a cone (or every way, for a ring): they slow in the air, fall, cool and shrink.
static func _sparks_process(ring: bool) -> ParticleProcessMaterial:
	var process := _thrown(180.0 if ring else 40.0, 3.5 if ring else 2.5, 10.0 if ring else 7.5, 9.8)
	process.damping_min = 1.0
	process.damping_max = 3.0
	process.lifetime_randomness = 0.6
	process.scale_min = 0.6
	process.scale_max = 1.25
	process.scale_curve = _curve([[0.0, 1.0], [0.5, 0.75], [1.0, 0.2]])
	process.color_ramp = _ramp([
		[0.0, Color(1.0, 0.97, 0.88, 1.0)], [0.15, Color(1.0, 0.8, 0.45, 1.0)], [0.45, Color(1.0, 0.5, 0.15, 0.95)],
		[0.8, Color(0.8, 0.2, 0.05, 0.6)], [1.0, Color(0.45, 0.07, 0.02, 0.0)]])
	return process


## Particles flung from a small ball along -Z (the burst is turned to face the throw), under gravity.
static func _thrown(spread: float, speed_min: float, speed_max: float, gravity: float) -> ParticleProcessMaterial:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.06
	process.direction = Vector3.FORWARD
	process.spread = spread
	process.initial_velocity_min = speed_min
	process.initial_velocity_max = speed_max
	process.gravity = Vector3(0.0, -gravity, 0.0)
	return process


static func _quad(dimensions: Vector2, material: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = dimensions
	quad.material = material
	return quad


## Light that adds onto whatever is behind it; `intensity` above 1 lets the glow pass bloom it.
static func _glowing(texture: Texture2D, intensity: float, billboard: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	material.albedo_color = Color(intensity, intensity, intensity, 1.0)
	return material


## Blood in the air: its own colour whatever the light, so it reads at night.
static func _liquid(texture: Texture2D, billboard: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	return material


static func _curve(points: Array) -> CurveTexture:
	var curve := Curve.new()
	for point: Array in points:
		curve.add_point(Vector2(point[0], point[1]))
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture


static func _ramp(stops: Array) -> GradientTexture1D:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var colours := PackedColorArray()
	for stop: Array in stops:
		offsets.append(stop[0])
		colours.append(stop[1])
	gradient.offsets = offsets
	gradient.colors = colours
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	return texture


# --- Textures drawn in code ---------------------------------------------------------------

## A thin streak, brightest at its head (the top, which leads) and trailing off behind.
static func _draw_streak(width: int, height: int) -> ImageTexture:
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y in height:
		var v := (float(y) + 0.5) / height
		var along := smoothstep(0.0, 0.12, v) * pow(1.0 - v, 1.2)
		for x in width:
			var u := (float(x) + 0.5) / width * 2.0 - 1.0
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(along * exp(-u * u * 9.0) * 1.3, 0.0, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## A drop of blood in flight: a round head (leading, at the top) drawn out into a short tail,
## a touch darker at the rim so it reads as round.
static func _draw_drop(width: int, height: int) -> ImageTexture:
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var head := 0.27
	for y in height:
		var v := (float(y) + 0.5) / height
		var half := 0.0
		if v < head:
			var t := (head - v) / head
			half = 0.9 * sqrt(maxf(1.0 - t * t, 0.0))
		else:
			half = 0.9 * pow(1.0 - (v - head) / (1.0 - head), 1.4)
		for x in width:
			var u := absf((float(x) + 0.5) / width * 2.0 - 1.0)
			var shade := 0.78 + 0.22 * clampf(1.0 - u / maxf(half, 0.01), 0.0, 1.0)
			image.set_pixel(x, y, Color(shade, shade, shade, clampf((half - u) * 8.0, 0.0, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## A starburst: a hot core, a faint halo and four thin rays, for the glint where a blow lands.
static func _draw_star(side: int) -> ImageTexture:
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var p := Vector2((float(x) + 0.5) / side * 2.0 - 1.0, (float(y) + 0.5) / side * 2.0 - 1.0)
			var d := p.length()
			var core := pow(clampf(1.0 - d * 1.6, 0.0, 1.0), 2.5)
			var rays := (exp(-absf(p.y) * 40.0) * (1.0 - absf(p.x)) + exp(-absf(p.x) * 40.0) * (1.0 - absf(p.y))) * 0.9
			var halo := pow(clampf(1.0 - d, 0.0, 1.0), 4.0) * 0.35
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(core + rays + halo, 0.0, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## A soft, ragged puff for the mist.
static func _draw_puff(side: int) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 23
	noise.frequency = 0.1
	noise.fractal_octaves = 3
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var middle := (side - 1) * 0.5
	for y in side:
		for x in side:
			var d := clampf(Vector2(x - middle, y - middle).length() / (side * 0.5), 0.0, 1.0)
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(1.0 - d, 1.8) * (0.35 + 0.65 * n)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Blood on the floor seen from above, thrown toward +x. A splash has a body of merged lobes, streaks
## flung out ahead of it that thin toward their ends, and droplets further on; a spatter is drops
## alone, big near where they came from and smaller further along.
static func _draw_splash(side: int, variant: int, spatter: bool) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7001 + variant * 31 + (500 if spatter else 0)
	var blobs := _spatter_blobs(rng) if spatter else _splash_blobs(rng)

	# Each blob adds a soft bump: 1 at its centre, nothing beyond 1.6 times its radii.
	var field := PackedFloat32Array()
	field.resize(side * side)
	var scale := side * 0.5
	for blob: Array in blobs:
		var centre: Vector2 = blob[0]
		var radii: Vector2 = blob[1]
		var c := cos(blob[2])
		var s := sin(blob[2])
		var reach := maxf(radii.x, radii.y) * 1.6
		for y in range(maxi(int((centre.y - reach + 1.0) * scale), 0), mini(int((centre.y + reach + 1.0) * scale) + 1, side)):
			var py := (float(y) + 0.5) / scale - 1.0 - centre.y
			for x in range(maxi(int((centre.x - reach + 1.0) * scale), 0), mini(int((centre.x + reach + 1.0) * scale) + 1, side)):
				var px := (float(x) + 0.5) / scale - 1.0 - centre.x
				var along := (px * c + py * s) / radii.x
				var across := (py * c - px * s) / radii.y
				var d := (along * along + across * across) / 2.56
				if d < 1.0:
					field[y * side + x] += (1.0 - d) * (1.0 - d)

	# A ragged edge from noise; a little brighter where it's thin, darker where it pooled.
	var noise := FastNoiseLite.new()
	noise.seed = 50 + variant
	noise.frequency = 0.1
	var data := PackedByteArray()
	data.resize(side * side * 4)
	for y in side:
		for x in side:
			var i := y * side + x
			var f := field[i] + noise.get_noise_2d(x, y) * 0.2
			var deep := clampf((f - 0.36) / 0.8, 0.0, 1.0)
			data[i * 4] = int(lerpf(142.0, 100.0, deep))
			data[i * 4 + 1] = int(lerpf(13.0, 8.0, deep))
			data[i * 4 + 2] = int(lerpf(10.0, 7.0, deep))
			data[i * 4 + 3] = int(smoothstep(0.3, 0.42, f) * 255.0)
	var image := Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, data)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Blobs as [centre, radii (along, across), angle], in units of -1..1 across the texture.
static func _splash_blobs(rng: RandomNumberGenerator) -> Array:
	var blobs: Array = []
	for i in rng.randi_range(5, 7):
		var r := rng.randf_range(0.1, 0.24)
		blobs.append([Vector2(rng.randf_range(-0.42, 0.0), rng.randf_range(-0.2, 0.2)),
				Vector2(r * rng.randf_range(1.0, 1.4), r), rng.randf_range(-0.6, 0.6)])
	for i in rng.randi_range(4, 7):
		var angle := rng.randf_range(-0.7, 0.7)
		var heading := Vector2(cos(angle), sin(angle))
		var start := rng.randf_range(0.12, 0.3)
		var length := rng.randf_range(0.2, 0.42)
		var width := rng.randf_range(0.03, 0.05)
		for bead in 3:
			var t := (bead + 0.5) / 3.0
			blobs.append([heading * (start + length * t), Vector2(length / 3.0 * 1.1, width * (1.0 - t * 0.55)), angle])
	for i in rng.randi_range(10, 16):
		var angle := rng.randf_range(-1.0, 1.0) if rng.randf() < 0.8 else rng.randf_range(-PI, PI)
		var r := rng.randf_range(0.014, 0.045)
		blobs.append([Vector2(cos(angle), sin(angle)) * rng.randf_range(0.38, 0.86), Vector2(r * rng.randf_range(1.0, 1.8), r), angle])
	return blobs


## Drops big enough to see from the camera, drawn out along the throw, some with a short tail
## running on ahead (the way a drop smears when it lands moving), and fine flecks around them.
static func _spatter_blobs(rng: RandomNumberGenerator) -> Array:
	var blobs: Array = []
	for i in rng.randi_range(4, 7):
		var t := rng.randf()
		var centre := Vector2(lerpf(-0.55, 0.3, t), rng.randf_range(-0.4, 0.4) * (0.5 + t * 0.5))
		var r := rng.randf_range(0.07, 0.15) * lerpf(1.2, 0.8, t)
		var angle := rng.randf_range(-0.35, 0.35)
		var ahead := Vector2(cos(angle), sin(angle))
		blobs.append([centre, Vector2(r * rng.randf_range(1.2, 1.8), r), angle])
		if rng.randf() < 0.6:
			blobs.append([centre + ahead * r * 1.6, Vector2(r * 1.1, r * 0.45), angle])
			blobs.append([centre + ahead * r * 2.6, Vector2(r * 0.8, r * 0.25), angle])
	for i in rng.randi_range(8, 14):
		var r := rng.randf_range(0.025, 0.05)
		blobs.append([Vector2(rng.randf_range(-0.7, 0.75), rng.randf_range(-0.55, 0.55)),
				Vector2(r * rng.randf_range(1.0, 1.6), r), rng.randf_range(-0.5, 0.5)])
	return blobs
