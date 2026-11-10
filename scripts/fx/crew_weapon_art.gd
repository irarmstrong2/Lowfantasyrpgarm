extends Node
## Visual-only weapon replacements on the existing animated hand slots.

var wrapper: Node3D
var crew_id := ""
var _last := ""

func _ready() -> void:
	var items := get_node_or_null("/root/Items")
	if items:
		items.changed.connect(_refresh)
	_refresh.call_deferred()

func _refresh() -> void:
	if not is_instance_valid(wrapper) or not is_instance_valid(wrapper._instance) or get_parent() != wrapper._instance:
		return
	var items := get_node_or_null("/root/Items")
	if items == null:
		return
	var equipped: Dictionary = items.wearing(crew_id).get("weapon", {})
	var line := StringName(equipped.get("id", &""))
	var tier := clampi(int(equipped.get("tier", 0)), 0, 3)
	var key := "%s:%d" % [line, tier]
	if key == _last:
		return
	_last = key
	var specs := {
		"brenner": {"line": &"axe", "parts": ["1H_Sword"]},
		"nell": {"line": &"hooks", "parts": ["Knife", "Knife_Offhand"]},
		"oddo": {"line": &"maul", "parts": ["2H_Axe"]},
		"ravel": {"line": &"cane", "parts": ["1H_Wand"]},
	}
	if not specs.has(crew_id):
		return
	if crew_id == "ravel":
		var offhand := wrapper._instance.find_child("handslot_l", true, false) as Node3D
		if offhand:
			var previous := offhand.get_node_or_null("CrewWeaponSheath")
			if previous:
				previous.free()
			if line == &"cane" and "1H_Wand" in wrapper.gear:
				var sheath := Node3D.new()
				sheath.name = "CrewWeaponSheath"
				offhand.add_child(sheath)
				_bar(sheath, Vector3(0, -0.18, 0), Vector3(0, 0.95, 0), 0.048, Color("493b30"))
	for source_name: String in specs[crew_id].parts:
		var original := wrapper._instance.find_child(source_name, true, false) as MeshInstance3D
		if original == null:
			continue
		var old := original.get_parent().get_node_or_null("CrewWeaponArt")
		if old:
			old.free()
		var selected: bool = line == specs[crew_id].line and source_name in wrapper.gear and source_name not in wrapper.hidden_parts
		original.visible = not selected and source_name in wrapper.gear and source_name not in wrapper.hidden_parts
		if not selected:
			continue
		var weapon := Node3D.new()
		weapon.name = "CrewWeaponArt"
		weapon.transform = original.transform
		if crew_id in ["brenner", "nell"]:
			# Turn the blade and hook inward while retaining the hand's grip along the haft.
			weapon.transform.basis = weapon.transform.basis * Basis(Vector3.UP, PI)
		original.get_parent().add_child(weapon)
		match crew_id:
			"brenner": _axe(weapon, tier)
			"nell": _hook(weapon, tier)
			"oddo": _maul(weapon, tier)
			"ravel": _cane(weapon, tier)

func _material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.9
	return result

func _box(parent: Node3D, size: Vector3, position: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = position
	part.material_override = _material(color)
	part.material_overlay = wrapper._overlay
	parent.add_child(part)

func _axe(parent: Node3D, tier: int) -> void:
	var steel := Color(["766d5c", "615e57", "484a47", "363a38"][tier])
	var wood := Color(["5f4a37", "554431", "493c30", "39342d"][tier])
	_box(parent, Vector3(0.11, 1.12, 0.11), Vector3(0, 0.29, 0), wood)
	_box(parent, Vector3(0.15, 0.11, 0.15), Vector3(0, 0.70, 0), steel)
	# An extruded low-poly head has a cutting edge rather than a block-shaped blade.
	var width := 0.27 + 0.03 * tier
	var outline := PackedVector2Array([Vector2(0.0, 0.58), Vector2(width * 0.50, 0.57), Vector2(width, 0.47), Vector2(width * 0.87, 0.70), Vector2(width, 0.94), Vector2(width * 0.50, 0.85), Vector2(0.0, 0.82)])
	_polygon(parent, outline, 0.09 + 0.01 * tier, steel)

func _bar(parent: Node3D, from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var delta := to - from
	var mesh := CylinderMesh.new()
	mesh.top_radius = width
	mesh.bottom_radius = width
	mesh.height = delta.length()
	mesh.radial_segments = 6
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = (from + to) * 0.5
	part.quaternion = Quaternion(Vector3.UP, delta.normalized())
	part.material_override = _material(color)
	part.material_overlay = wrapper._overlay
	parent.add_child(part)

func _hook(parent: Node3D, tier: int) -> void:
	var steel := Color(["766d5c", "696860", "5a5c57", "4d524e"][tier])
	_bar(parent, Vector3(0, -0.20, 0), Vector3(0, 0.29, 0), 0.055, Color("504032"))
	var reach := 0.25 + 0.025 * tier
	var points := [Vector3(0, 0.25, 0), Vector3(0, 0.70, 0), Vector3(reach * 0.45, 0.82, 0), Vector3(reach, 0.73, 0), Vector3(reach * 1.10, 0.54, 0)]
	for i in points.size() - 1:
		_bar(parent, points[i], points[i + 1], 0.035 + 0.004 * tier, steel)
	_point(parent, points[-1], Vector3(reach * 0.80, 0.46, 0), 0.035 + 0.004 * tier, steel)

func _maul(parent: Node3D, tier: int) -> void:
	var wood := Color(["65513b", "594634", "4a3e32", "38342e"][tier])
	var steel := Color(["766d5c", "615e57", "484a47", "363a38"][tier])
	_bar(parent, Vector3(0, -0.38, 0), Vector3(0, 1.27, 0), 0.065, wood)
	var head := Vector3(0.46 + 0.04 * tier, 0.24 + 0.02 * tier, 0.24 + 0.02 * tier)
	_box(parent, head, Vector3(0, 1.14, 0), wood)
	for side in [-1.0, 1.0]:
		_box(parent, Vector3(0.09, head.y + 0.025, head.z + 0.025), Vector3(side * (head.x * 0.5 - 0.06), 1.14, 0), steel)

func _cane(parent: Node3D, tier: int) -> void:
	var steel := Color(["817c6c", "696a63", "505450", "3c403d"][tier])
	var wood := Color(["594637", "4e3d30", "42352c", "342e29"][tier])
	_bar(parent, Vector3(0, -0.20, 0), Vector3(0, 0.18, 0), 0.055, wood)
	_bar(parent, Vector3(0, 0.17, 0), Vector3(0, 1.12 + 0.05 * tier, 0), 0.025 + 0.003 * tier, steel)
	_point(parent, Vector3(0, 1.12 + 0.05 * tier, 0), Vector3(0, 1.26 + 0.05 * tier, 0), 0.025 + 0.003 * tier, steel)
	_box(parent, Vector3(0.23, 0.07, 0.08), Vector3(0.07, -0.14, 0), wood)

func _point(parent: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	var delta := to - from
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = delta.length()
	mesh.radial_segments = 6
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = (from + to) * 0.5
	part.quaternion = Quaternion(Vector3.UP, delta.normalized())
	part.material_override = _material(color)
	part.material_overlay = wrapper._overlay
	parent.add_child(part)

func _polygon(parent: Node3D, points: PackedVector2Array, thickness: float, color: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles := Geometry2D.triangulate_polygon(points)
	for face in [0, 1]:
		var z := thickness * (0.5 if face == 0 else -0.5)
		for i in range(0, triangles.size(), 3):
			for offset in ([0, 1, 2] if face == 0 else [2, 1, 0]):
				var point := points[triangles[i + offset]]
				tool.add_vertex(Vector3(point.x, point.y, z))
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		for p in [Vector3(a.x, a.y, thickness * 0.5), Vector3(a.x, a.y, -thickness * 0.5), Vector3(b.x, b.y, -thickness * 0.5), Vector3(a.x, a.y, thickness * 0.5), Vector3(b.x, b.y, -thickness * 0.5), Vector3(b.x, b.y, thickness * 0.5)]:
			tool.add_vertex(p)
	tool.generate_normals()
	var part := MeshInstance3D.new()
	part.mesh = tool.commit()
	part.material_override = _material(color)
	part.material_overlay = wrapper._overlay
	parent.add_child(part)
