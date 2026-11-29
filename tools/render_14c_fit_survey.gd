extends SceneTree
## Raid-lens survey, isolated campaign; screenshots are review artifacts outside the repo.
const DISTRICTS := [&"quays", &"tanners_row", &"shambles", &"weavers_steps", &"candle_lane", &"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep"]
const OUT := "C:/Users/irarm/Documents/Corvasse-review/14c-fit-survey"
var raid: Node3D
var records := []
var targets_only := false
func _initialize() -> void:
 targets_only = "--targets" in OS.get_cmdline_user_args()
 _run.call_deferred()
func _run() -> void:
 DirAccess.make_dir_recursive_absolute(OUT)
 var campaign = root.get_node("Campaign")
 campaign.save_path = "user://fit_survey_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in DISTRICTS: await _capture(district)
 var file = FileAccess.open(OUT.path_join("targets.json" if targets_only else "evidence.json"), FileAccess.WRITE)
 file.store_string(JSON.stringify(records, "\t"))
 file.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("FIT SURVEY COMPLETE ", records.size())
 quit()
func _capture(district: StringName) -> void:
 root.get_node("Raid").end()
 seed(4243)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.stage = 3
 raid.raid_seed = 4243
 raid.show_card = false
 raid.event = ""
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 3: break
 assert(raid.nav_ready and raid.get_node("RaidWorldArt").dressed)
 var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
 var camera = Camera3D.new()
 raid.add_child(camera)
 camera.fov = source.fov
 camera.keep_aspect = source.keep_aspect
 camera.global_basis = source.global_basis
 camera.current = true
 for layer in raid.find_children("*", "CanvasLayer", true, false): layer.visible = false
 var cells: Array = raid.layout.cells
 if targets_only:
  await _targets(camera)
  raid.queue_free()
  await process_frame
  await process_frame
  return
 for i in cells.size():
  var cell: Dictionary = cells[i]
  var target: Vector3 = RaidGenerator.cell_center(cell.pos)
  raid.player.global_position = target + Vector3(0, 0.1, 2)
  raid.player.reset_physics_interpolation()
  camera.global_position = raid.player.global_position + raid.get_node("PlayerRig/PlayerCam").follow_offset
  for frame in 3:
   _freeze()
   await process_frame
  RenderingServer.force_draw(false)
  var filename = "%s-%02d-%s.png" % [district, i, cell.template]
  assert(root.get_texture().get_image().save_png(OUT.path_join(filename)) == OK)
  records.append({"district": district, "seed": 4243, "template": cell.template, "cell": str(cell.pos), "file": filename, "camera_fov": camera.fov, "camera_offset": str(raid.get_node("PlayerRig/PlayerCam").follow_offset), "nav_polygons": raid.region.navigation_mesh.get_polygon_count()})
 print("CAPTURED ", district, " cells=", cells.size())
 raid.queue_free()
 await process_frame
 await process_frame
func _targets(camera: Camera3D) -> void:
 var targets: Array = []
 var seen := {}
 for section in raid.sections:
  for gate in section.gates:
   if not is_instance_valid(gate) or seen.has(gate): continue
   seen[gate] = true
   targets.append({"kind": "passage", "at": gate.global_position})
 if raid.district == &"quays":
  for cell: Dictionary in raid.layout.cells:
   var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
   for row in 8:
    for col in 8:
     var mark: String = rows[row][col]
     if mark not in ["K", "V", "m", "d"]: continue
     targets.append({"kind": {"K":"crane", "V":"boat", "m":"stall", "d":"reinforcement"}[mark], "at": RaidGenerator.cell_center(cell.pos) + Vector3(-10.5+col*3, 0, -10.5+row*3), "template": cell.template})
 for i in targets.size():
  var item: Dictionary = targets[i]
  raid.player.global_position = item.at + Vector3(0, 0.1, 1.4)
  raid.player.reset_physics_interpolation()
  camera.global_position = raid.player.global_position + raid.get_node("PlayerRig/PlayerCam").follow_offset
  for frame in 3:
   _freeze()
   await process_frame
  RenderingServer.force_draw(false)
  var filename = "%s-target-%02d-%s.png" % [raid.district, i, item.kind]
  assert(root.get_texture().get_image().save_png(OUT.path_join(filename)) == OK)
  records.append({"district":raid.district, "kind":item.kind, "template":item.get("template", "section edge"), "at":str(item.at), "file":filename, "seed":4243, "camera_fov":camera.fov})
 print("TARGETS ", raid.district, " ", targets.size())
func _freeze() -> void:
 if not is_instance_valid(raid) or raid.player == null: return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)
