extends RefCounted
## Small visual-only details on the surviving tables in the Bourse floor template.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")

static func dress(raid: Node, landmark_art: Node3D, candidates: Array[Dictionary]) -> void:
 var rooms := {}
 for cell: Dictionary in raid.layout.cells:
  if cell.template == &"bourse_floor": rooms[cell.pos] = true
 for candidate: Dictionary in candidates:
  if candidate.mark != "T" or not rooms.has(candidate.cell): continue
  # The landmark pass may have replaced this exact table, leaving its collider behind.
  # Only dress a table whose complete batched geometry still exists.
  if landmark_art._replacement_plan(raid, candidate).is_empty(): continue
  var tabletop := Node3D.new()
  tabletop.name = "BourseCountingDetails_%d_%d" % [roundi(candidate.at.x * 2), roundi(candidate.at.z * 2)]
  tabletop.position = candidate.at
  # Turn alternate arrangements without consuming the raid's random stream.
  if int(round(candidate.at.x / 3.0 + candidate.at.z / 3.0)) % 2 == 0: tabletop.rotation.y = PI
  landmark_art.add_child(tabletop)
  var paper := Color("b6aa89")
  var ink := Color("655b49")
  # Kit tabletop is 0.75 m high. All details fit well inside the 1.5 m surface.
  var sheet := P.box(tabletop, Vector3(0.49, 0.018, 0.37), Vector3(-0.27, 0.76, 0.18), paper)
  sheet.rotation.y = -0.16
  for i in 3:
   P.box(tabletop, Vector3(0.30, 0.006, 0.012), Vector3(-0.27, 0.772, 0.10 + i * 0.07), ink)
  var book := A.book(tabletop, Vector3(0.26, 0.76, -0.16), Color("554a38"), 0.72)
  book.rotation.y = 0.18
  for i in 3:
   P.cylinder(tabletop, 0.065, 0.025 + i * 0.015, Vector3(0.28 + i * 0.13, 0.765 + i * 0.0075, 0.30), Color("ad9157"))
