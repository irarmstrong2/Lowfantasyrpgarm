extends "res://tests/townsfolk_art_test.gd"
## Stock figure identity, suspended limbs and collar fit under the original sway.
var families: Dictionary = {}

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://gibbet_art_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for district in DistrictData.DISTRICTS: await _gibbet_case(district, 4242, false)
	for number in [77, 1701, 2, 3]:
		if families.size() == 4: break
		await _gibbet_case(&"shambles", number, false)
	_expect(families.size() == 4, "Naturally generated fixtures cover all four stock character families")
	await _gibbet_case(&"quays", 4242, true)
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for sound in root.get_node("Music").find_children("*", "AudioStreamPlayer", true, false): sound.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty(): print("STREET GIBBET ART TEST PASSED")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _gibbet_case(district: StringName, number: int, freed: bool) -> void:
	var campaign: Node = root.get_node("Campaign")
	var old_hold: int = campaign.hold[district]
	campaign.hold[district] = 0 if freed else campaign.START_HOLD
	root.get_node("Raid").end()
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = number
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
	_expect(raid.nav_ready, "Actual gibbet raid finishes navigation")
	var body: Node3D = raid.world.street.gibbet
	var shapes: Dictionary = _shapes(raid)
	var sources: Array = get_nodes_in_group("nav_source").duplicate()
	var navigation: NavigationMesh = raid.region.navigation_mesh
	var polygons: int = navigation.get_polygon_count()
	if freed:
		raid.add_child(hook)
		for frame in 60:
			await process_frame
			if hook.dressed: break
		_expect(body == null and raid.find_children("StreetGibbetArt", "", true, false).is_empty(), "Freed streets receive no gibbet or gibbet dressing")
		_expect(load("res://scripts/fx/street_gibbet_art.gd").dress(null) == null, "Missing fixtures are a safe no-op")
	else:
		_expect(body != null, "Occupied street retains its existing gibbet")
		if body == null:
			hook.free()
			raid.queue_free()
			await process_frame
			campaign.hold[district] = old_hold
			return
		var pivot: Node3D = body.get_node("Hanged")
		var wrapper: Node3D
		var board: Node3D
		var label: Label3D
		var rope: MeshInstance3D
		for child in pivot.get_children():
			if child.get("costume") == &"hanged": wrapper = child
			if child is MeshInstance3D: rope = child
			for words in child.get_children():
				if words is Label3D and words.text == "TRAITOR":
					label = words
					board = child
		var timbers: Array = []
		for child in body.get_children():
			if child is MeshInstance3D: timbers.append([child, child.mesh, child.transform])
		var meshes: Array = []
		for mesh: MeshInstance3D in wrapper._instance.find_children("*", "MeshInstance3D", true, false):
			var materials: Array = []
			for surface in mesh.mesh.get_surface_count(): materials.append(mesh.get_active_material(surface))
			meshes.append([mesh, mesh.mesh, mesh.skin, mesh.transform, mesh.get_parent(), mesh.visible, materials])
		var original: Array = [body.transform, pivot.position, pivot.scale, wrapper._instance, wrapper.model, wrapper.transform, wrapper._tree, wrapper._player, wrapper.idle_animation, rope.mesh, rope.transform, board.position, label, label.transform, label.text]
		var original_rig: Skeleton3D = wrapper._instance.find_child("Skeleton3D", true, false)
		var original_neck := pivot.to_local(original_rig.global_transform * original_rig.get_bone_global_pose(original_rig.find_bone("head")).origin)
		families[wrapper.model.resource_path.get_file().get_basename()] = true
		raid.add_child(hook)
		for frame in 60:
			await process_frame
			if hook.dressed: break
		var art: Node3D = body.get_node_or_null("StreetGibbetArt")
		_expect(art != null, "Actual raid art hook finishes the original gibbet")
		if art != null:
			_expect([body.transform, pivot.position, pivot.scale, wrapper._instance, wrapper.model, wrapper._tree, wrapper._player, rope.mesh, rope.transform, label, label.transform, label.text] == [original[0], original[1], original[2], original[3], original[4], original[6], original[7], original[9], original[10], original[12], original[13], original[14]], "Original fixture, rig, rope and lettering remain")
			_expect(not wrapper._tree.active and not wrapper.is_processing() and art.rig.get_bone_count() == 41, "A frozen hanging pose cannot be overwritten by the lying animation")
			_expect(pivot.to_local(art.neck_point()).distance_to(original_neck) < 0.001 and wrapper.scale.is_equal_approx(original[5].basis.get_scale()), "Reposing retains the neck suspension point and original figure scale")
			for side in ["l", "r"]:
				for pair in [["upperarm.", "lowerarm."], ["lowerarm.", "hand."], ["upperleg.", "lowerleg."], ["lowerleg.", "foot."]]:
					var upper := art.rig.get_bone_global_pose(art.rig.find_bone(pair[0] + side)).origin as Vector3
					var lower := art.rig.get_bone_global_pose(art.rig.find_bone(pair[1] + side)).origin as Vector3
					_expect((lower - upper).normalized().dot(Vector3.DOWN) > 0.97, "Hanging arms and legs point down without folding under the head")
			for saved: Array in timbers:
				_expect([saved[0].mesh, saved[0].transform] == saved.slice(1), "Original timber geometry and transforms are retained")
			for saved: Array in meshes:
				var mesh: MeshInstance3D = saved[0]
				var materials: Array = []
				for surface in mesh.mesh.get_surface_count(): materials.append(mesh.get_active_material(surface))
				_expect([mesh.mesh, mesh.skin, mesh.transform, mesh.get_parent(), mesh.visible, materials] == saved.slice(1), "Every original character mesh, skin and active material is unchanged")
			_expect(art.wrapper == wrapper and art.pivot == pivot and art.board == board and art.label == label and art.rope == rope, "Dressing references the existing figure and placard")
			_expect(is_equal_approx(board.position.x, original[11].x) and is_equal_approx(board.position.y, original[11].y) and board.position.z >= original[11].z, "Only the placard's forward mounting can move")
			_expect(rope.transparency == 1.0 or not rope.is_visible_in_tree(), "The original square rope is retained as an invisible anchor")
			var count: int = body.find_children("*", "MeshInstance3D", true, false).size()
			_expect(load("res://scripts/fx/street_gibbet_art.gd").dress(body) == art and body.find_children("*", "MeshInstance3D", true, false).size() == count, "Repeated dressing adds no duplicate cords or figure")
			var angle: float = pivot.rotation.y
			paused = true
			for yaw in [-0.35, 0.0, 0.35]:
				pivot.rotation.y = yaw
				art._process(0.0)
				_check_gibbet_fit(art)
			pivot.rotation.y = angle
			art._process(0.0)
			paused = false
			var swayed := false
			for sample in 8:
				await create_timer(0.04).timeout
				swayed = swayed or not is_equal_approx(pivot.rotation.y, angle)
			_expect(swayed, "Original sway tween continues after dressing: " + String(district))
			_expect(art.loop.global_position.distance_to(art._collar()) < 0.015, "Live rope follows the existing sway without detaching")
			var reference: WeakRef = weakref(art)
			_expect(_shapes(raid) == shapes and get_nodes_in_group("nav_source") == sources and raid.region.navigation_mesh == navigation and navigation.get_polygon_count() == polygons, "Gibbet finish changes no collision or baked navigation")
			raid.queue_free()
			await process_frame
			await process_frame
			_expect(reference.get_ref() == null, "Raid cleanup frees the gibbet finish with the original fixture")
			campaign.hold[district] = old_hold
			print("GIBBET ART CASE ", district, " seed=", number)
			return
	_expect(_shapes(raid) == shapes and get_nodes_in_group("nav_source") == sources and raid.region.navigation_mesh == navigation, "No-op dressing preserves physics and navigation")
	raid.queue_free()
	await process_frame
	await process_frame
	campaign.hold[district] = old_hold

func _check_gibbet_fit(art: Node3D) -> void:
	_expect(art.loop.global_position.distance_to(art.neck_point()) < 0.06 and art.loop.global_position.distance_to(art._collar()) < 0.001, "Noose meets the actual posed stock collar")
	var chest: Vector3 = art.rig.global_transform * art.rig.get_bone_global_pose(art.rig.find_bone("chest")).origin
	_expect(art.loop.global_basis.y.dot((art.neck_point() - chest).normalized()) > 0.999, "Noose follows the actual neck angle")
	var points: PackedVector3Array = art._rope_points()
	_expect(points[0].distance_to(art.rope.to_global(Vector3(0, 0.375, 0))) < 0.001, "Fitted cord retains the original beam anchor")
	for i in art.cords.size():
		var cord: MeshInstance3D = art.cords[i]
		_expect(cord.to_global(Vector3(0, -0.5, 0)).distance_to(points[i]) < 0.001 and cord.to_global(Vector3(0, 0.5, 0)).distance_to(points[i + 1]) < 0.001, "World-space cord caps meet under both sway extremes")
	_expect(absf(points[-1].distance_to(art.loop.global_position) - 0.245) < 0.001, "Cord meets the noose ring rather than its centre")
	_expect(art.ties.size() == 2 and art.board.get_parent() == art.pivot, "Placard retains its original parent and two fitted suspension cords")
