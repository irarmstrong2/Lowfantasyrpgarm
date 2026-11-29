extends SceneTree
## The signs must sit on the camera-facing side of their own stall; they are visual only.
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://sign_fit_test_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Raid").end()
 var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = &"quays"
 raid.stage = 3
 raid.raid_seed = 4243
 raid.show_card = false
 raid.event = ""
 root.add_child(raid)
 for frame in 1200:
  raid.player.set_physics_process(false)
  for enemy in raid.get_node("Enemies").get_children():
   enemy.set_physics_process(false)
   if enemy.get("bt_player") != null: enemy.bt_player.active = false
  await process_frame
  if raid.nav_ready and raid.has_node("QuaysCellsArt"): break
 assert(raid.nav_ready and raid.has_node("QuaysCellsArt"))
 var art: Node3D = raid.get_node("QuaysCellsArt")
 var expected := []
 for cell: Dictionary in raid.layout.cells:
  var trade := str(cell.template)
  if not (trade.contains("fish_market") or trade.contains("chandlers")): continue
  var template: Dictionary = SectionTemplates.TEMPLATES[cell.template]
  for row in 8:
   for col in 8:
    if template.rows[row][col] == "m":
     expected.append(RaidGenerator.cell_center(cell.pos) + Vector3(-10.5+col*3, 1.8, -10.5+row*3+1.62))
 var labels := art.find_children("*", "Label3D", true, false)
 assert(expected.size() > 0 and labels.size() == expected.size())
 for point: Vector3 in expected:
  assert(labels.any(func(label): return label.global_position.distance_to(point) < 0.01), "Sign must be in front of its stall")
 assert(art.find_children("*", "CollisionObject3D", true, false).is_empty())
 raid.queue_free()
 await process_frame
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("QUAYS SIGN FIT TEST PASSED: ", expected.size(), " signs")
 quit()
