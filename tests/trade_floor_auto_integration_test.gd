extends SceneTree
## Observe normal startup; this test never invokes the art helper.
const ROOMS := {&"shambles":[&"shambles_yard",&"slaughter_hall",&"shambles_killfloor"], &"tanners_row":[&"tannery_yard",&"tanners_drying"], &"keep":[&"keep_hall",&"keep_throne",&"barracks"]}
var failures: Array[String] = []
var completed := 0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 root.get_node("Campaign").save_path = "user://trade_floor_auto_test.json"
 root.get_node("Campaign").new_campaign()
 for district in ROOMS:
  for number in [4243,7319]: await _case(district,number,false)
  await _case(district,4243,true)
 if completed != 9: failures.append("only %d of 9 raids completed" % completed)
 for error in failures: printerr("FAIL ",error)
 if failures.is_empty(): print("TRADE FLOOR AUTO STARTUP PASSED")
 quit(0 if failures.is_empty() else 1)
func _case(district: StringName, number: int, empty: bool) -> void:
 root.get_node("Raid").end()
 seed(number)
 var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = number
 raid.stage = 3
 raid.show_card = false
 raid.event = ""
 var dressing: Node = raid.get_node("DistrictSurfaces")
 if empty:
  dressing.owner = null
  raid.remove_child(dressing)
 root.add_child(raid)
 current_scene = raid
 if empty:
  for frame in 1200:
   _freeze(raid)
   await process_frame
   if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed: break
  # Model a generated route with no eligible rooms without changing the generator or templates.
  for cell: Dictionary in raid.layout.cells:
   if cell.template in ROOMS[district]: cell.template = &"quiet"
  raid.add_child(dressing)
 for frame in 1200:
  _freeze(raid)
  await process_frame
  if raid.has_meta("trade_floor_details_report"): break
 if not raid.has_meta("trade_floor_details_report"):
  failures.append("%s %d empty=%s did not finish" % [district,number,empty])
 else:
  var report: Dictionary = raid.get_meta("trade_floor_details_report")
  if empty:
   if report.status != "no_rooms" or raid.has_node("TradeFloorDetails"): failures.append("%s empty room handling %s" % [district,report])
  else:
   var expected: Array = []
   for cell: Dictionary in raid.layout.cells:
    if cell.template in ROOMS[district]: expected.append(str(cell.template))
   if expected.is_empty() or report.status != "applied" or report.rooms != expected or report.added_draw_batches != 0: failures.append("%s bad report %s" % [district,report])
   if not raid.nav_ready or raid.region.navigation_mesh.get_polygon_count() == 0 or not raid.get_node("DistrictLandmarkArt").finished: failures.append("%s missing nav or landmarks" % district)
   if district == &"shambles" and (not raid.has_node("ShamblesTradeArt") or not raid.get_node("ShamblesTradeArt").get_meta("complete",false)): failures.append("Shambles trade not ready")
   if district == &"tanners_row" and raid.get_meta("floor_correction_report",{}).get("status","") != "applied": failures.append("Tanners floor correction not ready")
   var art := raid.get_node_or_null("TradeFloorDetails")
   if art == null or art._copies.is_empty(): failures.append("%s missing materials" % district)
   else:
    for pair: Array in art._copies:
     if pair[0] == pair[1] or pair[0].shader == pair[1].shader: failures.append("%s source material not private" % district)
     if pair[1].get_shader_parameter("floor_detail_room_count") != expected.size(): failures.append("%s wrong room count" % district)
     if pair[0].get_shader_parameter("district_wear_kind") != pair[1].get_shader_parameter("district_wear_kind"): failures.append("%s lost district finish" % district)
     var previous = pair[0].get_shader_parameter("rain")
     pair[0].set_shader_parameter("rain",0.41)
     art._process(0.0)
     if not is_equal_approx(pair[1].get_shader_parameter("rain"),0.41): failures.append("%s rain did not follow" % district)
     pair[0].set_shader_parameter("rain",previous)
     art._process(0.0)
  print("TRADE FLOOR AUTO ",district," ",number," empty=",empty," ",report)
 completed += 1
 raid.queue_free()
 await process_frame
 await process_frame
func _freeze(raid: Node3D) -> void:
 if raid.player: raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
