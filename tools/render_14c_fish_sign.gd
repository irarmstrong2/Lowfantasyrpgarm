extends SceneTree
## Real raid camera, actual FISH signs. Position player for stills, no traversal claim.
const OUT := "C:/Users/irarm/Documents/Corvasse-review/14c-traversal"
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign = root.get_node("Campaign")
 campaign.save_path = "user://fish_fit_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 root.get_node("Raid").end()
 seed(4243)
 var raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = &"quays"
 raid.stage = 3
 raid.raid_seed = 4243
 raid.show_card = false
 raid.event = ""
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  raid.player.set_physics_process(false)
  for enemy in raid.get_node("Enemies").get_children():
   enemy.set_physics_process(false)
   if enemy.get("bt_player") != null: enemy.bt_player.active = false
  await process_frame
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 3: break
 for layer in raid.find_children("*", "CanvasLayer", true, false): layer.visible = false
 var labels = raid.get_node("QuaysCellsArt").find_children("*", "Label3D", true, false)
 var records := []
 var count := 0
 for label in labels:
  if label.text != "FISH": continue
  count += 1
  for offset in [Vector3(0,0,3), Vector3(3,0,3)]:
   raid.player.global_position = label.global_position + offset + Vector3(0,-1.7,0)
   raid.player.reset_physics_interpolation()
   for frame in 180: await process_frame
   await RenderingServer.frame_post_draw
   var filename = "fish-%02d-%d.png" % [count, int(offset.x)]
   root.get_texture().get_image().save_png(OUT.path_join(filename))
   records.append({"seed":4243,"stage":3,"label":str(label.global_position),"player":str(raid.player.global_position),"file":filename})
 var f = FileAccess.open(OUT.path_join("fish.json"), FileAccess.WRITE)
 f.store_string(JSON.stringify(records,"\t"))
 f.close()
 raid.queue_free()
 await process_frame
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("FISH CAPTURES ", records.size())
 quit(0 if records.size() > 0 else 1)

