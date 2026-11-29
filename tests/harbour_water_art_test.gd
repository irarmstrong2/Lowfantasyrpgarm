extends SceneTree
const ART := preload("res://scripts/fx/harbour_water_art.gd")
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 var old_save: String = campaign.save_path
 campaign.save_path = "user://harbour_water_art_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 for district in [&"quays", &"saltmarket"]:
  root.get_node("Raid").end()
  var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
  raid.district = district
  raid.raid_seed = 4243
  raid.stage = 3
  raid.event = ""
  raid.show_card = false
  # Keep the focused manual lifecycle test independent of the automatic surface hook.
  var surfaces := raid.get_node("DistrictSurfaces")
  raid.remove_child(surfaces)
  surfaces.free()
  root.add_child(raid)
  current_scene = raid
  for frame in 1200:
   if raid.player: raid.player.set_physics_process(false)
   for enemy in raid.get_node("Enemies").get_children():
    enemy.set_physics_process(false)
    if enemy.get("bt_player") != null: enemy.bt_player.active = false
   await process_frame
   if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished: break
  assert(raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished)
  var nav: NavigationMesh = raid.region.navigation_mesh
  assert(nav.get_polygon_count() > 0)
  var baseline := _physics_snapshot(raid)
  var originals := []
  for section: Node3D in raid.sections:
   var water := section.get_node_or_null("Water") as MultiMeshInstance3D
   if water != null: originals.append([water, water.multimesh, water.multimesh.mesh, water.multimesh.mesh.material, water.material_override, water.multimesh.instance_count, water.transform, water.multimesh.buffer.duplicate()])
  var backdrop: Node = raid.get_node("Backdrop")
  for child: Node in backdrop.get_children():
   if child is MultiMeshInstance3D and child.multimesh.mesh is PlaneMesh:
    originals.append([child, child.multimesh, child.multimesh.mesh, child.multimesh.mesh.material, child.material_override, child.multimesh.instance_count, child.transform, child.multimesh.buffer.duplicate()])
  assert(originals.size() > 1, "Expected local and backdrop water")
  var art: Node = ART.dress(raid)
  assert(art != null and art.get_meta("complete", false))
  assert(art._records.size() == originals.size())
  assert(ART.dress(raid) == art)
  for entry: Array in originals:
   var water: MultiMeshInstance3D = entry[0]
   var mat := water.material_override as ShaderMaterial
   assert(mat != null and mat.shader == ART.SHADER)
   assert(water.multimesh == entry[1] and water.multimesh.mesh == entry[2] and water.multimesh.mesh.material == entry[3])
   assert(water.multimesh.instance_count == entry[5] and water.transform == entry[6] and water.multimesh.buffer == entry[7])
   assert(mat.get_shader_parameter("water_colour") == entry[3].albedo_color)
   assert(is_equal_approx(mat.get_shader_parameter("water_roughness"), entry[3].roughness))
   assert(is_equal_approx(mat.get_shader_parameter("water_metallic"), entry[3].metallic))
   assert(mat.get_shader_parameter("water_sheen") == entry[3].emission)
  assert(_physics_snapshot(raid) == baseline)
  # Removing the owner restores each exact override; a replacement installed by another owner stays.
  var replacement := StandardMaterial3D.new()
  originals[0][0].material_override = replacement
  art.free()
  assert(originals[0][0].material_override == replacement)
  originals[0][0].material_override = originals[0][4]
  for entry: Array in originals: assert(entry[0].material_override == entry[4])
  var again: Node = ART.dress(raid)
  assert(again != null and again._records.size() == originals.size())
  assert(_physics_snapshot(raid) == baseline)
  print("HARBOUR WATER CHECK ", district, " batches=", originals.size(), " nav_polygons=", nav.get_polygon_count())
  raid.queue_free()
  await process_frame
  await process_frame
  assert(not is_instance_valid(again))
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 campaign.save_path = old_save
 print("HARBOUR WATER ART TEST PASSED")
 quit()

func _physics_snapshot(raid: Node3D) -> Array:
 var nav: NavigationMesh = raid.region.navigation_mesh
 var result: Array = [raid.layout.duplicate(true), nav, nav.vertices, get_nodes_in_group("nav_source").duplicate()]
 for i in nav.get_polygon_count(): result.append(nav.get_polygon(i))
 for shape: CollisionShape3D in raid.find_children("*", "CollisionShape3D", true, false): result.append([shape, shape.shape, shape.transform, shape.disabled])
 for area: Area3D in raid.find_children("*", "Area3D", true, false): result.append([area, area.transform, area.monitoring, area.monitorable])
 return result
