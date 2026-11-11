extends SceneTree
var out := "user://leathers_review"
func _initialize():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
 _run.call_deferred()
func _run():
 DirAccess.make_dir_recursive_absolute(out)
 var camp = root.get_node("Campaign"); camp.save_path = "user://leathers_art_review_%d.json" % Time.get_ticks_usec(); camp.new_campaign()
 var data = load("res://scripts/items/item_data.gd")
 var story_data = load("res://scripts/story/story_data.gd")
 root.get_node("Story").tips_seen.assign(story_data.TIPS.keys())
 root.get_node("Raid").end()
 var raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = &"quays"; raid.raid_seed = 4242; raid.show_card = false
 root.add_child(raid); current_scene = raid
 for area in raid.find_children("*", "Area3D", true, false): area.set_deferred("monitoring",false)
 var player = raid.player
 player.set_physics_process(false)
 player.body.rotation_degrees.y = 180
 var items = root.get_node("Items")
 var camera = Camera3D.new(); raid.add_child(camera); camera.current = true; camera.fov = 32
 for tier in 4:
  items.wearing("brenner").armour = data.gear(&"leathers",tier)
  items.wearing("brenner").weapon = data.gear(&"sword",tier)
  items.changed.emit()
  for frame in 15: await process_frame
  for enemy in raid.get_node("Enemies").get_children():
   enemy.set_physics_process(false); enemy.bt_player.active = false
  var at = player.global_position
  camera.global_position = at + Vector3(1.2,2.0,4.9); camera.look_at(at + Vector3(0,0.9,0))
  await _shot("leathers-%d-close" % tier)
  camera.global_position = at + Vector3(12,12,12); camera.look_at(at)
  await _shot("leathers-%d-raid" % tier)
  camera.global_position = at + Vector3(1.2,2.0,4.9); camera.look_at(at + Vector3(0,0.9,0))
  player.model.play_action("1H_Melee_Attack_Chop", 1.0)
  for frame in 18: await process_frame
  await _shot("leathers-%d-attack" % tier)
  player.model.stop_action()
  player.model.play_action("Dodge_Forward",1.0)
  for frame in 18: await process_frame
  await _shot("leathers-%d-roll" % tier)
  player.model.stop_action()
 raid.queue_free(); await process_frame
 if FileAccess.file_exists(camp.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(camp.save_path))
 print("LEATHERS ART CAPTURED"); quit()
func _shot(name):
 for frame in 4: await process_frame
 for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
 for label in root.find_children("*","Label3D",true,false): label.visible = false
 for ui in root.find_children("*","Control",true,false): ui.visible = false
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(out.path_join(name + ".png"))
