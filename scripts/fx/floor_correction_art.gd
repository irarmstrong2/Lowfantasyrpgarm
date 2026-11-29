extends RefCounted
## Optional post-bake art pass. Call await dress(raid) after DistrictSurfaces has finished.
## Returns a report; missing/unexpected batches cause an atomic no-op.
const GRIM := preload("res://scripts/fx/grim_surfaces.gd")
const TARGETS := {
 &"lindenhall": {&"lindenhall_garden": "dungeon/floor_dirt_large", &"lindenhall_summerhouse": "dungeon/floor_dirt_large"},
 &"tanners_row": {&"tanners_drying": "dungeon/floor_dirt_large_rocky"},
 &"weavers_steps": {&"weavers_stairs": "dungeon/floor_tile_large_rocks"},
}

static func dress(raid: Node3D) -> Dictionary:
 if not is_instance_valid(raid) or not TARGETS.has(raid.district): return {"status":"unsupported"}
 if raid.has_meta("floor_correction_report"): return raid.get_meta("floor_correction_report")
 if not raid.nav_ready: return {"status":"nav_not_ready"}
 var landmarks: Node = raid.get_node_or_null("DistrictLandmarkArt")
 var surfaces: Node = raid.get_node_or_null("DistrictSurfaces")
 if landmarks == null or not landmarks.finished or surfaces == null: return {"status":"art_not_ready"}
 var kit := RaidKit.new()
 var plans := {}
 var total := 0
 for cell: Dictionary in raid.layout.cells:
  if not TARGETS[raid.district].has(cell.template): continue
  var piece: String = TARGETS[raid.district][cell.template]
  var parts: Array = kit._parts(piece)
  if parts.size() != 1: return {"status":"unexpected_source"}
  var batch: MultiMeshInstance3D = null
  for node in raid.get_node("Geometry").get_children():
   if node is MultiMeshInstance3D and node.multimesh and landmarks._same_geometry(node.multimesh.mesh, parts[0][0]):
    if batch != null: return {"status":"ambiguous_batch"}
    batch = node
  if batch == null or batch.multimesh.use_colors or batch.multimesh.use_custom_data: return {"status":"missing_batch"}
  if not plans.has(batch): plans[batch] = {"indices":{}, "piece":piece}
  for row in 8:
   for col in 8:
    var pos: Vector3 = RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + col*3.0, 0, -10.5 + row*3.0)
    var wanted: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE*RaidKit.DUNGEON_SCALE),pos) * parts[0][1]
    var index := -1
    for i in batch.multimesh.instance_count:
     if batch.multimesh.get_instance_transform(i).is_equal_approx(wanted):
      if index != -1: return {"status":"duplicate_instance"}
      index = i
    if index < 0 or plans[batch].indices.has(index): return {"status":"missing_floor", "room":str(cell.template), "at":str(pos), "index":index, "count":batch.multimesh.instance_count, "first":str(batch.multimesh.get_instance_transform(0)), "wanted":str(wanted)}
    plans[batch].indices[index] = true
    total += 1
 if total == 0: return {"status":"no_rooms", "tiles":0}
 # Prepare everything before changing the scene.
 var prepared := []
 for batch: MultiMeshInstance3D in plans:
  var data: Dictionary = plans[batch]
  var mesh: ArrayMesh
  var material: Material = batch.material_override
  if raid.district == &"weavers_steps":
   var clean: Array = kit._parts("dungeon/floor_tile_large")
   if clean.size() != 1 or not clean[0][1].is_equal_approx(kit._parts(data.piece)[0][1]): return {"status":"incompatible_paving"}
   mesh = clean[0][0]
   var temporary := MultiMeshInstance3D.new()
   temporary.multimesh = MultiMesh.new()
   temporary.multimesh.mesh = mesh
   GRIM.dress(temporary, "dungeon/floor_tile_large")
   material = temporary.material_override
   if material is ShaderMaterial:
    material = surfaces._copy_material(material, surfaces.DEPOSITS[raid.district])
   temporary.free()
  else:
   mesh = _ground_only(batch.multimesh.mesh)
   if mesh == null: return {"status":"unexpected_dirt_geometry"}
  prepared.append([batch, data.indices, mesh, material])
 var before := raid.get_node("Geometry").get_child_count()
 var new_batches := 0
 for entry: Array in prepared:
  var batch: MultiMeshInstance3D = entry[0]
  var old: MultiMesh = batch.multimesh
  var selected: Dictionary = entry[1]
  var keep := []
  var swap := []
  for i in old.instance_count:
   if selected.has(i): swap.append(old.get_instance_transform(i))
   else: keep.append(old.get_instance_transform(i))
  if keep.is_empty():
   var copy: MultiMesh = old.duplicate()
   copy.mesh = entry[2]
   batch.multimesh = copy
   batch.material_override = entry[3]
  else:
   batch.multimesh = _multi(old.mesh, keep)
   var replacement := batch.duplicate() as MultiMeshInstance3D
   replacement.multimesh = _multi(entry[2], swap)
   replacement.material_override = entry[3]
   replacement.name = "CorrectedFloorBatch"
   raid.get_node("Geometry").add_child(replacement)
   new_batches += 1
 var report := {"status":"applied", "tiles":total, "batches_before":before, "batches_after":raid.get_node("Geometry").get_child_count(), "added_batches":new_batches}
 raid.set_meta("floor_correction_report", report)
 return report

static func _multi(mesh: Mesh, transforms: Array) -> MultiMesh:
 var multi := MultiMesh.new()
 multi.transform_format = MultiMesh.TRANSFORM_3D
 multi.mesh = mesh
 multi.instance_count = transforms.size()
 for i in transforms.size(): multi.set_instance_transform(i, transforms[i])
 return multi

## The ground is the connected component containing a bottom corner of the original mesh.
## Weld coincident vertices first because GLTF splits vertices at normal and UV seams.
static func _ground_only(source: Mesh) -> ArrayMesh:
 if not source is ArrayMesh or source.get_surface_count() != 1: return null
 var arrays := source.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 if indices.is_empty(): return null
 var parents := PackedInt32Array()
 parents.resize(vertices.size())
 var positions := {}
 for i in vertices.size():
  parents[i] = i
  var key := Vector3i(roundi(vertices[i].x*100000), roundi(vertices[i].y*100000), roundi(vertices[i].z*100000))
  if positions.has(key): _union(parents, i, positions[key])
  else: positions[key] = i
 for i in range(0,indices.size(),3):
  _union(parents,indices[i],indices[i+1]); _union(parents,indices[i],indices[i+2])
 var bottom := 0
 for i in vertices.size():
  if vertices[i].y < vertices[bottom].y: bottom = i
 var ground := _root(parents,bottom)
 var kept := PackedInt32Array()
 for i in range(0,indices.size(),3):
  if _root(parents,indices[i]) == ground:
   kept.append(indices[i]); kept.append(indices[i+1]); kept.append(indices[i+2])
 if kept.is_empty() or kept.size() == indices.size(): return null
 arrays[Mesh.ARRAY_INDEX] = kept
 var result := ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 result.surface_set_material(0,source.surface_get_material(0))
 return result

static func _root(parents: PackedInt32Array, i: int) -> int:
 while parents[i] != i: i = parents[i]
 return i
static func _union(parents: PackedInt32Array, a: int, b: int) -> void:
 var ra := _root(parents,a)
 var rb := _root(parents,b)
 if ra != rb: parents[ra] = rb
