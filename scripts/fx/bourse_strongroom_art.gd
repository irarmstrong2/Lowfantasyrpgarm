extends RefCounted
## Visual-only addition to existing small district landmark cover.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
static func dress(raid: Node3D) -> void:
 if raid.district != &"bourse" or raid.has_node("BourseStrongroomArt"): return
 var landmarks := raid.get_node_or_null("DistrictLandmarkArt")
 if landmarks == null: return
 while is_instance_valid(raid) and is_instance_valid(landmarks) and not landmarks.finished:
  await raid.get_tree().process_frame
 if not is_instance_valid(raid) or not is_instance_valid(landmarks): return
 var root := Node3D.new()
 root.name = "BourseStrongroomArt"
 raid.add_child(root)
 for placement: Dictionary in landmarks.placements:
  if placement.main or not is_instance_valid(placement.node): continue
  var support: Node3D = placement.node
  var detail := Node3D.new()
  detail.name = "PayRegister"
  root.add_child(detail)
  detail.global_transform = support.global_transform
  detail.set_meta("support", support.get_path())
  # A pay sheet hangs against the front edge of the existing counting table.
  P.box(detail,Vector3(.64,.36,.025),Vector3(0,.64,1.0),Color("aa9b79"))
  for y in [.54,.61,.68,.75]: P.box(detail,Vector3(.50,.012,.008),Vector3(0,y,1.016),Color("554b39"))
  P.box(detail,Vector3(.04,.34,.009),Vector3(-.12,.64,1.018),Color("796b53"))
 root.set_meta("complete", true)
