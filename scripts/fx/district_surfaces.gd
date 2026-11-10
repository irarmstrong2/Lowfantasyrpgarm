extends Node
## Local work residue on the existing raid kit. No geometry, collision or layout changes.

const GRIM := preload("res://scripts/fx/grim_surfaces.gd")
const DEPOSITS := {
	&"saltmarket": [Color(0.59, 0.58, 0.52), 0.58, 1], # crusted salt and brine
	&"tanners_row": [Color(0.23, 0.18, 0.10), 0.78, 2], # lye and tannery runoff
	&"shambles": [Color(0.28, 0.09, 0.065), 0.72, 3], # old butcher-yard stains
}

var _materials: Dictionary = {}
var _last_rain := -1.0
var _work_sites := PackedVector4Array()


func _ready() -> void:
	_apply.call_deferred()


func _apply() -> void:
	var raid := get_parent()
	if raid == null or not DEPOSITS.has(StringName(raid.get("district"))):
		set_process(false)
		return
	var treatment: Array = DEPOSITS[StringName(raid.get("district"))]
	_find_work_sites(raid)
	_dress_tannery(raid)
	var geometry := raid.get_node_or_null("Geometry")
	if geometry == null:
		set_process(false)
		return
	for batch: Node in geometry.get_children():
		if not batch is MultiMeshInstance3D or batch.multimesh == null:
			continue
		if batch.material_override is ShaderMaterial:
			batch.material_override = _copy_material(batch.material_override, treatment)
		else:
			var mesh: Mesh = batch.multimesh.mesh
			if mesh == null or not mesh is ArrayMesh:
				continue
			var copy: ArrayMesh = mesh.duplicate()
			var changed := false
			for i in copy.get_surface_count():
				var source := copy.surface_get_material(i)
				if source is ShaderMaterial:
					copy.surface_set_material(i, _copy_material(source, treatment))
					changed = true
			if changed:
				batch.multimesh = batch.multimesh.duplicate()
				batch.multimesh.mesh = copy
	_update_rain()


## Ground marks cluster around existing trade fixtures, with no new collision or props.
func _find_work_sites(raid: Node) -> void:
	var district := StringName(raid.get("district"))
	for cell: Dictionary in raid.layout.cells:
		var template: Dictionary = SectionTemplates.TEMPLATES.get(cell.template, {})
		var markers := ""
		match district:
			&"saltmarket":
				if cell.template in [&"market_square", &"harbour_warehouse"]:
					markers = "mcC"
			&"tanners_row":
				if cell.template == &"tannery_yard":
					markers = "k"
			&"shambles":
				if cell.template in [&"shambles_yard", &"slaughter_hall"]:
					markers = "TWk"
		if markers.is_empty() or template.is_empty():
			continue
		var center: Vector3 = RaidGenerator.cell_center(cell.pos)
		for row in 8:
			var line: String = template.rows[row]
			for col in 8:
				if not line[col] in markers or _work_sites.size() >= 32:
					continue
				var at := center + Vector3(-12.0 + 3.0 * (col + 0.5), 0, -12.0 + 3.0 * (row + 0.5))
				_work_sites.append(Vector4(at.x, at.z, 4.0, 0.0))


## Existing plain brown cloth hung as drying hides on the far wall of the tannery yard.
## The wall is already solid; the hangings are visual only and leave entrances clear.
func _dress_tannery(raid: Node) -> void:
	if StringName(raid.get("district")) != &"tanners_row":
		return
	var cloth: PackedScene = load("res://assets/dungeon/banner_brown.gltf.glb")
	for cell: Dictionary in raid.layout.cells:
		if cell.template != &"tannery_yard":
			continue
		# Only an outer north edge has the full-height wall needed to hang from.
		var north: Vector2i = cell.pos + Vector2i(0, -1)
		if raid.layout.cells.any(func(other: Dictionary) -> bool: return other.pos == north):
			continue
		var center: Vector3 = RaidGenerator.cell_center(cell.pos)
		for x: float in [-7.5, 7.5]:
			var hanging: Node3D = cloth.instantiate()
			hanging.name = "TanneryHanging"
			hanging.position = center + Vector3(x, 2.5, -11.58)
			hanging.scale = Vector3.ONE * 0.75
			raid.add_child(hanging)


func _copy_material(source: ShaderMaterial, treatment: Array) -> ShaderMaterial:
	if not source.shader or not "district_deposit_strength" in source.shader.code:
		return source
	if not _materials.has(source):
		var copy: ShaderMaterial = source.duplicate()
		copy.set_shader_parameter("district_deposit", treatment[0])
		copy.set_shader_parameter("district_deposit_strength", treatment[1])
		copy.set_shader_parameter("district_wear_kind", treatment[2])
		copy.set_shader_parameter("district_work_sites", _work_sites)
		copy.set_shader_parameter("district_work_site_count", _work_sites.size())
		_materials[source] = copy
	return _materials[source]


func _process(_delta: float) -> void:
	if not is_equal_approx(_last_rain, GRIM.rain):
		_update_rain()


func _update_rain() -> void:
	_last_rain = GRIM.rain
	for material: ShaderMaterial in _materials.values():
		material.set_shader_parameter("rain", _last_rain)
