extends RefCounted
## Call after the raid landmark pass; changes visual batches only.
const P := preload("res://scripts/fx/art_parts.gd")
const WOOD := Color("594638")
const IRON := Color("494641")

static func dress(raid: Node3D) -> void:
 if raid.district != &"candle_lane" or raid.has_node("CandleTradeArt"): return
 var landmarks: Node = raid.get_node_or_null("DistrictLandmarkArt")
 if landmarks == null: return
 while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
  await raid.get_tree().process_frame
 if not is_instance_valid(raid) or not is_instance_valid(landmarks): return
 var root := Node3D.new()
 root.name = "CandleTradeArt"
 raid.add_child(root)
 var candidates: Array = landmarks._candidates(raid)
 var count := 0
 for cell: Dictionary in raid.layout.cells:
  if cell.template not in [&"candle_works", &"chapel_lane"]: continue
  for c: Dictionary in candidates:
   if c.cell != cell.pos or c.mark not in ["q", "T", "g"]: continue
   if landmarks.placements.any(func(p: Dictionary) -> bool: return p.at == c.at): continue
   var plan: Dictionary = landmarks._replacement_plan(raid, c)
   if plan.is_empty(): continue
   _remove(plan)
   var fixture := Node3D.new()
   fixture.name = "WaxVat" if count % 2 == 0 else "CandleWorktable"
   fixture.position = c.at
   fixture.scale = Vector3(c.size.x / 2.4, 1.0, c.size.z / 2.4)
   fixture.set_meta("footprint", c.size)
   root.add_child(fixture)
   if count % 2 == 0: _vat(fixture)
   else: _table(fixture)
   count += 1
   if count >= 6: break
 root.set_meta("complete", true)

static func _remove(plan: Dictionary) -> void:
 for batch: MultiMeshInstance3D in plan:
  var old: MultiMesh = batch.multimesh
  var kept: Array[Transform3D] = []
  for i in old.instance_count:
   if i not in plan[batch]: kept.append(old.get_instance_transform(i))
  var replacement := MultiMesh.new()
  replacement.transform_format = MultiMesh.TRANSFORM_3D
  replacement.mesh = old.mesh
  replacement.instance_count = kept.size()
  for i in kept.size(): replacement.set_instance_transform(i, kept[i])
  batch.multimesh = replacement

static func _vat(root: Node3D) -> void:
 P.box(root, Vector3(2.0, 0.16, 1.8), Vector3(0, 0.08, 0), WOOD)
 for x in [-0.95, 0.95]: P.box(root, Vector3(0.13, 0.72, 1.8), Vector3(x, 0.5, 0), WOOD)
 for z in [-0.83, 0.83]: P.box(root, Vector3(1.8, 0.72, 0.13), Vector3(0, 0.5, z), WOOD)
 P.box(root, Vector3(1.73, 0.025, 1.53), Vector3(0, 0.78, 0), Color("9d8a62"))
 for z in [-0.83, 0.83]: P.box(root, Vector3(2.0, 0.08, 0.08), Vector3(0, 0.85, z), IRON)
 # A dipped rod and wax trails remain inside the old cover footprint.
 P.box(root, Vector3(1.45, 0.07, 0.08), Vector3(0, 1.06, 0), WOOD)
 for x in [-0.54, -0.27, 0.0, 0.27, 0.54]:
  P.cylinder(root, 0.055, 0.32, Vector3(x, 0.90, 0), Color("c3ae7b"))
 P.box(root, Vector3(0.45, 0.012, 0.20), Vector3(-0.30, 0.015, -0.94), Color("867652"))

static func _table(root: Node3D) -> void:
 for x in [-0.78, 0.78]:
  for z in [-0.64, 0.64]: P.box(root, Vector3(0.12, 0.75, 0.12), Vector3(x, 0.38, z), WOOD)
 P.box(root, Vector3(1.9, 0.12, 1.6), Vector3(0, 0.78, 0), WOOD)
 # Rows of dipped candles and a wax slab make the work readable from above.
 for x in [-0.60, -0.30, 0.0, 0.30, 0.60]:
  for z in [-0.35, 0.15]:
   P.cylinder(root, 0.065, 0.32, Vector3(x, 0.99, z), Color("c1ad80"))
   P.cylinder(root, 0.014, 0.06, Vector3(x, 1.18, z), IRON)
 P.box(root, Vector3(0.55, 0.05, 0.28), Vector3(0, 0.86, 0.58), Color("9e8a63"))
 var lamp := OmniLight3D.new()
 lamp.name = "ChandlerWorkLight"
 lamp.position = Vector3(0.72, 1.12, 0.5)
 lamp.light_color = Color(1.0, 0.65, 0.35)
 lamp.light_energy = 0.35
 lamp.omni_range = 3.0
 root.add_child(lamp)
 P.box(root, Vector3(0.18, 0.25, 0.18), Vector3(0.72, 1.0, 0.5), Color("a97f4e"))
