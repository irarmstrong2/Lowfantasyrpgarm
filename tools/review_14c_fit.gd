extends SceneTree
## Capture placed markers in generated raids through the gameplay camera; isolated campaign.
const DISTRICTS := [&"quays", &"tanners_row", &"shambles", &"weavers_steps", &"candle_lane", &"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep"]
const MARKS := "mcCVK#"
var out := "C:/Users/irarm/Documents/Corvasse-review/14c-fit"
var raid: Node3D
var records := []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 DirAccess.make_dir_recursive_absolute(out)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://fit_review_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in DISTRICTS:
  if OS.get_cmdline_user_args().has("--quays-only") and district != &"quays": continue
  await _district(district)
 var f := FileAccess.open(out.path_join("evidence-%s.json" % ("gates-stage1" if OS.get_cmdline_user_args().has("--stage1") else ("gates-stage3" if OS.get_cmdline_user_args().has("--gates") else "props"))), FileAccess.WRITE)
 f.store_string(JSON.stringify(records, "\t"))
 f.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("FIT REVIEW CAPTURES COMPLETE ", records.size())
 quit()
func _district(district: StringName) -> void:
 root.get_node("Raid").end()
 seed(4243)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = 4243
 raid.stage = 1 if OS.get_cmdline_user_args().has("--stage1") else 3
 raid.event = ""
 raid.show_card = false
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 3: break
 assert(raid.nav_ready, "Raid did not finish: %s" % district)
 var camera: Camera3D = raid.get_node("PlayerRig/Camera3D")
 var offset: Vector3 = raid.get_node("PlayerRig/PlayerCam").follow_offset
 var view := Camera3D.new()
 raid.add_child(view)
 view.fov = camera.fov
 view.keep_aspect = camera.keep_aspect
 view.global_basis = camera.global_basis
 view.current = true
 for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
 if OS.get_cmdline_user_args().has("--gates"):
  for section in raid.sections:
   if section.gates.is_empty(): continue
   var gate: Node3D = section.gates[0]
   var target: Vector3 = gate.global_position
   raid.player.global_position = target + Vector3(0, 0.1, 2.5)
   raid.player.reset_physics_interpolation()
   view.global_position = raid.player.global_position + offset
   for frame in 5:
    _freeze()
    await process_frame
   await RenderingServer.frame_post_draw
   var name := "%s-gate-stage%d.png" % [district, raid.stage]
   assert(root.get_texture().get_image().save_png(out.path_join(name)) == OK)
   records.append({"district": district, "seed": 4243, "stage": raid.stage, "mark": "gate", "target": str(target), "fov": view.fov, "offset": str(offset), "file": name})
   break
  raid.queue_free()
  await process_frame
  await process_frame
  return
 var seen := {}
 for cell: Dictionary in raid.layout.cells:
  var template: Dictionary = SectionTemplates.TEMPLATES[cell.template]
  for row in 8:
   for col in 8:
    var mark: String = template.rows[row][col]
    if not MARKS.contains(mark) or seen.has(mark): continue
    seen[mark] = true
    var target: Vector3 = RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + col * 3, 0, -10.5 + row * 3)
    raid.player.global_position = target + Vector3(0, 0.1, 2.5)
    raid.player.reset_physics_interpolation()
    view.global_position = raid.player.global_position + offset
    for frame in 5:
     _freeze()
     await process_frame
    await RenderingServer.frame_post_draw
    var name := "%s-%s.png" % [district, mark.unicode_at(0)]
    assert(root.get_texture().get_image().save_png(out.path_join(name)) == OK)
    records.append({"district": district, "seed": 4243, "stage": 3, "template": str(cell.template), "row": row+1, "column": col+1, "mark": mark, "target": str(target), "fov": view.fov, "offset": str(offset), "file": name})
    print("CAPTURE ", district, " ", mark, " ", cell.template)
 raid.queue_free()
 await process_frame
 await process_frame
func _freeze() -> void:
 if not is_instance_valid(raid) or not is_instance_valid(raid.player): return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false


