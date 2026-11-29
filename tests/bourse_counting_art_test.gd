extends SceneTree
const ART := preload("res://scripts/fx/bourse_counting_art.gd")
class FakeRaid extends Node3D:
 var layout := {"cells": [{"pos": Vector2i.ZERO, "template": &"bourse_floor"}, {"pos": Vector2i(1,0), "template": &"treasury_vault"}]}
class FakeLandmark extends Node3D:
 var replaced := Vector3(1.5, 0, 1.5)
 func _replacement_plan(_raid: Node, candidate: Dictionary) -> Dictionary:
  return {} if candidate.at == replaced else {"still present": true}
func _initialize() -> void:
 var raid := FakeRaid.new()
 var art := FakeLandmark.new()
 root.add_child(raid)
 raid.add_child(art)
 var candidates: Array[Dictionary] = [
  {"mark":"T", "cell":Vector2i.ZERO, "at":Vector3(1.5,0,1.5)},
  {"mark":"T", "cell":Vector2i.ZERO, "at":Vector3(4.5,0,1.5)},
  {"mark":"T", "cell":Vector2i(1,0), "at":Vector3(25.5,0,1.5)},
  {"mark":"D", "cell":Vector2i.ZERO, "at":Vector3(7.5,0,1.5)}]
 ART.dress(raid, art, candidates)
 var details := art.find_children("BourseCountingDetails*", "Node3D", true, false)
 assert(details.size() == 1 and details[0].position == Vector3(4.5,0,1.5), "Only surviving Bourse tables receive details")
 assert(details[0].find_children("*", "MeshInstance3D", true, false).size() >= 5)
 assert(details[0].find_children("*", "CollisionObject3D", true, false).is_empty())
 assert(details[0].find_children("*", "CollisionShape3D", true, false).is_empty())
 assert(details[0].find_children("*", "NavigationRegion3D", true, false).is_empty())
 raid.free()
 print("BOURSE DETAILS PASSED: landmark replacement skipped; only visual geometry on surviving table")
 quit()
