extends SceneTree
## Toggle only the local work-site shader contribution in the same real raid.
const ROOMS := [&"saltmarket_permit_market_e", &"saltmarket_salt_sheds", &"saltmarket_salt_pans_n", &"saltmarket_tally_yard"]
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
 campaign.save_path = "user://salt_work_capture_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 root.get_node("Raid").end()
 seed(4242)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = &"saltmarket"
 raid.raid_seed = 4242
 raid.stage = 1
 raid.event = ""
 raid.show_card = false
 root.add_child(raid)
 current_scene = raid
 var dressing: Node = raid.get_node("DistrictSurfaces")
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_meta("saltmarket_art_ready",false) and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and dressing._work_sites.size() > 0: break
 assert(raid.nav_ready and raid.get_meta("saltmarket_art_ready",false) and dressing._work_sites.size() > 0)
 var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = source.fov
 camera.keep_aspect = source.keep_aspect
 camera.global_basis = source.global_basis
 camera.current = true
 for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
 for label in root.find_children("*","Label3D",true,false): label.visible = false
 for cell: Dictionary in raid.layout.cells:
  if cell.template not in ROOMS: continue
  var center: Vector3 = RaidGenerator.cell_center(cell.pos)
  raid.player.global_position = center + Vector3(0,0.1,2)
  raid.player.reset_physics_interpolation()
  camera.global_position = raid.player.global_position + raid.get_node("PlayerRig/PlayerCam").follow_offset
  for phase in ["before","after"]:
   for material: ShaderMaterial in dressing._materials.values(): material.set_shader_parameter("district_work_site_count", 0 if phase == "before" else dressing._work_sites.size())
   for frame in 4:
    _freeze()
    await process_frame
   await RenderingServer.frame_post_draw
   var name := "%s-%s.png" % [cell.template,phase]
   assert(root.get_texture().get_image().save_png(out.path_join(name)) == OK)
   records.append({"room":cell.template,"seed":4242,"phase":phase,"file":name,"camera":str(camera.global_transform),"fov":camera.fov,"work_sites":dressing._work_sites.size(),"nav_polygons":raid.region.navigation_mesh.get_polygon_count()})
 var f := FileAccess.open(out.path_join("evidence.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify(records,"\t"))
 f.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("SALT WORK CAPTURES ",records.size())
 quit()
func _freeze() -> void:
 if not is_instance_valid(raid) or raid.player == null: return
 raid.player.set_physics_process(false)
 for e in raid.get_node("Enemies").get_children():
  e.set_physics_process(false)
  if e.get("bt_player") != null: e.bt_player.active = false
