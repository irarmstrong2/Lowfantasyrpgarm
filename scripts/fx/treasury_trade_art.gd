extends RefCounted
## Visual-only addition to existing small district landmark cover.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
static func dress(raid: Node3D) -> void:
 if raid.district != &"treasury" or raid.has_node("TreasuryTradeArt"): return
 var landmarks := raid.get_node_or_null("DistrictLandmarkArt")
 if landmarks == null: return
 while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
  await raid.get_tree().process_frame
 if not is_instance_valid(raid) or not is_instance_valid(landmarks): return
 var root := Node3D.new()
 root.name = "TreasuryTradeArt"
 raid.add_child(root)
 for placement: Dictionary in landmarks.placements:
  if placement.main or not is_instance_valid(placement.node): continue
  var support: Node3D = placement.node
  var detail := Node3D.new()
  detail.name = "VaultRegister"
  root.add_child(detail)
  detail.global_transform = support.global_transform
  detail.set_meta("support", support.get_path())
  # Register and wax seal rest on the back of the closed, non-interactive landmark chest.
  var book := A.book(detail,Vector3(.62,1.0565,.68),Color("554739"),.52)
  book.name = "VaultLedger"
  P.cylinder(detail,.075,.025,Vector3(-.55,1.065,.75),Color("874b37"))
 root.set_meta("complete", true)


