extends SceneTree
## Real generated raids: surface ownership, original geometry, actor materials and baked nav.
var failures: Array[String] = []
var subject: StringName = &"candle_lane"
var work_template: StringName = &"candle_works"
var work_markers := "qT"
var wear_kind := 5
var review_name := "CANDLE"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://%s_surface_art_%d.json" % [subject, Time.get_ticks_usec()]
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for spec in [[subject,4243],[subject,4242],[subject,100],[&"goldsmiths_walk",4243]]:
		await _case(spec[0],spec[1])
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for music: AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false): music.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty(): print(review_name + " SURFACE ART TEST PASSED")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _case(district: StringName, raid_seed: int) -> void:
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = raid_seed
	raid.event = ""
	raid.show_card = false
	# Hold only the art node until the real navigation bake and world dressing have completed.
	var dressing: Node = raid.get_node("DistrictSurfaces")
	dressing.owner = null
	raid.remove_child(dressing)
	root.add_child(raid)
	for frame in 900:
		raid.player.set_physics_process(false)
		for enemy in raid.get_node("Enemies").get_children():
			enemy.set_physics_process(false)
			if enemy.get("bt_player") != null: enemy.bt_player.active = false
		await process_frame
		if _art_ready(raid) and frame > 3: break
	_expect(_art_ready(raid),"Real raid finishes navigation, landmarks and deferred Quays cells before snapshots")
	var nav: NavigationMesh = raid.region.navigation_mesh
	var polygons := nav.get_polygon_count()
	var sources := get_nodes_in_group("nav_source").duplicate()
	var shapes := _shapes(raid)
	var batches: Array = []
	for batch: MultiMeshInstance3D in raid.get_node("Geometry").get_children():
		var mesh: Mesh = batch.multimesh.mesh
		var vertices: Array = []
		for surface in mesh.get_surface_count(): vertices.append(mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
		batches.append([batch,batch.transform,batch.multimesh.buffer,batch.multimesh.instance_count,vertices,batch.material_override])
	var actors: Array = []
	for actor in [raid.player,raid.get_node("Enemies")]:
		for mesh: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
			actors.append([mesh,mesh.mesh,mesh.material_override])
	raid.add_child(dressing)
	await process_frame
	await process_frame
	_expect(raid.region.navigation_mesh == nav and nav.get_polygon_count() == polygons and polygons > 0,"Original baked navigation remains intact")
	_expect(_shapes(raid) == shapes and get_nodes_in_group("nav_source") == sources,"Collision shapes and navigation sources remain intact")
	_expect(not raid.has_node("DistrictWorkplaceProps"),"Surface pass adds no prop geometry")
	_expect(raid.get_node("Geometry").get_child_count() == batches.size(),"Original geometry batch count remains intact")
	for entry: Array in batches:
		var batch: MultiMeshInstance3D = entry[0]
		_expect(batch.transform == entry[1] and batch.multimesh.buffer == entry[2] and batch.multimesh.instance_count == entry[3],"Original kit instance transforms and count remain intact")
		for surface in batch.multimesh.mesh.get_surface_count():
			_expect(batch.multimesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] == entry[4][surface],"Original mesh vertices remain intact")
		if entry[5] is ShaderMaterial:
			var original_kind: Variant = entry[5].get_shader_parameter("district_wear_kind")
			_expect(original_kind == null or original_kind == 0,"Shared source material remains untreated")
	for entry: Array in actors:
		_expect(entry[0].mesh == entry[1] and entry[0].material_override == entry[2],"Existing character meshes and materials remain intact")
	if district == subject:
		_expect(not dressing._materials.is_empty(),"Selected finish has private materials")
		var expected_sites := PackedVector4Array()
		for cell: Dictionary in raid.layout.cells:
			if cell.template != work_template: continue
			var center: Vector3 = RaidGenerator.cell_center(cell.pos)
			var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
			for row in 8:
				for col in 8:
					if rows[row][col] in work_markers and expected_sites.size() < 32:
						expected_sites.append(Vector4(center.x - 12.0 + 3.0 * (col + 0.5),center.z - 12.0 + 3.0 * (row + 0.5),4.0,0.0))
		_expect(dressing._work_sites == expected_sites,"Every residue site follows an existing work fixture; other templates add none")
		for material: ShaderMaterial in dressing._materials.values():
			_expect(material.get_shader_parameter("district_wear_kind") == wear_kind,"Selected district receives its own treatment")
			_expect(material.get_shader_parameter("district_work_site_count") == dressing._work_sites.size(),"Treatment is fitted to this generated layout")
		for amount in [0.0,1.0,0.0]:
			load("res://scripts/fx/grim_surfaces.gd").set_rain(amount)
			await process_frame
			for material: ShaderMaterial in dressing._materials.values():
				_expect(is_equal_approx(material.get_shader_parameter("rain"),amount),"Local finish follows wet and dry weather")
	else:
		_expect(district == &"goldsmiths_walk" and not dressing._materials.is_empty(),"Goldsmiths control has its own private finish")
		for material: ShaderMaterial in dressing._materials.values():
			_expect(material.get_shader_parameter("district_wear_kind") == 7,"Goldsmiths receives its own kind 7 treatment, never the selected district's residue")
	raid.queue_free()
	await process_frame
	await process_frame

func _art_ready(raid: Node3D) -> bool:
	var authored_quays: bool = raid.district == &"quays" and not raid.layout.cells.is_empty() and raid.layout.cells[0].get("map", false)
	# QuaysCellsArt builds synchronously when it is added after the deferred landmark pass.
	return raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and (not authored_quays or raid.has_node("QuaysCellsArt"))

func _shapes(parent: Node) -> Array:
	var result: Array = []
	for shape: CollisionShape3D in parent.find_children("*","CollisionShape3D",true,false):
		result.append([shape,shape.shape,shape.transform,shape.disabled])
	return result

func _expect(ok: bool, message: String) -> void:
	if not ok and not message in failures: failures.append(message)
