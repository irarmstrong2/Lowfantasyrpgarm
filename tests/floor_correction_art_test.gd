extends SceneTree
const ART := preload("res://scripts/fx/floor_correction_art.gd")
const CASES := {&"lindenhall":[&"lindenhall_garden",&"lindenhall_summerhouse"], &"tanners_row":[&"tanners_drying"], &"weavers_steps":[&"weavers_stairs"]}
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 root.get_node("Campaign").save_path = "user://floor_correction_test.json"
 root.get_node("Campaign").new_campaign()
 for district in CASES:
  for number in [4243,7319]: await _case(district,number)
 for error in failures: printerr("FAIL ",error)
 if failures.is_empty(): print("FLOOR CORRECTION TEST PASSED")
 quit(0 if failures.is_empty() else 1)
func _case(district: StringName, number: int) -> void:
 root.get_node("Raid").end()
 seed(number)
 var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = number
 raid.stage = 3
 raid.show_card = false
 raid.event = ""
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  if raid.player: raid.player.set_physics_process(false)
  for enemy in raid.get_node("Enemies").get_children():
   enemy.set_physics_process(false)
   if enemy.get("bt_player") != null: enemy.bt_player.active = false
  await process_frame
  if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed and frame > 10: break
 if not raid.nav_ready: failures.append("nav not ready")
 for i in 5: await process_frame
 var before := _snapshot(raid)
 var wanted := 0
 for cell: Dictionary in raid.layout.cells:
  if cell.template in CASES[district]: wanted += 64
 var report: Dictionary = await ART.dress(raid)
 print("FLOOR CASE ",district," ",number," ",report)
 if wanted == 0:
  if report.status != "no_rooms": failures.append("unexpected target")
 else:
  if report.status != "applied" or report.tiles != wanted: failures.append("floor count %s %d %s" % [district,number,report])
  if await ART.dress(raid) != report: failures.append("not idempotent")
  _verify_visible_floors(raid,district)
 if before != _snapshot(raid): failures.append("collision/nav/layout changed %s %d" % [district,number])
 if district == &"weavers_steps" and wanted > 0: await _walk_stair(raid)
 raid.queue_free()
 await process_frame
 await process_frame
func _snapshot(raid: Node3D) -> Array:
 var nav: NavigationMesh = raid.region.navigation_mesh
 var result: Array = [raid.layout.duplicate(true),nav,nav.vertices,get_nodes_in_group("nav_source").duplicate()]
 for i in nav.get_polygon_count(): result.append(nav.get_polygon(i))
 for node: CollisionShape3D in raid.find_children("*","CollisionShape3D",true,false): result.append([node,node.shape,node.global_transform,node.disabled])
 for node: Area3D in raid.find_children("*","Area3D",true,false): result.append([node,node.global_transform,node.monitoring,node.monitorable])
 return result

func _verify_visible_floors(raid: Node3D, district: StringName) -> void:
 var kit := RaidKit.new()
 var original: String = "dungeon/floor_dirt_large" if district == &"lindenhall" else ("dungeon/floor_dirt_large_rocky" if district == &"tanners_row" else "dungeon/floor_tile_large_rocks")
 var source: Mesh = kit._parts(original)[0][0]
 var expected: Mesh = kit._parts("dungeon/floor_tile_large")[0][0] if district == &"weavers_steps" else ART._ground_only(source)
 if expected == null:
  failures.append("could not derive ground")
  return
 var want_indices: PackedInt32Array = expected.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
 if district != &"weavers_steps" and want_indices.size() >= source.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size(): failures.append("stones not removed")
 for cell: Dictionary in raid.layout.cells:
  if cell.template not in CASES[district]: continue
  for row in 8:
   for col in 8:
    var pos: Vector3 = RaidGenerator.cell_center(cell.pos) + Vector3(-10.5+3.0*col,0,-10.5+3.0*row)
    var wanted: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE*RaidKit.DUNGEON_SCALE),pos) * kit._parts(original)[0][1]
    var found := 0
    for node in raid.get_node("Geometry").get_children():
     if not node is MultiMeshInstance3D or not node.multimesh: continue
     var mesh: Mesh = node.multimesh.mesh
     if mesh.get_surface_count() != 1 or mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] != want_indices: continue
     for i in node.multimesh.instance_count:
      if node.multimesh.get_instance_transform(i).is_equal_approx(wanted):
       found += 1
       var mat: Material = node.material_override
       if not mat is ShaderMaterial: failures.append("missing district shader")
       elif mat.get_shader_parameter("district_wear_kind") != (9 if district == &"lindenhall" else (2 if district == &"tanners_row" else 6)): failures.append("wrong district treatment")
    if found != 1: failures.append("expected one corrected floor at %s %s: %d" % [district,pos,found])


func _walk_stair(raid: Node3D) -> void:
 var stairs: Dictionary = {}
 for cell: Dictionary in raid.layout.cells:
  if cell.template == &"weavers_stairs":
   stairs = cell
   break
 var stair: Vector3 = RaidGenerator.cell_center(stairs.pos) + Vector3(-7.5,0,-7.5)
 raid.player.global_position = stair + Vector3(4,0.1,0)
 raid.player.velocity = Vector3.ZERO
 raid.player.set_physics_process(true)
 for i in 10: await physics_frame
 var stick := Vector2(-1,0).rotated(PI/4.0)
 Input.action_press("move_left",-stick.x)
 Input.action_press("move_up",-stick.y)
 var highest := 0.0
 for i in 240:
  await physics_frame
  highest = maxf(highest,raid.player.global_position.y)
 Input.action_release("move_left")
 Input.action_release("move_up")
 raid.player.set_physics_process(false)
 print("POST-SWAP STAIR highest=",highest," position=",raid.player.global_position)
 if highest < 2.2 or raid.player.global_position.x > stair.x: failures.append("post-swap stair climb failed")
