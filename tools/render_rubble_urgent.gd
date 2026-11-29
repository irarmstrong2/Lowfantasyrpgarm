extends SceneTree
const OUT := "C:/Users/irarm/Documents/Corvasse-review/rubble-urgent"
var raid: Node3D
var version := "before"
var staged_only := false
var floor_only := false
class Recorder extends RaidKit:
 var placed: Array = []
 func add(piece: String, where: Transform3D) -> void:
  placed.append([piece, where])
func _initialize() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg == "--after": version = "after"
  if arg == "--staged-only": staged_only = true
  if arg == "--floor-only": floor_only = true
 _run.call_deferred()
func _run() -> void:
 DirAccess.make_dir_recursive_absolute(OUT)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://rubble_capture_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in [&"saltmarket", &"quays"]:
  if (staged_only or floor_only) and district == &"quays": continue
  root.get_node("Raid").end()
  seed(4242)
  raid = load("res://scenes/raid/raid.tscn").instantiate()
  raid.district = district
  raid.raid_seed = 4242
  raid.stage = 2
  raid.event = ""
  raid.show_card = false
  root.add_child(raid)
  current_scene = raid
  for frame in 900:
   _freeze()
   await process_frame
   if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 10: break
  assert(raid.nav_ready)
  if floor_only:
   var decor = load("res://scripts/raid/raid_decor.gd")
   var floor_target := Vector3.ZERO
   var found := false
   for cell: Dictionary in raid.layout.cells:
    var template: Dictionary = SectionTemplates.TEMPLATES[cell.template]
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([4242, cell.pos, "decor"])
    var items: Array = decor.CLUTTER[decor._floor_kind(template.floor)]
    var recorder := Recorder.new()
    for row in 8:
     for col in 8:
      if template.rows[row][col] != "." or rng.randf() > decor.CLUTTER_CHANCE: continue
      var item: Array = items[rng.randi() % items.size()]
      var at: Vector3 = RaidGenerator.cell_center(cell.pos) + Vector3(-12 + 3 * (col + 0.5), 0, -12 + 3 * (row + 0.5))
      decor._clutter(recorder, item, at, decor._top_of(template.floor), rng)
      if item[0] == "dungeon/rubble_half":
       floor_target = recorder.placed[-1][1].origin
       found = true
       break
     if found: break
    if found: break
   assert(found)
   await _shot("saltmarket-floor", floor_target)
   raid.queue_free()
   await process_frame
   continue
  for cell: Dictionary in raid.layout.cells:
   var template: Dictionary = SectionTemplates.TEMPLATES[cell.template]
   if district == &"saltmarket" and cell.template != &"saltmarket_weighing_house_burned": continue
   if district == &"quays" and cell.template != &"quays_warehouse_burned": continue
   for row in 8:
    var col: int = template.rows[row].find("r")
    if col < 0: continue
    var target: Vector3 = RaidGenerator.cell_center(cell.pos) + Vector3(-12 + 3 * (col + 0.5), 0, -12 + 3 * (row + 0.5))
    if not staged_only: await _shot(str(district) + "-cover", target)
    break
   break
  for fixture in raid.world.get("street", {}).get("dressing", []):
   if not staged_only and fixture.name in ["Barricade", "BurnedCart"]:
    await _shot(str(district) + "-" + fixture.name, fixture.global_position)
  # The fixed seed has a burned cart but no barricade. Stage the real fixture on an open
  # tile in the generated raid to get a matched view, after navigation has baked.
  if district == &"saltmarket":
   var section: Node3D = raid.sections[0]
   var cell: Dictionary = raid.layout.cells[0]
   var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
   var local := Vector3.ZERO
   for row in 8:
    var col: int = rows[row].find(".")
    if col >= 0:
     local = Vector3(-12 + 3 * (col + 0.5), 0, -12 + 3 * (row + 0.5))
     break
   var rng := RandomNumberGenerator.new()
   rng.seed = 12345
   var fixture: Node3D = load("res://scripts/raid/street_life.gd")._barricade([section, local], rng)
   await _shot("saltmarket-staged-barricade", fixture.global_position)
  raid.queue_free()
  await process_frame
  await process_frame
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("RUBBLE CAPTURES COMPLETE ", version)
 quit()
func _shot(label: String, target: Vector3) -> void:
 raid.player.global_position = target + Vector3(0, 0.1, 2.6)
 raid.player.reset_physics_interpolation()
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = 32
 camera.global_position = target + Vector3(12, 12, 12)
 camera.look_at(target)
 camera.current = true
 for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
 for node in root.find_children("*", "Label3D", true, false): node.visible = false
 for frame in 8:
  _freeze()
  await process_frame
 await RenderingServer.frame_post_draw
 var path := OUT.path_join(label + "-" + version + ".png")
 assert(root.get_texture().get_image().save_png(path) == OK)
 print("CAPTURE ", path, " ", target)
 camera.queue_free()
func _freeze() -> void:
 if not is_instance_valid(raid) or not is_instance_valid(raid.player): return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)
