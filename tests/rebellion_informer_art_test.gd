extends SceneTree
## Actual choices, stock heads and original job ownership, including late visual attachment.
var failures: Array[String] = []
var raid: Node3D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://informer_art_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for entry in [[&"candle_lane", 2], [&"goldsmiths_walk", 1], [&"treasury", 2]]:
		for choice in [&"hang", &"run", &"keep"]:
			await _case(entry[0], entry[1], choice, false)
	await _case(&"candle_lane", 2, &"hang", true)
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for music: AudioStreamPlayer in root.get_node("Music").find_children("*", "AudioStreamPlayer", true, false): music.stop()
	if FileAccess.file_exists(campaign.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty(): print("REBELLION INFORMER ART TEST PASSED")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _case(district: StringName, stage: int, choice: StringName, late: bool) -> void:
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
	_expect(raid.nav_ready, "Real informer raid finishes navigation")
	var job: Node = raid.rebel_job
	if job == null:
		_expect(false, "District supplies the actual informer job")
		hook.free()
		raid.queue_free()
		await process_frame
		return
	var sign: Node3D = job.section.get_node("InformerSign")
	var original: Array = [job.informer, job.informer.transform, job.informer.get_node("Figure"), job.rope, job.rope.mesh, job.rope.transform, job.talk, job.talk.transform, job.talk.prompt, job.tag, job.tag.text, sign, sign.transform]
	var options: Array = job.options().duplicate(true)
	var shapes: Dictionary = _shapes(raid)
	var sources: Array = get_nodes_in_group("nav_source").duplicate()
	var navigation: NavigationMesh = raid.region.navigation_mesh
	var polygons: int = navigation.get_polygon_count()
	var completions: Array[int] = [0]
	job.done.connect(func() -> void: completions[0] += 1)
	if late:
		job.choose(choice)
		await _idle(0.85)
	raid.add_child(hook)
	for frame in 60:
		await process_frame
		if hook.dressed: break
	var art: Node3D = job.section.get_node_or_null("RebellionInformerArt")
	_expect(art != null, "Existing raid art hook dresses the actual informer")
	if art == null:
		raid.queue_free()
		await process_frame
		return
	_expect(job.options() == options, "Dressing preserves all original choices and costs")
	_expect(_shapes(raid) == shapes and get_nodes_in_group("nav_source") == sources and raid.region.navigation_mesh == navigation and navigation.get_polygon_count() == polygons, "Dressing adds no collision or navigation changes")
	_expect([job.informer, job.informer.get_node("Figure"), job.rope, job.rope.mesh, job.rope.transform, job.talk, job.talk.transform, job.talk.prompt, job.tag, job.tag.text, sign, sign.transform] == [original[0], original[2], original[3], original[4], original[5], original[6], original[7], original[8], original[9], original[10], original[11], original[12]], "Original actors, sign, anchors, labels, prompts and rope resource remain")
	var civilian: Node3D = art.civilian
	var family: String = civilian.model.model.resource_path.get_file().trim_suffix(".glb")
	var stock: Node3D = civilian.model.model.instantiate()
	var stock_head: MeshInstance3D = stock.find_child(family + "_Head", true, false)
	_expect(civilian.head.mesh == stock_head.mesh and civilian.head.skin == stock_head.skin, "Each trade retains its stock head geometry and skin")
	stock.free()
	_expect(civilian.rig.get_bone_count() == 41 and civilian.model.scale.is_equal_approx(Vector3.ONE * 0.78), "Civilian retains the stock rig and normal kit proportions")
	_expect(not civilian.bindings.visible and not civilian.hood.visible, "Informer has no condemned hood or wrist bindings")
	_expect(sign.get_node("TradeSignArt").get_meta("trade") == job.trade(), "Original sign shows the current townsman's trade")
	var meshes: int = job.section.find_children("*", "MeshInstance3D", true, false).size()
	_expect(load("res://scripts/fx/rebellion_informer_art.gd").dress(job) == art and job.section.find_children("*", "MeshInstance3D", true, false).size() == meshes, "Repeated dressing retains a single visual and sign")
	if not late:
		_expect(job.informer.transform == original[1] and not job.complete and job.choice == &"" and not job.talk.visible, "Art preserves the initial guarded job state and position")
		_expect(art.pose == &"idle" and art.letter.visible and not art.rope_art.visible, "Waiting informer wears his cap and holds the letter without a rope")
		job.section.cleared.emit(job.section)
		await process_frame
		_expect(job.talk.visible and not job.talk.spent and art.pose == &"kneeling" and art.letter.visible, "Actual section-cleared state kneels without consuming the interaction")
		var bottom: float = INF
		var lowest_mesh := ""
		for mesh: MeshInstance3D in civilian.find_children("*", "MeshInstance3D", true, false):
			if mesh.is_visible_in_tree():
				for vertex in _vertices(mesh, civilian.rig):
					var height: float = job.informer.to_local(vertex).y
					if height < bottom:
						bottom = height
						lowest_mesh = String(mesh.name)
		var knee_at: Vector3 = job.informer.to_local(civilian.rig.global_transform * civilian.rig.get_bone_global_pose(civilian.rig.find_bone("lowerleg.l")).origin)
		var toe_at: Vector3 = job.informer.to_local(civilian.rig.global_transform * civilian.rig.get_bone_global_pose(civilian.rig.find_bone("foot.l")).origin)
		print("KNEEL FIT ", job.trade(), " bottom=", bottom, " mesh=", lowest_mesh, " knee=", knee_at, " foot=", toe_at)
		_expect(bottom >= -0.035 and bottom < 0.18, "Kneeling skinned clothing and feet meet the floor without sinking")
		job._ask(job.talk)
		var screen: CanvasLayer
		for child in raid.get_children():
			if child.get_script() and child.get_script().resource_path == "res://scripts/ui/informer_choice.gd": screen = child
		_expect(screen != null and paused, "Original choice screen still opens and pauses the raid")
		if screen != null: screen._choose(choice)
		else: paused = false; job.choose(choice)
		await _idle(0.85 if choice == &"hang" else 0.35)
	_expect(job.choice == choice and job.complete and job.talk.spent and completions[0] == 1, "Actual choice completes the job exactly once with its original state")
	job.choose(&"keep" if choice == &"hang" else &"hang")
	_expect(job.choice == choice and completions[0] == 1, "Repeated choice does not alter the outcome or emit another completion")
	_expect(not art.letter.visible, "Letter is put away after the choice")
	if choice == &"hang":
		_expect(job.informer.position.is_equal_approx(job._hang_point) and job.rope.visible and art.rope_art.visible and art.pose == &"hanged", "Original hanging motion reaches its unchanged endpoint with a limp figure")
		_expect(art.loop.global_position.distance_to(civilian.neck_point()) < 0.07, "Visible noose fits the actual stock collar")
		var head_at: Vector3 = civilian.neck_point()
		var foot_at: Vector3 = civilian.rig.global_transform * civilian.rig.get_bone_global_pose(civilian.rig.find_bone("foot.l")).origin
		_expect(foot_at.y < head_at.y - 0.3, "Hanged body is upright with feet below the neck")
		var points: PackedVector3Array = art._rope_points()
		_expect(points[0].distance_to(job.rope.to_global(Vector3(0, 0.25, 0))) < 0.002, "Visible cord retains the original upper rope anchor")
		for i in art.cords.size():
			var cord: MeshInstance3D = art.cords[i]
			_expect(cord.to_global(Vector3(0, -0.5, 0)).distance_to(points[i]) < 0.002 and cord.to_global(Vector3(0, 0.5, 0)).distance_to(points[i + 1]) < 0.002, "Cord cylinder caps meet their world endpoints without inherited scaling")
	else:
		_expect(art.pose == (&"running" if choice == &"run" else &"walking") and not job.rope.visible and not art.rope_art.visible, "Run and keep use separate stock movement clips without a hanging rope")
		_expect(job.informer.position.distance_to(original[1].origin) > 0.05, "Original walk-off tween moves the existing informer parent")
		Engine.time_scale = 12.0
		for frame in 1200:
			_freeze()
			await process_frame
			if not job.informer.visible: break
		Engine.time_scale = 1.0
		_expect(not job.informer.visible and not civilian.is_visible_in_tree(), "Original escape cleanup hides the dressed figure with its parent")
	var reference: WeakRef = weakref(art)
	raid.queue_free()
	await process_frame
	await process_frame
	_expect(reference.get_ref() == null, "Scene cleanup frees the visual observer and its rig")
	print("INFORMER ART CASE ", district, " ", choice, " late=", late)

func _shapes(parent: Node) -> Dictionary:
	var result: Dictionary = {}
	for shape: CollisionShape3D in parent.find_children("*", "CollisionShape3D", true, false):
		result[shape.get_instance_id()] = [shape.shape, shape.transform]
	return result

func _vertices(mesh: MeshInstance3D, rig: Skeleton3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	for surface in mesh.mesh.get_surface_count():
		var arrays: Array = mesh.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var influences: int = weights.size() / vertices.size()
		for i in vertices.size():
			var world: Vector3 = mesh.global_transform * vertices[i]
			if mesh.skin and influences > 0:
				world = Vector3.ZERO
				for j in influences:
					var weight: float = weights[i * influences + j]
					if weight <= 0.0: continue
					var bind: int = bones[i * influences + j]
					var bone_name: StringName = mesh.skin.get_bind_name(bind)
					var bone: int = rig.find_bone(bone_name) if bone_name != &"" else mesh.skin.get_bind_bone(bind)
					world += (rig.global_transform * rig.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind) * vertices[i]) * weight
			result.append(world)
	return result

func _idle(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < until:
		_freeze()
		await process_frame

func _freeze() -> void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false

func _expect(ok: bool, message: String) -> void:
	if not ok and message not in failures: failures.append(message)
