extends Node3D
## Rain on wet nights. Raids whose seed is a multiple of three already play rain (raid.gd,
## _start_sound); this makes it seen: streaks falling round the player, rings where the drops land,
## every grim surface wetter and glossier with puddles in the low places, and the ground mist
## thicker and drifting faster. It lives in night_environment.tscn; outside a raid it stays dry.

const GRIM := preload("res://scripts/fx/grim_surfaces.gd")
## Half the width of the patch of rain kept round the player, in metres.
const REACH := 14.0

var raining := false

var _player: Node3D


func _ready() -> void:
	set_process(false)
	# The raid sets its seed in its own _ready, which comes after this one.
	await get_tree().process_frame
	var raid := _raid()
	if raid and (raid.raining() if raid.has_method("raining") else int(raid.raid_seed) % 3 == 0):  # raid.gd decides
		start()


## Starts the rain here, whatever the seed.
func start() -> void:
	if raining:
		return
	raining = true
	_player = get_tree().get_first_node_in_group("player")
	add_child(_streaks())
	add_child(_splashes())
	GRIM.set_rain(1.0)
	_wetter_air()
	set_process(true)


func _exit_tree() -> void:
	if raining:
		GRIM.set_rain(0.0)


func _process(_delta: float) -> void:
	if is_instance_valid(_player):
		global_position = Vector3(_player.global_position.x, 0.0, _player.global_position.z)


func _raid() -> Node:
	var node := get_parent()
	while node:
		if "raid_seed" in node:
			return node
		node = node.get_parent()
	return null


## Long thin streaks falling from about 9 m, drawn along their fall, faint against the night.
func _streaks() -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(REACH, 0.6, REACH)
	process.emission_shape_offset = Vector3(0.0, 9.0, 0.0)
	process.direction = Vector3(0.12, -1.0, 0.05)
	process.spread = 2.0
	process.initial_velocity_min = 13.0
	process.initial_velocity_max = 16.0
	process.gravity = Vector3(0.0, -4.0, 0.0)
	process.color_ramp = _ramp(Color(0.7, 0.75, 0.86), [[0.0, 0.0], [0.15, 0.15], [0.85, 0.15], [1.0, 0.0]])
	var system := _system(1300, 0.72, process, _quad(Vector2(0.02, 0.55), _line_texture(), false))
	system.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	return system


## Rings on the ground where the drops land: each opens out and fades in a third of a second.
func _splashes() -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(REACH - 1.0, 0.0, REACH - 1.0)
	process.emission_shape_offset = Vector3(0.0, 0.09, 0.0)
	process.gravity = Vector3.ZERO
	process.initial_velocity_min = 0.0
	process.initial_velocity_max = 0.0
	process.scale_min = 0.6
	process.scale_max = 1.2
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.25))
	growth.add_point(Vector2(1.0, 1.0))
	var curve := CurveTexture.new()
	curve.curve = growth
	process.scale_curve = curve
	process.color_ramp = _ramp(Color(0.78, 0.83, 0.93), [[0.0, 0.32], [1.0, 0.0]])
	return _system(320, 0.35, process, _quad(Vector2.ONE * 0.34, _ring_texture(), true))


## Rain thickens the mist and the night's fog, makes it drift faster, and dims the moon a little.
## The scene's own resources are copied first, so the hub and other raids stay as they were.
func _wetter_air() -> void:
	var mist := get_parent().get_node_or_null("GroundMist") as FogVolume
	if mist and mist.material:
		mist.material = mist.material.duplicate()
		mist.material.set_shader_parameter("density", 0.075)
		mist.material.set_shader_parameter("clear", 0.38)
		mist.material.set_shader_parameter("drift", Vector3(0.7, 0.0, 0.25))
	var world := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world and world.environment:
		world.environment = world.environment.duplicate()
		world.environment.fog_density *= 1.4
		world.environment.volumetric_fog_density *= 1.5
	var moon := get_parent().get_node_or_null("Moon") as DirectionalLight3D
	if moon:
		moon.light_energy *= 0.8


func _system(amount: int, lifetime: float, process: ParticleProcessMaterial, mesh: Mesh) -> GPUParticles3D:
	var system := GPUParticles3D.new()
	system.amount = amount
	system.lifetime = lifetime
	system.preprocess = lifetime
	system.process_material = process
	system.draw_pass_1 = mesh
	system.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	system.visibility_aabb = AABB(Vector3(-REACH - 2.0, -1.0, -REACH - 2.0), Vector3(REACH * 2.0 + 4.0, 12.0, REACH * 2.0 + 4.0))
	return system


func _quad(size: Vector2, texture: Texture2D, flat: bool) -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = size
	if flat:
		quad.orientation = PlaneMesh.FACE_Y
	quad.material = material
	return quad


## One colour, its alpha stepping through `alphas` ([offset, alpha] pairs) over a particle's life.
static func _ramp(colour: Color, alphas: Array) -> GradientTexture1D:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var colours := PackedColorArray()
	for stop: Array in alphas:
		offsets.append(stop[0])
		colours.append(Color(colour, stop[1]))
	gradient.offsets = offsets
	gradient.colors = colours
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	return texture


## A soft vertical line, for a falling streak.
static func _line_texture() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 16
	texture.height = 4
	texture.fill_from = Vector2(0.0, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	texture.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	return texture


## A thin ring, for a splash seen from above.
static func _ring_texture() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0.0, 0.62, 0.8, 1.0])
	texture.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	return texture
