extends SceneTree
## Matched exploration-camera screenshots and structural checks in real generated raids.
## Windowed: --resolution 1600x900 -s res://tools/render_tanners_cycle11.gd -- --out=<new directory>
const ART := preload("res://scripts/fx/tanners_map_art.gd")
var out := ""
var failures: Array[String] = []
var campaign: Node
var raid: Node3D
var camera: Camera3D
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()
func _run() -> void:
	if out.is_empty() or DirAccess.dir_exists_absolute(out):
		printerr("Supply a new --out directory")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	campaign = root.get_node("Campaign")
	campaign.save_path = "user://tanners_cycle11_art_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	for stage in [1,2,3]: await _raid(stage, false)
	await _raid(3, true)
	await _raid(2, false, true)
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for error in failures: printerr("FAIL: ", error)
	if failures.is_empty(): print("TANNERS CYCLE 11 ART CHECK PASSED")
	quit(1 if failures else 0)
func _raid(stage: int, conscripts: bool, armoury := false) -> void:
	root.get_node("Raid").end()
	seed(4242)
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"tanners_row"
	raid.raid_seed = 4242
	raid.stage = stage
	# The normal stage-two operation supplies both armoury and its map_stage.
	raid.objective = &"conscripts" if conscripts else &""
	raid.event = ""
	raid.show_card = false
	root.add_child(raid)
	current_scene = raid
	for frame in 1800:
		_freeze()
		if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed: break
		await process_frame
	if not raid.nav_ready or not raid.get_node("DistrictLandmarkArt").finished:
		failures.append("stage %d conscripts=%s did not become ready" % [stage,conscripts])
		raid.queue_free()
		return
	var label := "conscripts" if conscripts else "armoury" if armoury else "stage%d" % stage
	var entry: Vector3 = raid.player.global_position
	if raid.layout.cells.size() != 16: failures.append(label + " missing authored cells")
	var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
	camera = Camera3D.new()
	raid.add_child(camera)
	camera.fov = source.fov
	camera.keep_aspect = source.keep_aspect
	camera.global_basis = source.global_basis
	camera.current = true
	for layer in root.find_children("*", "CanvasLayer", true, false): layer.visible = false
	for text_node in root.find_children("*", "Label3D", true, false): text_node.visible = false
	if stage == 1 or conscripts or armoury: await _shots(label, "before", conscripts or armoury)
	var snapshot := _snapshot()
	var originals := _visuals()
	var art := ART.dress(raid)
	if art == null or ART.dress(raid) != art: failures.append(label + " helper missing or duplicated")
	if snapshot != _snapshot(): failures.append(label + " changed collision, nav, jobs or interactions")
	if art and art.find_children("Room_*", "Node3D", false, false).size() != 16: failures.append(label + " did not dress all 16 cells")
	if art:
		var basins := art.find_children("TannersBasin", "Node3D", true, false).size()
		var hides := art.find_children("WorkingHide", "Node3D", true, false).size()
		var roofs := art.find_children("TannersBackdropRoofs", "MultiMeshInstance3D", true, false).size()
		print(label, " basins=", basins, " hides=", hides, " roofs=", roofs, " water batches=", art.water_records.size())
		if basins == 0: failures.append(label + " no working basin fitted")
		if hides == 0 or roofs != 1 or art.water_records.size() != 4: failures.append(label + " missing hides, roofs or water batches")
	if conscripts and (raid.pens_job == null or raid.pens_job.pens.size() != 3): failures.append("conscripts job lacks three pens")
	if armoury and (raid.rebel_job == null or raid.rebel_job.racks.size() != 4): failures.append("armoury job lacks four racks")
	if stage == 1 or conscripts or armoury: await _shots(label, "after", conscripts or armoury)
	var basin_at := Vector3.ZERO
	if stage == 1 and not conscripts and art:
		var basins := art.find_children("TannersBasin", "Node3D", true, false)
		if not basins.is_empty():
			basin_at = (basins[0] as Node3D).global_position
			await _shot("stage1-after-work-basin", basin_at + Vector3(0,0.1,2))
	if conscripts and raid.pens_job and raid.pens_job.pens.size() == 3: await _check_pens(entry)
	if armoury and raid.rebel_job and not raid.rebel_job.racks.is_empty():
		var rack: Node3D = raid.rebel_job.racks[0]
		if not rack.can_interact(): failures.append("armoury rack unavailable")
		else:
			rack.interact(raid.player)
			if raid.rebel_job.opened != 1 or rack.get_node("Arms").visible: failures.append("armoury rack did not open")
	var before_removal := _snapshot()
	if art: art.free()
	if before_removal != _snapshot(): failures.append(label + " failed restoration")
	if originals != _visuals(): failures.append(label + " did not restore geometry or water materials")
	if basin_at != Vector3.ZERO: await _shot("stage1-before-work-basin", basin_at + Vector3(0,0.1,2))
	raid.queue_free()
	for frame in 3: await process_frame
func _check_pens(entry: Vector3) -> void:
	for i in 8: await physics_frame
	var map: RID = raid.region.get_navigation_map()
	var start := NavigationServer3D.map_get_closest_point(map, entry)
	for pen: Node3D in raid.pens_job.pens:
		var lock: Vector3 = pen.lock_position()
		var near := NavigationServer3D.map_get_closest_point(map, lock)
		var path := NavigationServer3D.map_get_path(map, start, near, true)
		if near.distance_to(Vector3(lock.x,near.y,lock.z)) > 1.6 or path.is_empty() or path[-1].distance_to(near) > 0.5: failures.append("conscript lock %d unreachable" % pen.index)
		if not pen._lock.can_interact(): failures.append("conscript lock %d unavailable" % pen.index)
		else:
			pen._lock.interact(raid.player)
			if not pen.open or pen._lock.can_interact(): failures.append("conscript lock %d did not open" % pen.index)
	if not raid.pens_job.holding: failures.append("conscript hold did not start after three locks")
func _shots(label: String, phase: String, conscripts: bool) -> void:
	for cell: Dictionary in raid.layout.cells:
		if conscripts and cell.template not in [&"tanners_drying_yard_n",&"tanners_drying_yard_s",&"tanners_bark_store"]: continue
		await _shot("%s-%s-%s" % [label,phase,cell.template], RaidGenerator.cell_center(cell.pos) + Vector3(0,0.1,2))
	if not conscripts:
		await _shot(label+"-"+phase+"-rooftops", RaidGenerator.cell_center(Vector2i(1,0))+Vector3(-7,0.1,-9))
		await _shot(label+"-"+phase+"-river", RaidGenerator.cell_center(Vector2i(2,3))+Vector3(0,0.1,10))
func _shot(name: String, target: Vector3) -> void:
	raid.player.global_position = target
	raid.player.reset_physics_interpolation()
	camera.global_position = target + Vector3(12,12,12)
	for frame in 3:
		_freeze()
		await process_frame
	RenderingServer.force_draw()
	if root.get_texture().get_image().save_png(out.path_join(name+".png")) != OK: failures.append("cannot save "+name)
func _freeze() -> void:
	if not is_instance_valid(raid) or raid.player == null: return
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player") != null: enemy.bt_player.active = false
func _snapshot() -> Dictionary:
	var shapes: Array = []
	for item: CollisionShape3D in raid.find_children("*", "CollisionShape3D", true, false):
		shapes.append([str(raid.get_path_to(item)),str(item.transform),item.disabled,item.shape])
	var objects: Array = []
	for item: CollisionObject3D in raid.find_children("*", "CollisionObject3D", true, false):
		objects.append([str(raid.get_path_to(item)),item.collision_layer,item.collision_mask])
	var nav: NavigationMesh = raid.region.navigation_mesh
	var polygons: Array = []
	for i in nav.get_polygon_count(): polygons.append(nav.get_polygon(i))
	var pens: Array = []
	if raid.pens_job:
		for pen in raid.pens_job.pens: pens.append([pen,pen.get("_lock"),pen.global_transform])
	return {"shapes":shapes,"objects":objects,"vertices":nav.vertices,"polygons":polygons,"pens":pens}
func _visuals() -> Array:
	var values := []
	for batch: MultiMeshInstance3D in raid.get_node("Geometry").find_children("*", "MultiMeshInstance3D", true, false):
		values.append([batch,batch.multimesh])
	for section: Node3D in raid.sections:
		var water := section.get_node_or_null("Water") as MultiMeshInstance3D
		if water: values.append([water,water.material_override])
	return values
