extends SceneTree
## Reproduce campaign-log seeds and real startup, without touching the user's profile.
var failures: Array[String] = []
var completed := 0
func _initialize() -> void:
 if "--probe" in OS.get_cmdline_user_args(): _probe.call_deferred()
 else: _run.call_deferred()
func _probe() -> void:
 var multi := MultiMesh.new()
 multi.transform_format = MultiMesh.TRANSFORM_3D
 multi.mesh = BoxMesh.new()
 multi.instance_count = 1
 var expected := Transform3D(Basis.from_scale(Vector3.ONE * 0.75), Vector3(13.5, 0, -130.5))
 multi.set_instance_transform(0, expected)
 var observed := multi.get_instance_transform(0)
 var dummy := DisplayServer.get_name() == "headless"
 print("MULTIMESH PROBE display=",DisplayServer.get_name()," expected=",expected," observed=",observed," matches=",observed.is_equal_approx(expected))
 # A future dummy renderer may implement readback; report either result without asserting the bug.
 var ok := dummy or observed.is_equal_approx(expected)
 quit(0 if ok else 1)
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://floor_warning_repro.json"
 campaign.new_campaign()
 campaign.add_crew("nell")
 print("DISPLAY=",DisplayServer.get_name()," VIDEO=",RenderingServer.get_video_adapter_name())
 for number in [777,778,779]: await _case(&"tanners_row",number,3,true,number == 778)
 await _case(&"shambles",808,3,false,false)
 for district in [&"tanners_row",&"shambles",&"keep"]:
  for hold in [2,1,0]: await _case(district,4243+hold,hold,true,false)
 if completed != 13: failures.append("completed %d of 13" % completed)
 for f in failures: printerr("FAIL: ",f)
 if failures.is_empty(): print("FLOOR WARNING REPRO PASSED")
 quit(0 if failures.is_empty() else 1)
func _case(district: StringName, number: int, hold: int, active: bool, card: bool) -> void:
 var campaign: Node = root.get_node("Campaign")
 var state: Node = root.get_node("Raid")
 var story: Node = root.get_node("Story")
 state.end()
 story.reset()
 campaign.hold[district] = hold
 var crew := "nell" if district == &"tanners_row" and number == 779 else "brenner"
 if crew == "nell": story.start_quest(&"smiths_price")
 if active: state.begin(district,crew,number)
 seed(number)
 var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = number
 raid.show_card = card
 raid.event = ""
 root.add_child(raid)
 current_scene = raid
 for frame in 1800:
  if raid.player: raid.player.set_physics_process(false)
  for enemy in raid.get_node("Enemies").get_children():
   enemy.set_physics_process(false)
   if enemy.get("bt_player") != null: enemy.bt_player.active = false
  await process_frame
  if raid.has_meta("trade_floor_details_report") and raid.nav_ready and not paused: break
 if not raid.nav_ready or raid.region.navigation_mesh.get_polygon_count() == 0: failures.append("%s %d no nav" % [district,number])
 if not raid.has_meta("trade_floor_details_report"): failures.append("%s %d no detail report" % [district,number])
 else:
  var details: Dictionary = raid.get_meta("trade_floor_details_report")
  var rooms := []
  var floor_rooms := []
  var detail_rules: Dictionary = load("res://scripts/fx/trade_floor_details_art.gd").ROOMS[district]
  for cell: Dictionary in raid.layout.cells:
   if detail_rules.has(cell.template): rooms.append(cell.template)
   if district == &"tanners_row" and cell.template == &"tanners_drying": floor_rooms.append(cell.template)
  var expected := "no_rooms" if rooms.is_empty() else "applied"
  if details.status != expected: failures.append("%s seed %d hold %d expected %s got %s" % [district,number,hold,expected,details])
  if district == &"tanners_row":
   var floor: Dictionary = raid.get_meta("floor_correction_report",{})
   if not floor_rooms.is_empty() and floor.get("status","") != "applied": failures.append("Tanners seed %d correction %s" % [number,floor])
  print("CASE district=",district," seed=",number," hold=",hold," active=",active," crew=",crew," card=",card," rooms=",rooms," floor=",raid.get_meta("floor_correction_report",{})," details=",details," nav=",raid.region.navigation_mesh.get_polygon_count())
 completed += 1
 paused = false
 state.end()
 raid.queue_free()
 await process_frame
 await process_frame
