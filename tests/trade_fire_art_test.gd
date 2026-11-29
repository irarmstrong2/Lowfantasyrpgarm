extends SceneTree
## Automatic integration on generated raids plus an isolated pre/post fixture comparison.
const ART := preload("res://scripts/fx/trade_fire_art.gd")
const DISTRICTS := [&"quays", &"saltmarket", &"tanners_row", &"shambles", &"weavers_steps", &"candle_lane", &"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep"]
func _initialize() -> void:
 _run.call_deferred()
func _run() -> void:
 # Verify the helper itself against an untouched stock fixture before applying it.
 for desired in [0, 1]:
  var section := Node3D.new()
  root.add_child(section)
  var fixture: StaticBody3D = load("res://scenes/brazier.tscn").instantiate()
  section.add_child(fixture)
  var cell := {"template": &"test", "pos": Vector2i.ZERO}
  var selected := false
  for x in 100:
   cell.pos = Vector2i(x, 0)
   if absi(hash([&"quays", cell.template, cell.pos])) % 3 == desired:
    selected = true
    break
  assert(selected)
  fixture.position = Vector3(1.5, 0, 1.5)
  await process_frame
  var before := _fixture_snapshot(fixture)
  seed(99871)
  var expected := randi()
  seed(99871)
  ART.dress(section, &"quays", cell)
  assert(randi() == expected, "helper changed global RNG")
  assert(_fixture_snapshot(fixture) == before, "fixture physics, flame or light changed")
  assert(fixture.has_node("TradeFireArt"))
  assert(fixture.get_node("TradeFireArt").find_children("*", "Light3D", true, false).is_empty())
  assert(fixture.get_node("TradeFireArt").find_children("*", "CollisionObject3D", true, false).is_empty())
  assert(not fixture.get_node("Bowl").visible)
  var children := fixture.get_child_count()
  ART.dress(section, &"quays", cell)
  assert(fixture.get_child_count() == children, "double application")
  section.queue_free()
  await process_frame
 var campaign: Node = root.get_node("Campaign")
 var original: String = campaign.save_path
 campaign.save_path = "user://trade_fire_test_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 var all_counts := {}
 for district in DISTRICTS:
  root.get_node("Raid").end()
  seed(4243)
  var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
  raid.district = district
  raid.raid_seed = 4243
  raid.stage = 3
  raid.event = ""
  raid.show_card = false
  root.add_child(raid)
  for frame in 900:
   await process_frame
   if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and frame > 10: break
  assert(raid.nav_ready and raid.region.navigation_mesh.get_polygon_count() > 0, "raid navigation unavailable " + str(district))
  var collision_before := _ids(raid, "CollisionShape3D")
  var lights_before := _ids(raid, "Light3D")
  var sources_before := _sources(raid)
  var vertices: PackedVector3Array = raid.region.navigation_mesh.vertices.duplicate()
  var polygons: int = raid.region.navigation_mesh.get_polygon_count()
  var counts := {"StoneHearth":0, "IronBasket":0, "stock":0}
  for section: Node3D in raid.sections:
   for fixture in section.get_children():
    if fixture.get_node_or_null("Bowl") == null or fixture.get_node_or_null("Fire") == null: continue
    var art := fixture.get_node_or_null("TradeFireArt")
    if art == null: counts.stock += 1
    else:
     counts[art.get_meta("style")] += 1
     assert(not fixture.get_node("Bowl").visible)
     assert(art.find_children("*", "Light3D", true, false).is_empty())
     assert(art.find_children("*", "CollisionShape3D", true, false).is_empty())
   ART.show_dressing(section, false)
  for section in raid.sections: ART.show_dressing(section, true)
  assert(_ids(raid, "CollisionShape3D") == collision_before)
  assert(_ids(raid, "Light3D") == lights_before)
  assert(_sources(raid) == sources_before)
  assert(raid.region.navigation_mesh.vertices == vertices and raid.region.navigation_mesh.get_polygon_count() == polygons)
  all_counts[district] = counts
  print("COVERAGE ", district, " ", counts, " nav=", polygons)
  raid.queue_free()
  await process_frame
  await process_frame
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 campaign.save_path = original
 print("TRADE FIRE TEST PASSED ", all_counts)
 quit()
func _ids(node: Node, type: String) -> Array:
 var ids := []
 for child in node.find_children("*", type, true, false): ids.append(child.get_instance_id())
 ids.sort()
 return ids
func _sources(raid: Node) -> Array:
 var ids := []
 for node in get_nodes_in_group("nav_source"):
  if raid.is_ancestor_of(node): ids.append(node.get_instance_id())
 ids.sort()
 return ids
func _fixture_snapshot(fixture: StaticBody3D) -> Array:
 var collision := fixture.get_node("Collision") as CollisionShape3D
 var light := fixture.get_node("Fire") as OmniLight3D
 var flame := fixture.get_node("Flames") as Node3D
 return [fixture.transform, collision.get_instance_id(), collision.transform, collision.shape, light.get_instance_id(), light.transform, light.omni_range, light.shadow_enabled, light.light_color, flame.get_instance_id(), flame.transform, flame.get_script(), _ids(fixture, "Light3D"), _ids(fixture, "CollisionShape3D")]
