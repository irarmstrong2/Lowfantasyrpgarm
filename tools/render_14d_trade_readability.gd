extends SceneTree
# Matched fixtures in real stage-three raids, using the exploration camera offset and FOV.
const LABELS := {&"shambles": ["ButchersHangingRack", "ButchersBloodTrough", "YardMeatRail"], &"tanners_row": ["LimeBasin", "TanningVat", "DryingHideRack"]}
var district := &"shambles"
var out := "C:/Users/irarm/Documents/Corvasse-review/14d-readability/focus-before"
var raid: Node3D
func _initialize() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--district="): district = StringName(arg.trim_prefix("--district="))
  if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
 _run.call_deferred()
func _run() -> void:
 DirAccess.make_dir_recursive_absolute(out)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://trade_readability_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for number in [4243, 7319]:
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
  var art_name := "ShamblesTradeArt" if district == &"shambles" else "TannersTradeArt"
  for frame in 1200:
   _freeze()
   await process_frame
   if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.has_node(art_name) and raid.get_node(art_name).get_meta("complete", false): break
  assert(raid.nav_ready and raid.has_node(art_name) and raid.get_node(art_name).get_meta("complete", false))
  var camera := Camera3D.new()
  raid.add_child(camera)
  camera.fov = 32
  camera.current = true
  for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
  for label in root.find_children("*", "Label3D", true, false): label.visible = false
  for label: String in LABELS[district]:
   var found := raid.get_node(art_name).find_children(label, "Node3D", true, false)
   if found.is_empty():
    print("MISSING ", number, " ", label)
    continue
   var target: Vector3 = found[0].global_position
   var player_at := _nearest_open(target)
   raid.player.global_position = player_at
   raid.player.reset_physics_interpolation()
   camera.global_position = player_at + Vector3(12, 12, 12)
   camera.look_at(player_at)
   for frame in 5:
    _freeze()
    await process_frame
   await RenderingServer.frame_post_draw
   var file := "%s-%d-%s.png" % [district, number, label]
   assert(root.get_texture().get_image().save_png(out.path_join(file)) == OK)
   print("CAPTURE ", file, " fixture=", target, " player=", player_at)
  raid.queue_free()
  await process_frame
  await process_frame
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("TRADE FOCUS COMPLETE")
 quit()
func _nearest_open(target: Vector3) -> Vector3:
 var point := target + Vector3(0, 0.12, 3)
 var best := INF
 for cell: Dictionary in raid.layout.cells:
  var center: Vector3 = RaidGenerator.cell_center(cell.pos)
  if absf(target.x-center.x) >= 12 or absf(target.z-center.z) >= 12: continue
  var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
  for row in 8:
   for col in 8:
    if rows[row][col] != ".": continue
    var at := center + Vector3(-10.5 + 3.0*col, 0.12, -10.5 + 3.0*row)
    var distance := Vector2(at.x-target.x, at.z-target.z).length_squared()
    if distance < best:
     best = distance
     point = at
 return point
func _freeze() -> void:
 if raid.player == null: return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
