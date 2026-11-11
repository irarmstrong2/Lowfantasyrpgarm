class_name ItemModel
extends RefCounted
## Builds a 3D model of an item, centred on the origin and about one unit across: a KayKit
## glTF, a Quaternius FBX, or a simple shape built here for things no pack has (a bandage
## roll, a tally-stick, a wax seal, an apron, a thimble). Gear is tinted by tier; the flat bright colours of the
## Quaternius models get the same grim pass as the kit textures (darker, less saturated).

const TIER_TINTS := [Color(0.62, 0.47, 0.36), Color(0.86, 0.84, 0.79), Color(0.82, 0.95, 0.94), Color(1.08, 0.96, 0.74), Color(1, 1, 1)]


## `crew`: whose it is, when he wears it; his own look (ItemData.crew_look) replaces the model,
## with its own finish (no tint) and no rotation.
static func build(entry, crew := "") -> Node3D:
	var id: StringName = entry.id if entry is Dictionary else StringName(entry)
	var look := ItemData.crew_look(entry, crew)
	var path := look if look != "" else ItemData.model_path(entry)
	var model: Node3D = null
	if path.begins_with("code:"):
		model = _shape(path.trim_prefix("code:"))
	elif path != "" and ResourceLoader.exists(path):
		var res = load(path)
		if res is PackedScene:
			model = res.instantiate()
	if model == null:
		model = _shape("box")
	var tint: Color = TIER_TINTS[ItemData.tier_of(entry)] if ItemData.is_gear(id) else Color.WHITE
	tint = Color.WHITE if look != "" else ItemData.get_item(id).get("tint", tint)
	_restyle(model, path.ends_with(".fbx"), tint)
	model.rotation = Vector3.ZERO if look != "" else ItemData.model_rotation(entry)
	var root := Node3D.new()
	root.name = "Item_" + String(id)
	root.add_child(model)
	_fit(root, model)
	return root


## Darkens flat-coloured models and tints by tier, on copies of the materials.
static func _restyle(model: Node, grim: bool, tint: Color) -> void:
	if not grim and tint == Color.WHITE:
		return
	for mesh_instance in _meshes(model):
		var mesh: Mesh = mesh_instance.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var source := mesh_instance.get_active_material(i)
			if not source is BaseMaterial3D:
				continue
			var material: BaseMaterial3D = source.duplicate()
			var colour := material.albedo_color
			if grim:
				var grey := colour.get_luminance()
				colour = colour.lerp(Color(grey, grey, grey, colour.a), 0.3).darkened(0.3)
			material.albedo_color = Color(colour.r * tint.r, colour.g * tint.g, colour.b * tint.b, colour.a)
			mesh_instance.set_surface_override_material(i, material)


## Scales and moves `model` so the whole thing fits a unit box centred on the origin.
static func _fit(root: Node3D, model: Node3D) -> void:
	var box := AABB()
	var first := true
	for mesh_instance in _meshes(model):
		if mesh_instance.mesh == null:
			continue
		var xform := _relative(mesh_instance, model)
		var piece := xform * mesh_instance.get_aabb()
		box = piece if first else box.merge(piece)
		first = false
	if first or box.get_longest_axis_size() <= 0.0:
		return
	var scale := 1.0 / box.get_longest_axis_size()
	model.scale = Vector3.ONE * scale
	model.position = -box.get_center() * scale


static func _relative(node: Node3D, ancestor: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var current: Node = node
	while current != null and current != ancestor:
		if current is Node3D:
			xform = (current as Node3D).transform * xform
		current = current.get_parent()
	return ancestor.transform * xform if current == ancestor else xform


static func _meshes(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		found.append(node)
	for child in node.get_children():
		found.append_array(_meshes(child))
	return found


# --- Shapes built in code -------------------------------------------------------------

static func _shape(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"bandage":
			_add(root, _cylinder(0.32, 0.42), Color(0.82, 0.78, 0.68), Vector3.ZERO, Vector3(0, 0, PI * 0.5))
			_add(root, _cylinder(0.33, 0.1), Color(0.55, 0.12, 0.08), Vector3(0.06, 0, 0), Vector3(0, 0, PI * 0.5))
			_add(root, _box(Vector3(0.36, 0.02, 0.5)), Color(0.8, 0.76, 0.66), Vector3(-0.05, -0.32, 0.25), Vector3.ZERO)
		"tally_stick":
			_add(root, _box(Vector3(0.09, 0.07, 1.0)), Color(0.42, 0.3, 0.19), Vector3.ZERO, Vector3.ZERO)
			for i in 9:
				_add(root, _box(Vector3(0.1, 0.025, 0.018)), Color(0.18, 0.12, 0.08), Vector3(0, 0.03, -0.4 + i * 0.07), Vector3.ZERO)
		"seal":
			_add(root, _cylinder(0.32, 0.08), Color(0.48, 0.07, 0.05), Vector3.ZERO, Vector3.ZERO)
			_add(root, _cylinder(0.2, 0.1), Color(0.36, 0.05, 0.04), Vector3(0, 0.02, 0), Vector3.ZERO)
			_add(root, _box(Vector3(0.12, 0.02, 0.9)), Color(0.62, 0.55, 0.36), Vector3(0, -0.05, 0.25), Vector3(0, 0.3, 0))
		"apron":
			# A slaughterman's leather apron: the bib, the skirt, a neck strap, waist ties, and the stain.
			_add(root, _box(Vector3(0.42, 0.36, 0.05)), Color(0.36, 0.24, 0.17), Vector3(0, 0.3, 0), Vector3.ZERO)
			_add(root, _box(Vector3(0.62, 0.62, 0.05)), Color(0.33, 0.22, 0.16), Vector3(0, -0.18, 0), Vector3.ZERO)
			_add(root, _box(Vector3(0.36, 0.04, 0.04)), Color(0.2, 0.14, 0.1), Vector3(0, 0.52, 0), Vector3.ZERO)
			_add(root, _box(Vector3(0.9, 0.04, 0.04)), Color(0.2, 0.14, 0.1), Vector3(0, 0.1, 0.01), Vector3.ZERO)
			_add(root, _box(Vector3(0.3, 0.26, 0.02)), Color(0.3, 0.07, 0.05), Vector3(0.08, -0.22, 0.03), Vector3(0, 0, 0.3))
		"thimble":
			# A dented silver thimble: a dark rolled rim, a domed top, rows of dimples.
			_add(root, _cylinder(0.3, 0.46), Color(0.42, 0.43, 0.46), Vector3.ZERO, Vector3.ZERO)
			_add(root, _cylinder(0.33, 0.08), Color(0.26, 0.26, 0.28), Vector3(0, -0.21, 0), Vector3.ZERO)
			_add(root, _cylinder(0.25, 0.06), Color(0.5, 0.51, 0.54), Vector3(0, 0.25, 0), Vector3.ZERO)
			for row in 3:
				for i in 5:
					var turn := -0.9 + i * 0.45 + row * 0.22
					_add(root, _box(Vector3(0.05, 0.05, 0.02)), Color(0.18, 0.18, 0.2), Vector3(sin(turn) * 0.3, -0.08 + row * 0.12, cos(turn) * 0.3), Vector3(0, turn, 0))
		_:
			_add(root, _box(Vector3(0.6, 0.6, 0.6)), Color(0.3, 0.28, 0.26), Vector3.ZERO, Vector3.ZERO)
	return root


static func _add(root: Node3D, mesh: Mesh, colour: Color, at: Vector3, rotation: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.85
	mesh.surface_set_material(0, material)
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.rotation = rotation
	root.add_child(part)


static func _cylinder(radius: float, height: float) -> Mesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	return mesh


static func _box(size: Vector3) -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh
