extends Node3D
## Fire made in code: a hot glow at the base, flame tongues that lick upward and flicker, embers
## that drift off on the heat, and a thin smoke. All GPU particles; their textures are drawn once
## at startup, so nothing is loaded from disk. Braziers use it at size 1; the burning stores use
## it wide (supply_depot.tscn). Set `emitting` to light or put out the fire.

## Overall scale: 1 is a brazier's flame, about 0.8 m tall.
@export var size := 1.0
## Half-extents of the burning area in metres; a stack of stores burns wide.
@export var area := Vector3(0.16, 0.04, 0.16)
@export var smoke := true
@export var emitting := true:
	set(value):
		emitting = value
		for system in _systems:
			system.emitting = value
			if value and system.is_inside_tree():
				system.restart()

static var _flame_texture: Texture2D
static var _glow_texture: Texture2D
static var _smoke_texture: Texture2D

var _systems: Array[GPUParticles3D] = []


func _ready() -> void:
	_draw_textures()
	var width := area.x + area.z
	# A wide fire stacks many flames on each other; each burns fainter, so the stack stays orange
	# instead of blooming white. A brazier (width 0.32) is unchanged.
	var heat := clampf(1.0 - (width - 0.32) * 0.35, 0.45, 1.0)
	_add(_glow(heat), int(3 + 4 * width))
	_add(_flames(heat), int(10 * size + 32 * width * (0.5 + 0.5 * heat)))
	_add(_embers(), int(6 * size + 16 * width))
	if smoke:
		_add(_smoke(), int(4 * size + 8 * width))


func _add(system: GPUParticles3D, amount: int) -> void:
	system.amount = maxi(amount, 1)
	system.preprocess = system.lifetime
	system.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	system.visibility_aabb = AABB(Vector3(-1.5, -0.5, -1.5) * size - area, Vector3(3.0, 5.0, 3.0) * size + area * 2.0)
	add_child(system)
	_systems.append(system)
	system.emitting = emitting


# --- The four layers ---------------------------------------------------------------------

## A few big, slow, soft blobs at the base: the bed of the fire glowing through the flames.
func _glow(heat: float) -> GPUParticles3D:
	var process := _rising(Vector3(area.x, 0.02, area.z), 0.05, 0.15, 0.2, 20.0)
	process.scale_min = 0.8
	process.scale_max = 1.1
	process.color_ramp = _ramp([
		[0.0, Color(1.0, 0.45, 0.12, 0.0)], [0.3, Color(1.0, 0.42, 0.1, 0.55)], [1.0, Color(0.9, 0.25, 0.05, 0.0)]])
	return _system(0.6, process, _quad(Vector2(1.0, 0.75) * size + Vector2(area.x, area.z) * 1.6, _additive(_glow_texture, 0.55 * heat)))


## The flames: teardrop tongues that rise, sway on turbulence, cool from white-gold to red, and shrink.
func _flames(heat: float) -> GPUParticles3D:
	var process := _rising(area, 0.5, 1.0, 1.5, 10.0)
	process.scale_min = 0.6
	process.scale_max = 1.3
	process.scale_curve = _curve([[0.0, 0.5], [0.22, 1.0], [1.0, 0.12]])
	process.angle_min = -12.0
	process.angle_max = 12.0
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 1.3
	process.turbulence_noise_scale = 2.4
	process.turbulence_noise_speed_random = 0.5
	process.turbulence_influence_min = 0.04
	process.turbulence_influence_max = 0.14
	var warm := 0.55 + 0.45 * heat  # a wide fire burns deeper orange, with less white-gold
	process.color_ramp = _ramp([
		[0.0, Color(1.0, 0.78 * warm, 0.4 * warm, 0.0)], [0.1, Color(1.0, 0.7 * warm, 0.3 * warm, 0.85)],
		[0.4, Color(0.95, 0.4 * warm, 0.09, 0.7)], [0.75, Color(0.6, 0.14, 0.03, 0.35)], [1.0, Color(0.25, 0.05, 0.02, 0.0)]])
	var system := _system(0.72, process, _quad(Vector2(0.42, 0.62) * size, _additive(_flame_texture, 0.9 * sqrt(heat))))
	system.randomness = 0.25
	return system


## Embers: tiny bright sparks that ride the heat up and wander off, living a while.
func _embers() -> GPUParticles3D:
	var process := _rising(area + Vector3(0.05, 0.0, 0.05), 0.7, 1.7, 0.6, 32.0)
	process.scale_min = 0.6
	process.scale_max = 1.0
	process.scale_curve = _curve([[0.0, 1.0], [0.7, 0.8], [1.0, 0.0]])
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 2.5
	process.turbulence_noise_scale = 1.4
	process.turbulence_influence_min = 0.2
	process.turbulence_influence_max = 0.45
	process.color_ramp = _ramp([
		[0.0, Color(1.0, 0.85, 0.45, 1.0)], [0.5, Color(1.0, 0.45, 0.1, 1.0)], [1.0, Color(0.6, 0.1, 0.02, 0.0)]])
	var system := _system(2.0, process, _quad(Vector2.ONE * 0.06 * sqrt(size), _additive(_glow_texture, 3.0)))
	system.randomness = 0.5
	return system


## Smoke: dark, slow, growing puffs above the flames, lit by the fire below them.
func _smoke() -> GPUParticles3D:
	var process := _rising(area * 0.8, 0.35, 0.7, 0.35, 15.0)
	process.emission_shape_offset = Vector3(0.0, 0.55 * size, 0.0)
	process.angle_min = -180.0
	process.angle_max = 180.0
	process.angular_velocity_min = -18.0
	process.angular_velocity_max = 18.0
	process.scale_min = 0.9
	process.scale_max = 1.3
	process.scale_curve = _curve([[0.0, 0.35], [1.0, 1.0]])
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.8
	process.turbulence_noise_scale = 3.0
	process.turbulence_influence_min = 0.05
	process.turbulence_influence_max = 0.12
	process.color_ramp = _ramp([
		[0.0, Color(0.11, 0.1, 0.095, 0.0)], [0.15, Color(0.12, 0.11, 0.1, 0.5)], [0.6, Color(0.1, 0.095, 0.09, 0.3)],
		[1.0, Color(0.08, 0.08, 0.08, 0.0)]])
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _smoke_texture
	material.roughness = 1.0
	material.metallic_specular = 0.0
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 0.4
	var system := _system(3.2, process, _quad(Vector2.ONE * 1.1 * size, material))
	system.randomness = 0.3
	return system


# --- Building blocks -----------------------------------------------------------------------

## Particles that start in a box and rise on their own heat.
func _rising(extents: Vector3, speed_min: float, speed_max: float, lift: float, spread: float) -> ParticleProcessMaterial:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = extents
	process.direction = Vector3.UP
	process.spread = spread
	process.initial_velocity_min = speed_min * size
	process.initial_velocity_max = speed_max * size
	process.gravity = Vector3(0.0, lift * size, 0.0)
	process.damping_min = 0.4
	process.damping_max = 0.9
	return process


func _system(lifetime: float, process: ParticleProcessMaterial, mesh: Mesh) -> GPUParticles3D:
	var system := GPUParticles3D.new()
	system.lifetime = lifetime
	system.process_material = process
	system.draw_pass_1 = mesh
	return system


func _quad(dimensions: Vector2, material: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = dimensions
	quad.material = material
	return quad


## Light that adds onto whatever is behind it; `intensity` above 1 lets the glow pass bloom it.
func _additive(texture: Texture2D, intensity: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	material.albedo_color = Color(intensity, intensity, intensity, 1.0)
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 0.2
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


# --- Textures drawn in code ----------------------------------------------------------------

static func _draw_textures() -> void:
	if _flame_texture:
		return
	_flame_texture = _draw_flame(64, 96)
	_glow_texture = _draw_glow(64)
	_smoke_texture = _draw_smoke(64)


## A teardrop: pointed tip at the top, round base, soft edges.
static func _draw_flame(width: int, height: int) -> ImageTexture:
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y in height:
		var v := (float(y) + 0.5) / height  # 0 at the tip, 1 at the base
		var half := 0.0
		if v < 0.66:
			half = 0.92 * pow(v / 0.66, 0.8)
		else:
			var t := (v - 0.66) / 0.34
			half = 0.92 * sqrt(maxf(1.0 - t * t, 0.0))
		for x in width:
			var u := absf((float(x) + 0.5) / width * 2.0 - 1.0)
			var edge := clampf(1.0 - u / maxf(half, 0.001), 0.0, 1.0)
			var alpha := pow(edge, 1.3) * smoothstep(0.0, 0.2, v)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)


## A soft round dot, bright in the middle.
static func _draw_glow(side: int) -> ImageTexture:
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var middle := (side - 1) * 0.5
	for y in side:
		for x in side:
			var d := clampf(Vector2(x - middle, y - middle).length() / (side * 0.5), 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(1.0 - d, 2.2)))
	return ImageTexture.create_from_image(image)


## A ragged puff: a soft disc broken up by noise.
static func _draw_smoke(side: int) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.09
	noise.fractal_octaves = 3
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var middle := (side - 1) * 0.5
	for y in side:
		for x in side:
			var d := clampf(Vector2(x - middle, y - middle).length() / (side * 0.5), 0.0, 1.0)
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(1.0 - d, 1.6) * (0.45 + 0.55 * n)))
	return ImageTexture.create_from_image(image)
