extends SceneTree
## Isolate opening ObjectDB orphans without changing the opening or helper.
var mode := "baseline"
var campaign: Node
func _initialize() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--mode="): mode = arg.trim_prefix("--mode=")
 _run.call_deferred()
func _run() -> void:
 if mode == "factory":
  _factory()
  quit()
  return
 campaign = root.get_node("Campaign")
 campaign.save_path = "user://opening_objectdb_audit_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 ScenePlayer.manual_time = true
 seed(14)
 var intro := Node3D.new()
 intro.name = "OpeningAudit"
 root.add_child(intro)
 current_scene = intro
 var stage: Node3D = load("res://scripts/cutscene/opening_stage.gd").new()
 intro.add_child(stage)
 if not stage.build():
  printerr("FAIL: stage did not build")
  quit(1)
  return
 var player: ScenePlayer = load("res://scripts/cutscene/scene_player.gd").new()
 intro.add_child(player)
 var no_fire := mode.ends_with("_no_fire")
 var actors: Array = [] if no_fire else [{"id":"roof_fire", "kind":"brazier", "at":"roof_fire", "time":0.6}]
 player.play({"id":"opening_objectdb_audit", "shots":[{"t":30.0, "actors":actors}]}, stage)
 if mode.begins_with("helper"):
  load("res://scripts/fx/opening_art.gd").install(stage, player)
 while player.elapsed < 1.0:
  player.advance(0.1)
  await process_frame
 print("AUDIT ",mode," roof_fire=",player.actors.has("roof_fire"))
 if player.actors.has("roof_fire") == no_fire:
  printerr("FAIL: unexpected brazier state")
  quit(1)
  return
 intro.queue_free()
 await process_frame
 await process_frame
 ScenePlayer.manual_time = false
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 quit()
func _factory() -> void:
 var stage: Node3D = load("res://scripts/cutscene/opening_stage.gd").new()
 var warm: Node3D = stage.spawn("brazier")
 warm.free()
 var before := int(Performance.get_monitor(Performance.OBJECT_COUNT))
 for i in 3:
  var brazier: Node3D = stage.spawn("brazier")
  brazier.free()
 var after := int(Performance.get_monitor(Performance.OBJECT_COUNT))
 print("FACTORY CONTROL object count before=",before," after=",after," retained=",after-before)
 stage.free()
