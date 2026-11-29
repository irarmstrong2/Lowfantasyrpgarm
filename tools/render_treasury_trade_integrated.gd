extends SceneTree
const DISTRICT := &"treasury"
var raid: Node3D
var out := ""
var records: Array = []
func _initialize() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
 _run.call_deferred()
func _run() -> void:
 assert(not out.is_empty() and not DirAccess.dir_exists_absolute(out))
 assert(DirAccess.make_dir_recursive_absolute(out) == OK)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://treasury_auto_trade_render_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for number in [4243,7319]: await _capture(number)
 var file := FileAccess.open(out.path_join("evidence.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(records,"\t"))
 file.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("CAPTURED ", records.size(), " paired views")
 quit()
func _capture(number: int) -> void:
 root.get_node("Raid").end()
 seed(number)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = DISTRICT
 raid.raid_seed = number
 raid.stage = 3
 raid.event = ""
 raid.show_card = false
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and raid.has_node("TreasuryTradeArt") and raid.get_node("TreasuryTradeArt").get_meta("complete",false): break
 assert(raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished)
 var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = source.fov
 camera.keep_aspect = source.keep_aspect
 camera.global_basis = source.global_basis
 camera.current = true
 for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
 for label in root.find_children("*", "Label3D", true, false): label.visible = false
 var art: Node3D = raid.get_node("TreasuryTradeArt")
 art.visible = false
 var landmarks: Node = raid.get_node("DistrictLandmarkArt")
 var targets: Array = []
 for placement: Dictionary in landmarks.placements:
  if not placement.main: targets.append(placement)
 for placement: Dictionary in targets:
  raid.player.global_position = placement.at + Vector3(0,.1,2)
  raid.player.reset_physics_interpolation()
  camera.global_position = raid.player.global_position + raid.get_node("PlayerRig/PlayerCam").follow_offset
  for i in 5:
   _freeze()
   await process_frame
  await RenderingServer.frame_post_draw
  var base := "%d_%d_%d" % [number,placement.cell.x,placement.cell.y]
  assert(root.get_texture().get_image().save_png(out.path_join(base+"_before.png")) == OK)
  records.append({"seed":number,"cell":str(placement.cell),"at":str(placement.at),"base":base,"fov":camera.fov,"camera":str(camera.global_transform),"player":str(raid.player.global_position)})
 art.visible = true
 for placement: Dictionary in targets:
  raid.player.global_position = placement.at + Vector3(0,.1,2)
  raid.player.reset_physics_interpolation()
  camera.global_position = raid.player.global_position + raid.get_node("PlayerRig/PlayerCam").follow_offset
  for i in 5:
   _freeze()
   await process_frame
  await RenderingServer.frame_post_draw
  var base := "%d_%d_%d" % [number,placement.cell.x,placement.cell.y]
  assert(root.get_texture().get_image().save_png(out.path_join(base+"_after.png")) == OK)
 raid.queue_free()
 await process_frame
 await process_frame
func _freeze() -> void:
 if not is_instance_valid(raid) or raid.player == null: return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)
