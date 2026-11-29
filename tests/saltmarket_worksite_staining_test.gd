extends SceneTree
## Check actual authored Saltmarket raids with the surface pass attached after the bake.
const EXPECTED := {
 &"saltmarket_permit_market_w":"mg", &"saltmarket_permit_market_e":"mg",
 &"saltmarket_weighing_house":"TX", &"saltmarket_salt_sheds":"XC",
 &"saltmarket_salt_pans_n":"X", &"saltmarket_salt_pans_s":"c",
 &"saltmarket_tally_yard":"tC", &"saltmarket_coopers_lane":"n",
 &"saltmarket_salt_quay_w":"c", &"saltmarket_salt_quay_e":"c",
}
var errors: Array[String] = []
var raid: Node3D
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://salt_worksites_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 for scenario in ["stage1", "stage2", "stage3", "pens"]: await _case(scenario)
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for e in errors: printerr("FAIL: ",e)
 if errors.is_empty(): print("SALT WORKSITES PASS: four real raids, actual marker positions/materials, layout, nav and collision")
 quit(0 if errors.is_empty() else 1)
func _case(scenario: String) -> void:
 root.get_node("Raid").end()
 seed(4242)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = &"saltmarket"
 raid.raid_seed = 4242
 raid.stage = 1 if scenario == "pens" else int(scenario.right(1))
 if scenario == "pens": raid.objective = &"pens"
 raid.event = ""
 raid.show_card = false
 var dressing: Node = raid.get_node("DistrictSurfaces")
 dressing.owner = null
 raid.remove_child(dressing)
 root.add_child(raid)
 current_scene = raid
 var ready := false
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed:
   ready = true
   break
 if not ready:
  errors.append(scenario + " did not start")
  dressing.free()
  raid.queue_free()
  await process_frame
  return
 var before := _snapshot()
 var expected := PackedVector4Array()
 var counts := {}
 for cell: Dictionary in raid.layout.cells:
  var marks: String = EXPECTED.get(cell.template, "")
  var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
  var center: Vector3 = RaidGenerator.cell_center(cell.pos)
  for row in 8:
   for col in 8:
    if rows[row][col] not in marks: continue
    expected.append(Vector4(center.x - 10.5 + col * 3.0, center.z - 10.5 + row * 3.0, 4.0, 0.0))
    counts[cell.template] = counts.get(cell.template,0) + 1
 if expected.size() > 32: errors.append(scenario + " exceeds shader capacity")
 raid.add_child(dressing)
 for frame in 600:
  _freeze()
  await process_frame
  if raid.get_meta("saltmarket_art_ready", false) and not dressing._materials.is_empty(): break
 if not raid.get_meta("saltmarket_art_ready",false): errors.append(scenario + " surface integration incomplete")
 if dressing._work_sites != expected: errors.append(scenario + " missing or misplaced worksite markers")
 if expected.size() == 0: errors.append(scenario + " has zero sites")
 for key: StringName in [&"saltmarket_permit_market_w", &"saltmarket_permit_market_e", &"saltmarket_salt_sheds", &"saltmarket_salt_pans_n", &"saltmarket_salt_pans_s", &"saltmarket_tally_yard", &"saltmarket_coopers_lane", &"saltmarket_salt_quay_w", &"saltmarket_salt_quay_e"]:
  if not counts.has(key): errors.append(scenario + " missing " + String(key))
 if scenario in ["stage1", "pens"] and not counts.has(&"saltmarket_weighing_house"): errors.append(scenario + " missing active weighing house")
 if scenario in ["stage2", "stage3"] and counts.has(&"saltmarket_weighing_house"): errors.append(scenario + " stained burned house using old fixtures")
 var materials := 0
 for source: ShaderMaterial in dressing._materials:
  var mat: ShaderMaterial = dressing._materials[source]
  if mat.get_shader_parameter("district_work_site_count") != expected.size() or mat.get_shader_parameter("district_work_sites") != expected: errors.append(scenario + " shader did not receive work sites")
  if mat.get_shader_parameter("district_wear_kind") != 1 or not is_equal_approx(mat.get_shader_parameter("district_deposit_strength"),0.58): errors.append(scenario + " lost salt treatment")
  if source == mat or source.get_shader_parameter("district_work_site_count") != 0: errors.append(scenario + " mutated source material")
  materials += 1
 if materials == 0: errors.append(scenario + " no treated shader materials")
 if before != _snapshot(): errors.append(scenario + " changed layout, nav or collision")
 print("CASE ",scenario," sites=",expected.size()," materials=",materials," nav=",raid.region.navigation_mesh.get_polygon_count())
 raid.queue_free()
 await process_frame
 await process_frame
func _freeze() -> void:
 if not is_instance_valid(raid) or raid.player == null: return
 raid.player.set_physics_process(false)
 for e in raid.get_node("Enemies").get_children():
  e.set_physics_process(false)
  if e.get("bt_player") != null: e.bt_player.active = false
func _snapshot() -> Array:
 var nav: NavigationMesh = raid.region.navigation_mesh
 var result: Array = [raid.layout.duplicate(true), nav, nav.vertices, get_nodes_in_group("nav_source").duplicate()]
 for i in nav.get_polygon_count(): result.append(nav.get_polygon(i))
 for s: CollisionShape3D in raid.find_children("*","CollisionShape3D",true,false): result.append([s,s.shape,s.global_transform,s.disabled])
 for a: Area3D in raid.find_children("*","Area3D",true,false): result.append([a,a.global_transform,a.monitoring,a.monitorable])
 return result
