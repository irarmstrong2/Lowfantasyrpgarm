extends SceneTree
## Sample actual controller, collision and camera in isolated generated raids.
const DISTRICTS := [&"quays", &"tanners_row", &"shambles", &"weavers_steps", &"candle_lane", &"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep"]
const OUT := "C:/Users/irarm/Documents/Corvasse-review/14c-traversal"
var records := []
var raid: Node3D
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 DirAccess.make_dir_recursive_absolute(OUT)
 var campaign = root.get_node("Campaign")
 campaign.save_path = "user://fit_traverse_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in DISTRICTS:
  if not OS.get_cmdline_user_args().is_empty() and str(district) != OS.get_cmdline_user_args()[0]: continue
  for s in [1769, 9821]: await _district(district, s)
 var f = FileAccess.open(OUT.path_join("index-%s.json" % (OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "all")), FileAccess.WRITE)
 f.store_string(JSON.stringify(records, "\t"))
 f.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("TRAVERSAL COMPLETE ", records.size())
 quit()
func _district(district: StringName, s: int) -> void:
 root.get_node("Raid").end()
 seed(s)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.stage = 3
 raid.raid_seed = s
 raid.show_card = false
 raid.event = ""
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _quiet()
  await process_frame
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 3: break
 if not raid.nav_ready:
  printerr("NAV NOT READY ", district, " ", s)
  records.append({"district":district,"seed":s,"error":"navigation not ready"})
  raid.queue_free()
  await process_frame
  return
 for layer in raid.find_children("*", "CanvasLayer", true, false): layer.visible = false
 for section in raid.sections: section.state = 2
 var gates := []
 for section in raid.sections:
  for g in section.gates:
   if is_instance_valid(g) and g not in gates: gates.append(g)
 var chosen := {}
 for g in gates:
  var axis = "x" if absf(g.global_basis.z.x) > 0.5 else "z"
  if not chosen.has(axis): chosen[axis] = g
 for axis in chosen:
  await _cross(chosen[axis], district, s, axis)
 print("DISTRICT ", district, " seed=", s, " gates=", chosen.size())
 raid.queue_free()
 await process_frame
 await process_frame
func _cross(gate: Node3D, district: StringName, s: int, axis: String) -> void:
 for reason in gate._holds.keys(): gate.release(reason)
 gate.hold("fit_capture")
 var normal: Vector3 = gate.global_basis.z.normalized()
 var start: Vector3 = gate.global_position + normal * 3.5 + Vector3.UP * 0.15
 raid.player.global_position = start
 raid.player.velocity = Vector3.ZERO
 raid.player.reset_physics_interpolation()
 for i in 90:
  _quiet()
  await physics_frame
 var prefix = "%s-%d-%s" % [district, s, axis]
 await _shot(prefix + "-closed")
 _press(-normal)
 for i in 48:
  _quiet()
  await physics_frame
 _release()
 var closed_pos: Vector3 = raid.player.global_position
 await _shot(prefix + "-blocked")
 for reason in gate._holds.keys(): gate.release(reason)
 for i in 8:
  _quiet()
  await physics_frame
 _press(-normal)
 for i in 130:
  _quiet()
  await physics_frame
  if i == 28 or i == 56 or i == 84: await _shot(prefix + "-open-%03d" % i)
 _release()
 var end: Vector3 = raid.player.global_position
 await _shot(prefix + "-end")
 var before = (start - gate.global_position).dot(normal)
 var after = (end - gate.global_position).dot(normal)
 records.append({"district":district,"seed":s,"stage":3,"axis":axis,"gate":str(gate.global_position),"start":str(start),"blocked":str(closed_pos),"end":str(end),"closed_signed_distance":(closed_pos-gate.global_position).dot(normal),"end_signed_distance":after,"crossed":before > 0.0 and after < -0.6,"gate_closed_after_release":gate.is_closed(),"prefix":prefix,"nav_polygons":raid.region.navigation_mesh.get_polygon_count()})
func _press(world: Vector3) -> void:
 var local = world.rotated(Vector3.UP, -PI/4.0)
 if local.x > 0.01: Input.action_press("move_right", local.x)
 if local.x < -0.01: Input.action_press("move_left", -local.x)
 if local.z > 0.01: Input.action_press("move_down", local.z)
 if local.z < -0.01: Input.action_press("move_up", -local.z)
func _release() -> void:
 for action in ["move_right","move_left","move_up","move_down"]: Input.action_release(action)
func _shot(name: String) -> void:
 await RenderingServer.frame_post_draw
 var err = root.get_texture().get_image().save_png(OUT.path_join(name + ".png"))
 if err != OK: printerr("CAPTURE FAILED ", name)
func _quiet() -> void:
 if not is_instance_valid(raid): return
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false


