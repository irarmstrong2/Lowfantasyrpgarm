extends Node3D
## Small visual-only additions, built after navigation is baked. No gameplay RNG or physics.
const DECOR := preload("res://scripts/raid/raid_decor.gd")
const TERRACES := [&"goldsmiths_walk", &"bourse", &"lindenhall"]
const CITADEL := [&"outer_ward", &"treasury", &"keep"]
var district: StringName
var finished := false
var _moving: Array[Node3D] = []
var _origins: Array[Vector3] = []
var _time := 0.0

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
	var counts := {"banner": 0}
	for cell: Dictionary in raid.layout.cells:
		var template: Dictionary = SectionTemplates.TEMPLATES.get(cell.template, {})
		if template.is_empty(): continue
		var center: Vector3 = RaidGenerator.cell_center(cell.pos)
		var top: float = DECOR._top_of(template.floor)
		for row in 8:
			var line: String = template.rows[row]
			for col in 8:
				var mark := line[col]
				var at := center + Vector3(-10.5 + 3.0 * col, top, -10.5 + 3.0 * row)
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
	finished = true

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
	add_child(node)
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
	for i in _moving.size():
		var node := _moving[i]
		var phase := _time * 2.2 + i * 1.7
		node.position = _origins[i] + Vector3(cos(phase) * 0.28, sin(phase * 1.7) * 0.12, sin(phase) * 0.28)
