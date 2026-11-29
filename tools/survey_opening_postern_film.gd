extends SceneTree
const ART := preload("res://scripts/fx/opening_art.gd")
var out := "C:/Users/irarm/Documents/Corvasse-review/opening-film-postern-survey"
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 DirAccess.make_dir_recursive_absolute(out)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://postern_survey_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 ScenePlayer.manual_time = true
 seed(14)
 var intro: Node3D = load("res://scenes/opening.tscn").instantiate()
 root.add_child(intro)
 current_scene = intro
 if intro.get("player") == null:
  printerr("FAIL: opening did not load")
  quit(1)
  return
 var player: ScenePlayer = intro.player
 ART.install(intro.stage,player)
 while player.elapsed < 21.0:
  player.advance(0.1)
  if int(player.elapsed*10) % 8 == 0: await process_frame
 var cam: Camera3D = player.camera
 var target := Vector3(64.3, 1.05, 57.3)
 var positions := [Vector3(60.5,2.2,58),Vector3(61,2.8,61),Vector3(64,2.3,63),Vector3(68,2.3,62),Vector3(69,2.2,58),Vector3(68,2.7,53),Vector3(64,2.7,51),Vector3(60,3.0,52),Vector3(60,5.0,62),Vector3(69,4.0,62),Vector3(60,5,54),Vector3(67,5,56)]
 cam.fov = 52
 for i in positions.size():
  cam.global_position = positions[i]
  cam.look_at(target)
  for frame in 3: await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out.path_join("candidate-%02d.png" % i))
  print("CANDIDATE ",i," eye=",positions[i]," target=",target)
 intro.queue_free()
 await process_frame
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 quit()
