extends SceneTree
var out := "user://hub_improvements_review"
func _initialize():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out=arg.trim_prefix("--out=")
 _run.call_deferred()
func _run():
 DirAccess.make_dir_recursive_absolute(out)
 var camp = root.get_node("Campaign"); camp.save_path = "user://hub_art_review_%d.json" % Time.get_ticks_usec(); camp.new_campaign()
 camp.services.assign([&"smith",&"apothecary",&"fence"])
 if "--before" not in OS.get_cmdline_user_args():
  for id in ["infirmary","forge","map_room"]: camp.flags["built_" + id] = true
 var scene = load("res://scenes/old_baths.tscn").instantiate()
 root.add_child(scene); current_scene = scene
 scene.player.visible = false; scene.player.set_physics_process(false)
 var camera = Camera3D.new(); scene.add_child(camera); camera.current = true; camera.fov = 35
 for i in 50: await process_frame
 var spots = {"infirmary":Vector3(-7.4,0,-0.4),"forge":Vector3(7.1,0,-1.7),"map_room":Vector3(-1.5,0,4)}
 for id in spots:
  var at = spots[id]
  camera.global_position = at + Vector3(4,5,6); camera.look_at(at + Vector3(0,0.6,0))
  for i in 10: await process_frame
  for ui in root.find_children("*","Control",true,false): ui.visible = false
  for ui in root.find_children("*","CanvasLayer",true,false): ui.visible = false
  await RenderingServer.frame_post_draw
  var prefix = "before-" if "--before" in OS.get_cmdline_user_args() else ""
  root.get_texture().get_image().save_png(out.path_join(prefix+"hub-"+id+".png"))
 scene.queue_free(); await process_frame
 if FileAccess.file_exists(camp.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(camp.save_path))
 print("HUB IMPROVEMENTS RENDERED"); quit()
