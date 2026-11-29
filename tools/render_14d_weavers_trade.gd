extends SceneTree
const ART := preload("res://scripts/fx/weavers_trade_art.gd")
const OUT := "res://docs/art-reviews/14d-weavers-trade"
var raid: Node3D
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://weavers_trade_capture_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 seed(4243)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = &"weavers_steps"
 raid.raid_seed = 4243
 raid.stage = 3
 raid.show_card = false
 raid.event = ""
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished: break
 var lm = raid.get_node("DistrictLandmarkArt")
 var target := Vector3.ZERO
 var found := false
 for cell: Dictionary in raid.layout.cells:
  if cell.template not in [&"dye_works", &"weavers_stairs", &"weavers_landing"]: continue
  for c: Dictionary in lm._candidates(raid):
   if c.cell != cell.pos or c.mark not in ["g", "m", "T"]: continue
   if lm.placements.any(func(p: Dictionary) -> bool: return p.at == c.at): continue
   if lm._replacement_plan(raid,c).is_empty(): continue
   target = c.at
   found = true
   break
  if found: break
 assert(found)
 var ground := Vector3.ZERO
 var nearest := INF
 for cell: Dictionary in raid.layout.cells:
  var center: Vector3 = RaidGenerator.cell_center(cell.pos)
  if absf(target.x-center.x) >= 12 or absf(target.z-center.z) >= 12: continue
  var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
  for row in 8:
   for col in 8:
    if rows[row][col] != ".": continue
    var point := center + Vector3(-10.5 + 3.0 * col, 0.12, -10.5 + 3.0 * row)
    var d := Vector2(point.x-target.x, point.z-target.z).length_squared()
    if d < nearest: nearest = d; ground = point
 raid.player.global_position = ground
 raid.player.reset_physics_interpolation()
 raid.get_node("PlayerRig/CameraRig")._physics_process(10.0)
 var explore: Camera3D = raid.get_node("PlayerRig/Camera3D")
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = explore.fov
 camera.keep_aspect = explore.keep_aspect
 camera.global_basis = explore.global_basis
 camera.global_position = ground + raid.get_node("PlayerRig/PlayerCam").follow_offset
 camera.current = true
 for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
 for control in root.find_children("*", "Control", true, false): control.visible = false
 for label in root.find_children("*", "Label3D", true, false): label.visible = false
 await _picture("before")
 await ART.dress(raid)
 assert(raid.has_node("WeaversTradeArt"))
 await _picture("after")
 print("CAPTURED target=",target," player=",ground," fov=",camera.fov)
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 quit()
func _picture(label: String) -> void:
 for frame in 5:
  _freeze()
  await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT.path_join(label+".png"))) == OK)
func _freeze() -> void:
 if raid.player == null: return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)
