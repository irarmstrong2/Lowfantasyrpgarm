extends SceneTree
## Exercise real generated r tiles and the two street fixtures without changing gameplay.
const ART := preload("res://scripts/fx/rubble_cover_art.gd")
func _initialize() -> void:
 _run.call_deferred()
func _run() -> void:
 var street = load("res://scripts/raid/street_life.gd")
 var bounds := AABB()
 var first := true
 for part in ART.parts():
  var part_bounds: AABB = part[1] * part[0].get_aabb()
  bounds = part_bounds if first else bounds.merge(part_bounds)
  first = false
 assert(bounds.position.is_equal_approx(Vector3(-1.14, 0, -1.14)))
 assert(bounds.size.is_equal_approx(Vector3(2.28, 1.18, 2.28)))
 # Check occupancy at several heights, not just a single tall piece's bounding box.
 for height in [0.1, 0.3, 0.5, 0.7, 0.9, 1.1]:
  var filled := 0
  var samples := 0
  for x in range(-5, 6):
   for z in range(-5, 6):
    var point := Vector3(x * 0.2, height, z * 0.2)
    samples += 1
    if ART.parts().any(func(part): return (part[1] * part[0].get_aabb()).has_point(point)):
     filled += 1
  assert(float(filled) / samples >= 0.7, "Visual cover too sparse at height %s: %s/%s" % [height, filled, samples])
 var probe := RaidKit.new()
 probe.add("dungeon/rubble_half", Transform3D.IDENTITY)
 assert(probe._batches.size() == 3)
 assert(not probe._pieces.has("dungeon/rubble_half"))
 var rooms := 0
 var covers := 0
 for id in SectionTemplates.TEMPLATES:
  var template: Dictionary = SectionTemplates.TEMPLATES[id]
  if not template.rows.any(func(line): return line.contains("r")): continue
  rooms += 1
  var section: Node3D = load("res://scripts/raid/raid_section.gd").new()
  root.add_child(section)
  var kit := RaidKit.new()
  var result := {"coffers": [], "depots": [], "pens": [], "caches": [], "quiet": []}
  RaidGenerator._build_cell({"pos": Vector2i.ZERO, "kind": "combat", "template": id, "links": []}, template, section, kit, result, 4242)
  # A square r footprint has the same shape for every quarter-turn.
  var ray_target := Vector3.ZERO
  var have_target := false
  for row in 8:
   for col in 8:
    if template.rows[row][col] != "r": continue
    covers += 1
    var local := Vector3(-12 + 3 * (col + 0.5), 0, -12 + 3 * (row + 0.5))
    if not have_target:
     ray_target = local
     have_target = true
    var expected: Array = RaidGenerator.prop_box(template, row, col, {})
    var found := false
    for shape: CollisionShape3D in section.find_children("*", "CollisionShape3D", true, false):
     if shape.shape is BoxShape3D and shape.position.is_equal_approx(local + expected[1]) and shape.shape.size.is_equal_approx(expected[0]): found = true
    assert(found, "Missing cover collider %s %s %s" % [id, row, col])
  await physics_frame
  await physics_frame
  var query := PhysicsRayQueryParameters3D.create(ray_target + Vector3.UP * 1.24, ray_target + Vector3.UP * 0.7)
  var hit := section.get_world_3d().direct_space_state.intersect_ray(query)
  assert(not hit.is_empty() and absf(hit.position.y - 1.2) < 0.02, "Cover did not block a ray at its top in %s" % id)
  assert(not kit._pieces.has("dungeon/rubble_half"))
  section.free()
 assert(covers > 0 and rooms > 0)
 for kind in ["barricade", "cart"]:
  var parent := Node3D.new()
  root.add_child(parent)
  var rng := RandomNumberGenerator.new()
  rng.seed = 12345
  var control := RandomNumberGenerator.new()
  control.seed = 12345
  var body: StaticBody3D
  if kind == "barricade":
   body = street._barricade([parent, Vector3.ZERO], rng)
   control.randf()
  else:
   body = street._burned_cart([parent, Vector3.ZERO], rng)
   control.randf_range(-0.3, 0.3)
  assert(rng.state == control.state)
  var shape := body.get_child(0) as CollisionShape3D
  assert(shape.shape.size.is_equal_approx(Vector3(2.6, 1, 0.8) if kind == "barricade" else Vector3(2, 1.2, 2.9)))
  assert(body.is_in_group("nav_source") and body.is_in_group("street_life"))
  for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
   assert(not mesh.mesh.resource_path.contains("rubble_half"))
  parent.free()
 print("RUBBLE COVER TEST PASSED: ", covers, " generated r colliders in ", rooms, " templates; visual bounds and six height slices; street fixtures and RNG")
 quit()
