extends SceneTree
const ART := preload("res://scripts/fx/saltmarket_map_art.gd")
class LandmarkStub extends Node3D:
 var finished := true
 var placements: Array = []
var errors: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 # Two supports per room; the landmark claims the first and leaves the second.
 for case in [[&"saltmarket_tally_yard", "t", "SaltLedger", Vector3(0.75, 2.0, 1.5)], [&"saltmarket_coopers_lane", "n", "CoopersHoops", Vector3(0.7, 2.0, 0.4)], [&"saltmarket_salt_quay_w", "U", "QuayBollardCap", Vector3(0.4, 2.0, 0.4)]]:
  _fixtures(case)
 _shore()
 _pan()
 for e in errors: printerr("FAIL: ", e)
 if errors.is_empty(): print("SALT READABILITY TEST PASSED: claimed support skips, bounded details, V wet/dry seams and pan crust")
 quit(0 if errors.is_empty() else 1)
func _fixtures(case: Array) -> void:
 var raid := Node3D.new()
 root.add_child(raid)
 var landmarks := LandmarkStub.new()
 landmarks.name = "DistrictLandmarkArt"
 landmarks.placements = [{"at":Vector3(-7.5, 0, -7.5)}]
 raid.add_child(landmarks)
 var section := Node3D.new()
 raid.add_child(section)
 var marker: String = case[1]
 var spec := {"map":true, "rows":["........", ".%s.%s...." % [marker,marker], "........", "........", "........", "........", "........", "........"]}
 ART.cell({"template":case[0]}, spec, section)
 var nodes := section.find_children(case[2], "Node3D", true, false)
 if nodes.size() != 1: errors.append("%s expected exactly one unclaimed detail, got %d" % [case[0],nodes.size()])
 else:
  var n: Node3D = nodes[0]
  var anchor := Vector3(-1.5,0,-7.5)
  var limits: Vector3 = case[3]
  for mesh: MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
   # Existing cap ring is an established part; new rope turns and other additions stay bounded.
   if case[1] == "U" and not String(mesh.name).begins_with("MooringRope"): continue
   var bounds: AABB = section.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
   if bounds.position.x < anchor.x-limits.x-0.001 or bounds.end.x > anchor.x+limits.x+0.001 or bounds.position.z < anchor.z-limits.z-0.001 or bounds.end.z > anchor.z+limits.z+0.001: errors.append("%s detail outside support" % case[0])
  if marker == "U" and n.find_children("MooringRope*", "MeshInstance3D", true, false).size() != 3: errors.append("missing mooring turns")
  if marker == "n" and n.find_children("*", "MeshInstance3D", true, false).size() != 5: errors.append("cooper detail incomplete")
  if marker == "t" and not n.position.is_equal_approx(anchor + Vector3(0,0,0.82)): errors.append("ledger not placed on clear end of table")
 if not section.find_children("*","CollisionObject3D",true,false).is_empty() or not section.find_children("*","NavigationRegion3D",true,false).is_empty(): errors.append("visual adds physics")
 raid.free()
func _shore() -> void:
 var room := Node3D.new()
 root.add_child(room)
 var rows := ["~~~~~~~~","~~~~~~~~","~~~~~~~~","~~~.~~~~","~~~V~~~~","~~~~~~~~","~~~~~~~~","~~~~~~~~"]
 ART.cell({"template":&"saltmarket_salt_quay_w"}, {"map":true,"rows":rows}, room)
 var origin := Vector3(-1.5,0,1.5) # row 4, column 3
 var required := origin + Vector3(0,-0.175,-1.49)
 var banks := room.get_node("SaltmarketMapArt").get_children()
 var hits := 0
 for bank: Node3D in banks:
  if bank.position.is_equal_approx(required): hits += 1
  for delta in [Vector3(-1.49,-0.175,0),Vector3(1.49,-0.175,0),Vector3(0,-0.175,1.49)]:
   if bank.position.is_equal_approx(origin+delta): errors.append("bank closes a water-to-water edge")
 if hits != 1: errors.append("V-to-land bank missing or duplicated")
 room.free()
func _pan() -> void:
 var room := Node3D.new()
 root.add_child(room)
 var rows := ["........","........","..~.....","........","........","........","........","........"]
 ART.cell({"template":&"saltmarket_salt_pans_n"}, {"map":true,"rows":rows}, room)
 var crust := room.find_children("PanSaltCrust*","Node3D",true,false)
 if crust.is_empty(): errors.append("dry rim crust missing")
 for n: Node3D in crust:
  if n.find_children("*","MeshInstance3D",true,false).size() != 3: errors.append("rim crust lacks broken deposits")
 room.free()
