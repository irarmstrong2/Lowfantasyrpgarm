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
	if crew_id == "oddo" and wrapper._tree:
		# Use the kit's two-handed carry for the maul, not the one-handed resting pose.
		# Only the idle blend point changes; the bill, locomotion and attack clips restore normally.
		var idle: AnimationNodeAnimation = wrapper._tree.tree_root.get_node("loco").get_blend_point_node(0)
		idle.animation = "2H_Melee_Idle" if line == &"maul" else wrapper.idle_animation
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
				_bar(sheath, Vector3(0, -0.18, 0), Vector3(0, 0.95, 0), 0.048 + tier*0.006, Color(["66503c","514032","40382f","2c2b27"][tier]))
				for y in [-0.13,0.90]:
					_bar(sheath,Vector3(0,y-0.04,0),Vector3(0,y+0.04,0),0.056+tier*0.006,Color(["796b54","6c695a","55594f","3a403b"][tier]))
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
	var steel := Color(["826849", "646053", "464a43", "2c3430"][tier])
	var wood := Color(["5f4a37", "554431", "493c30", "39342d"][tier])
	_box(parent, Vector3(0.12, 1.22 + tier*0.035, 0.12), Vector3(0, 0.32, 0), wood)
	_box(parent, Vector3(0.17, 0.20, 0.17), Vector3(0, 0.77, 0), steel)
	# Broader working heads progress to a deep executioner's beard, within the sword's reach.
	var width: float = [0.40,0.47,0.56,0.66][tier]
	var bottom: float = [0.59,0.54,0.46,0.35][tier]
	var top: float = [1.02,1.06,1.11,1.17][tier]
	var outline := PackedVector2Array([Vector2(0,0.65),Vector2(width*0.38,0.63),Vector2(width*0.70,bottom),Vector2(width*0.90,bottom+0.035)])
	if tier == 0:
		outline.append_array(PackedVector2Array([Vector2(width*0.95,0.73),Vector2(width*0.75,0.77),Vector2(width,0.80)]))
	else: outline.append(Vector2(width,0.78))
	outline.append_array(PackedVector2Array([Vector2(width*0.88,top),Vector2(width*0.4,0.91),Vector2(0,0.9)]))
	_polygon(parent, outline, 0.11 + 0.015 * tier, steel)
	if tier >= 1:
		_box(parent,Vector3(0.19,0.09,0.19),Vector3(0,0.55,0),steel)
	if tier == 3:
		_box(parent,Vector3(0.23,0.14,0.20),Vector3(-0.12,0.78,0),steel)
	_wrap(parent,tier,0.075)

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
	var steel := Color(["826849", "696457", "4b5149", "303b34"][tier])
	_bar(parent, Vector3(0, -0.20, 0), Vector3(0, 0.29, 0), 0.055, Color("504032"))
	var reach := 0.27 + 0.055 * tier
	var crown := 0.82 + 0.055 * tier
	var points := [Vector3(0, 0.25, 0), Vector3(0, crown-0.12, 0), Vector3(reach * 0.45, crown, 0), Vector3(reach, crown-0.09, 0), Vector3(reach * 1.10, 0.53, 0)]
	for i in points.size() - 1:
		_bar(parent, points[i], points[i + 1], 0.035 + 0.012 * tier, steel)
	_point(parent, points[-1], Vector3(reach * 0.74, 0.40, 0), 0.035 + 0.012 * tier, steel)
	if tier >= 1:
		_box(parent,Vector3(0.14+tier*0.025,0.08,0.13),Vector3(0,0.23,0),steel)
	_wrap(parent,tier,0.068)

func _maul(parent: Node3D, tier: int) -> void:
	var wood := Color(["65513b", "594634", "4a3e32", "38342e"][tier])
	var steel := Color(["826849", "615e50", "484e45", "2c3630"][tier])
	_bar(parent, Vector3(0, -0.38, 0), Vector3(0, 1.27, 0), 0.065, wood)
	var head := Vector3(0.50 + 0.08 * tier, 0.27 + 0.045 * tier, 0.27 + 0.04 * tier)
	_box(parent, head, Vector3(0, 1.14, 0), wood if tier < 3 else steel)
	for side in [-1.0, 1.0]:
		_box(parent, Vector3(0.09+tier*0.012, head.y + 0.025, head.z + 0.025), Vector3(side * (head.x * 0.5 - 0.06), 1.14, 0), steel)
	if tier >= 1:
		_box(parent,Vector3(0.16,0.19+tier*0.04,0.16),Vector3(0,0.88,0),steel)
	if tier >= 2:
		_box(parent,Vector3(head.x+0.055,0.08,head.z*0.55),Vector3(0,1.14+head.y*0.5,0),steel)
	_wrap(parent,tier,0.082)

func _cane(parent: Node3D, tier: int) -> void:
	var steel := Color(["88775c", "5a594d", "484f45", "333f36"][tier])
	var wood := Color(["594637", "4e3d30", "42352c", "342e29"][tier])
	_bar(parent, Vector3(0, -0.20, 0), Vector3(0, 0.18, 0), 0.055, wood)
	_bar(parent, Vector3(0, 0.17, 0), Vector3(0, 1.12 + 0.055 * tier, 0), 0.027 + 0.008 * tier, steel)
	_point(parent, Vector3(0, 1.12 + 0.055 * tier, 0), Vector3(0, 1.27 + 0.055 * tier, 0), 0.027 + 0.008 * tier, steel)
	_box(parent, Vector3(0.23+tier*0.025, 0.07+tier*0.015, 0.08+tier*0.02), Vector3(0.07, -0.14, 0), wood if tier == 0 else steel)
	if tier >= 1:
		_box(parent,Vector3(0.18+tier*0.025,0.07,0.14),Vector3(0,0.18,0),steel)
	if tier >= 2:
		# A compact knuckle bow stays recognisably a concealed gentleman's blade.
		_bar(parent,Vector3(0.13,-0.14,0),Vector3(0.17,0.12,0),0.025+tier*0.005,steel)
	_wrap(parent,tier,0.065)

func _wrap(parent: Node3D, tier: int, radius: float) -> void:
	var cloth := Color(["74604a","62523f","49483b","353c33"][tier])
	for i in tier+2:
		var y := -0.12+i*0.055
		_bar(parent,Vector3(0,y,0),Vector3(0,y+0.032,0),radius,cloth)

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
