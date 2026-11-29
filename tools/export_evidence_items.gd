extends SceneTree
## Export standalone item scenes from the project's existing visual primitives.
const P := preload("res://scripts/fx/art_parts.gd")
const DEST := "res://assets/items/evidence"
const IDS := [&"poppy_ledger", &"treasury_statement", &"postern_orders"]
const PAPER := Color("c4b79a")
const INK := Color("554d40")
const RED := Color("793a30")
const METAL := Color("9b8a65")
func _initialize() -> void:
 _run.call_deferred()
func _run() -> void:
 assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST)) == OK)
 for id in IDS:
  var item := Node3D.new()
  item.name = String(id).to_pascal_case()
  match id:
   &"poppy_ledger": _ledger(item)
   &"treasury_statement": _statement(item)
   &"postern_orders": _orders(item)
  if id in [&"poppy_ledger", &"postern_orders"]:
   # ItemModel fits every mesh's AABB, including hidden ones. This invisible frame
   # leaves enough margin for the actual icon camera after its fixed rotation.
   var bounds := MeshInstance3D.new()
   bounds.name = "PreviewFitBounds"
   var box := BoxMesh.new()
   box.size = Vector3(1.1, 1.1, 0.4)
   bounds.mesh = box
   bounds.visible = false
   item.add_child(bounds)
  for part in item.find_children("*", "Node", true, false): part.owner = item
  var packed := PackedScene.new()
  assert(packed.pack(item) == OK)
  assert(ResourceSaver.save(packed, DEST.path_join(str(id) + ".scn")) == OK)
  item.free()
  print("EXPORTED ", id)
 quit()
func _ledger(item: Node3D) -> void:
 var leather := Color("503b30")
 var spine := Color("312721")
 # Page block, raised cover, leather spine and reinforced corners.
 P.box(item, Vector3(0.64, 0.88, 0.15), Vector3.ZERO, PAPER.darkened(0.12))
 for z in [-0.10, 0.10]:
  P.box(item, Vector3(0.69, 0.92, 0.055), Vector3(0,0,z), leather)
 P.box(item, Vector3(0.12,0.93,0.27), Vector3(-0.31,0,0), spine)
 for y in [-0.32,0.31]:
  P.box(item,Vector3(0.72,0.045,0.025),Vector3(0,y,0.138),spine)
  for x in [-0.32,0.32]: P.cylinder(item,0.018,0.012,Vector3(x,y,0.156),METAL).rotation.x=PI/2
 for x in [-0.26,0.25]:
  for y in [-0.40,0.40]: P.box(item,Vector3(0.09,0.055,0.025),Vector3(x,y,0.145),METAL.darkened(0.15))
 # Paper label and a poppy-seed mark make the medical book distinct from a spellbook.
 P.box(item,Vector3(0.34,0.23,0.012),Vector3(0.025,0.13,0.138),PAPER)
 for y in [0.18,0.12,0.06]: P.box(item,Vector3(0.22,0.012,0.008),Vector3(0.025,y,0.147),INK)
 P.cylinder(item,0.055,0.012,Vector3(0.025,-0.13,0.146),Color("784338")).rotation.x=PI/2
 P.box(item,Vector3(0.018,0.12,0.012),Vector3(0.025,-0.23,0.147),INK)
func _statement(item: Node3D) -> void:
 # A folded, landscape-format Commission statement, on a backing sheet.
 P.box(item,Vector3(0.98,0.66,0.042),Vector3(0.02,-0.015,-0.02),PAPER.darkened(0.18))
 P.box(item,Vector3(0.94,0.64,0.045),Vector3(0,0,0.01),PAPER)
 P.box(item,Vector3(0.012,0.60,0.008),Vector3(-0.28,0,0.037),PAPER.darkened(0.23))
 P.box(item,Vector3(0.012,0.60,0.008),Vector3(0.28,0,0.037),PAPER.darkened(0.23))
 # Frayed docket, lines, officer's dark signature and a wax seal.
 P.box(item,Vector3(0.41,0.082,0.009),Vector3(-0.13,0.20,0.040),INK.darkened(0.1))
 for i in 5:
  P.box(item,Vector3(0.51-0.04*(i%3),0.012,0.009),Vector3(-0.15,-0.01+i*0.045,0.040),INK)
 var signature := P.box(item,Vector3(0.24,0.018,0.01),Vector3(-0.10,-0.21,0.042),INK.darkened(0.1))
 signature.rotation.z = 0.12
 P.cylinder(item,0.09,0.018,Vector3(0.31,-0.17,0.045),RED).rotation.x=PI/2
 P.cylinder(item,0.05,0.008,Vector3(0.31,-0.17,0.058),RED.lightened(0.18)).rotation.x=PI/2
func _orders(item: Node3D) -> void:
 # Narrow field dispatch, folded across its short axis and secured by a cloth tie.
 P.box(item,Vector3(0.59,0.94,0.095),Vector3.ZERO,PAPER.darkened(0.12))
 P.box(item,Vector3(0.56,0.90,0.025),Vector3(-0.012,0.01,0.057),PAPER)
 P.box(item,Vector3(0.56,0.015,0.009),Vector3(-0.012,0.24,0.075),PAPER.darkened(0.25))
 P.box(item,Vector3(0.56,0.015,0.009),Vector3(-0.012,-0.20,0.075),PAPER.darkened(0.25))
 for i in 4:
  P.box(item,Vector3(0.34-0.03*(i%2),0.012,0.008),Vector3(-0.045,0.31-i*0.045,0.076),INK)
 # Distinct diagonal straps and a dark wax mark on the field order.
 for z in [-0.056,0.076]:
  var tie := P.box(item,Vector3(0.72,0.065,0.013),Vector3(0,-0.075,z),Color("4b5144"))
  tie.rotation.z = -0.18
 for x in [-0.30,0.30]:
  P.box(item,Vector3(0.04,0.068,0.15),Vector3(x,-0.075,0),Color("4b5144"))
 P.cylinder(item,0.085,0.017,Vector3(0.13,-0.08,0.092),RED.darkened(0.15)).rotation.x=PI/2
 P.box(item,Vector3(0.075,0.014,0.008),Vector3(0.13,-0.08,0.105),PAPER.darkened(0.2))
