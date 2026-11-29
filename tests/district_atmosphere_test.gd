extends SceneTree
const IDS := [&"quays", &"tanners_row", &"shambles", &"candle_lane", &"weavers_steps", &"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep", &"saltmarket"]
const EXPECTED := {&"quays": ["Mist", "Gull"], &"tanners_row": ["Flies", "Steam", "Laundry", "TorchSmoke"], &"shambles": ["Laundry", "TorchSmoke"], &"candle_lane": ["Laundry", "TorchSmoke"], &"weavers_steps": ["Laundry", "TorchSmoke", "DyeRunoff"], &"goldsmiths_walk": ["Moths"], &"bourse": ["Moths"], &"lindenhall": ["Moths"], &"outer_ward": ["Banner", "TorchSmoke"], &"treasury": ["Banner", "TorchSmoke"], &"keep": ["Banner", "TorchSmoke"]}
var raid: Node3D
var test_seed := 4243
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="): test_seed = int(arg.trim_prefix("--seed="))
	_run.call_deferred()
func _run() -> void:
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://atmosphere_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Raid").end()
	for id in IDS:
		raid = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = id
		raid.raid_seed = test_seed
		raid.stage = 3
		raid.show_card = false
		raid.event = ""
		root.add_child(raid)
		current_scene = raid
		var initial := raid.get_node_or_null("NightEnvironment/DistrictAtmosphere")
		if initial: initial.free()
		for frame in 1200:
			_freeze()
			await process_frame
			if raid.nav_ready: break
		assert(raid.nav_ready, "nav bake failed for " + String(id))
		var before := _snapshot()
		load("res://scripts/raid/district_sky.gd").apply(raid.get_node("NightEnvironment"), id)
		await process_frame
		await process_frame
		var fx := raid.get_node_or_null("NightEnvironment/DistrictAtmosphere")
		if not EXPECTED.has(id):
			assert(fx == null)
		else:
			assert(fx and fx.finished, "atmosphere not ready for " + String(id))
			assert(fx.find_children("*", "CollisionObject3D", true, false).is_empty())
			assert(fx.find_children("*", "CollisionShape3D", true, false).is_empty())
			assert(fx.find_children("*", "NavigationRegion3D", true, false).is_empty())
			assert(fx.find_children("*", "GPUParticles3D", true, false).size() <= 8)
			for label: String in EXPECTED[id]:
				if label in ["Flies", "Steam"] and not _has_template(&"tannery_yard"): continue
				if label == "Laundry": continue # Unsafe spans are intentionally skipped.
				assert(not fx.find_children(label + "*", "Node3D", true, false).is_empty(), "Missing " + label + " for " + String(id))
			for line in fx.find_children("LaundryLine*", "MeshInstance3D", true, false):
				assert(fx._laundry_clear_of_flames(raid, fx.to_local(line.global_position)), "Laundry too close to a wall flame")
			if id in [&"tanners_row", &"shambles", &"candle_lane", &"weavers_steps"]:
				var safe_lines := 0
				for cell: Dictionary in raid.layout.cells:
					if cell.template == &"lowtown_alley" and fx._laundry_clear_of_flames(raid, RaidGenerator.cell_center(cell.pos) + Vector3(0, 3.35, -8.9)):
						safe_lines += 1
				assert(fx.find_children("LaundryLine*", "MeshInstance3D", true, false).size() == mini(safe_lines, 2), "Safe alleys should receive laundry")
				if not fx._laundry_groups.is_empty():
					var group: Dictionary = fx._laundry_groups[0]
					var player_position: Vector3 = raid.player.global_position
					raid.player.global_position = fx.to_global(group.at)
					fx._update_laundry_visibility()
					for piece: Node3D in group.pieces: assert(not piece.visible, "Nearby actor must not be hidden by laundry")
					raid.player.global_position = player_position
					fx._update_laundry_visibility()
			# A nearby and a distant existing torch must make opposite decisions.
			for fire in raid.get_children():
				if fire.get_script() != preload("res://scripts/fx/fire_fx.gd"): continue
				var flame: Vector3 = fx.to_local(fire.global_position)
				assert(not fx._laundry_clear_of_flames(raid, flame + Vector3(0, 1, 0)))
				assert(fx._laundry_clear_of_flames(raid, flame + Vector3(500, 1, 500)))
				break
			assert(fx._puffs.size() <= 18 and fx._mist.size() <= 3 and fx._birds.size() <= 2)
			if not fx._moving.is_empty():
				var mover: Node3D = fx._moving[0]
				var original := mover.position
				fx._process(0.2)
				assert(not mover.position.is_equal_approx(original), "Visual animation did not advance")
			var count := fx.get_child_count()
			load("res://scripts/raid/district_sky.gd").apply(raid.get_node("NightEnvironment"), id)
			assert(raid.get_node("NightEnvironment/DistrictAtmosphere") == fx and fx.get_child_count() == count)
		assert(before == _snapshot(), "Atmosphere changed gameplay geometry or navigation for " + String(id))
		assert(raid.region.navigation_mesh.get_polygon_count() > 0)
		print("ATMOSPHERE PASSED ", id, " children=", fx.get_child_count() if fx else 0, " laundry=", fx.find_children("LaundryLine*", "MeshInstance3D", true, false).size() if fx else 0)
		raid.queue_free()
		await process_frame
		await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("ATMOSPHERE TEST PASSED")
	quit()
func _has_template(template: StringName) -> bool:
	return raid.layout.cells.any(func(cell: Dictionary) -> bool: return cell.template == template)
func _snapshot() -> Array:
	var nav: NavigationMesh = raid.region.navigation_mesh
	var result: Array = [raid.layout.duplicate(true), nav.vertices, get_nodes_in_group("nav_source").duplicate()]
	for i in nav.get_polygon_count(): result.append(nav.get_polygon(i))
	for shape in raid.find_children("*", "CollisionShape3D", true, false):
		result.append([shape, shape.shape, shape.global_transform, shape.disabled])
	for area in raid.find_children("*", "Area3D", true, false):
		result.append([area, area.global_transform, area.monitoring, area.monitorable])
	return result
func _freeze() -> void:
	if raid.player: raid.player.set_physics_process(false)
	for actor in raid.get_node("Enemies").get_children():
		actor.set_physics_process(false)
		if actor.get("bt_player") != null: actor.bt_player.active = false
