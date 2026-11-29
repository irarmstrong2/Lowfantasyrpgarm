extends SceneTree
const ART := preload("res://scripts/fx/saltmarket_map_art.gd")
func _initialize() -> void:
 _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 var original: String = campaign.save_path
 campaign.save_path = "user://saltmarket_art_nav_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 for scenario in ["stage1", "stage2", "stage3", "pens"]:
  var stage := 1 if scenario == "pens" else int(scenario.right(1))
  var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
  raid.district = &"saltmarket"
  raid.raid_seed = 4242
  raid.stage = stage
  if scenario == "pens": raid.objective = &"pens"
  raid.show_card = false
  var dressing: Node = raid.get_node("DistrictSurfaces")
  dressing.owner = null
  raid.remove_child(dressing)
  root.add_child(raid)
  for frame in 900:
   await process_frame
   if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished: break
  assert(raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished)
  var map: RID = raid.region.get_navigation_map()
  for frame in 120:
   if NavigationServer3D.map_get_iteration_id(map) > 0: break
   await physics_frame
  var poly: int = raid.region.navigation_mesh.get_polygon_count()
  assert(poly > 0)
  var collision_count := raid.find_children("*", "CollisionShape3D", true, false).size()
  var bodies := raid.find_children("*", "CollisionObject3D", true, false).size()
  var paths := []
  var from := NavigationServer3D.map_get_closest_point(map, raid.player.global_position)
  for section: Node3D in raid.sections:
   var to := NavigationServer3D.map_get_closest_point(map, section.global_position)
   paths.append(NavigationServer3D.map_get_path(map, from, to, true))
  var water_before := []
  for section: Node3D in raid.sections:
   var water := section.get_node_or_null("Water") as MultiMeshInstance3D
   if water != null: water_before.append([water, water.multimesh, water.transform, water.multimesh.instance_count])
  assert(not water_before.is_empty())
  var targets: Array[Vector3] = []
  if scenario == "stage1":
   for depot: Node3D in raid.depots: targets.append(depot.global_position)
  elif scenario == "stage2" and raid.rebel_job != null:
   for entry: Dictionary in raid.rebel_job.condemned: targets.append(entry.cut.global_position)
  elif scenario == "pens" and raid.pens_job != null:
   for pen: Node3D in raid.pens_job.pens: targets.append(pen.lock_position())
  var target_paths := []
  for target: Vector3 in targets:
   var end := NavigationServer3D.map_get_closest_point(map, target)
   target_paths.append([end, NavigationServer3D.map_get_path(map, from, end, true)])
  var depots: Array = raid.depots.duplicate()
  var jobs: Array = raid.find_children("*", "", true, false).filter(func(n): return n.is_in_group("nav_source"))
  # Take the baseline before enabling the actual shared hook.
  raid.add_child(dressing)
  for frame in 300:
   if raid.get_meta("saltmarket_art_ready", false): break
   await process_frame
  assert(raid.get_meta("saltmarket_art_ready", false))
  for section: Node3D in raid.sections:
   assert(section.has_node("SaltmarketMapArt"))
  for record: Array in water_before:
   assert(is_instance_valid(record[0]) and record[0].multimesh == record[1] and record[0].transform == record[2] and record[0].multimesh.instance_count == record[3] and record[0].visible)
  var fixture_names := ["SaltPermitStall", "SaltBalance", "CoopersHoops", "SaltCaskMark", "BurnedTimbers", "GallowsNotice", "SaltGateCrust", "QuayBollardCap"]
  var landmarks: Node = raid.get_node("DistrictLandmarkArt")
  for record: Dictionary in landmarks.placements:
   for section: Node3D in raid.sections:
    var art := section.get_node("SaltmarketMapArt") as Node3D
    for child: Node3D in art.get_children():
     if child.name in fixture_names:
      assert(not (section.position + child.position).is_equal_approx(record.at), "Details cannot float over a landmark replacement")
  assert(raid.region.navigation_mesh.get_polygon_count() == poly)
  assert(raid.find_children("*", "CollisionShape3D", true, false).size() == collision_count)
  assert(raid.find_children("*", "CollisionObject3D", true, false).size() == bodies)
  assert(raid.depots == depots)
  assert(raid.find_children("*", "", true, false).filter(func(n): return n.is_in_group("nav_source")) == jobs)
  for i in raid.sections.size():
   var to := NavigationServer3D.map_get_closest_point(map, raid.sections[i].global_position)
   assert(NavigationServer3D.map_get_path(map, from, to, true) == paths[i])
  for i in targets.size():
   var end := NavigationServer3D.map_get_closest_point(map, targets[i])
   assert(end.is_equal_approx(target_paths[i][0]))
   assert(NavigationServer3D.map_get_path(map, from, end, true) == target_paths[i][1])
  if scenario == "stage1":
   assert(raid.depots.size() == 3 and raid.warehouse_fire != null)
   assert(raid.depots.all(func(depot): return depot.can_interact()))
   raid.depots[0].interact(raid.player)
   assert(raid.warehouse_fire.started and raid.depots[0].lit)
  elif scenario == "stage2":
   assert(raid.rebel_job != null and raid.rebel_job.condemned.size() == 3)
   var objective: Node3D = raid.sections.filter(func(section): return section.kind == "objective")[0]
   objective._on_body_entered(raid.player)
   await process_frame
   assert(raid.rebel_job.started)
   for entry: Dictionary in raid.rebel_job.condemned:
    assert(entry.cut.can_interact())
    entry.cut.interact(raid.player)
   assert(raid.rebel_job.saved().size() == 3)
  elif scenario == "stage3":
   assert(raid.exit != null)
   var objective: Node3D = raid.sections.filter(func(section): return section.kind == "objective")[0]
   objective._on_body_entered(raid.player)
   for enemy: Node3D in objective.enemies.duplicate():
    if is_instance_valid(enemy) and enemy.is_alive():
     enemy.health = 0.0
     enemy._die()
   for frame in 2: await process_frame
   assert(raid.objective_done())
  else:
   assert(raid.pens_job != null and raid.pens_job.pens.size() == 3)
   for pen: Node3D in raid.pens_job.pens:
    assert(pen._lock.can_interact())
    pen._lock.interact(raid.player)
   assert(raid.pens_job.holding and raid.pens_job.pens.all(func(pen): return pen.open))
  print("%s: %d nav polygons; %d collision shapes unchanged; job interaction passed" % [scenario, poly, collision_count])
  raid.queue_free()
  for frame in 3: await process_frame
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 campaign.save_path = original
 print("SALTMARKET ART NAV TEST PASSED")
 quit()
