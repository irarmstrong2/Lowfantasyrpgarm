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
	if not is_instance_valid(wrapper) or not is_instance_valid(wrapper._instance):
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
	var original := wrapper._instance.find_child("1H_Sword", true, false) as MeshInstance3D
	if original == null:
		return
	var old := original.get_parent().get_node_or_null("CrewWeaponArt")
	if old:
		old.free()
	var use_axe: bool = line == &"axe" and "1H_Sword" in wrapper.gear and "1H_Sword" not in wrapper.hidden_parts
	original.visible = not use_axe and "1H_Sword" in wrapper.gear and "1H_Sword" not in wrapper.hidden_parts
	if not use_axe:
		return
	var weapon := Node3D.new()
	weapon.name = "CrewWeaponArt"
	weapon.transform = original.transform
	original.get_parent().add_child(weapon)
	_axe(weapon, tier)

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
	var width := 0.33 + 0.045 * tier
	var outline := PackedVector2Array([Vector2(0.0, 0.50), Vector2(width, 0.43), Vector2(width * 1.15, 0.91 + tier * 0.025), Vector2(0.0, 0.82)])
	_polygon(parent, outline, 0.09 + 0.01 * tier, steel)

func _polygon(parent: Node3D, points: PackedVector2Array, thickness: float, color: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in [0, 1]:
		var z := thickness * (0.5 if face == 0 else -0.5)
		for index in ([0, 1, 2, 0, 2, 3] if face == 0 else [2, 1, 0, 3, 2, 0]):
			tool.add_vertex(Vector3(points[index].x, points[index].y, z))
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
