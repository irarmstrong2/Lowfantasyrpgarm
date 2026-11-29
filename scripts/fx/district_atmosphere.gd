extends Node3D
## Small visual-only additions, built after navigation is baked. No gameplay RNG or physics.
const DECOR := preload("res://scripts/raid/raid_decor.gd")
const TERRACES := [&"goldsmiths_walk", &"bourse", &"lindenhall"]
const CITADEL := [&"outer_ward", &"treasury", &"keep"]
const LOW_TOWN := [&"tanners_row", &"shambles", &"candle_lane", &"weavers_steps"]
const FIRE := preload("res://scripts/fx/fire_fx.gd")
var district: StringName
var finished := false
var _moving: Array[Node3D] = []
var _origins: Array[Vector3] = []
var _time := 0.0
var _puffs: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _mist: Array[Dictionary] = []
var _laundry_groups: Array[Dictionary] = []
var _soft_texture: Texture2D

func _ready() -> void:
	_build.call_deferred()

func _build() -> void:
	var raid := get_parent().get_parent()
	if raid == null or raid.get("layout") == null or raid.get("nav_ready") == null:
		finished = true
		return
	while not raid.nav_ready:
		await get_tree().process_frame
		if not is_inside_tree(): return
	var counts := {"banner": 0, "gull": 0, "mist": 0, "flies": 0, "steam": 0, "laundry": 0, "runoff": 0}
	for cell: Dictionary in raid.layout.cells:
		var template: Dictionary = SectionTemplates.TEMPLATES.get(cell.template, {})
		if template.is_empty(): continue
		var center: Vector3 = RaidGenerator.cell_center(cell.pos)
		var top: float = DECOR._top_of(template.floor)
		# This alley has matching walls on both ends of its north row.
		if district in LOW_TOWN and cell.template == &"lowtown_alley" and counts.laundry < 2:
			var line_at := center + Vector3(0, 3.35, -8.9)
			if _laundry_clear_of_flames(raid, line_at):
				_laundry(line_at)
				counts.laundry += 1
		for row in 8:
			var line: String = template.rows[row]
			for col in 8:
				var mark := line[col]
				var at := center + Vector3(-10.5 + 3.0 * col, top, -10.5 + 3.0 * row)
				if district == &"quays" and mark == "~" and col > 0 and line[col - 1] == "=" and counts.mist < 3:
					_water_mist(Vector3(at.x + 0.8, 0.20, at.z))
					counts.mist += 1
					if counts.gull < 2:
						_gull(Vector3(at.x + 1.0, 2.9, at.z))
						counts.gull += 1
				if district == &"tanners_row" and cell.template == &"tannery_yard" and mark == "k" and counts.flies < 2:
					_swarm("Flies", at + Vector3(0.0, 1.45, 0), Color(0.14, 0.12, 0.08), 0.11)
					counts.flies += 1
					if counts.steam < 1:
						# DistrictSurfaces places an open small tub beside this work barrel.
						_plume("Steam", at + Vector3(0.8, 0.8, 0.45), Color(0.79, 0.79, 0.70, 0.24), 0.55)
						counts.steam += 1
				if district == &"weavers_steps" and ((cell.template == &"dye_works" and mark == "k") or (cell.template == &"weavers_landing" and mark == "q")) and counts.runoff < 3:
					_runoff(at + Vector3(0.8, 0.06, 0.65), counts.runoff)
					counts.runoff += 1
				if district in CITADEL and mark == "#" and row < 7 and template.rows[row + 1][col] == "." and counts.banner < 3:
					_banner(at + Vector3(0, 2.5, 1.55))
					counts.banner += 1
	# Use existing street-lamp lights as anchors.
	var n := 0
	for light in raid.find_children("*", "OmniLight3D", true, false):
		if n >= 5: break
		if light.get_script() != preload("res://scripts/fx/flicker_light.gd"): continue
		if district in TERRACES and light.get_parent() != raid:
			_swarm("Moths", to_local(light.global_position) + Vector3.UP * 0.2, Color(0.82, 0.72, 0.48), 0.075)
			n += 1
	# The wall torches' FireFX nodes are direct raid children; lamps are not fires.
	if district in CITADEL or district in LOW_TOWN:
		var smoke_count := 0
		for child in raid.get_children():
			if smoke_count >= 5: break
			if child.get_script() != FIRE: continue
			_plume("TorchSmoke", to_local(child.global_position) + Vector3.UP * 0.28, Color(0.62, 0.60, 0.57, 0.4), 0.58)
			smoke_count += 1
	finished = true

func _soft_material(colour: Color) -> StandardMaterial3D:
	if _soft_texture == null:
		var tex := GradientTexture2D.new()
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.gradient = Gradient.new()
		tex.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		tex.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.65), Color(1, 1, 1, 0)])
		_soft_texture = tex
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = colour
	mat.albedo_texture = _soft_texture
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return mat

func _quad(label: String, at: Vector3, dimensions: Vector2, colour: Color, billboard: bool) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := QuadMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.material_override = _soft_material(colour)
	if billboard: instance.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance, true)
	return instance

func _plume(label: String, at: Vector3, colour: Color, size: float) -> void:
	# Three slow, feather-edged sprites per source; no extra lights or particle simulation.
	for i in 3:
		var puff := _quad(label, at, Vector2.ONE * size, colour, true)
		_puffs.append({"node": puff, "origin": at, "phase": i / 3.0, "alpha": colour.a})

func _water_mist(at: Vector3) -> void:
	var wisp := _quad("Mist", at, Vector2(4.0, 2.2), Color(0.60, 0.75, 0.77, 0.38), false)
	wisp.rotation.x = -PI * 0.5
	_mist.append({"node": wisp, "origin": at, "phase": _mist.size() * 1.8})

func _gull(at: Vector3) -> void:
	var gull := Node3D.new()
	gull.name = "Gull"
	gull.position = at
	add_child(gull, true)
	# Two slender, angled wings form the familiar shallow V from the overhead camera.
	for side in [-1.0, 1.0]:
		var wing := BoxMesh.new()
		wing.size = Vector3(0.43, 0.035, 0.11)
		var mesh := MeshInstance3D.new()
		mesh.mesh = wing
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.72, 0.75, 0.72)
		mesh.material_override = mat
		mesh.position.x = side * 0.19
		mesh.rotation.y = side * 0.42
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gull.add_child(mesh)
	_birds.append({"node": gull, "origin": at, "phase": _birds.size() * 2.6})

func _laundry(at: Vector3) -> void:
	var pieces: Array[Node3D] = [_box("LaundryLine", at, Vector3(12.0, 0.025, 0.025), Color("5c4e3d"))]
	for i in 4:
		var cloth := _box("Laundry", at + Vector3(-3.7 + 2.45 * i, -0.40, 0), Vector3(1.3, 0.78, 0.035), [Color("8d8371"), Color("736257"), Color("808077"), Color("81725f")][i])
		pieces.append(cloth)
		_moving.append(cloth)
		_origins.append(cloth.position)
	_laundry_groups.append({"at": at, "pieces": pieces})

func _laundry_near_actor(at: Vector3, actor: Vector3) -> bool:
	return absf(actor.x - at.x) < 8.0 and absf(actor.z - at.z) < 4.5

func _update_laundry_visibility() -> void:
	if _laundry_groups.is_empty(): return
	var raid := get_parent().get_parent()
	if raid == null: return
	var actors: Array[Node] = []
	var player: Node = raid.get("player")
	if player: actors.append(player)
	var enemies := raid.get_node_or_null("Enemies")
	if enemies: actors.append_array(enemies.get_children())
	for group in _laundry_groups:
		var clear := true
		for actor in actors:
			if actor is Node3D and _laundry_near_actor(group.at, to_local(actor.global_position)):
				clear = false
				break
		for piece: Node3D in group.pieces:
			piece.visible = clear

func _laundry_clear_of_flames(raid: Node, at: Vector3) -> bool:
	# Reject the whole span if any fire (wall torch or brazier) is close in plan view.
	# Keeping a generous margin also prevents cloth appearing to cross the torch in the raid view.
	for child in raid.find_children("*", "Node3D", true, false):
		if child.get_script() != FIRE: continue
		var flame := to_local(child.global_position)
		if absf(flame.x - at.x) < 7.5 and absf(flame.z - at.z) < 4.5:
			return false
	return true

func _runoff(at: Vector3, index: int) -> void:
	# Soft-edged overlapping stains let the floor grain show through.
	var colour: Color = [Color(0.20, 0.53, 0.65, 0.90), Color(0.50, 0.24, 0.38, 0.90), Color(0.25, 0.43, 0.55, 0.90)][index]
	for i in 2:
		var stain := _quad("DyeRunoff", at + Vector3(i * 0.35, 0.025 + i * 0.002, i * 0.13), Vector2(1.1 - i * 0.4, 0.65), colour, false)
		stain.rotation.x = -PI * 0.5
		stain.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL

func _box(label: String, at: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 1.0
	mesh.material = mat
	node.mesh = mesh
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node, true)
	return node

func _swarm(label: String, at: Vector3, colour: Color, size: float) -> void:
	for i in 4:
		var dot := _box(label, at + Vector3(i * 0.12, i * 0.04, 0), Vector3.ONE * size, colour)
		_moving.append(dot)
		_origins.append(dot.position)

func _banner(at: Vector3) -> void:
	_box("Banner", at, Vector3(0.8, 1.35, 0.035), Color("653c39"))

func _process(delta: float) -> void:
	_time += delta
	_update_laundry_visibility()
	for i in _moving.size():
		var node := _moving[i]
		var phase := _time * 2.2 + i * 1.7
		if node.name.begins_with("Laundry"):
			node.position = _origins[i] + Vector3(0, 0, sin(phase * 0.35) * 0.06)
		else:
			node.position = _origins[i] + Vector3(cos(phase) * 0.28, sin(phase * 1.7) * 0.12, sin(phase) * 0.28)
	for item in _puffs:
		var t := fposmod(_time * 0.22 + item.phase, 1.0)
		var puff: MeshInstance3D = item.node
		puff.position = item.origin + Vector3(t * 0.28, t * 1.0, 0)
		puff.scale = Vector3.ONE * (0.65 + 0.8 * t)
		var mat: StandardMaterial3D = puff.material_override
		mat.albedo_color.a = item.alpha * sin(PI * t)
	for item in _mist:
		item.node.position = item.origin + Vector3(sin(_time * 0.16 + item.phase) * 0.5, 0, 0)
	for item in _birds:
		var phase: float = _time * 0.55 + item.phase
		item.node.position = item.origin + Vector3(cos(phase) * 0.35, sin(phase * 1.4) * 0.12, sin(phase) * 0.5)
		item.node.rotation.y = -phase
