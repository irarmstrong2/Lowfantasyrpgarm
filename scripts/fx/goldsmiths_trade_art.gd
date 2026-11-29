extends RefCounted
## Optional art-only addition to the landmark pass; call after the raid has been built.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")

static func dress(raid: Node3D) -> void:
 if raid.district != &"goldsmiths_walk" or raid.has_node("GoldsmithsTradeArt"): return
 var landmarks := raid.get_node_or_null("DistrictLandmarkArt")
 if landmarks == null: return
 while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
  await raid.get_tree().process_frame
 if not is_instance_valid(raid) or not is_instance_valid(landmarks): return
 var root := Node3D.new()
 root.name = "GoldsmithsTradeArt"
 raid.add_child(root)
 for placement: Dictionary in landmarks.placements:
  if placement.main or not is_instance_valid(placement.node): continue
  var support: Node3D = placement.node
  # Small goldsmith landmark is a closed strongbox: its top is y=.84 in local space.
  var detail := Node3D.new()
  detail.name = "AssayTools"
  root.add_child(detail)
  detail.global_transform = support.global_transform
  detail.set_meta("support", support.get_path())
  P.box(detail, Vector3(.48,.035,.30), Vector3(-.53,.858,-.69), Color("393b35"))
  P.box(detail, Vector3(.34,.045,.08), Vector3(-.53,.90,-.69), Color("b4a074"))
  P.cylinder(detail,.095,.075,Vector3(.55,.878,-.72),Color("726754"))
  P.cylinder(detail,.055,.06,Vector3(.30,.871,-.80),Color("b09a60"))
  var book := A.book(detail,Vector3(.65,.85,.55),Color("534936"),.52)
  book.name = "AssayLedger"
 root.set_meta("complete", true)

