extends SceneTree
## The opening scene/player and its real cameras, stepped deterministically twice.
const ART := preload("res://scripts/fx/opening_art.gd")
var output := "C:/Users/irarm/Documents/Corvasse-review/opening-art-standalone"
var failures: Array[String] = []
var baseline: Array = []
var campaign: Node
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): output = arg.trim_prefix("--out=")
 assert(DirAccess.make_dir_recursive_absolute(output.path_join("before")) == OK)
 assert(DirAccess.make_dir_recursive_absolute(output.path_join("after")) == OK)
 campaign = root.get_node("Campaign")
 campaign.save_path = "user://opening_art_review_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 ScenePlayer.manual_time = true
 await _capture(false)
 await _capture(true)
 await _skip_case()
 ScenePlayer.manual_time = false
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for f in failures: printerr("FAIL: ", f)
 if failures.is_empty(): print("OPENING ART REVIEW PASSED: 12 matched shots and motion samples, actor roots and cleanup")
 quit(0 if failures.is_empty() else 1)
func _capture(after: bool) -> void:
 seed(14)
 var intro: Node3D = load("res://scenes/opening.tscn").instantiate()
 root.add_child(intro)
 current_scene = intro
 var stage: Node3D = intro.stage
 var player: ScenePlayer = intro.player
 if stage == null or player == null:
  failures.append("opening did not build")
  intro.queue_free()
  return
 var helper: Node = ART.install(stage,player) if after else null
 if after and (helper == null or ART.install(stage,player) != helper): failures.append("helper installation not idempotent")
 for frame in 5: await process_frame
 var frames: Array = []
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
    actors[id] = [str(actor.global_transform), actor.visible]
   var data := {"shot":i+1, "fraction":fraction, "time":player.time, "elapsed":player.elapsed, "camera":str(player.camera.global_transform), "fov":player.camera.fov, "words":player.shown_words(), "actors":actors}
   frames.append(data)
   var path := output.path_join("after" if after else "before").path_join("shot-%02d-%02d.png" % [i+1, roundi(fraction*100)])
   if root.get_texture().get_image().save_png(path) != OK: failures.append("cannot save " + path)
   if after:
    var base: Dictionary = baseline[frames.size()-1]
    if data != base: failures.append("shot %d fraction %s playback/camera/words/actor transforms differ" % [i+1, fraction])
  if i < 11:
   while player.index == i:
    player.advance(minf(0.1, duration-player.time+0.001))
    await process_frame
 if not after: baseline = frames
 else:
  for id in ["ship_1", "ship_2", "ship_3", "postern", "gate_n", "gate_s", "figure", "varn_1", "varn_2", "varn_3", "varn_4", "varn_5", "varn_6", "stair_guard", "jessen", "roof_fire"]:
   if not player.actors.has(id): failures.append("actor missing " + id)
   elif not player.actors[id].has_meta("opening_art_done"): failures.append("actor not dressed " + id)
  if stage.find_children("OpeningShip", "Node3D", true, false).size() != 3: failures.append("three ships not dressed")
  if stage.find_children("OpeningGateLeaf", "Node3D", true, false).size() != 2: failures.append("two gate leaves not dressed")
  var old_visibility: Array = helper._hidden.duplicate()
  var old_materials: Array = helper._materials.duplicate()
  if old_visibility.is_empty() or old_materials.is_empty(): failures.append("missing reversible visual changes")
  helper.free()
  await process_frame
  for record in old_visibility:
   if is_instance_valid(record.node) and record.node.visible != record.visible: failures.append("original visibility not restored")
  for record in old_materials:
   if not is_instance_valid(record.mesh): continue
   if record.has("surface"):
    if record.mesh.get_surface_override_material(record.surface) != record.override: failures.append("surface material not restored")
   elif record.mesh.material_override != record.override: failures.append("face material not restored")
  if not stage.find_children("OpeningShip", "Node3D", true, false).is_empty(): failures.append("helper geometry survived cleanup")
  for actor in player.actors.values():
   if is_instance_valid(actor) and actor.has_meta("opening_art_done"): failures.append("actor metadata survived cleanup")
 var f := FileAccess.open(output.path_join("after.json" if after else "before.json"), FileAccess.WRITE)
 f.store_string(JSON.stringify(frames, "\t"))
 f.close()
 intro.queue_free()
 await process_frame
 await process_frame

func _skip_case() -> void:
 seed(14)
 var intro: Node3D = load("res://scenes/opening.tscn").instantiate()
 root.add_child(intro)
 current_scene = intro
 var player: ScenePlayer = intro.player
 var helper := ART.install(intro.stage, player)
 var ended := []
 player.finished.connect(func(skipped: bool): ended.append(skipped))
 Input.action_press("ui_cancel")
 for i in 12: player.advance(0.1)
 Input.action_release("ui_cancel")
 if ended != [true] or player.playing: failures.append("skip changed by art helper")
 if not is_instance_valid(helper): failures.append("helper vanished before scene cleanup")
 intro.queue_free()
 await process_frame
 await process_frame
