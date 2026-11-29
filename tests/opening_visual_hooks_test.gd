extends SceneTree
## Exercise the normal opening entry point; never invoke the visual helpers.
var failures: Array[String] = []
var campaign: Node
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 campaign = root.get_node("Campaign")
 campaign.save_path = "user://opening_visual_hooks_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 ScenePlayer.manual_time = true
 var intro: Node3D = load("res://scenes/opening.tscn").instantiate()
 root.add_child(intro)
 current_scene = intro
 var stage: Node3D = intro.stage
 var player: ScenePlayer = intro.player
 if stage == null or player == null:
  printerr("FAIL: opening failed to load")
  quit(1)
  return
 _expect(stage.has_node("OpeningArt"),"automatic character dressing")
 _expect(stage.has_node("OpeningFilm"),"automatic film treatment")
 _expect(stage.has_node("OpeningPosternSet"),"postern set")
 _expect(stage.has_node("OpeningHeadlandAndGate"),"headland and gate")
 _expect(stage.get_node("OpeningPosternSet").find_children("*", "CollisionObject3D",true,false).is_empty(),"postern scenery has no collisions")
 _expect(stage.get_node("OpeningHeadlandAndGate").find_children("*", "CollisionObject3D",true,false).is_empty(),"skyline scenery has no collisions")
 _expect(player.shots().size() == 12 and is_equal_approx(player.length(),78.0),"unchanged shot count and length")
 while player.index < 3: player.advance(0.1)
 _expect(player._cam_marks == [stage.mark(&"cam_postern_a"),stage.mark(&"cam_postern_b")],"postern camera uses authored marks")
 while player.index < 6:
  player.advance(0.1)
  if int(player.elapsed * 10) % 10 == 0: await process_frame
 for id in ["ship_1","ship_2","ship_3","postern","gate_n","gate_s"]:
  _expect(player.actors.has(id) and player.actors[id].has_meta("opening_prop_finished"),"finished prop " + id)
 for id in ["figure","varn_1","varn_2","varn_3","varn_4","varn_5","varn_6","stair_guard"]:
  if not player.actors.has(id):
   failures.append("actor missing " + id)
   continue
  var actor: Node = player.actors[id]
  var head := actor.find_child("*_Head*",true,false) as MeshInstance3D
  _expect(head != null and head.material_override is StandardMaterial3D and head.material_override.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED,"concealed face " + id)
 var film := stage.get_node("OpeningFilm")
 var grade := film.grade as CanvasLayer
 _expect(grade.visible,"grade visible during night")
 while player.index < 8: player.advance(0.1)
 _expect(film.grade_material.get_shader_parameter("tint") == Color("e5ded2"),"day grade applied")
 _expect(player.actors.has("jessen") and player.actors.jessen.has_meta("opening_art_done"),"Jessen dressed")
 while player.index < 10: player.advance(0.1)
 _expect(film.grade_material.get_shader_parameter("tint") == Color("a8c0ce"),"night grade restored")
 var grade_ref: WeakRef = weakref(grade)
 var film_ref: WeakRef = weakref(film)
 var ended := []
 player.finished.connect(func(skipped: bool): ended.append(skipped))
 Input.action_press("ui_cancel")
 for i in 12: player.advance(0.1)
 Input.action_release("ui_cancel")
 _expect(ended == [true] and not player.playing,"skip works")
 intro.queue_free()
 await process_frame
 await process_frame
 _expect(grade_ref.get_ref() == null and film_ref.get_ref() == null,"grade and UI owner cleaned up")
 ScenePlayer.manual_time = false
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for failure in failures: printerr("FAIL: ",failure)
 if failures.is_empty(): print("OPENING VISUAL HOOKS PASSED: auto art, props, faces, look changes and skip cleanup")
 quit(0 if failures.is_empty() else 1)
func _expect(ok: bool, message: String) -> void:
 if not ok: failures.append(message)
