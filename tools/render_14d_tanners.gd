extends SceneTree
# Actual generated stage-three raids, photographed room by room at the exploration lens.
const DISTRICTS := [&"tanners_row"]
const SEEDS := [4243, 7319]
var out := "C:/Users/irarm/Documents/Corvasse-review/14d-tanners-after"
var raid: Node3D
var evidence: Array = []
var selected_district := ""
func _initialize() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
  if arg.begins_with("--district="): selected_district = arg.trim_prefix("--district=")
 _run.call_deferred()
func _run() -> void:
 assert(DirAccess.make_dir_recursive_absolute(out) == OK)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://clutter_district_audit_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in DISTRICTS:
  if selected_district != "" and district != selected_district: continue
  for seed_value in SEEDS:
   await _capture(district, seed_value)
 var manifest := "evidence.json" if selected_district == "" else "evidence-%s.json" % selected_district
 var f := FileAccess.open(out.path_join(manifest), FileAccess.WRITE)
 f.store_string(JSON.stringify(evidence, "\t"))
 f.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("DISTRICT AUDIT COMPLETE: ", evidence.size(), " room images")
 quit()
func _capture(district: StringName, seed_value: int) -> void:
 root.get_node("Raid").end()
 seed(seed_value)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = seed_value
 raid.stage = 3
 raid.event = ""
 raid.show_card = false
 root.add_child(raid)
 current_scene = raid
 for frame in 900:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and raid.has_node("TannersTradeArt") and raid.get_node("TannersTradeArt").get_meta("complete", false) and frame > 3: break
 assert(raid.nav_ready and raid.region.navigation_mesh.get_polygon_count() > 0)
 assert(raid.has_node("TannersTradeArt") and raid.get_node("TannersTradeArt").get_meta("complete", false))
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = 32
 camera.current = true
 for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
 for control in root.find_children("*", "Control", true, false): control.visible = false
 for label in root.find_children("*", "Label3D", true, false): label.visible = false
 for cell: Dictionary in raid.layout.cells:
  var target: Vector3 = RaidGenerator.cell_center(cell.pos)
  raid.player.global_position = target + Vector3(0, 0.1, 3)
  raid.player.reset_physics_interpolation()
  camera.global_position = target + Vector3(12, 12, 12)
  camera.look_at(target)
  for frame in 4:
   _freeze()
   await process_frame
  await RenderingServer.frame_post_draw
  var name := "%s-%d-%s-%s_%s.png" % [district, seed_value, cell.template, cell.pos.x, cell.pos.y]
  assert(root.get_texture().get_image().save_png(out.path_join(name)) == OK)
  evidence.append({"district": district, "seed": seed_value, "stage": 3, "template": cell.template, "cell": str(cell.pos), "image": name})
 for label in ["LimeBasin", "TanningVat", "DryingHideRack"]:
  var fixtures := raid.get_node("TannersTradeArt").find_children(label, "Node3D", true, false)
  if fixtures.is_empty(): continue
  var target: Vector3 = fixtures[0].global_position
  var ground: Vector3 = raid.player.global_position
  var nearest := INF
  for cell: Dictionary in raid.layout.cells:
   if absf(target.x - RaidGenerator.cell_center(cell.pos).x) >= 12.0 or absf(target.z - RaidGenerator.cell_center(cell.pos).z) >= 12.0: continue
   var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
   var center: Vector3 = RaidGenerator.cell_center(cell.pos)
   for row in 8:
    for col in 8:
     if rows[row][col] != ".": continue
     var point := center + Vector3(-10.5 + 3.0 * col, 0.12, -10.5 + 3.0 * row)
     var d := Vector2(point.x-target.x, point.z-target.z).length_squared()
     if d < nearest:
      nearest = d
      ground = point
  raid.player.global_position = ground
  raid.player.reset_physics_interpolation()
  raid.get_node("PlayerRig/CameraRig")._physics_process(10.0)
  var explore: Camera3D = raid.get_node("PlayerRig/Camera3D")
  camera.fov = explore.fov
  camera.keep_aspect = explore.keep_aspect
  camera.global_basis = explore.global_basis
  camera.global_position = ground + raid.get_node("PlayerRig/PlayerCam").follow_offset
  for frame in 5:
   _freeze()
   await process_frame
  await RenderingServer.frame_post_draw
  var name := "%s-%d-%s-near.png" % [district, seed_value, label]
  assert(root.get_texture().get_image().save_png(out.path_join(name)) == OK)
  evidence.append({"district": district, "seed": seed_value, "stage": 3, "fixture": label, "fixture_position": str(target), "player_position": str(ground), "image": name})
 print("CAPTURED ", district, " ", seed_value, " rooms=", raid.layout.cells.size())
 raid.queue_free()
 await process_frame
 await process_frame
func _freeze() -> void:
 if raid.player == null: return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)

