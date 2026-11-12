extends SceneTree
## District residue is local to selected raids and follows the existing rain setting.

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://district_surfaces_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Raid").end()
	var grim := load("res://scripts/fx/grim_surfaces.gd")
	for district: StringName in [&"saltmarket", &"tanners_row", &"shambles", &"quays", &"candle_lane", &"weavers_steps", &"goldsmiths_walk"]:
		var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = district
		raid.raid_seed = 100
		raid.show_card = false
		root.add_child(raid)
		# The dressing waits for the navmesh bake before it swaps any meshes.
		for i in 600:
			await process_frame
			if raid.nav_ready and i > 1:
				break
		await process_frame
		await process_frame
		var dressing: Node = raid.get_node("DistrictSurfaces")
		if district == &"goldsmiths_walk":
			_expect(dressing._materials.is_empty(), "other districts have no added surface treatment")
			_expect(not raid.has_node("DistrictWorkplaceProps"), "other districts receive no trade props")
		else:
			_expect(not dressing._materials.is_empty(), "%s receives its own materials" % district)
			var has_work := true
			if district == &"weavers_steps":
				has_work = raid.layout.cells.any(func(cell: Dictionary) -> bool: return cell.template == &"dye_works")
			_expect(dressing._work_sites.is_empty() != has_work, "%s marks only existing work areas" % district)
			var props := raid.get_node_or_null("DistrictWorkplaceProps")
			if district in [&"quays", &"candle_lane", &"weavers_steps"]:
				_expect(props == null, "%s treatment adds no props" % district)
			else:
				_expect(props != null and props.get_child_count() > 0, "%s has workplace props" % district)
			if props:
				_expect(props.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s props do not add collision" % district)
			for material: ShaderMaterial in dressing._materials.values():
				_expect(material.get_shader_parameter("district_deposit_strength") > 0.0, "%s residue is enabled" % district)
				_expect(material.get_shader_parameter("district_work_site_count") == dressing._work_sites.size(), "%s materials receive the work areas" % district)
			grim.set_rain(1.0)
			dressing._process(0.0)
			for material: ShaderMaterial in dressing._materials.values():
				_expect(is_equal_approx(material.get_shader_parameter("rain"), 1.0), "%s surfaces follow rain" % district)
			grim.set_rain(0.0)
		raid.queue_free()
		await process_frame
	if FileAccess.file_exists(campaign.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty():
		print("DISTRICT SURFACES TEST PASSED")
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
