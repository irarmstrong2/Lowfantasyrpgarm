extends SceneTree
## The opening scene/player and its real cameras, stepped deterministically twice.
const ART := preload("res://scripts/fx/opening_art.gd")
const FILM := preload("res://scripts/fx/opening_film_art.gd")
var output := "C:/Users/irarm/Documents/Corvasse-review/opening-film-polish"
var failures: Array[String] = []
var baseline: Array = []
var baseline_shots: Array = []
var campaign: Node
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): output = arg.trim_prefix("--out=")
 assert(DirAccess.make_dir_recursive_absolute(output.path_join("before")) == OK)
 assert(DirAccess.make_dir_recursive_absolute(output.path_join("after")) == OK)
 campaign = root.get_node("Campaign")
 campaign.save_path = "user://opening_film_review_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 ScenePlayer.manual_time = true
 await _capture(false)
 await _capture(true)
 await _restore_during_postern()
 await _skip_case()
 ScenePlayer.manual_time = false
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for f in failures: printerr("FAIL: ", f)
 if failures.is_empty(): print("OPENING FILM REVIEW PASSED: matched playback, framing, text, grade, cleanup and skip")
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
 var art: Node = ART.install(stage,player)
 var helper: Node = FILM.install(stage,player) if after else null
 if not after: baseline_shots = player.shots().duplicate(true)
 elif player.shots() != baseline_shots: failures.append("shot data including timing, words or sound changed")
 if art == null: failures.append("opening set dressing missing")
 if after and (helper == null or FILM.install(stage,player) != helper): failures.append("helper installation not idempotent")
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
    var expected := data.duplicate(true)
    if i == 3:
     expected.camera = base.camera
     expected.fov = base.fov
    if expected != base: failures.append("shot %d fraction %s playback, words or actor transforms differ" % [i+1, fraction])
  if i < 11:
   while player.index == i:
    player.advance(minf(0.1, duration-player.time+0.001))
    await process_frame
 if not after: baseline = frames
 else:
  if not is_instance_valid(helper.grade) or helper.grade.layer != 89: failures.append("missing separate grade layer")
  var old_styles: Array = helper._styles.duplicate()
  var film_grade: Node = helper.grade
  var panel: Node = helper.panel
  var rule: Node = helper.title_rule
  helper.free()
  await process_frame
  if is_instance_valid(film_grade) or is_instance_valid(panel) or is_instance_valid(rule): failures.append("film layer survived cleanup")
  for rec in old_styles:
   if not is_instance_valid(rec.node): continue
   if rec.node.get_theme_font_size("font_size") != rec.size or rec.node.get_theme_color("font_color") != rec.color or rec.node.get_theme_font("font") != rec.font: failures.append("text style not restored")
   if rec.node.has_theme_font_override("font") != rec.font_override or rec.node.has_theme_font_size_override("font_size") != rec.size_override or rec.node.has_theme_color_override("font_color") != rec.color_override or rec.node.has_theme_color_override("font_shadow_color") != rec.shadow_override or rec.node.has_theme_constant_override("shadow_outline_size") != rec.outline_override: failures.append("text override state not restored")
  if not is_instance_valid(art): failures.append("set dressing removed by film cleanup")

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
 var art := ART.install(intro.stage, player)
 var helper := FILM.install(intro.stage, player)
 var ended := []
 player.finished.connect(func(skipped: bool): ended.append(skipped))
 Input.action_press("ui_cancel")
 for i in 12: player.advance(0.1)
 Input.action_release("ui_cancel")
 if ended != [true] or player.playing: failures.append("skip changed by art helper")
 if not is_instance_valid(helper) or not is_instance_valid(art): failures.append("helper vanished before scene cleanup")
 var grade_ref: WeakRef = weakref(helper.grade)
 var helper_ref: WeakRef = weakref(helper)
 intro.queue_free()
 await process_frame
 await process_frame
 if grade_ref.get_ref() != null or helper_ref.get_ref() != null: failures.append("film survived scene cleanup after skip")

func _restore_during_postern() -> void:
 seed(14)
 var intro: Node3D = load("res://scenes/opening.tscn").instantiate()
 root.add_child(intro)
 current_scene = intro
 var player: ScenePlayer = intro.player
 ART.install(intro.stage, player)
 while player.elapsed < 21.0: player.advance(0.1)
 var before_transform := player.camera.global_transform
 var before_fov := player.camera.fov
 var before_marks: Array = player._cam_marks.duplicate(true)
 var helper := FILM.install(intro.stage, player)
 player.advance(0.0)
 if player.camera.global_transform.is_equal_approx(before_transform): failures.append("postern framing did not change")
 helper.free()
 player.advance(0.0)
 if player._cam_marks != before_marks or not player.camera.global_transform.is_equal_approx(before_transform) or not is_equal_approx(player.camera.fov,before_fov): failures.append("postern camera not restored")
 intro.queue_free()
 await process_frame
 await process_frame
