extends SceneTree
const ART := preload("res://scripts/fx/artisan_floor_variety.gd")
var errors: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://artisan_floor_test_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 for district in [&"weavers_steps", &"candle_lane", &"bourse"]:
  for number in [4243,7319]: await _case(district,number)
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for error in errors: printerr("FAIL: ",error)
 if errors.is_empty(): print("ARTISAN FLOOR TEST PASSED: six raids, exact floor selection, geometry, interactions, nav, repeat and rain")
 quit(0 if errors.is_empty() else 1)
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
  if raid.player: raid.player.set_physics_process(false)
  for enemy in raid.get_node("Enemies").get_children():
   enemy.set_physics_process(false)
   if enemy.get("bt_player") != null: enemy.bt_player.active = false
  await process_frame
  if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed and frame > 12: break
 if ART.ROOMS.has(district):
  for i in 300:
   if raid.has_meta("artisan_floor_variety_report"): break
   await process_frame
  if not raid.has_meta("artisan_floor_variety_report"): errors.append("automatic art did not finish before standalone test")
  var automatic := raid.get_node_or_null("ArtisanFloorVariety")
  if automatic:
   automatic.queue_free()
   await process_frame
 for i in 8: await process_frame
 var before := _snapshot(raid)
 var batches := {}
 for batch: MultiMeshInstance3D in raid.find_children("*","MultiMeshInstance3D",true,false): batches[batch] = [batch.multimesh,batch.material_override]
 var wanted := 0
 if ART.ROOMS.has(district):
  for cell: Dictionary in raid.layout.cells:
   if ART.ROOMS[district].has(cell.template): wanted += 1
 var report: Dictionary = ART.dress(raid)
 print("ARTISAN CASE ",district," ",number," expected=",wanted," ",report)
 if not ART.ROOMS.has(district):
  if report.status != "unsupported": errors.append("control district was dressed")
 elif wanted == 0:
  if report.status != "no_rooms": errors.append("expected no rooms: %s" % str(report))
 else:
  if report.status != "applied" or report.rooms.size() != wanted or report.tiles != wanted*64: errors.append("wrong floor selection: %s %d %s" % [district,number,report])
  else:
   if ART.dress(raid) != report: errors.append("not idempotent")
   var art := raid.get_node("ArtisanFloorVariety")
   if not art.find_children("*","CollisionObject3D",true,false).is_empty(): errors.append("new collision")
   if art._copies.is_empty(): errors.append("no private material copies")
   for pair: Array in art._copies:
    var original: ShaderMaterial = pair[0]
    var copy: ShaderMaterial = pair[1]
    if original == copy or original.shader == copy.shader: errors.append("shared shader mutated")
    if not copy.shader.code.contains("artisan_floor_rooms") or copy.get_shader_parameter("artisan_floor_count") != wanted: errors.append("room uniforms missing")
    original.set_shader_parameter("rain",0.63)
   await process_frame
   for pair: Array in art._copies:
    if not is_equal_approx(pair[1].get_shader_parameter("rain"),0.63): errors.append("rain not propagated")
 if raid.has_node("ArtisanFloorVariety"):
  raid.get_node("ArtisanFloorVariety").queue_free()
  await process_frame
  for batch in batches:
   if is_instance_valid(batch) and batch.material_override != batches[batch][1]: errors.append("original material not restored")
 if before != _snapshot(raid): errors.append("layout, nav, collision or interaction changed: %s %d" % [district,number])
 for batch in batches:
  if not is_instance_valid(batch) or batch.multimesh != batches[batch][0]: errors.append("changed floor or prop geometry")
 raid.queue_free()
 await process_frame
 await process_frame
func _snapshot(raid: Node3D) -> Array:
 var nav: NavigationMesh = raid.region.navigation_mesh
 var data: Array = [raid.layout.duplicate(true),nav,nav.vertices,get_nodes_in_group("nav_source").duplicate()]
 for i in nav.get_polygon_count(): data.append(nav.get_polygon(i))
 for node: CollisionShape3D in raid.find_children("*","CollisionShape3D",true,false): data.append([node,node.shape,node.global_transform,node.disabled])
 for node: Area3D in raid.find_children("*","Area3D",true,false): data.append([node,node.global_transform,node.monitoring,node.monitorable])
 for node in get_nodes_in_group("interactable"):
  if raid.is_ancestor_of(node): data.append([node,node.global_transform,node.get("prompt"),node.get("spent"),node.can_interact()])
 return data
