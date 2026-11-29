extends SceneTree
const ART := preload("res://scripts/fx/trade_floor_details_art.gd")
const CASES := {&"shambles":[&"shambles_yard",&"slaughter_hall",&"shambles_killfloor"], &"tanners_row":[&"tannery_yard",&"tanners_drying"], &"keep":[&"keep_hall",&"keep_throne",&"barracks"]}
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 root.get_node("Campaign").save_path = "user://trade_floor_details_test.json"
 root.get_node("Campaign").new_campaign()
 for district in CASES:
  for number in [4243,7319]: await _case(district,number)
 for error in failures: printerr("FAIL ",error)
 if failures.is_empty(): print("TRADE FLOOR DETAILS TEST PASSED")
 quit(0 if failures.is_empty() else 1)
func _case(district: StringName, number: int) -> void:
 root.get_node("Raid").end()
 seed(number)
 var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = number
 raid.stage = 3
 raid.show_card = false
 raid.event = ""
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  if raid.player: raid.player.set_physics_process(false)
  for enemy in raid.get_node("Enemies").get_children():
   enemy.set_physics_process(false)
   if enemy.get("bt_player") != null: enemy.bt_player.active = false
  await process_frame
  if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed and frame > 10: break
 for i in 10: await process_frame
 var before := _snapshot(raid)
 var count := 0
 for cell: Dictionary in raid.layout.cells:
  if cell.template in CASES[district]: count += 1
 var report: Dictionary = ART.dress(raid)
 print("TRADE FLOOR CASE ", district, " ", number, " ", report)
 if count == 0:
  if report.status != "no_rooms": failures.append("unexpected target")
 else:
  if report.status != "applied" or report.rooms.size() != count or report.added_draw_batches != 0: failures.append("bad report %s %d %s" % [district,number,report])
  else:
   if ART.dress(raid) != report: failures.append("not idempotent")
   var art: Node = raid.get_node("TradeFloorDetails")
   if not art.find_children("*","CollisionObject3D",true,false).is_empty(): failures.append("new collider")
   for pair: Array in art._copies:
    if pair[0] == pair[1] or pair[0].shader == pair[1].shader: failures.append("source material mutated")
    if pair[1].get_shader_parameter("floor_detail_room_count") != count: failures.append("wrong coverage")
    if pair[1].get_shader_parameter("district_wear_kind") != pair[0].get_shader_parameter("district_wear_kind"): failures.append("lost district treatment")
    var old = pair[0].get_shader_parameter("rain")
    pair[0].set_shader_parameter("rain",0.37)
    art._process(0.0)
    if not is_equal_approx(pair[1].get_shader_parameter("rain"),0.37): failures.append("rain did not synchronize")
    pair[0].set_shader_parameter("rain",old)
    art._process(0.0)
 if before != _snapshot(raid): failures.append("changed layout, navigation, collision or geometry %s %d" % [district,number])
 raid.queue_free()
 await process_frame
 await process_frame
func _snapshot(raid: Node3D) -> Array:
 var nav: NavigationMesh = raid.region.navigation_mesh
 var result: Array = [raid.layout.duplicate(true),nav,nav.vertices,get_nodes_in_group("nav_source").duplicate()]
 for i in nav.get_polygon_count(): result.append(nav.get_polygon(i))
 for node: CollisionShape3D in raid.find_children("*","CollisionShape3D",true,false): result.append([node,node.shape,node.global_transform,node.disabled])
 for node: Area3D in raid.find_children("*","Area3D",true,false): result.append([node,node.global_transform,node.monitoring,node.monitorable])
 for node: MultiMeshInstance3D in raid.find_children("*","MultiMeshInstance3D",true,false): result.append([node,node.multimesh,node.multimesh.mesh,node.multimesh.buffer,node.visible,node.layers,node.cast_shadow])
 return result
