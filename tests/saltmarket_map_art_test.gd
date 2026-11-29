extends SceneTree
const ART := preload("res://scripts/fx/saltmarket_map_art.gd")
class LandmarkStub extends Node3D:
 var finished := false
 var placements: Array = []
func _initialize() -> void:
 var seen := {}
 for stage in [1, 2, 3]:
  for cell: Dictionary in DistrictMaps.cells(&"saltmarket", stage):
   var id: StringName = cell.template
   var room := Node3D.new()
   root.add_child(room)
   var spec: Dictionary = SectionTemplates.TEMPLATES[id]
   ART.cell(cell, spec, room)
   var decor := room.get_node_or_null("SaltmarketMapArt")
   assert(decor != null and decor.get_child_count() > 0, "Missing dressing: %s" % id)
   var count := decor.get_child_count()
   ART.cell(cell, spec, room)
   assert(decor.get_child_count() == count)
   assert(room.find_children("*", "CollisionObject3D", true, false).is_empty())
   assert(room.find_children("*", "NavigationRegion3D", true, false).is_empty())
   assert(room.find_children("SaltDust", "CPUParticles3D", true, false).size() <= 1)
   for dust: CPUParticles3D in room.find_children("SaltDust", "CPUParticles3D", true, false):
    assert(dust.amount == 8 and dust.fixed_fps == 12)
   seen[id] = true
   room.free()
 assert(seen.size() == 17, "Expected all 16 cells plus burned house: %d" % seen.size())
 var other := Node3D.new()
 root.add_child(other)
 ART.cell({"template": &"quays_crane_wharf"}, SectionTemplates.TEMPLATES[&"quays_crane_wharf"], other)
 assert(other.get_child_count() == 0)
 other.free()
 # Dry backdrop gets a bank; a neighbouring inlet or neighbouring water tile never does.
 var all_water := ["~~~~~~~~", "~~~~~~~~", "~~~~~~~~", "~~~~~~~~", "~~~~~~~~", "~~~~~~~~", "~~~~~~~~", "~~~~~~~~"]
 var bank := Node3D.new()
 ART._bank(bank, Vector3.ZERO, all_water, 3, 0, {Vector2i.LEFT: "land"})
 assert(bank.get_child_count() == 1)
 bank.free()
 bank = Node3D.new()
 ART._bank(bank, Vector3.ZERO, all_water, 3, 0, {Vector2i.LEFT: "water"})
 assert(bank.get_child_count() == 0)
 ART._bank(bank, Vector3.ZERO, all_water, 3, 0, {Vector2i.LEFT: all_water})
 assert(bank.get_child_count() == 0)
 bank.free()
 # A landmark replacement must finish before fixture details are attached, and its
 # own position must be skipped even when other fixtures in the same room remain.
 var simulated_raid := Node3D.new()
 root.add_child(simulated_raid)
 var landmark := LandmarkStub.new()
 landmark.name = "DistrictLandmarkArt"
 simulated_raid.add_child(landmark)
 var area := Node3D.new()
 simulated_raid.add_child(area)
 var stall_rows := ["........", ".m.m....", "........", "........", "........", "........", "........", "........"]
 var stall_spec := {"map": true, "rows": stall_rows}
 var stall_cell := {"template": &"saltmarket_permit_market_w"}
 ART.cell(stall_cell, stall_spec, area)
 assert(not area.has_node("SaltmarketMapArt"))
 landmark.finished = true
 landmark.placements = [{"at": Vector3(-7.5, 0, -7.5)}]
 ART.cell(stall_cell, stall_spec, area)
 var stalls := area.find_children("SaltPermitStall", "Node3D", true, false)
 assert(stalls.size() == 1 and stalls[0].position == Vector3(-1.5, 0, -7.5))
 simulated_raid.free()
 print("SALTMARKET ART TEST PASSED")
 quit()
