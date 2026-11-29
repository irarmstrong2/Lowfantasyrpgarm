extends SceneTree
## Captures the actual opening scene; never calls art or look helpers.
var output := "C:/Users/irarm/Documents/Corvasse-review/opening-hooks-integrated"
var phase := "before"
var failures: Array[String] = []
func _initialize() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): output = arg.trim_prefix("--out=")
  if arg.begins_with("--phase="): phase = arg.trim_prefix("--phase=")
 _run.call_deferred()
func _run() -> void:
 if phase not in ["before", "after"]:
  printerr("FAIL: invalid phase")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(output.path_join(phase))
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://opening_hooks_capture_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 ScenePlayer.manual_time = true
 seed(14)
 var intro: Node3D = load("res://scenes/opening.tscn").instantiate()
 root.add_child(intro)
 current_scene = intro
 var player: ScenePlayer = intro.player
 if not player:
  printerr("FAIL: opening did not build")
  quit(1)
  return
 var shots := []
 for shot: Dictionary in player.shots():
  shots.append({"t":shot.t,"words":shot.get("words",""),"speaker":shot.get("speaker",""),"sound":shot.get("sound",null),"music":shot.get("music",null),"ambience":shot.get("ambience",null),"cues":shot.get("cues",[])})
 var frames := []
 for i in 12:
  var duration: float = player.shots()[i].t
  var samples: Array = [0.5]
  if i+1 in [3,4,6,7,9,10]: samples = [0.2,0.5,0.85]
  for fraction: float in samples:
   var target := duration * fraction
   while player.index == i and player.time < target - 0.001:
    player.advance(minf(0.1, target-player.time))
    if int(player.time * 10) % 5 == 0: await process_frame
   for f in 4: await process_frame
   await RenderingServer.frame_post_draw
   var actors := {}
   for id in player.actors:
    var actor: Node3D = player.actors[id]
    actors[id] = [str(actor.global_transform),actor.visible]
   frames.append({"shot":i+1,"fraction":fraction,"time":player.time,"elapsed":player.elapsed,"camera":str(player.camera.global_transform),"fov":player.camera.fov,"words":player.shown_words(),"actors":actors})
   var path := output.path_join(phase).path_join("shot-%02d-%02d.png" % [i+1, roundi(fraction*100)])
   if root.get_texture().get_image().save_png(path) != OK: failures.append("save failed: " + path)
  if i < 11:
   while player.index == i:
    player.advance(minf(0.1, duration-player.time+0.001))
    await process_frame
 if phase == "after":
  var baseline: Variant = JSON.parse_string(FileAccess.get_file_as_string(output.path_join("before.json")))
  if not baseline is Dictionary: failures.append("before manifest missing")
  else:
   if baseline.shots != JSON.parse_string(JSON.stringify(shots)): failures.append("approved shot timing, dialogue or sound data changed")
   for i in frames.size():
    var old: Dictionary = baseline.frames[i]
    var now: Dictionary = frames[i]
    for key in ["shot","fraction","time","elapsed","words"]:
     if key in ["fraction","time","elapsed"]:
      if not is_equal_approx(float(old[key]),float(now[key])): failures.append("sample %d differs in %s" % [i,key])
     elif old[key] != now[key]: failures.append("sample %d differs in %s" % [i,key])
    # Only the scene-only postern and figure marks intentionally move to the new set.
    for id in now.actors:
     if id in ["figure","postern"]: continue
     if not old.actors.has(id) or old.actors[id] != now.actors[id]: failures.append("sample %d actor %s moved unexpectedly" % [i,id])
 var file := FileAccess.open(output.path_join(phase+".json"),FileAccess.WRITE)
 file.store_string(JSON.stringify({"shots":shots,"frames":frames},"\t"))
 file.close()
 intro.queue_free()
 await process_frame
 ScenePlayer.manual_time = false
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for failure in failures: printerr("FAIL: ",failure)
 if failures.is_empty(): print("OPENING HOOK CAPTURE PASSED ",phase," ",frames.size()," frames")
 quit(0 if failures.is_empty() else 1)

