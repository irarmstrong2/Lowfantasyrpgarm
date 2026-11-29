extends SceneTree
## Verify the actual DistrictSurfaces hook, not a direct call to the water helper.
const ART := preload("res://scripts/fx/harbour_water_art.gd")
class WaitingRaid extends Node3D:
 var district := &"quays"
 var nav_ready := false
const OTHER_DISTRICTS := [&"tanners_row", &"shambles", &"weavers_steps", &"candle_lane", &"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep"]
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 var previous: String = campaign.save_path
 campaign.save_path = "user://harbour_water_auto_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 for district in [&"quays", &"saltmarket"]:
  await _harbour(district)
  await _live_startup(district)
 for district in OTHER_DISTRICTS:
  var raid := _new_raid(district)
  root.add_child(raid)
  current_scene = raid
  for frame in 1200:
   _freeze(raid)
   await process_frame
   if raid.nav_ready and frame > 5: break
  assert(raid.nav_ready, "Nav bake failed: %s" % district)
  for frame in 3: await process_frame
  assert(not raid.has_node("HarbourWaterArt"), "Water art leaked into %s" % district)
  raid.queue_free()
  for frame in 2: await process_frame
 # Test actual scene teardown, plus a controlled pending nav wait.
 var early := _new_raid(&"quays")
 root.add_child(early)
 var weak: WeakRef = weakref(early)
 early.queue_free()
 for frame in 4: await process_frame
 assert(weak.get_ref() == null, "Early raid did not clean up")
 var pending := WaitingRaid.new()
 root.add_child(pending)
 var pending_surfaces := Node.new()
 pending_surfaces.set_script(load("res://scripts/fx/district_surfaces.gd"))
 pending.add_child(pending_surfaces)
 for frame in 2: await process_frame
 assert(not pending.has_node("HarbourWaterArt"))
 var pending_ref: WeakRef = weakref(pending)
 pending.queue_free()
 for frame in 3: await process_frame
 assert(pending_ref.get_ref() == null, "Pending nav-wait raid did not clean up")
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 campaign.save_path = previous
 print("HARBOUR WATER AUTO INTEGRATION TEST PASSED")
 quit()

func _new_raid(district: StringName) -> Node3D:
 root.get_node("Raid").end()
 var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = 4243
 raid.stage = 3
 raid.event = ""
 raid.show_card = false
 return raid

func _live_startup(district: StringName) -> void:
 var raid := _new_raid(district)
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze(raid)
  await process_frame
  if raid.nav_ready and raid.has_node("HarbourWaterArt"): break
 var art: Node = raid.get_node_or_null("HarbourWaterArt")
 assert(raid.nav_ready and art != null and art.get_meta("complete", false))
 assert(not art._records.is_empty())
 for record: Dictionary in art._records:
  var water: MultiMeshInstance3D = record.batch.get_ref()
  assert(is_instance_valid(water) and water.material_override == record.applied)
 var art_ref: WeakRef = weakref(art)
 raid.queue_free()
 for frame in 3: await process_frame
 assert(art_ref.get_ref() == null, "Live startup helper survived teardown")
 print("HARBOUR LIVE STARTUP ", district)

func _harbour(district: StringName) -> void:
 var raid := _new_raid(district)
 var surfaces: Node = raid.get_node("DistrictSurfaces")
 raid.remove_child(surfaces)
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze(raid)
  await process_frame
  if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished: break
 assert(raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished)
 var before := _snapshot(raid)
 var originals := []
 for section: Node3D in raid.sections:
  var water := section.get_node_or_null("Water") as MultiMeshInstance3D
  if water: originals.append([water, water.multimesh, water.multimesh.mesh, water.multimesh.mesh.material, water.material_override, water.multimesh.buffer.duplicate()])
 for child: Node in raid.get_node("Backdrop").get_children():
  if child is MultiMeshInstance3D and child.multimesh != null and child.multimesh.mesh is PlaneMesh:
   originals.append([child, child.multimesh, child.multimesh.mesh, child.multimesh.mesh.material, child.material_override, child.multimesh.buffer.duplicate()])
 assert(originals.size() > 1)
 raid.add_child(surfaces)
 for frame in 300:
  _freeze(raid)
  await process_frame
  if raid.has_node("HarbourWaterArt"): break
 var art: Node = raid.get_node_or_null("HarbourWaterArt")
 assert(art != null and art.get_meta("complete", false), "Automatic hook missing: %s" % district)
 assert(art._records.size() == originals.size())
 assert(ART.dress(raid) == art)
 for entry: Array in originals:
  var water: MultiMeshInstance3D = entry[0]
  assert(water.material_override is ShaderMaterial and water.material_override.shader == ART.SHADER)
  assert(water.multimesh == entry[1] and water.multimesh.mesh == entry[2] and water.multimesh.mesh.material == entry[3] and water.multimesh.buffer == entry[5])
 assert(_snapshot(raid) == before, "Automatic water pass changed physics or navigation: %s" % district)
 art.free()
 for entry: Array in originals: assert(entry[0].material_override == entry[4])
 var again: Node = ART.dress(raid)
 assert(again != null)
 var weak: WeakRef = weakref(again)
 raid.queue_free()
 for frame in 2: await process_frame
 assert(weak.get_ref() == null, "Water helper survived raid teardown")
 print("HARBOUR AUTO CHECK ", district, " water_batches=", originals.size())

func _snapshot(raid: Node3D) -> Array:
 var nav: NavigationMesh = raid.region.navigation_mesh
 var result: Array = [raid.layout.duplicate(true), nav, nav.vertices, get_nodes_in_group("nav_source").duplicate()]
 for i in nav.get_polygon_count(): result.append(nav.get_polygon(i))
 for shape: CollisionShape3D in raid.find_children("*", "CollisionShape3D", true, false): result.append([shape, shape.shape, shape.transform, shape.disabled])
 for area: Area3D in raid.find_children("*", "Area3D", true, false): result.append([area, area.transform, area.monitoring, area.monitorable])
 return result
func _freeze(raid: Node3D) -> void:
 if raid.player: raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
