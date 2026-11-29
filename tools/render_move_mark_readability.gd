extends SceneTree
## Real crew-board states and a true-size/color scale sheet. Run with -- --out=<new directory>.
var out := ""
func _initialize() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
 _run.call_deferred()
func _run() -> void:
 assert(not out.is_empty() and not DirAccess.dir_exists_absolute(out))
 assert(DirAccess.make_dir_recursive_absolute(out) == OK)
 var camp: Node = root.get_node("Campaign")
 camp.save_path = "user://move_mark_capture_%d.json" % Time.get_ticks_usec()
 camp.new_campaign()
 camp.crew.brenner.level = 7
 camp.crew.brenner.skills = [&"braced", &"quick_hands", &"shield_bash", &"deep_lungs", &"roll_cut"]
 var screen: CanvasLayer = load("res://scripts/ui/crew_dossier.gd").new()
 screen._selected = &"shield_bash"
 root.add_child(screen)
 screen.open("brenner")
 await _shot("crew-learned")
 screen._selected = &"guarded_thrust"
 screen._rebuild()
 await _shot("crew-locked")
 screen.close()
 await process_frame
 var panel := Control.new()
 panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root.add_child(panel)
 var bg := ColorRect.new()
 bg.color = Color("120f0d")
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel.add_child(bg)
 var title := Label.new()
 title.position = Vector2(70,45)
 title.text = "Actual move marks: natural size, then 4x inspection"
 panel.add_child(title)
 var colors := [UiTheme.RUST, UiTheme.PARCHMENT, Color("8a6a5a"), Color("5a4a40")]
 var names := ["rust", "parchment", "locked node", "locked strip"]
 var mark_script := load("res://scripts/ui/move_mark.gd")
 for row in 4:
  var name := Label.new()
  name.text = names[row]
  name.position = Vector2(70,145 + row * 135)
  panel.add_child(name)
  for col in 4:
   var size: float = [14.0,18.0,22.0,26.0][col]
   var x: float = 280 + col * 260
   var y: float = 150 + row * 135
   var icon: Control = mark_script.new(size, colors[row])
   icon.position = Vector2(x,y)
   panel.add_child(icon)
   var zoom: Control = mark_script.new(size, colors[row])
   zoom.scale = Vector2(4,4)
   zoom.position = Vector2(x+48,y-15)
   panel.add_child(zoom)
   if row == 0:
    var caption := Label.new()
    caption.text = "%d px" % int(size)
    caption.position = Vector2(x,105)
    panel.add_child(caption)
 await _shot("mark-scale")
 if FileAccess.file_exists(camp.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(camp.save_path))
 print("MOVE MARK CAPTURE COMPLETE")
 quit()
func _shot(label: String) -> void:
 for i in 6: await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(out.path_join(label + ".png")) == OK)
