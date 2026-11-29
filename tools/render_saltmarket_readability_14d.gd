extends SceneTree
## Stage-one real-raid camera; run before/after into separate empty folders.
const ROOMS := [&"saltmarket_salt_pans_n", &"saltmarket_salt_pans_s", &"saltmarket_brine_channels", &"saltmarket_tally_yard", &"saltmarket_coopers_lane", &"saltmarket_salt_quay_w", &"saltmarket_salt_quay_e", &"saltmarket_sluice"]
var raid: Node3D
var out := ""
var evidence: Array = []
var baseline := false
func _initialize() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
  if arg == "--baseline": baseline = true
 _run.call_deferred()
func _run() -> void:
 assert(not out.is_empty() and not DirAccess.dir_exists_absolute(out))
 assert(DirAccess.make_dir_recursive_absolute(out) == OK)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://salt_readability_capture_%d.json" % Time.get_ticks_usec()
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
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_meta("saltmarket_art_ready", false) and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed: break
 assert(raid.nav_ready and raid.get_meta("saltmarket_art_ready", false))
 if baseline:
  # Rebuild only Saltmarket visual children with the pre-change helper; terrain, jobs and landmarks remain.
  var old_art: Script = load("res://tools/saltmarket_readability_baseline_tmp.gd")
  assert(old_art != null)
  for i in raid.layout.cells.size():
   var section: Node3D = raid.sections[i]
   var current := section.get_node("SaltmarketMapArt")
   current.free()
   var cell: Dictionary = raid.layout.cells[i]
   old_art.cell(cell, SectionTemplates.TEMPLATES[cell.template], section)
   assert(section.has_node("SaltmarketMapArt"))
 var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = source.fov
 camera.keep_aspect = source.keep_aspect
 camera.global_basis = source.global_basis
 camera.current = true
 for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
 for label in root.find_children("*", "Label3D", true, false): label.visible = false
 for cell: Dictionary in raid.layout.cells:
  if cell.template not in ROOMS: continue
  await _shot(camera, str(cell.template), RaidGenerator.cell_center(cell.pos) + Vector3(0,0.1,2))
 # Edge views use the same exploration camera offset and lens, not a free-camera orbit.
 await _shot(camera, "north_rooftops", RaidGenerator.cell_center(Vector2i(1,0)) + Vector3(-7,0.1,-9))
 await _shot(camera, "south_inlet", RaidGenerator.cell_center(Vector2i(1,3)) + Vector3(0,0.1,10))
 var f := FileAccess.open(out.path_join("evidence.json"), FileAccess.WRITE)
 f.store_string(JSON.stringify(evidence,"\t"))
 f.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("SALT READABILITY CAPTURES ",evidence.size())
 quit()
func _shot(camera: Camera3D, label: String, target: Vector3) -> void:
 raid.player.global_position = target
 raid.player.reset_physics_interpolation()
 camera.global_position = target + Vector3(12, 12, 12) # player_rig.tscn exploration offset, held constant
 for frame in 6:
  _freeze()
  await process_frame
 await RenderingServer.frame_post_draw
 var filename := label + ".png"
 assert(root.get_texture().get_image().save_png(out.path_join(filename)) == OK)
 evidence.append({"file":filename,"seed":4242,"stage":1,"position":str(target),"camera":str(camera.global_transform),"fov":camera.fov,"raining":raid.raining(),"nav_polygons":raid.region.navigation_mesh.get_polygon_count()})
func _freeze() -> void:
 if not is_instance_valid(raid) or raid.player == null: return
 raid.player.set_physics_process(false)
 for e in raid.get_node("Enemies").get_children():
  e.set_physics_process(false)
  if e.get("bt_player") != null: e.bt_player.active = false
 for p in get_nodes_in_group("townsfolk"): p.set_process(false)
