extends Node3D
## Opt-in visual dressing for cycle 11. Call dress(raid) once after landmark placements finish.
## This node owns all added geometry and material overrides; no RNG, physics or navigation edits.
const P := preload("res://scripts/fx/art_parts.gd")
const PLACES := {
	&"tanners_climb":"climb", &"tanners_row_w":"row", &"tanners_row_e":"row",
	&"tanners_curriers_n":"curriers", &"tanners_curriers_s":"curriers",
	&"tanners_varn_post":"post", &"tanners_bark_store":"bark",
	&"tanners_drying_yard_n":"drying", &"tanners_drying_yard_s":"drying",
	&"tanners_lime_pits":"lime", &"tanners_tannery_yard":"tannery",
	&"tanners_flayed_ox":"ox", &"tanners_runoff_ditch":"runoff",
	&"tanners_hide_wharf_w":"wharf", &"tanners_hide_wharf_e":"wharf",
	&"tanners_vargas_yard":"varga"}
const HIDE := Color("b19b7b")
const DARK := Color("493b2f")
const LIME := Color("b7b09a")
var water_records: Array[Dictionary] = []
var batch_records := {}

static func dress(raid: Node3D) -> Node3D:
	if not is_instance_valid(raid) or StringName(raid.get("district")) != &"tanners_row": return null
	var existing := raid.get_node_or_null("TannersMapArt")
	if existing: return existing
	var landmarks := raid.get_node_or_null("DistrictLandmarkArt")
	if landmarks and not landmarks.finished: return null
	var art: Node3D = load("res://scripts/fx/tanners_map_art.gd").new()
	art.name = "TannersMapArt"
	raid.add_child(art)
	art._build(raid, landmarks)
	return art

func _build(raid: Node3D, landmarks: Node) -> void:
	var claimed := {}
	var candidates := {}
	if landmarks:
		for placement: Dictionary in landmarks.placements: claimed[placement.at] = true
		for candidate: Dictionary in landmarks._candidates(raid): candidates[candidate.at] = candidate
	for i in raid.layout.cells.size():
		var cell: Dictionary = raid.layout.cells[i]
		var id := StringName(cell.template)
		if not PLACES.has(id): continue
		var section: Node3D = raid.sections[i]
		var template: Dictionary = SectionTemplates.TEMPLATES[id]
		var room := Node3D.new()
		room.name = "Room_%s_%s" % [cell.pos.x, cell.pos.y]
		room.position = section.position
		room.set_meta("template", id)
		room.set_meta("place", PLACES[id])
		add_child(room)
		var rows: Array = template.rows
		var place: String = PLACES[id]
		var lit := false
		var fitted_vat := false
		for row in 8:
			for col in 8:
				var mark: String = rows[row][col]
				var at := Vector3(-10.5 + col * 3.0, 0, -10.5 + row * 3.0)
				var taken := claimed.has(section.position + at)
				if mark == "Y" and not taken: _hide(room, at, row + col)
				if mark in ["k", "q"] and place in ["row", "tannery", "varga"] and not taken:
					var world_at: Vector3 = section.position + at
					if not fitted_vat and cell.kind != "objective" and landmarks and candidates.has(world_at) and _swap(raid, landmarks, candidates[world_at]):
						_basin(room, at, candidates[world_at].size)
						fitted_vat = true
					else: _vat(room, at, mark)
				if mark in ["X", "b"] and place in ["bark", "wharf", "climb", "ox"] and not taken: _bark(room, at)
				if mark == "P" and place == "drying": _cage(room, at)
				if mark in ["~", "V"] and place in ["lime", "runoff"]: _shore(room, at, rows, row, col)
				if not lit and mark in ["H", "#"] and place in ["climb", "curriers", "row", "post", "bark", "drying", "lime", "tannery", "ox", "varga"]:
					_lamp(room, at)
					lit = true
		_water(section, place)
	_roofs(raid)
	set_meta("complete", true)

func _hide(parent: Node3D, at: Vector3, variant: int) -> void:
	var hide := Node3D.new()
	hide.name = "WorkingHide"
	hide.position = at
	parent.add_child(hide)
	var polygon := PackedVector3Array([Vector3(-1.05,1.55,0.08), Vector3(0.95,1.55,0.08), Vector3(0.82,1.22,0.08), Vector3(1.0,0.75,0.08), Vector3(0.58,0.36,0.08), Vector3(0.15,0.53,0.08), Vector3(-0.2,0.32,0.08), Vector3(-0.83,0.45,0.08), Vector3(-0.71,0.95,0.08)])
	P.panel(hide, polygon, HIDE.darkened(float(variant % 3) * 0.08))
	for x in [-0.7, 0.0, 0.7]: P.box(hide, Vector3(0.055,0.18,0.07), Vector3(x,1.51,0.08), DARK)

func _vat(parent: Node3D, at: Vector3, mark: String) -> void:
	var n := Node3D.new()
	n.name = "VatResidue"
	n.position = at
	parent.add_child(n)
	var offset := 0.60 if mark == "k" else 0.80
	for i in 3: P.box(n, Vector3(0.14,0.012,0.10), Vector3(offset,0.035,-0.22+i*0.20), LIME.darkened(0.25))

## Replace only a fully matched static cover visual. The old physics footprint is untouched.
func _swap(raid: Node3D, landmarks: Node, candidate: Dictionary) -> bool:
	var plan: Dictionary = landmarks._replacement_plan(raid, candidate)
	if plan.is_empty(): return false
	for batch: MultiMeshInstance3D in plan:
		var old: MultiMesh = batch.multimesh
		if not batch_records.has(batch): batch_records[batch] = {"old": old, "applied": null}
		var next := MultiMesh.new()
		next.transform_format = MultiMesh.TRANSFORM_3D
		next.mesh = old.mesh
		next.instance_count = old.instance_count - plan[batch].size()
		var j := 0
		for i in old.instance_count:
			if i in plan[batch]: continue
			next.set_instance_transform(j, old.get_instance_transform(i))
			j += 1
		batch.multimesh = next
		batch_records[batch].applied = next
	return true

func _basin(parent: Node3D, at: Vector3, footprint: Vector3) -> void:
	var n := Node3D.new()
	n.name = "TannersBasin"
	n.position = at
	parent.add_child(n)
	var width := footprint.x * 0.86
	var depth := footprint.z * 0.86
	P.box(n, Vector3(width,0.15,depth), Vector3(0,0.08,0), DARK)
	for x in [-1.0,1.0]: P.box(n, Vector3(0.12,0.64,depth), Vector3(x*(width-0.12)*0.5,0.47,0), Color("66503a"))
	for z in [-1.0,1.0]: P.box(n, Vector3(width-0.22,0.64,0.12), Vector3(0,0.47,z*(depth-0.12)*0.5), Color("66503a"))
	P.box(n, Vector3(width-0.25,0.025,depth-0.25), Vector3(0,0.72,0), Color("827b5c"))
	P.box(n, Vector3(width*0.32,0.015,0.05), Vector3(-width*0.15,0.74,-depth*0.2), LIME)

func _bark(parent: Node3D, at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "BarkSpill"
	n.position = at
	parent.add_child(n)
	for i in 5:
		var chip := P.box(n, Vector3(0.24,0.025,0.08), Vector3(0.6+(i%2)*0.17,0.04,-0.36+i*0.15), DARK.lightened(0.08))
		chip.rotation.y = i * 0.54

func _cage(parent: Node3D, at: Vector3) -> void:
	var sign := Node3D.new()
	sign.name = "ConscriptCageTally"
	sign.position = at + Vector3(0,2.45,-1.42)
	parent.add_child(sign)
	P.box(sign, Vector3(0.50,0.32,0.05), Vector3.ZERO, DARK)
	for i in 3: P.box(sign, Vector3(0.025,0.16,0.01), Vector3(-0.12+i*0.12,0,0.035), HIDE)

func _shore(parent: Node3D, at: Vector3, rows: Array, row: int, col: int) -> void:
	for d in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]:
		var r: int = row+d.y
		var c: int = col+d.x
		if r < 0 or r >= 8 or c < 0 or c >= 8 or rows[r][c] in ["~", "V", "="]: continue
		var size := Vector3(0.09,0.045,2.8) if d.x else Vector3(2.8,0.045,0.09)
		var crust := P.box(parent, size, at + Vector3(d.x*1.45,-0.22,d.y*1.45), LIME)
		crust.name = "LimeBank"

func _lamp(parent: Node3D, at: Vector3) -> void:
	var lamp := Node3D.new()
	lamp.name = "TannersWallLamp"
	lamp.position = at + Vector3(0,2.0,1.48)
	parent.add_child(lamp)
	P.box(lamp, Vector3(0.17,0.24,0.15), Vector3.ZERO, Color("a97f49"))
	var light := OmniLight3D.new()
	light.light_color = Color("d9a665")
	light.light_energy = 0.35
	light.omni_range = 3.5
	lamp.add_child(light)

func _water(section: Node3D, place: String) -> void:
	if place not in ["lime", "runoff", "wharf"]: return
	var water := section.get_node_or_null("Water") as MultiMeshInstance3D
	if water == null or water.material_override != null: return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("aaa78c") if place == "lime" else Color("777961") if place == "runoff" else Color("4b5a53")
	mat.roughness = 0.75
	water_records.append({"node":weakref(water), "old":water.material_override, "art":mat})
	water.material_override = mat

func _roofs(raid: Node3D) -> void:
	var ring := raid.get_node_or_null("Backdrop") as Node3D
	if ring == null: return
	var tops: Array[Vector3] = []
	for batch: MultiMeshInstance3D in ring.find_children("*", "MultiMeshInstance3D", true, false):
		if batch.multimesh == null or batch.multimesh.mesh == null: continue
		var bounds := batch.multimesh.mesh.get_aabb()
		if not bounds.size.is_equal_approx(Vector3.ONE): continue
		for i in batch.multimesh.instance_count:
			var box: AABB = (global_transform.affine_inverse() * batch.global_transform * batch.multimesh.get_instance_transform(i)) * bounds
			if is_equal_approx(box.size.x,6.0) and is_equal_approx(box.size.z,6.0): tops.append(Vector3(box.get_center().x,box.end.y,box.get_center().z))
	if tops.is_empty(): return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(6.12,0.12,3.24)
	mesh.material = P.material(Color("51483d"))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = tops.size()*2
	for i in tops.size():
		for side in 2:
			var s := -1.0 if side == 0 else 1.0
			multi.set_instance_transform(i*2+side,Transform3D(Basis(Vector3.RIGHT,s*0.25),tops[i]+Vector3(0,0.39,s*1.53)))
	var roofs := MultiMeshInstance3D.new()
	roofs.name = "TannersBackdropRoofs"
	roofs.multimesh = multi
	add_child(roofs)

func _exit_tree() -> void:
	for rec: Dictionary in water_records:
		var node: MultiMeshInstance3D = rec.node.get_ref()
		if is_instance_valid(node) and node.material_override == rec.art: node.material_override = rec.old
	for batch in batch_records:
		if is_instance_valid(batch) and batch.multimesh == batch_records[batch].applied: batch.multimesh = batch_records[batch].old
