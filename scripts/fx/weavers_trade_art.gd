extends RefCounted
## Call after the raid landmark pass; changes visual batches only.
const P := preload("res://scripts/fx/art_parts.gd")
const WOOD := Color("594638")
const IRON := Color("494641")

static func dress(raid: Node3D) -> void:
 if raid.district != &"weavers_steps" or raid.has_node("WeaversTradeArt"): return
 var landmarks: Node = raid.get_node_or_null("DistrictLandmarkArt")
 if landmarks == null: return
 while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
  await raid.get_tree().process_frame
 if not is_instance_valid(raid) or not is_instance_valid(landmarks): return
 var root := Node3D.new()
 root.name = "WeaversTradeArt"
 raid.add_child(root)
 var candidates: Array = landmarks._candidates(raid)
 var count := 0
 for cell: Dictionary in raid.layout.cells:
  if cell.template not in [&"dye_works", &"weavers_stairs", &"weavers_landing"]: continue
  for c: Dictionary in candidates:
   if c.cell != cell.pos or c.mark not in ["g", "m", "T"]: continue
   if landmarks.placements.any(func(p: Dictionary) -> bool: return p.at == c.at): continue
   var plan: Dictionary = landmarks._replacement_plan(raid, c)
   if plan.is_empty(): continue
   _remove(plan)
   var fixture := Node3D.new()
   fixture.name = "DyeVat" if count % 2 == 0 else "ClothWorktable"
   fixture.position = c.at
   fixture.scale = Vector3(c.size.x / 2.4, 1.0, c.size.z / 2.4)
   fixture.set_meta("footprint", c.size)
   root.add_child(fixture)
   if count % 2 == 0: _vat(fixture, count)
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

static func _vat(root: Node3D, index: int) -> void:
 P.box(root, Vector3(2.0, 0.16, 1.8), Vector3(0, 0.08, 0), WOOD)
 for x in [-0.95, 0.95]: P.box(root, Vector3(0.13, 0.72, 1.8), Vector3(x, 0.5, 0), WOOD)
 for z in [-0.83, 0.83]: P.box(root, Vector3(1.8, 0.72, 0.13), Vector3(0, 0.5, z), WOOD)
 var dye := Color("274d70") if index == 0 else Color("763f4a")
 P.box(root, Vector3(1.73, 0.025, 1.53), Vector3(0, 0.78, 0), dye)
 for z in [-0.83, 0.83]: P.box(root, Vector3(2.0, 0.08, 0.08), Vector3(0, 0.85, z), IRON)
 # A folded wet length and drips are confined to the blocked footprint.
 P.box(root, Vector3(0.68, 0.05, 0.72), Vector3(0.48, 0.84, 0.47), Color("64889b"))
 P.box(root, Vector3(0.68, 0.53, 0.035), Vector3(0.48, 0.55, 0.865), Color("64889b"))
 P.box(root, Vector3(0.09, 0.09, 1.40), Vector3(-0.45, 0.88, 0), WOOD.lightened(0.15))
 P.box(root, Vector3(0.55, 0.012, 0.22), Vector3(-0.35, 0.015, -0.98), dye.darkened(0.2))

static func _table(root: Node3D) -> void:
 for x in [-0.78, 0.78]:
  for z in [-0.64, 0.64]: P.box(root, Vector3(0.12, 0.75, 0.12), Vector3(x, 0.38, z), WOOD)
 P.box(root, Vector3(1.9, 0.12, 1.6), Vector3(0, 0.78, 0), WOOD)
 P.box(root, Vector3(1.35, 0.08, 0.86), Vector3(-0.05, 0.88, 0.0), Color("77616a"))
 P.box(root, Vector3(1.12, 0.07, 0.58), Vector3(-0.16, 0.96, -0.05), Color("7e8880"))
 P.box(root, Vector3(0.9, 0.06, 0.35), Vector3(-0.18, 1.03, -0.08), Color("a08d71"))
 for x in [-0.56, 0.0, 0.56]: P.box(root, Vector3(0.20, 0.015, 0.12), Vector3(x, 0.015, -0.91), Color("605c53"))
 var lamp := OmniLight3D.new()
 lamp.name = "WeaversWorkLight"
 lamp.position = Vector3(0.7, 1.1, 0.5)
 lamp.light_color = Color(1.0, 0.72, 0.46)
 lamp.light_energy = 0.35
 lamp.omni_range = 3.0
 root.add_child(lamp)
 P.box(root, Vector3(0.18, 0.25, 0.18), Vector3(0.7, 1.0, 0.5), Color("a97f4e"))
