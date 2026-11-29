extends Node3D
## One tall trade landmark and modest section fixtures replace existing blocked props.
## Their old colliders, layout and every other batched placement remain unchanged.
const SHAPES := preload("res://scripts/fx/district_landmark_shapes.gd")
const BOURSE_TABLES := preload("res://scripts/fx/bourse_counting_art.gd")
const PREFERRED := {
	&"quays":"Cw", &"saltmarket":"Cm", &"tanners_row":"bkS", &"shambles":"WT",
	&"weavers_steps":"mg", &"candle_lane":"qg", &"goldsmiths_walk":"im",
	&"bourse":"DE", &"lindenhall":"F", &"outer_ward":"CJT",
	&"treasury":"S", &"keep":"DE",
}
var landmark: Node3D
var source_center := Vector3.ZERO
var source_footprint := Vector3.ZERO
var source_marker := ""
var source_cell := Vector2i.ZERO
var replaced_instances := 0
var placements: Array[Dictionary] = []
var skipped_sections: Array[Vector2i] = []
var finished := false

func _ready() -> void: _dress.call_deferred()

func _dress() -> void:
	if finished or is_instance_valid(landmark): return
	var raid := get_parent()
	if raid == null or not PREFERRED.has(StringName(raid.get("district"))):
		finished = true
		return
	while raid.get("nav_ready") == false:
		await get_tree().process_frame
	if raid.district == &"quays" and not raid.layout.cells.is_empty() and raid.layout.cells[0].get("map", false):
		finished = true
		return
	var candidates := _candidates(raid)
	for candidate: Dictionary in _candidates(raid,true):
		var plan := _replacement_plan(raid,candidate)
		if plan.is_empty(): continue
		source_center = candidate.at
		source_footprint = candidate.size
		source_marker = candidate.mark
		source_cell = candidate.cell
		landmark = _replace(raid,candidate,plan,true)
		break
	# One smaller working fixture in each section, never in the walking lane or a second copy
	# over the hero. A section made only of walls/trees has no safe prop replacement and is skipped.
	for cell: Dictionary in raid.layout.cells:
		var placed := false
		for candidate: Dictionary in candidates:
			if candidate.cell != cell.pos or (landmark != null and candidate.at == source_center): continue
			var plan := _replacement_plan(raid,candidate)
			if plan.is_empty(): continue
			_replace(raid,candidate,plan,false)
			placed = true
			break
		if not placed: skipped_sections.append(cell.pos)
	BOURSE_TABLES.dress(raid, self, candidates)
	finished = true

func _replace(raid: Node,candidate: Dictionary,plan: Dictionary,main: bool) -> Node3D:
	# Rebuild only affected batches; do not move an unselected instance or mutate a shared mesh.
	for batch: MultiMeshInstance3D in plan:
		var original := batch.multimesh
		var kept: Array[Transform3D] = []
		for index in original.instance_count:
			if not index in plan[batch]: kept.append(original.get_instance_transform(index))
		var replacement := MultiMesh.new()
		replacement.transform_format = MultiMesh.TRANSFORM_3D
		replacement.mesh = original.mesh
		replacement.instance_count = kept.size()
		for index in kept.size(): replacement.set_instance_transform(index,kept[index])
		batch.multimesh = replacement
		replaced_instances += original.instance_count-kept.size()
	var fixture := Node3D.new()
	fixture.name = "DistrictLandmark" if main else "DistrictTradeFixture"
	fixture.position = candidate.at
	fixture.scale = Vector3(candidate.size.x/2.4,1,candidate.size.z/2.4)
	add_child(fixture)
	if main: SHAPES.build(fixture,StringName(raid.get("district")))
	else: SHAPES.build_small(fixture,StringName(raid.get("district")))
	var record := candidate.duplicate()
	record.main = main
	record.node = fixture
	placements.append(record)
	return fixture

func _candidates(raid: Node,main_only := false) -> Array[Dictionary]:
	var choices: Array[Dictionary] = []
	# A district may roll only its shared section templates. Retain a safe cover fallback.
	var preferred: String = PREFERRED[StringName(raid.get("district"))] + "CXmkqTDEiWwgbNA"
	if not main_only: preferred += "tcunjzeQaIh"
	for cell: Dictionary in raid.layout.cells:
		if main_only and cell.kind not in ["combat","officer"]: continue
		var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
		var random := RandomNumberGenerator.new()
		random.seed = hash([raid.layout.seed,cell.pos])
		for row in 8:
			for column in 8:
				var mark: String = rows[row][column]
				# The generator draws a rotation for each gold coffer, too. Keep the
				# following props in step even though a coffer is not a trade fixture.
				if mark == "A":
					random.randi_range(0, 3)
					continue
				if not RaidGenerator.PROPS.has(mark): continue
				var prop: Array = RaidGenerator.PROPS[mark]
				# Replay only the visual prop yaw sequence, without consuming gameplay randomness.
				var yaw := random.randi_range(0,3)*PI*0.5 if prop[2] else 0.0
				if not mark in preferred: continue
				var size: Vector3 = prop[1]
				if is_equal_approx(fmod(yaw,PI),PI*0.5): size = Vector3(size.z,size.y,size.x)
				var at := RaidGenerator.cell_center(cell.pos)+Vector3(-12+3*(column+0.5),0,-12+3*(row+0.5))
				choices.append({"at":at,"yaw":yaw,"size":size,"mark":mark,"piece":prop[0],"cell":cell.pos,"kind":cell.kind,
					"rank":preferred.find(mark)*100+(1000 if cell.kind == "officer" else 0)+row+column})
	choices.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.rank < b.rank)
	return choices

func _replacement_plan(raid: Node, candidate: Dictionary) -> Dictionary:
	var geometry := raid.get_node_or_null("Geometry")
	if geometry == null: return {}
	var kit := RaidKit.new()
	var parts: Array = kit._parts(candidate.piece)
	var scale := RaidKit.DUNGEON_SCALE if String(candidate.piece).begins_with("dungeon/") else RaidKit.TOWN_SCALE
	var placement := Transform3D(Basis(Vector3.UP,candidate.yaw)*Basis.from_scale(Vector3.ONE*scale),candidate.at)
	var plan := {}
	for part: Array in parts:
		var wanted: Transform3D = placement*part[1]
		var found := false
		for batch: Node in geometry.get_children():
			if not batch is MultiMeshInstance3D or batch.multimesh == null: continue
			if batch.multimesh.use_colors or batch.multimesh.use_custom_data: continue
			if not _same_geometry(batch.multimesh.mesh,part[0]): continue
			for index in batch.multimesh.instance_count:
				if batch.multimesh.get_instance_transform(index).is_equal_approx(wanted):
					if not plan.has(batch): plan[batch] = []
					if not index in plan[batch]: plan[batch].append(index)
					found = true
					break
			if found: break
		if not found: return {} # Never leave a partly replaced fixture or guess at a batch.
	return plan

func _same_geometry(a: Mesh, b: Mesh) -> bool:
	if a == b: return true
	# Surface dressing duplicates the mesh in three districts. Compare actual geometry, not its dye.
	if not a is ArrayMesh or not b is ArrayMesh or a.get_surface_count() != b.get_surface_count(): return false
	if not a.get_aabb().is_equal_approx(b.get_aabb()): return false
	for surface in a.get_surface_count():
		if a.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] != b.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]: return false
	return true
