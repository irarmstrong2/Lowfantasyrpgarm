extends SceneTree
## Same generated raid built with the visual hook disabled and enabled, including nav bake.
const ART := preload("res://scripts/fx/trade_fire_art.gd")
func _initialize() -> void:
 _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 var original: String = campaign.save_path
 campaign.save_path = "user://trade_fire_nav_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 var snapshots := []
 for enabled in [false, true]:
  root.get_node("Raid").end()
  ART.enabled = enabled
  seed(4243)
  var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
  raid.district = &"saltmarket"
  raid.raid_seed = 4243
  raid.stage = 3
  raid.event = ""
  raid.show_card = false
  root.add_child(raid)
  for frame in 900:
   if is_instance_valid(raid.player): raid.player.set_physics_process(false)
   await process_frame
   if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and frame > 10: break
  assert(raid.nav_ready)
  for frame in 8: await process_frame
  var shapes := []
  for shape: CollisionShape3D in raid.find_children("*", "CollisionShape3D", true, false):
   if not shape.get_parent() is StaticBody3D: continue
   shapes.append(str([shape.global_transform, shape.shape.get_class(), shape.shape.get_debug_mesh().get_aabb()]))
  shapes.sort()
  var lights := []
  for light: Light3D in raid.find_children("*", "Light3D", true, false):
   if light.get_parent() is StaticBody3D and light.get_parent().get_node_or_null("Bowl"):
    lights.append(str([light.global_transform, light.get_class()]))
  lights.sort()
  var map: RID = raid.region.get_navigation_map()
  for frame in 120:
   if NavigationServer3D.map_get_iteration_id(map) > 0: break
   await physics_frame
  var start := NavigationServer3D.map_get_closest_point(map, raid.player.global_position)
  var paths := []
  for section in raid.sections:
   var end := NavigationServer3D.map_get_closest_point(map, section.global_position)
   paths.append(NavigationServer3D.map_get_path(map, start, end, true))
  snapshots.append({"layout":JSON.stringify(raid.layout), "shapes":shapes, "lights":lights, "light_count":raid.find_children("*", "Light3D", true, false).size(), "vertices":raid.region.navigation_mesh.vertices.duplicate(), "polygons":raid.region.navigation_mesh.get_polygon_count(), "paths":paths})
  print("NAV SNAPSHOT enabled=", enabled, " shapes=", shapes.size(), " lights=", lights.size(), " polygons=", raid.region.navigation_mesh.get_polygon_count())
  raid.queue_free()
  await process_frame
  await process_frame
 ART.enabled = true
 assert(snapshots[0].layout == snapshots[1].layout, "layout/RNG changed")
 if snapshots[0].shapes != snapshots[1].shapes:
  for i in mini(snapshots[0].shapes.size(), snapshots[1].shapes.size()):
   if snapshots[0].shapes[i] != snapshots[1].shapes[i]:
    print("COLLISION DIFFERENCE ", snapshots[0].shapes[i], " vs ", snapshots[1].shapes[i])
    break
 assert(snapshots[0].shapes == snapshots[1].shapes, "static collision changed")
 assert(snapshots[0].lights == snapshots[1].lights and snapshots[0].light_count == snapshots[1].light_count, "light count or fixture transforms changed")
 assert(snapshots[0].vertices == snapshots[1].vertices and snapshots[0].polygons == snapshots[1].polygons, "baked navmesh changed")
 assert(snapshots[0].paths == snapshots[1].paths, "navigation paths changed")
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 campaign.save_path = original
 print("TRADE FIRE BASELINE NAV TEST PASSED")
 quit()
