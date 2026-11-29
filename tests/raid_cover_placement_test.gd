extends SceneTree
const CASES := {
 &"bourse_floor": {"cover": [[3,2], [3,3], [3,5], [5,1], [5,6]], "coffers": 0},
 &"treasury_vault": {"cover": [[2,3], [5,4]], "coffers": 8},
 &"keep_hall": {"cover": [[3,1], [3,6]], "coffers": 0},
}
const OLD := {
 &"bourse_floor": ["a......a", "yDys.yDy", ".y....y.", "..QE.E..", "....s...", "aE....Ea", "f......f", "a.y..y.a"],
 &"treasury_vault": ["SSA..ASS", "A..s...A", ".p.Q..p.", "........", "..A..A..", ".p..Q.p.", ".zf..s.z", "SSA..ASS"],
 &"keep_hall": ["a.f..f.a", "y.s..s.y", "aD....Da", "........", ".y.EE.y.", "aD....Da", "...s....", "a.f..f.a"]}
func _initialize() -> void:
 for id in CASES:
  var rows: Array = SectionTemplates.TEMPLATES[id].rows
  for row in 8:
   assert(rows[row].length() == 8)
   for col in 8:
    var old: String = OLD[id][row][col]
    if old in ["s", "A", "f", "D", "a", "p", "S", "y"]: assert(rows[row][col] == old, "Existing marker moved %s %s %s %s to %s" % [id,row,col,old,rows[row][col]])
  var section: Node3D = load("res://scripts/raid/raid_section.gd").new()
  root.add_child(section)
  var result := {"coffers": [], "depots": [], "pens": [], "caches": [], "quiet": []}
  var kit := RaidKit.new()
  RaidGenerator._build_cell({"pos": Vector2i.ZERO, "kind": "combat", "template": id}, SectionTemplates.TEMPLATES[id], section, kit, result, 4243)
  assert(result.coffers.size() == CASES[id].coffers)
  for point in CASES[id].cover:
   var row: int = point[0]
   var col: int = point[1]
   var marker: String = rows[row][col]
   assert(marker == ("E" if id == &"keep_hall" else "T"))
   var at := Vector3(-12 + 3 * (col + 0.5), 0.4, -12 + 3 * (row + 0.5))
   var found := false
   for shape: CollisionShape3D in section.find_children("*", "CollisionShape3D", true, false):
    if shape.position.is_equal_approx(at) and shape.shape is BoxShape3D and shape.shape.size.is_equal_approx(Vector3(1.5, 0.8, 1.5)): found = true
   assert(found, "Missing actual cover collider at %s %s" % [id, point])
  section.free()
 assert(RaidGenerator.PROPS["T"][1] == RaidGenerator.PROPS["E"][1])
 print("COVER COLLISION TEST PASSED: real generated boxes, retained markers and coffers")
 quit()
