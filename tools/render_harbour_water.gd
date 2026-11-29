extends SceneTree
## Reproducible real-raid camera captures of the automatic integration hook.
const ART := preload("res://scripts/fx/harbour_water_art.gd")
const OUT := "C:/Users/irarm/Documents/Corvasse-review/harbour-water-audit"
var raid: Node3D
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 DirAccess.make_dir_recursive_absolute(OUT)
 var campaign: Node = root.get_node("Campaign")
 var old_save: String = campaign.save_path
 campaign.save_path = "user://harbour_water_capture_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in [&"quays", &"saltmarket"]:
  root.get_node("Raid").end()
  raid = load("res://scenes/raid/raid.tscn").instantiate()
  raid.district = district
  raid.raid_seed = 4243
  raid.stage = 3
  raid.event = ""
  raid.show_card = false
  root.add_child(raid)
  current_scene = raid
  for frame in 1200:
   _freeze()
   await process_frame
   if raid.nav_ready and raid.has_node("HarbourWaterArt") and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed: break
  assert(raid.nav_ready and raid.has_node("HarbourWaterArt"))
  var treatment: Node = raid.get_node("HarbourWaterArt")
  assert(treatment.get_meta("complete", false) and ART.dress(raid) == treatment)
  var template := &"quays_long_quay_w" if district == &"quays" else &"saltmarket_salt_pans_n"
  var cell: Dictionary = raid.layout.cells.filter(func(c): return c.template == template)[0]
  var center: Vector3 = RaidGenerator.cell_center(cell.pos)
  # Normal explore camera offset, player on a dry tile beside the water.
  var target := center + (Vector3(-4.5, 0.12, 1.5) if district == &"quays" else Vector3(-1.5, 0.12, 1.5))
  raid.player.global_position = target
  raid.player.reset_physics_interpolation()
  var camera := Camera3D.new()
  raid.add_child(camera)
  camera.fov = 32.0
  camera.current = true
  camera.global_position = target + Vector3(12, 12, 12)
  camera.look_at(target)
  for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
  for label in root.find_children("*", "Label3D", true, false): label.visible = false
  for frame in 6:
   _freeze()
   await process_frame
  _show_water_art(treatment, false)
  for frame in 24:
   _freeze()
   await create_timer(0.16).timeout
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(OUT.path_join("%s-before-motion-%02d.png" % [district, frame]))
  root.get_texture().get_image().save_png(OUT.path_join("%s-before.png" % district))
  _show_water_art(treatment, true)
  for frame in 24:
   _freeze()
   await create_timer(0.16).timeout
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(OUT.path_join("%s-motion-%02d.png" % [district, frame]))
  root.get_texture().get_image().save_png(OUT.path_join("%s-after.png" % district))
  print("CAPTURED ", district, " player=", target, " batches=", treatment._records.size())
  raid.queue_free()
  await process_frame
  await process_frame
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 campaign.save_path = old_save
 print("HARBOUR WATER CAPTURES COMPLETE")
 quit()
func _freeze() -> void:
 if raid.player: raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false

func _show_water_art(treatment: Node, enabled: bool) -> void:
 for record: Dictionary in treatment._records:
  var batch: MultiMeshInstance3D = record.batch.get_ref()
  if is_instance_valid(batch): batch.material_override = record.applied if enabled else record.previous
