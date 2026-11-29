extends SceneTree
## Same generated raid, camera and live lights; toggle only the new visual housing.
const ART := preload("res://scripts/fx/trade_fire_art.gd")
const DISTRICTS := [&"saltmarket", &"shambles", &"tanners_row", &"candle_lane", &"outer_ward", &"goldsmiths_walk"]
const OUT := "res://docs/art-reviews/trade-fire"
var raid: Node3D
var evidence := []
func _initialize() -> void:
 _run.call_deferred()
func _run() -> void:
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 var campaign: Node = root.get_node("Campaign")
 var original: String = campaign.save_path
 campaign.save_path = "user://trade_fire_capture_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in DISTRICTS:
  root.get_node("Raid").end()
  seed(4243)
  raid = load("res://scenes/raid/raid.tscn").instantiate()
  raid.district = district
  raid.raid_seed = 4243
  raid.stage = 3
  raid.event = ""
  raid.show_card = false
  root.add_child(raid)
  current_scene = raid
  for frame in 900:
   _freeze()
   await process_frame
   if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 10: break
  assert(raid.nav_ready)
  var fixtures := []
  for i in raid.sections.size():
   var section: Node3D = raid.sections[i]
   for fixture in section.get_children():
    var art: Node = fixture.get_node_or_null("TradeFireArt")
    if art: fixtures.append({"section":section, "fixture":fixture, "style":art.get_meta("style"), "template":raid.layout.cells[i].template})
  if fixtures.is_empty():
   print("NO DRESSED FIRE ", district)
   raid.queue_free()
   await process_frame
   continue
  var desired := "IronBasket" if district in [&"shambles", &"candle_lane", &"goldsmiths_walk"] else "StoneHearth"
  var pick: Dictionary = fixtures[0]
  var best_score := -1000
  for item in fixtures:
   var point: Vector3 = item.fixture.global_position
   var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.55, point + Vector3(12, 12, 12))
   ray.exclude = [item.fixture.get_rid(), raid.player.get_rid()]
   var clear: bool = raid.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
   var score := (100 if clear else 0) + (10 if item.style == desired else 0)
   if score > best_score:
    best_score = score
    pick = item
  var target: Vector3 = pick.fixture.global_position
  raid.player.global_position = target + Vector3(0, 0.1, 2.6)
  raid.player.reset_physics_interpolation()
  var camera := Camera3D.new()
  raid.add_child(camera)
  camera.fov = 32
  camera.global_position = target + Vector3(12, 12, 12)
  camera.look_at(target)
  camera.current = true
  for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
  for label in root.find_children("*", "Label3D", true, false): label.visible = false
  for before in [true, false]:
   for section in raid.sections: ART.show_dressing(section, not before)
   for frame in 8:
    _freeze()
    await process_frame
   await RenderingServer.frame_post_draw
   var name := "%s-%s-%s.png" % [district, pick.style, "before" if before else "after"]
   assert(root.get_texture().get_image().save_png(OUT.path_join(name)) == OK)
  var counts := {"StoneHearth":0, "IronBasket":0}
  for item in fixtures: counts[item.style] += 1
  evidence.append({"district":str(district), "seed":4243, "stage":3, "template":str(pick.template), "style":pick.style, "position":str(target), "counts":counts})
  print("CAPTURE ", evidence[-1])
  raid.queue_free()
  await process_frame
  await process_frame
 var file := FileAccess.open(OUT.path_join("evidence.json"), FileAccess.WRITE)
 file.store_string(JSON.stringify(evidence, "\t"))
 file.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 campaign.save_path = original
 print("TRADE FIRE CAPTURES COMPLETE")
 quit()
func _freeze() -> void:
 if not is_instance_valid(raid) or not is_instance_valid(raid.player): return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)
