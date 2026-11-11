extends "res://tests/rebellion_stores_art_test.gd"
## Reuses scene-freeze, bounds and cleanup helpers; runs only the armoury cases below.

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://racks_art_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for district in [&"tanners_row", &"outer_ward"]:
		await _case(district, 2, false)
		await _case(district, 2, true)
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for music: AudioStreamPlayer in root.get_node("Music").find_children("*", "AudioStreamPlayer", true, false): music.stop()
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty(): print("REBELLION RACKS ART TEST PASSED")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _case(district: StringName, stage: int, late: bool) -> void:
	root.get_node("Raid").end()
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.stage = stage
	raid.raid_seed = 77
	raid.event = ""
	raid.show_card = false
	var hook: Node3D = raid.get_node("RaidWorldArt")
	hook.owner = null
	raid.remove_child(hook)
	root.add_child(raid)
	current_scene = raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready: break
	_expect(raid.nav_ready, "Real armoury raid finishes navigation")
	var job: Node = raid.rebel_job
	if job == null or job.get_script().resource_path != "res://scripts/raid/armoury_job.gd":
		_expect(false, "District supplies its actual armoury job")
		hook.free()
		raid.queue_free()
		await process_frame
		return
	job.set_process(false) # Advance the original reinforcement timer explicitly below.
	_expect(job.racks.size() == 4, "Original operation retains four racks")
	var original: Array = []
	for rack: Node3D in job.racks:
		var meshes: Array = []
		for mesh: MeshInstance3D in rack.find_children("*", "MeshInstance3D", true, false): meshes.append([mesh, mesh.mesh, mesh.transform, mesh.get_parent()])
		original.append([rack, rack.transform, rack.get_parent(), rack.prompt, rack.get_node("Arms"), rack.get_node("Arms").transform, rack.get_node("Bar"), rack.get_node("Bar").transform, _shapes(rack), meshes])
	var completions: Array[int] = [0]
	job.done.connect(func() -> void: completions[0] += 1)
	if late:
		await _enter_and_clear(job.section)
		job.racks[0].interact(raid.player)
		_freeze()
		await process_frame
	var shapes: Dictionary = _shapes(raid)
	var sources: Array = get_nodes_in_group("nav_source").duplicate()
	var navigation: NavigationMesh = raid.region.navigation_mesh
	var polygons: int = navigation.get_polygon_count()
	var state: Array = [job.opened, job.waves, job.next_wave, job.section.living_count()]
	raid.add_child(hook)
	for frame in 60:
		await process_frame
		if hook.dressed: break
	_expect(_shapes(raid) == shapes and get_nodes_in_group("nav_source") == sources and raid.region.navigation_mesh == navigation and navigation.get_polygon_count() == polygons, "Rack art changes no collision or baked navigation")
	_expect([job.opened, job.waves, job.next_wave, job.section.living_count()] == state and not job.complete, "Dressing changes no opening, wave, timer or completion state")
	var arts: Array[Node3D] = []
	for i in job.racks.size():
		var rack: Node3D = job.racks[i]
		var saved: Array = original[i]
		_expect([rack, rack.transform, rack.get_parent(), rack.prompt, rack.get_node("Arms"), rack.get_node("Arms").transform, rack.get_node("Bar"), rack.get_node("Bar").transform, _shapes(rack)] == saved.slice(0, 9), "Original rack, arms, lock bar, prompt, transforms and collider remain")
		for data: Array in saved[9]:
			var mesh: MeshInstance3D = data[0]
			_expect([mesh.mesh, mesh.transform, mesh.get_parent()] == data.slice(1), "Original rack mesh resources and parentage remain unchanged")
		var art: Node3D = rack.get_node_or_null("RebellionRacksArt")
		_expect(art != null, "Existing raid art hook dresses every original rack")
		if art == null: continue
		arts.append(art)
		_expect(art.arms_art.get_parent() == rack.get_node("Arms") and art.bar_art.get_parent() == rack.get_node("Bar"), "Weapons and chain inherit original gameplay visibility")
		_expect(art.weapons.size() == 5, "Each rack keeps five stored polearms")
		var bills := 0
		for weapon: Node3D in art.weapons:
			if weapon.get_meta("kind") == "bill": bills += 1
			_expect(art.arms_art.is_ancestor_of(weapon), "Every new weapon belongs under original Arms")
			if not rack.spent:
				_weapon_fit(weapon, rack)
				for rail: MeshInstance3D in art.frame.find_children("*", "MeshInstance3D", true, false):
					if not rail.mesh is BoxMesh or rail.mesh.size.x < 1.9: continue
					var timber: AABB = rack.global_transform.affine_inverse() * rail.global_transform * rail.get_aabb()
					for part: MeshInstance3D in weapon.find_children("*", "MeshInstance3D", true, false):
						var steel_or_haft: AABB = rack.global_transform.affine_inverse() * part.global_transform * part.get_aabb()
						_expect(not timber.intersects(steel_or_haft), "Stored blades and shafts clear both replacement timber crossrails")
		_expect(bills == (3 if district == &"outer_ward" else 0), "Ward racks reuse three approved bills; Tanners keeps its pikes")
		if not rack.spent:
			var bounds: AABB = _bounds(rack, rack)
			_expect(bounds.position.x >= -1.055 and bounds.end.x <= 1.055 and bounds.position.z >= -0.255 and bounds.end.z <= 0.255 and bounds.end.y <= 2.055, "Closed rack fits its existing full weapon envelope")
		_check_rack(art, rack.spent)
	var count: int = job.section.find_children("*", "MeshInstance3D", true, false).size()
	_expect(load("res://scripts/fx/rebellion_racks_art.gd").dress(job) == arts and job.section.find_children("*", "MeshInstance3D", true, false).size() == count, "Repeated dressing adds no duplicate weapons or locks")
	if not late:
		await _enter_and_clear(job.section)
		job.racks[0].interact(raid.player)
		_freeze()
		await process_frame
	_expect(job.opened == 1 and job.waves == 1 and job.section.living_count() == job.WAVE, "First actual opening brings the original garrison wave")
	job._process(job.WAVE_EVERY + 0.1)
	_expect(job.waves == 2 and job.section.living_count() == job.WAVE * 2, "Original timer still brings the second wave while racks remain closed")
	for rack: Node3D in job.racks:
		if rack.can_interact(): rack.interact(raid.player)
		var art: Node3D = rack.get_node_or_null("RebellionRacksArt")
		if art != null: _check_rack(art, true)
	job._process(job.WAVE_EVERY + 0.1)
	_expect(job.opened == 4 and job.waves == 2 and job.section.living_count() == job.WAVE * 2 and not job.complete, "All four openings stop more waves but still require the original fight")
	await _clear(job.section)
	_expect(job.complete and completions[0] == 1 and raid.objective_done(), "Original cleared signal completes the armoury job exactly once")
	for i in job.racks.size(): _expect(_shapes(job.racks[i]) == original[i][8], "Opening preserves each rack collider")
	_expect(raid.region.navigation_mesh == navigation and navigation.get_polygon_count() == polygons, "Opened racks retain baked navigation")
	var references: Array[WeakRef] = []
	for art in arts: references.append(weakref(art))
	raid.queue_free()
	await process_frame
	await process_frame
	for reference in references: _expect(reference.get_ref() == null, "Scene cleanup frees rack art")
	print("RACKS ART CASE ", district, " late=", late)

func _check_rack(art: Node3D, opened: bool) -> void:
	_expect(art.frame.is_visible_in_tree() and art.arms_art.is_visible_in_tree() == (not opened) and art.bar_art.is_visible_in_tree() == (not opened), "Opening leaves the frame while hiding its arms and lock")
	for weapon: Node3D in art.weapons: _expect(weapon.is_visible_in_tree() == (not opened), "No stored weapon remains floating after opening")

func _weapon_fit(weapon: Node3D, rack: Node3D) -> void:
	var bounds: AABB = _bounds(weapon, rack)
	_expect(bounds.position.y >= 0.04 and bounds.end.y >= 1.85 and bounds.end.y <= 2.055, "Stored weapon stands on its butt with its tip at full rack height")
	var top_width := AABB()
	var foot_width := AABB()
	var has_top := false
	var has_foot := false
	for mesh: MeshInstance3D in weapon.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree(): continue
		var box: AABB = rack.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		if box.end.y >= bounds.position.y + bounds.size.y * 0.76:
			top_width = box if not has_top else top_width.merge(box)
			has_top = true
		if box.position.y <= bounds.position.y + bounds.size.y * 0.20:
			foot_width = box if not has_foot else foot_width.merge(box)
			has_foot = true
	_expect(has_top and has_foot and maxf(top_width.size.x, top_width.size.z) > maxf(foot_width.size.x, foot_width.size.z) * 1.15, "Wider steel head sits above the narrow haft instead of upside down")
