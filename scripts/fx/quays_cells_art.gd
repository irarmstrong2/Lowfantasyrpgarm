extends Node3D
## Trade dressing uses the existing map footprints without adding collision.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const SHAPES := preload("res://scripts/fx/district_landmark_shapes.gd")
const REPLACE := preload("res://scripts/fx/district_landmark_art.gd")
const WOOD := Color("594838")
const ROPE := Color("958263")
static var enabled := true
var placements := 0
var _removed := {}
var _helper: Node3D

static func dress(raid: Node3D) -> Node3D:
	if not enabled: return null
	if raid.district != &"quays" or raid.layout.cells.is_empty() or not raid.layout.cells[0].get("map", false): return null
	if raid.has_node("QuaysCellsArt"): return raid.get_node("QuaysCellsArt")
	var art := new()
	art.name = "QuaysCellsArt"
	raid.add_child(art)
	art._build(raid)
	return art

func _build(raid: Node3D) -> void:
	_helper = REPLACE.new()
	for cell: Dictionary in raid.layout.cells:
		var template: Dictionary = SectionTemplates.TEMPLATES[cell.template]
		var trade := String(cell.template)
		var fill := OmniLight3D.new()
		fill.position = RaidGenerator.cell_center(cell.pos) + Vector3(0, 6, 0)
		fill.light_color = Color("94aabe")
		fill.light_energy = 1.6
		fill.omni_range = 23
		add_child(fill)
		for row in 8:
			for col in 8:
				var mark: String = template.rows[row][col]
				var at := RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + col * 3, 0, -10.5 + row * 3)
				if mark in ["#", "H"]:
					var cut: bool = RaidGenerator._street_beyond(template, row, col)
					var piece := "town/wall-block" if mark == "#" else "town/wall-wood-block"
					if cut: piece += "-half"
					if _replace(raid, at, piece): _building(at, template, row, col, trade, cut)
				elif mark in ["K", "Y", "U"]:
					if not _replace(raid, at, RaidGenerator.PROPS[mark][0]): continue
					var fixture := Node3D.new()
					add_child(fixture)
					fixture.position = at
					match mark:
						"K":
							fixture.name = "QuaysCrane"
							fixture.scale = Vector3(0.62, 0.60, 0.62)
							SHAPES.build(fixture, &"quays")
						"Y":
							fixture.name = "QuaysNetRack"
							_net(fixture)
						"U":
							fixture.name = "QuaysBollard"
							_bollard(fixture)
				elif mark == "V": _boat(at)
				elif mark == "e" and trade.contains("rope_walk"):
					for z in [-0.70, 0.05, 0.75]:
						for i in 3: P.ring(self, 0.18 + i * 0.06, at + Vector3(0, 0.56 + i * 0.02, z), ROPE)
				elif mark == "t" and trade.contains("customs"):
					A.book(self, at + Vector3(0, 0.66, 0), Color("404941"))
					A.chart(self, at + Vector3(0, 0.82, 0.5), 0.45)
				elif mark == "m" and trade.contains("fish_market"):
					_sign(at + Vector3(0, 1.80, 1.58), "FISH", Color("465e5c"))
				elif mark == "m" and trade.contains("chandlers"):
					_sign(at + Vector3(0, 1.80, 1.58), "CHANDLER", WOOD)
	for batch: MultiMeshInstance3D in _removed:
		var original := batch.multimesh
		var kept: Array[Transform3D] = []
		for index in original.instance_count:
			if not index in _removed[batch]: kept.append(original.get_instance_transform(index))
		var replacement := MultiMesh.new()
		replacement.transform_format = MultiMesh.TRANSFORM_3D
		replacement.mesh = original.mesh
		replacement.instance_count = kept.size()
		for index in kept.size(): replacement.set_instance_transform(index, kept[index])
		batch.multimesh = replacement
	_removed.clear()
	_helper.free()
	_helper = null
	_backdrop_roofs(raid)
	_batch_parts()

func _backdrop_roofs(raid: Node3D) -> void:
	var backdrop := raid.get_node_or_null("Backdrop") as Node3D
	if backdrop == null: return
	# Only the generator's six-metre block batches, never its water planes.
	var tops: Array[Vector3] = []
	for block: MultiMeshInstance3D in backdrop.find_children("*", "MultiMeshInstance3D", true, false):
		var bounds := block.multimesh.mesh.get_aabb()
		if not bounds.size.is_equal_approx(Vector3.ONE): continue
		for index in block.multimesh.instance_count:
			var placed := block.multimesh.get_instance_transform(index)
			var box: AABB = (block.global_transform * placed) * bounds
			if not is_equal_approx(box.size.x, 6.0) or not is_equal_approx(box.size.z, 6.0): continue
			tops.append(to_local(Vector3(box.get_center().x, box.end.y, box.get_center().z)))
	if tops.is_empty(): return
	var roof: Node3D = A.kit(self, "town/roof-gable.glb", Vector3.ZERO, 1.0)
	var meshes := roof.find_children("*", "MeshInstance3D", true, false)
	var bounds := AABB()
	for i in meshes.size():
		var mesh: MeshInstance3D = meshes[i]
		var box: AABB = (roof.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		bounds = box if i == 0 else bounds.merge(box)
	var scale := Vector3(6.05, 1.15, 6.05) / bounds.size
	for mesh: MeshInstance3D in meshes:
		var local := roof.global_transform.affine_inverse() * mesh.global_transform
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		var surfaces := []
		for surface in mesh.mesh.get_surface_count(): surfaces.append(mesh.get_surface_override_material(surface))
		multi.mesh = _mesh_with_surfaces(mesh.mesh, surfaces)
		multi.instance_count = tops.size()
		for i in tops.size():
			var origin: Vector3 = tops[i] + Vector3(-3.025, -0.015, -3.025) - bounds.position * scale
			multi.set_instance_transform(i, Transform3D(Basis.from_scale(scale), origin) * local)
		var batch := MultiMeshInstance3D.new()
		batch.name = "BackdropRoofs"
		batch.multimesh = multi
		batch.material_override = mesh.material_override
		add_child(batch)
	roof.free()

func _batch_parts() -> void:
	var groups := {}
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var geometry := part.mesh
		var shape: Array = []
		if geometry is BoxMesh: shape = ["box", geometry.size]
		elif geometry is CylinderMesh: shape = ["cylinder", geometry.top_radius, geometry.bottom_radius, geometry.height, geometry.radial_segments]
		elif geometry is TorusMesh: shape = ["ring", geometry.inner_radius, geometry.outer_radius, geometry.rings, geometry.ring_segments]
		else: shape = ["mesh", geometry]
		var surfaces := []
		for surface in geometry.get_surface_count(): surfaces.append(part.get_surface_override_material(surface))
		var key := [shape, part.material_override, surfaces]
		if not groups.has(key): groups[key] = []
		groups[key].append(part)
	for key: Array in groups:
		var parts: Array = groups[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = _mesh_with_surfaces(parts[0].mesh, key[2])
		multi.instance_count = parts.size()
		for i in parts.size(): multi.set_instance_transform(i, global_transform.affine_inverse() * parts[i].global_transform)
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = multi
		batch.material_override = key[1]
		add_child(batch)
		for part: MeshInstance3D in parts: part.free()

func _mesh_with_surfaces(source: Mesh, surfaces: Array) -> Mesh:
	if not surfaces.any(func(material): return material != null): return source
	var copy: Mesh = source.duplicate()
	for surface in surfaces.size():
		if surfaces[surface] != null: copy.surface_set_material(surface, surfaces[surface])
	return copy

func _replace(raid: Node3D, at: Vector3, piece: String) -> bool:
	var plan: Dictionary = _helper._replacement_plan(raid, {"at": at, "yaw": 0.0, "piece": piece})
	if plan.is_empty(): return false
	for batch in plan:
		if not _removed.has(batch): _removed[batch] = []
		for index in plan[batch]:
			if not index in _removed[batch]: _removed[batch].append(index)
	placements += 1
	return true

func _building(at: Vector3, template: Dictionary, row: int, col: int, trade: String, cut: bool) -> void:
	var timber := trade.contains("rope") or trade.contains("warehouse") or trade.contains("net_menders") or trade.contains("chandlers") or trade.contains("burned")
	var burned := trade.contains("burned")
	var height := 1.50 if cut else 3.0
	var colour := (Color("302c28") if burned else WOOD) if timber else Color("777a75")
	P.box(self, Vector3(3, height - 0.08, 3), at + Vector3.UP * (height - 0.08) * 0.5, colour.darkened(0.14))
	P.box(self, Vector3(3, 0.08, 3), at + Vector3.UP * (height - 0.04), colour.lightened(0.08))
	if not cut and not burned: _roof(at, height)
	for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var neighbour := Vector2i(col, row) + direction
		if neighbour.x < 0 or neighbour.y < 0 or neighbour.x > 7 or neighbour.y > 7: continue
		if not template.rows[neighbour.y][neighbour.x] in ".GROdx=ef": continue
		var face := Node3D.new()
		add_child(face)
		face.position = at + Vector3(direction.x, 0, direction.y) * 1.49
		face.rotation.y = atan2(direction.x, direction.y)
		if timber:
			for y in range(ceili(height / 0.30)):
				P.box(face, Vector3(2.96, 0.265, 0.05), Vector3(0, 0.15 + y * 0.30, 0), colour.lightened(0.035 * (y % 3)))
			for x in [-1.40, 1.40]: P.box(face, Vector3(0.14, height, 0.10), Vector3(x, height * 0.5, 0.015), colour.darkened(0.32))
		else:
			for y in range(ceili(height / 0.45)):
				P.box(face, Vector3(2.96, 0.015, 0.035), Vector3(0, y * 0.45 + 0.02, 0.025), colour.darkened(0.30))
		if not cut and not burned and template.rows[neighbour.y][neighbour.x] != "d":
			P.box(face, Vector3(0.95, 1.15, 0.08), Vector3(0, 1.65, 0.05), Color("252d30"))
			for x in [-0.25, 0.25]:
				P.box(face, Vector3(0.43, 1.08, 0.08), Vector3(x, 1.65, 0.105), WOOD.darkened(0.22))
			for y in [1.2, 2.1]: P.box(face, Vector3(0.95, 0.08, 0.09), Vector3(0, y, 0.14), WOOD)

func _roof(at: Vector3, height: float) -> void:
	var roof: Node3D = A.kit(self, "town/roof-gable.glb", Vector3.ZERO, 1.0)
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in roof.find_children("*", "MeshInstance3D", true, false):
		var box := (roof.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	assert(not first)
	roof.scale = Vector3(3, 0.65, 3) / bounds.size
	roof.position = at + Vector3(-1.5, height, -1.5) - bounds.position * roof.scale

func _net(parent: Node3D) -> void:
	for x in [-1.2, 1.2]: P.box(parent, Vector3(0.10, 1.55, 0.10), Vector3(x, 0.775, 0), WOOD)
	P.box(parent, Vector3(2.5, 0.10, 0.10), Vector3(0, 1.50, 0), WOOD)
	for i in 9:
		var x := -1.08 + i * 0.27
		A.bar(parent, Vector3(x, 0.24, 0), Vector3(x, 1.40, 0), 0.015, ROPE)
	for i in 5: A.bar(parent, Vector3(-1.08, 0.25 + i * 0.28, 0), Vector3(1.08, 0.25 + i * 0.28, 0), 0.015, ROPE)

func _bollard(parent: Node3D) -> void:
	P.cylinder(parent, 0.22, 0.70, Vector3(0, 0.35, 0), Color("424846"))
	P.cylinder(parent, 0.29, 0.08, Vector3(0, 0.72, 0), Color("555b57"))
	for i in 3: P.ring(parent, 0.24, Vector3(0, 0.18 + i * 0.045, 0), ROPE)

func _boat(at: Vector3) -> void:
	var boat := Node3D.new()
	boat.name = "QuaysBoat"
	add_child(boat)
	boat.position = at + Vector3(0, -0.32, 0)
	var rim := PackedVector3Array([Vector3(0,0.28,-1.32),Vector3(0.58,0.28,-0.8),Vector3(0.66,0.28,0.65),Vector3(0.43,0.28,1.18),Vector3(-0.43,0.28,1.18),Vector3(-0.66,0.28,0.65),Vector3(-0.58,0.28,-0.8)])
	for i in rim.size():
		var next: int = (i + 1) % rim.size()
		var lower_a := Vector3(rim[i].x * 0.55, -0.10, rim[i].z * 0.82)
		var lower_b := Vector3(rim[next].x * 0.55, -0.10, rim[next].z * 0.82)
		P.panel(boat, PackedVector3Array([rim[i], rim[next], lower_b, lower_a]), WOOD)
		A.bar(boat, rim[i], rim[next], 0.045, WOOD.lightened(0.16))
	P.box(boat, Vector3(0.65, 0.08, 1.85), Vector3(0, -0.06, 0), WOOD.darkened(0.3))
	for z in [-0.5, 0.45]: P.box(boat, Vector3(1.04, 0.07, 0.24), Vector3(0, 0.14, z), WOOD.lightened(0.1))
	A.bar(boat, Vector3(-0.35, 0.24, -0.9), Vector3(0.38, 0.24, 0.9), 0.025, ROPE)

func _sign(at: Vector3, words: String, colour: Color) -> void:
	P.box(self, Vector3(1.65, 0.35, 0.05), at, colour)
	var label := Label3D.new()
	label.text = words
	label.font_size = 38
	label.pixel_size = 0.004
	label.position = at + Vector3(0, 0, 0.04)
	label.modulate = Color("d4c4a4")
	add_child(label)
