extends SceneTree
## Matched generated raids with original and revised template rows; never uses the player's save.
const ROOMS := {&"bourse": &"bourse_floor", &"treasury": &"treasury_vault", &"keep": &"keep_hall"}
var out := "C:/Users/irarm/Documents/Corvasse-review/14c-cover"
var raid: Node3D
var results := []
var version := "after"
func _initialize() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg == "--before": version = "before"
 _run.call_deferred()
func _run() -> void:
 assert(DirAccess.make_dir_recursive_absolute(out) == OK)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://cover_review_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in ROOMS:
  await _capture(district, version)
 var file := FileAccess.open(out.path_join("evidence-%s.json" % version), FileAccess.WRITE)
 file.store_string(JSON.stringify(results, "\t"))
 file.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("COVER REVIEW PASSED ", results)
 quit()
func _capture(district: StringName, version: String) -> void:
 root.get_node("Raid").end()
 var chosen_seed := 4243
 while not RaidGenerator.generate(chosen_seed, district).cells.any(func(c: Dictionary) -> bool: return c.template == ROOMS[district]):
  chosen_seed += 1
  assert(chosen_seed < 4343)
 seed(chosen_seed)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = chosen_seed
 raid.stage = 3
 raid.event = ""
 raid.show_card = false
 root.add_child(raid)
 current_scene = raid
 for frame in 900:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 3: break
 assert(raid.nav_ready and raid.region.navigation_mesh.get_polygon_count() > 0)
 var selected: Dictionary = {}
 for cell: Dictionary in raid.layout.cells:
  if cell.template == ROOMS[district]:
   selected = cell
   break
 assert(not selected.is_empty())
 if district == &"bourse" and version == "after":
  var art: Node3D = raid.get_node("DistrictLandmarkArt")
  var details := art.find_children("BourseCountingDetails*", "Node3D", true, false)
  var surviving := 0
  for candidate: Dictionary in art._candidates(raid):
   if candidate.cell != selected.pos or candidate.mark != "T": continue
   var exists: bool = not art._replacement_plan(raid, candidate).is_empty()
   var attached := details.filter(func(d): return d.global_position.is_equal_approx(candidate.at)).size()
   assert(attached == (1 if exists else 0), "Counting details must follow surviving tables only")
   if exists: surviving += 1
  assert(surviving > 0)
 var target: Vector3 = RaidGenerator.cell_center(selected.pos) + Vector3(-3, 0, -1.5)
 raid.player.global_position = target + Vector3(0, 0.1, 3)
 raid.player.reset_physics_interpolation()
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = 32
 camera.global_position = target + Vector3(12, 12, 12)
 camera.look_at(target)
 camera.current = true
 for frame in 20:
  _freeze()
  await process_frame
 var map: RID = raid.region.get_navigation_map()
 var start := NavigationServer3D.map_get_closest_point(map, raid.player.global_position)
 var checked := 0
 for section in raid.sections:
  for point in section.spawns:
   var near := NavigationServer3D.map_get_closest_point(map, point)
   var path := NavigationServer3D.map_get_path(map, start, near, true)
   assert(near.distance_to(point) < 1.5 and not path.is_empty() and path[-1].distance_to(near) < 0.5, "Spawn inaccessible %s %s" % [district, point])
   checked += 1
 assert(checked > 0)
 var access_checked := 0
 var targets: Array = raid.depots.duplicate()
 if raid.exit != null: targets.append(raid.exit)
 for node in raid.find_children("*", "Node3D", true, false):
  if node.get_script() != null and node.get_script().resource_path == "res://scripts/raid/strongbox.gd": targets.append(node)
 for item: Node3D in targets:
  var near := NavigationServer3D.map_get_closest_point(map, item.global_position)
  var path := NavigationServer3D.map_get_path(map, start, near, true)
  assert(near.distance_to(item.global_position) < 2.5 and not path.is_empty() and path[-1].distance_to(near) < 0.5, "Objective or coffer inaccessible %s" % item.global_position)
  access_checked += 1
 assert(access_checked > 0)
 raid.process_mode = Node.PROCESS_MODE_DISABLED
 for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
 for control in root.find_children("*", "Control", true, false): control.visible = false
 for label in root.find_children("*", "Label3D", true, false): label.visible = false
 for frame in 6: await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(out.path_join("%s-%s.png" % [district, version])) == OK)
 results.append({"district": district, "version": version, "seed": chosen_seed, "cell": str(selected.pos), "target": str(target), "reachable_spawns": checked, "nav_polygons": raid.region.navigation_mesh.get_polygon_count(), "reachable_objectives_and_chests": access_checked})
 raid.queue_free()
 await process_frame
 await process_frame
func _freeze() -> void:
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)

