extends SceneTree
const ART := preload("res://scripts/fx/trade_floor_details_art.gd")
const CASES := {&"shambles":[&"shambles_yard",&"slaughter_hall",&"shambles_killfloor"], &"tanners_row":[&"tannery_yard",&"tanners_drying"], &"keep":[&"keep_hall",&"keep_throne",&"barracks"]}
var out := ""
var raid: Node3D
var records: Array = []
func _initialize() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
 _run.call_deferred()
func _run() -> void:
 assert(not out.is_empty() and not DirAccess.dir_exists_absolute(out))
 assert(DirAccess.make_dir_recursive_absolute(out) == OK)
 root.get_node("Campaign").save_path = "user://trade_floor_details_capture.json"
 root.get_node("Campaign").new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in CASES:
  for number in [4243,7319]: await _case(district,number)
 var file := FileAccess.open(out.path_join("evidence.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(records,"\t"))
 print("TRADE FLOOR CAPTURE COMPLETE ", records.size())
 quit()
func _case(district: StringName, number: int) -> void:
 root.get_node("Raid").end()
 seed(number)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = number
 raid.stage = 3
 raid.event = ""
 raid.show_card = false
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 10: break
 assert(raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished)
 for i in 10: await process_frame
 var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = source.fov
 camera.keep_aspect = source.keep_aspect
 camera.global_basis = source.global_basis
 camera.current = true
 for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
 for label in root.find_children("*","Label3D",true,false): label.visible = false
 await _rooms(district,number,camera,"before",{})
 var report: Dictionary = await ART.dress(raid)
 assert(report.status == "applied" or report.status == "no_rooms",str(report))
 await _rooms(district,number,camera,"after",report)
 print("CAPTURE ",district," ",number," ",report)
 raid.queue_free()
 await process_frame
 await process_frame
func _rooms(district: StringName, number: int, camera: Camera3D, phase: String, report: Dictionary) -> void:
 for cell: Dictionary in raid.layout.cells:
  if cell.template not in CASES[district]: continue
  var target: Vector3 = RaidGenerator.cell_center(cell.pos)
  raid.player.global_position = target + Vector3(0,0.1,2)
  raid.player.reset_physics_interpolation()
  camera.global_position = raid.player.global_position + raid.get_node("PlayerRig/PlayerCam").follow_offset
  for i in 5:
   _freeze()
   await process_frame
  await RenderingServer.frame_post_draw
  var filename := "%s-%d-%s-%d_%d-%s.png" % [district,number,cell.template,cell.pos.x,cell.pos.y,phase]
  assert(root.get_texture().get_image().save_png(out.path_join(filename)) == OK)
  records.append({"district":district,"seed":number,"template":cell.template,"cell":[cell.pos.x,cell.pos.y],"phase":phase,"file":filename,"fov":camera.fov,"camera_position":str(camera.global_position),"camera_basis":str(camera.global_basis),"report":report})
func _freeze() -> void:
 if not is_instance_valid(raid) or raid.player == null: return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)
