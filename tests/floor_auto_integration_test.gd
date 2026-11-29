extends SceneTree
## Normal raid startup: never call the floor helper from the test.
const ART := preload("res://scripts/fx/floor_correction_art.gd")
const CASES := {&"lindenhall": [&"lindenhall_garden", &"lindenhall_summerhouse"], &"tanners_row": [&"tanners_drying"], &"weavers_steps": [&"weavers_stairs"]}
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 root.get_node("Campaign").save_path = "user://floor_auto_integration_test.json"
 root.get_node("Campaign").new_campaign()
 for district: StringName in CASES:
  for number in [4243, 7319]: await _case(district, number)
 for failure in failures: printerr("FAIL: ", failure)
 if failures.is_empty(): print("FLOOR AUTO INTEGRATION PASSED")
 quit(0 if failures.is_empty() else 1)
func _case(district: StringName, number: int) -> void:
 root.get_node("Raid").end()
 seed(number)
 var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = number
 raid.stage = 3
 raid.event = ""
 raid.show_card = false
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze(raid)
  await process_frame
  if raid.has_meta("floor_correction_report"): break
 if not raid.has_meta("floor_correction_report"):
  failures.append("%s %d automatic floor pass missing" % [district, number])
 else:
  var report: Dictionary = raid.get_meta("floor_correction_report")
  var rooms := 0
  for cell: Dictionary in raid.layout.cells:
   if cell.template in CASES[district]: rooms += 1
  if report.status != "applied" or report.tiles != rooms * 64 or rooms == 0: failures.append("%s %d bad report %s" % [district, number, report])
  if not raid.nav_ready or raid.region.navigation_mesh.get_polygon_count() == 0: failures.append("%s %d no navigation" % [district, number])
  if not raid.get_node("DistrictLandmarkArt").finished: failures.append("%s %d landmark incomplete" % [district, number])
  _verify(raid, district)
  print("AUTO FLOOR ", district, " ", number, " ", report, " nav=", raid.region.navigation_mesh.get_polygon_count())
 raid.queue_free()
 await process_frame
 await process_frame
func _verify(raid: Node3D, district: StringName) -> void:
 var kit := RaidKit.new()
 var original: String = "dungeon/floor_dirt_large" if district == &"lindenhall" else ("dungeon/floor_dirt_large_rocky" if district == &"tanners_row" else "dungeon/floor_tile_large_rocks")
 var parts: Array = kit._parts(original)
 var expected: Mesh = kit._parts("dungeon/floor_tile_large")[0][0] if district == &"weavers_steps" else ART._ground_only(parts[0][0])
 var indices: PackedInt32Array = expected.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
 for cell: Dictionary in raid.layout.cells:
  if cell.template not in CASES[district]: continue
  for row in 8:
   for col in 8:
    var pos: Vector3 = RaidGenerator.cell_center(cell.pos) + Vector3(-10.5+3*col, 0, -10.5+3*row)
    var placement: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE*RaidKit.DUNGEON_SCALE), pos) * parts[0][1]
    var found := 0
    for batch in raid.get_node("Geometry").get_children():
     if not batch is MultiMeshInstance3D or not batch.multimesh: continue
     var mesh: Mesh = batch.multimesh.mesh
     if mesh.get_surface_count() != 1 or mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] != indices: continue
     for i in batch.multimesh.instance_count:
      if batch.multimesh.get_instance_transform(i).is_equal_approx(placement):
       found += 1
       var mat: Material = batch.material_override
       if not mat is ShaderMaterial or mat.get_shader_parameter("district_wear_kind") != (9 if district == &"lindenhall" else (2 if district == &"tanners_row" else 6)):
        failures.append("%s incorrect floor material" % district)
    if found != 1: failures.append("%s missing or duplicate floor %s" % [district, pos])
func _freeze(raid: Node3D) -> void:
 if raid.player: raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
