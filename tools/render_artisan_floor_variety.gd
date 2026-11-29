extends SceneTree
## Matched actual raids; manually applies only the optional floor helper between shots.
const ART := preload("res://scripts/fx/artisan_floor_variety.gd")
var out := ""
var raid: Node3D
var records: Array = []
func _initialize() -> void:
 RenderingServer.viewport_set_update_mode(root.get_viewport_rid(),RenderingServer.VIEWPORT_UPDATE_ALWAYS)
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
 _run.call_deferred()
func _run() -> void:
 assert(not out.is_empty() and not DirAccess.dir_exists_absolute(out))
 assert(DirAccess.make_dir_recursive_absolute(out) == OK)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://artisan_floor_capture_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in [&"weavers_steps", &"candle_lane"]:
  for number in [4243,7319]: await _capture(district,number)
 var file := FileAccess.open(out.path_join("evidence.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(records,"\t"))
 file.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("ARTISAN FLOOR CAPTURE COMPLETE ",records.size()," pairs")
 quit()
func _capture(district: StringName, number: int) -> void:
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
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 12: break
 for frame in 15:
  _freeze()
  await process_frame
 assert(raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished)
 var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = source.fov
 camera.keep_aspect = source.keep_aspect
 camera.global_basis = source.global_basis
 camera.current = true
 for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
 for label in root.find_children("*","Label3D",true,false): label.visible = false
 var views := []
 for i in raid.layout.cells.size():
  var cell: Dictionary = raid.layout.cells[i]
  if not ART.ROOMS[district].has(cell.template): continue
  var target: Vector3 = RaidGenerator.cell_center(cell.pos) + Vector3(0,0.1,2)
  var name := "%s-%d-%s-%d_%d" % [district,number,cell.template,cell.pos.x,cell.pos.y]
  views.append({"cell":cell,"target":target,"name":name})
 assert(not views.is_empty())
 for view: Dictionary in views: await _shot(camera,view,"before")
 var report: Dictionary = ART.dress(raid)
 assert(report.status == "applied", "Helper failed: " + str(report))
 for view: Dictionary in views: await _shot(camera,view,"after")
 for view: Dictionary in views:
  records.append({"district":district,"seed":number,"stage":3,"template":view.cell.template,"cell":str(view.cell.pos),"player":str(view.target),"camera_basis":str(camera.global_basis),"follow_offset":str(raid.get_node("PlayerRig/PlayerCam").follow_offset),"fov":camera.fov,"weather":"rain" if raid.raining() else "dry","name":view.name,"report":report})
 raid.queue_free()
 await process_frame
 await process_frame
func _shot(camera: Camera3D, view: Dictionary, suffix: String) -> void:
 raid.player.global_position = view.target
 raid.player.reset_physics_interpolation()
 camera.global_position = view.target + raid.get_node("PlayerRig/PlayerCam").follow_offset
 for frame in 5:
  _freeze()
  await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(out.path_join(view.name+"-"+suffix+".png")) == OK)
func _freeze() -> void:
 if not is_instance_valid(raid) or raid.player == null: return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)
