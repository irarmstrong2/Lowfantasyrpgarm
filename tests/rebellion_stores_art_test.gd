extends SceneTree
## Real stores retain their interactions, reinforcement waves and opened-state ownership.
var failures: Array[String] = []
var raid: Node3D

func _initialize() -> void: _run.call_deferred()

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://stores_art_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for entry in [[&"bourse", 2, false], [&"shambles", 1, false], [&"lindenhall", 2, false], [&"bourse", 2, true]]:
		await _case(entry[0], entry[1], entry[2])
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for music: AudioStreamPlayer in root.get_node("Music").find_children("*", "AudioStreamPlayer", true, false): music.stop()
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty(): print("REBELLION STORES ART TEST PASSED")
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
	_expect(raid.nav_ready, "Real ration raid finishes navigation")
	var job: Node = raid.rebel_job
	if job == null or job.get_script().resource_path != "res://scripts/raid/bread_job.gd":
		_expect(false, "District supplies its actual stores job")
		hook.free()
		raid.queue_free()
		await process_frame
		return
	_expect(job.stores.size() == 3, "Original operation retains three stores")
	var original: Array = []
	for store: Node3D in job.stores:
		var meshes: Array = []
		for mesh: MeshInstance3D in store.find_children("*", "MeshInstance3D", true, false): meshes.append([mesh, mesh.mesh, mesh.transform, mesh.get_parent()])
		original.append([store, store.transform, store.get_parent(), store.prompt, store.get_node("Top"), store.get_node("Top").transform, _shapes(store), meshes])
	var completions: Array[int] = [0]
	job.done.connect(func() -> void: completions[0] += 1)
	if late:
		await _enter_and_clear(job.section)
		job.stores[0].interact(raid.player)
		_freeze()
		await process_frame
	var shapes: Dictionary = _shapes(raid)
	var sources: Array = get_nodes_in_group("nav_source").duplicate()
	var navigation: NavigationMesh = raid.region.navigation_mesh
	var polygons: int = navigation.get_polygon_count()
	var before_count: int = job.opened
	var before_living: int = job.section.living_count()
	raid.add_child(hook)
	for frame in 60:
		await process_frame
		if hook.dressed: break
	_expect(_shapes(raid) == shapes and get_nodes_in_group("nav_source") == sources and raid.region.navigation_mesh == navigation and navigation.get_polygon_count() == polygons, "Art keeps existing collision, sources and baked navigation")
	_expect(job.opened == before_count and job.section.living_count() == before_living and not job.complete, "Dressing neither opens stores nor spawns or clears enemies")
	var arts: Array[Node3D] = []
	for i in job.stores.size():
		var store: Node3D = job.stores[i]
		var saved: Array = original[i]
		var art: Node3D = store.get_node_or_null("RebellionStoresArt")
		_expect(art != null, "Actual raid hook dresses every original store")
		if art == null: continue
		arts.append(art)
		_expect([store, store.transform, store.get_parent(), store.prompt, store.get_node("Top"), store.get_node("Top").transform, _shapes(store)] == saved.slice(0, 7), "Original store, top, prompt, transforms and collider remain")
		for mesh_data: Array in saved[7]:
			var mesh: MeshInstance3D = mesh_data[0]
			_expect([mesh.mesh, mesh.transform, mesh.get_parent()] == mesh_data.slice(1), "Placeholder mesh resources and parentage remain unchanged")
		_expect(art.top_art.get_parent() == store.get_node("Top"), "Sealed sack visibility is inherited from the original Top")
		_expect(is_equal_approx(art.floor_y, 0.0375), "Current dungeon wood-floor asset supplies its real 3.75 cm top")
		_check_art(art, store.spent, district)
		if not store.spent:
			var bounds: AABB = _bounds(store, store)
			_expect(bounds.position.x >= -0.855 and bounds.end.x <= 0.855 and bounds.position.z >= -0.755 and bounds.end.z <= 0.755 and bounds.end.y <= 1.25, "Closed goods remain in the original pallet footprint and height")
	var mesh_count: int = job.section.find_children("*", "MeshInstance3D", true, false).size()
	var again: Array[Node3D] = load("res://scripts/fx/rebellion_stores_art.gd").dress(job, hook._floor_y)
	_expect(again == arts and job.section.find_children("*", "MeshInstance3D", true, false).size() == mesh_count, "Repeated dressing adds no duplicate goods or observers")
	if not late: await _enter_and_clear(job.section)
	for i in job.stores.size():
		var store: Node3D = job.stores[i]
		if not store.can_interact(): continue
		var living: int = job.section.living_count()
		var opened: int = job.opened
		store.interact(raid.player)
		_freeze()
		await process_frame
		_expect(job.opened == opened + 1 and job.section.living_count() == living + job.WAVE, "Each actual interaction opens one store and brings the original reinforcement wave")
		_expect(store.spent and not store.can_interact() and not store.get_node("Top").visible, "Gameplay consumes the interaction and hides its Top")
		var art: Node3D = store.get_node_or_null("RebellionStoresArt")
		if art != null:
			_check_art(art, true, district)
			var contents: AABB = _bounds(art.opened_art, store)
			_expect(contents.position.x >= -0.91 and contents.end.x <= 1.31 and contents.position.z >= -0.76 and contents.end.z <= 2.01, "Opened contents stay within the existing pallet and spill envelope")
		_expect(not job.complete and completions[0] == 0, "Opening stores alone does not complete the fight")
	_expect(job.opened == 3 and job.section.living_count() == job.WAVE * 3, "All three openings preserve the full original counterattack")
	await _clear(job.section)
	_expect(job.complete and completions[0] == 1 and raid.objective_done(), "Original cleared signal completes the opened stores job exactly once")
	for i in job.stores.size(): _expect(_shapes(job.stores[i]) == original[i][6], "Opening changes no store collision")
	_expect(raid.region.navigation_mesh == navigation and navigation.get_polygon_count() == polygons, "Open stores retain the original baked navigation")
	var references: Array[WeakRef] = []
	for art in arts: references.append(weakref(art))
	raid.queue_free()
	await process_frame
	await process_frame
	for reference in references: _expect(reference.get_ref() == null, "Scene cleanup frees store art and its callbacks")
	print("STORES ART CASE ", district, " late=", late)

func _check_art(art: Node3D, opened: bool, district: StringName) -> void:
	_expect(art.opened_art.visible == opened and art.top_art.is_visible_in_tree() == (not opened), "Replacement art follows the original closed/open state")
	if district == &"shambles":
		_expect(art.flour == null, "Salted-ration store is not turned into a flour store")
	else:
		_expect(art.flour != null, "Grain and mixed-larder stores retain a shallow flour spill")
		if art.flour != null and opened:
			var height: float = art.store.to_local(art.flour.global_position).y
			_expect(is_equal_approx(height, art.floor_y + 0.016) and art.flour.mesh is PlaneMesh, "Powder lies on the real floor with only a small anti-flicker offset")
	if opened:
		_expect(art.original_spill != null and not art.original_spill.visible, "Only the existing generic floating spill is hidden")
		if art.original_spill != null:
			var disc: CylinderMesh = art.original_spill.mesh
			_expect(is_equal_approx(disc.top_radius, 1.1) and is_equal_approx(disc.height, 0.01) and art.original_spill.position.is_equal_approx(Vector3(0.2, 0.13, 0.9)), "The original spill resource and transform are retained")

func _enter_and_clear(section: Node3D) -> void:
	section._on_body_entered(raid.player)
	_freeze()
	await process_frame
	await _clear(section)

func _clear(section: Node3D) -> void:
	for enemy in section.enemies.duplicate():
		if is_instance_valid(enemy) and enemy.is_alive():
			enemy.health = 0.0
			enemy._die()
	_freeze()
	await process_frame
	await process_frame

func _bounds(parent: Node3D, space: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mesh: MeshInstance3D in parent.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree(): continue
		var box: AABB = space.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result

func _shapes(parent: Node) -> Dictionary:
	var result: Dictionary = {}
	for shape: CollisionShape3D in parent.find_children("*", "CollisionShape3D", true, false): result[shape.get_instance_id()] = [shape.shape, shape.transform]
	return result

func _freeze() -> void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false

func _expect(ok: bool, message: String) -> void:
	if not ok and message not in failures: failures.append(message)
