extends SceneTree
# Matched live-raid captures with and without the standalone art hook.
const ART := preload("res://scripts/fx/saltmarket_map_art.gd")
const OUT := "C:/Users/irarm/Documents/Corvasse-review/saltmarket-cycle10"
var raid: Node3D
var only := ""
var motion := false
var pens := false
func _initialize() -> void:
 _run.call_deferred()
func _run() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--only="): only = arg.trim_prefix("--only=")
  if arg == "--motion": motion = true
  if arg == "--pens": pens = true
 DirAccess.make_dir_recursive_absolute(OUT)
 var campaign: Node = root.get_node("Campaign")
 var old_save: String = campaign.save_path
 campaign.save_path = "user://saltmarket_art_capture_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for stage in [1, 2]:
  root.get_node("Raid").end()
  raid = load("res://scenes/raid/raid.tscn").instantiate()
  raid.district = &"saltmarket"
  raid.raid_seed = 4242
  raid.stage = stage
  if pens: raid.objective = &"pens"
  raid.event = ""
  raid.show_card = false
  root.add_child(raid)
  current_scene = raid
  for frame in 900:
   _freeze()
   await process_frame
   if raid.nav_ready and raid.get_meta("saltmarket_art_ready", false) and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed and frame > 10: break
  assert(raid.nav_ready and raid.get_meta("saltmarket_art_ready", false) and raid.get_node("DistrictLandmarkArt").finished)
  var camera := Camera3D.new()
  raid.add_child(camera)
  camera.fov = 32
  camera.current = true
  for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
  for label in root.find_children("*", "Label3D", true, false): label.visible = false
  for i in raid.layout.cells.size():
   var cell: Dictionary = raid.layout.cells[i]
   if stage == 2 and cell.template != &"saltmarket_weighing_house_burned": continue
   if only != "" and not str(cell.template) in only.split(","): continue
   var section: Node3D = raid.sections[i]
   var target: Vector3 = section.global_position
   raid.player.global_position = target + Vector3(0, 0.1, 3)
   raid.player.reset_physics_interpolation()
   camera.global_position = target + Vector3(12, 12, 12)
   camera.look_at(target)
   _art_visible(false)
   for frame in 3:
    _freeze()
    await process_frame
   await RenderingServer.frame_post_draw
   var name := str(cell.template) + ("-pens" if pens else "")
   root.get_texture().get_image().save_png(OUT.path_join(name + "-before.png"))
   if cell.template == &"saltmarket_salt_pans_n":
    raid.get_node("Geometry").visible = false
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(OUT.path_join("diagnostic-no-kit.png"))
    raid.get_node("Geometry").visible = true
   _art_visible(true)
   for frame in 8:
    _freeze()
    await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(OUT.path_join(name + "-after.png"))
   if motion and cell.template == &"saltmarket_salt_pans_n":
    var dust := section.find_child("SaltDust", true, false) as CPUParticles3D
    assert(dust != null)
    var focus := dust.global_position
    raid.player.global_position = focus + Vector3(0, 0.1, 2.5)
    raid.player.reset_physics_interpolation()
    camera.global_position = focus + Vector3(12, 12, 12)
    camera.look_at(focus)
    for frame in 30:
     _freeze()
     await create_timer(0.12).timeout
     await RenderingServer.frame_post_draw
     root.get_texture().get_image().save_png(OUT.path_join("dust-motion-%02d.png" % frame))
    print("DUST MOTION CAPTURED AT ", focus)
   print("CAPTURE ", name)
  if stage == 1 and only == "":
   var target := RaidGenerator.cell_center(Vector2i(0, 0)) + Vector3(-8, 0, -8)
   raid.player.global_position = target
   raid.player.reset_physics_interpolation()
   camera.global_position = target + Vector3(12, 12, 12)
   camera.look_at(target)
   for frame in 3:
    _freeze()
    await process_frame
   await RenderingServer.frame_post_draw
   _art_visible(false)
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(OUT.path_join("backdrop-before.png"))
   _art_visible(true)
   var roof := raid.get_node_or_null("Backdrop/SaltmarketRoofs")
   print("SALT ROOF INSTANCES ", roof.multimesh.instance_count if roof else 0)
   for frame in 3:
    _freeze()
    await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(OUT.path_join("backdrop-after.png"))
  raid.queue_free()
  await process_frame
  await process_frame
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 campaign.save_path = old_save
 print("SALT CAPTURES COMPLETE")
 quit()
func _freeze() -> void:
 if raid.player == null: return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false

func _art_visible(shown: bool) -> void:
 for art: Node3D in raid.find_children("SaltmarketMapArt", "Node3D", true, false): art.visible = shown
 var roofs := raid.get_node_or_null("Backdrop/SaltmarketRoofs") as Node3D
 if roofs != null: roofs.visible = shown
