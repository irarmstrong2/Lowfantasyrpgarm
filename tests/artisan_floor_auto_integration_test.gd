extends SceneTree
## Exercise the real startup hook; never call the floor helper from this test.
const GRIM := preload("res://scripts/fx/grim_surfaces.gd")
const ROOMS := {&"weavers_steps":[&"dye_works",&"weavers_stairs"], &"candle_lane":[&"candle_works",&"chapel_lane"]}
var failures: Array[String] = []
var prior: Array = []
var appearances := 0
var active_raid: Node3D
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://artisan_auto_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 for district: StringName in ROOMS:
  for number in [4243,7319,4242]: await _case(district,number,false)
  await _case(district,4243,true)
 await _control()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for error in failures: printerr("FAIL: ",error)
 if failures.is_empty(): print("ARTISAN AUTO STARTUP PASSED: dry/rain, empty rooms, control, retained geometry and weather updates")
 quit(0 if failures.is_empty() else 1)
func _case(district: StringName, number: int, empty: bool) -> void:
 root.get_node("Raid").end()
 seed(number)
 prior = []
 appearances = 0
 active_raid = load("res://scenes/raid/raid.tscn").instantiate()
 var raid := active_raid
 raid.district = district
 raid.raid_seed = number
 raid.stage = 3
 raid.show_card = false
 raid.event = ""
 var dressing := raid.get_node("DistrictSurfaces")
 if empty:
  dressing.owner = null
  raid.remove_child(dressing)
 raid.child_entered_tree.connect(_on_child)
 root.add_child(raid)
 current_scene = raid
 if empty:
  for frame in 1200:
   _freeze(raid)
   await process_frame
   if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed: break
  for cell: Dictionary in raid.layout.cells:
   if cell.template in ROOMS[district]: cell.template = &"quiet"
  raid.add_child(dressing)
 for frame in 1200:
  _freeze(raid)
  await process_frame
  if raid.has_meta("artisan_floor_variety_report"): break
 var label := "%s %d empty=%s" % [district,number,empty]
 if not raid.has_meta("artisan_floor_variety_report"): failures.append(label+" missing completion report")
 else:
  var report: Dictionary = raid.get_meta("artisan_floor_variety_report")
  if empty:
   if report.status != "no_rooms" or raid.has_node("ArtisanFloorVariety"): failures.append(label+" did not skip cleanly: "+str(report))
  else:
   var expected := []
   for cell: Dictionary in raid.layout.cells:
    if cell.template in ROOMS[district]: expected.append(str(cell.template))
   if expected.is_empty() or report.status != "applied" or report.rooms != expected or report.tiles != expected.size()*64: failures.append(label+" incorrect report: "+str(report))
   if appearances != 1 or prior.is_empty(): failures.append(label+" helper not created exactly once")
   if not raid.nav_ready or not raid.get_node("DistrictLandmarkArt").finished: failures.append(label+" ran before prerequisites")
   if district == &"weavers_steps" and "weavers_stairs" in expected and raid.get_meta("floor_correction_report",{}).get("status","") != "applied": failures.append(label+" stair correction did not finish first")
   var art := raid.get_node_or_null("ArtisanFloorVariety")
   if art == null: failures.append(label+" missing art root")
   else:
    if art._copies.is_empty(): failures.append(label+" no private materials")
    var wet: bool = number % 3 == 0
    if raid.get_node("NightEnvironment/Weather").raining != wet: failures.append(label+" incorrect startup weather")
    for pair: Array in art._copies:
     if not is_equal_approx(pair[1].get_shader_parameter("rain"), 1.0 if wet else 0.0): failures.append(label+" initial rain not inherited")
     if pair[0] == pair[1] or pair[0].shader == pair[1].shader: failures.append(label+" source not private")
     if pair[1].get_shader_parameter("artisan_floor_count") != expected.size(): failures.append(label+" wrong room count")
     if pair[0].get_shader_parameter("district_wear_kind") != pair[1].get_shader_parameter("district_wear_kind"): failures.append(label+" lost existing finish")
    for amount in [0.0,1.0,0.0]:
     GRIM.set_rain(amount)
     for frame in 3: await process_frame
     for pair: Array in art._copies:
      if not is_equal_approx(pair[0].get_shader_parameter("rain"),amount) or not is_equal_approx(pair[1].get_shader_parameter("rain"),amount): failures.append(label+" did not follow rain "+str(amount))
    if appearances != 1 or raid.get_children().filter(func(n: Node) -> bool: return n.name == "ArtisanFloorVariety").size() != 1: failures.append(label+" duplicate helper")
    if not prior.is_empty() and prior != _snapshot(raid): failures.append(label+" changed layout, geometry, interaction or navigation")
  print("ARTISAN AUTO ",label," ",report)
 raid.queue_free()
 active_raid = null
 await process_frame
 await process_frame
func _control() -> void:
 root.get_node("Raid").end()
 var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = &"bourse"
 raid.raid_seed = 4243
 raid.stage = 3
 raid.show_card = false
 raid.event = ""
 root.add_child(raid)
 for frame in 1200:
  _freeze(raid)
  await process_frame
  if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and frame > 20: break
 for frame in 8: await process_frame
 if raid.has_node("ArtisanFloorVariety") or raid.has_meta("artisan_floor_variety_report"): failures.append("untargeted Bourse received artisan art")
 raid.queue_free()
 await process_frame
 await process_frame
func _on_child(child: Node) -> void:
 if child.name == "ArtisanFloorVariety":
  appearances += 1
  prior = _snapshot(active_raid)
func _snapshot(raid: Node3D) -> Array:
 var nav: NavigationMesh = raid.region.navigation_mesh
 var result: Array = [raid.layout.duplicate(true),nav,nav.vertices,get_nodes_in_group("nav_source").duplicate()]
 for i in nav.get_polygon_count(): result.append(nav.get_polygon(i))
 for node: CollisionShape3D in raid.find_children("*","CollisionShape3D",true,false): result.append([node,node.shape,node.transform,node.disabled])
 for node: Area3D in raid.find_children("*","Area3D",true,false): result.append([node,node.transform,node.monitoring,node.monitorable])
 for batch: MultiMeshInstance3D in raid.find_children("*","MultiMeshInstance3D",true,false): result.append([batch,batch.multimesh,batch.multimesh.buffer if batch.multimesh else null])
 for node in get_nodes_in_group("interactable"):
  if raid.is_ancestor_of(node): result.append([node,node.transform,node.get("prompt"),node.get("spent"),node.can_interact()])
 return result
func _freeze(raid: Node3D) -> void:
 if raid.player: raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
