extends SceneTree
## Real used signal, existing reward, safe walking and cleanup of the same rescued puppet.
const RELEASE := preload("res://scripts/fx/prisoner_release_art.gd")
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://prisoner_release_art_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	var cases := [{"mode":"walk","district":&"quays"},{"mode":"early","district":&"quays"},{"mode":"blocked","district":&"quays"}]
	for district: StringName in DistrictData.DISTRICTS:
		if district!=&"quays": cases.append({"mode":"coverage","district":district})
	for seed in [137,9182,60123]:
		for district: StringName in [&"shambles",&"bourse",&"keep"]:
			cases.append({"mode":"coverage","district":district,"seed":seed})
	for case: Dictionary in cases:
		var mode: String = case.mode
		var seed: int = case.get("seed",4242)
		var state: Node = root.get_node("Raid")
		state.begin(case.district,"brenner",seed)
		var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
		raid.event = "prisoner"
		raid.show_card = false
		root.add_child(raid)
		current_scene = raid
		raid.player.set_physics_process(false)
		for area in raid.find_children("*","Area3D",true,false): area.set_deferred("monitoring",false)
		var art: Node3D = raid.get_node("RaidWorldArt")
		while not art.dressed: await process_frame
		var map: RID = raid.region.get_navigation_map()
		for frame in (0 if mode=="early" else 120):
			if NavigationServer3D.map_get_iteration_id(map)>0 and NavigationServer3D.map_get_closest_point_owner(map,raid.player.global_position)==raid.region.get_rid(): break
			await physics_frame
		for enemy in raid.get_node("Enemies").get_children():
			enemy.set_physics_process(false)
			enemy.bt_player.active = false
		var post: Node3D = raid.events.thing
		var model: Node3D = post.get_node("Man/WorldPrisoner")
		var puppet_id := model.get_instance_id()
		var original_floor := model.global_position.y
		var start := model.global_position
		var shapes := _shapes(raid)
		var navmesh: NavigationMesh = raid.region.navigation_mesh
		var polygon_count := navmesh.get_polygon_count()
		var sources := get_nodes_in_group("nav_source").size()
		_expect(RELEASE.release(raid,model,post,art)==null and model.get_parent().name=="Man","An unrescued figure cannot start walking")
		if mode!="early":
			for frame in 3: await process_frame
			_expect(model.find_children("PrisonerCuff_*","BoneAttachment3D",true,false).size()==2,"Intact figure has its two wrist cuffs")
		var man: Node3D = model.get_parent()
		var release_event: Array = []
		raid.events.prisoner_released.connect(func(released_body: StaticBody3D, released_man: Node3D) -> void:
			release_event.append([released_body == post, released_man == man, not released_man.is_queued_for_deletion(), model.get_parent() != man, model.has_meta("prisoner_release")])
		,CONNECT_ONE_SHOT)
		post.interact(raid.player)
		_expect(release_event == [[true,true,true,true,true]],"Explicit release event detaches the existing visual before Man is queued for deletion")
		var controller := model.get_meta("prisoner_release",null) as Node3D
		_expect(controller!=null,"Actual release event immediately detaches the visual")
		if controller==null:
			raid.queue_free()
			await process_frame
			continue
		controller.set_physics_process(false)
		_expect(state.prisoner_freed and post.spent and not post.can_interact(),"Existing rescue reward and one-shot availability are unchanged")
		_expect(model.get_parent()==controller and model.get_instance_id()==puppet_id,"The original puppet survives instead of being replaced")
		_expect(RELEASE.release(raid,model,post,art)==controller and art.find_children("PrisonerReleaseArt","Node3D",true,false).size()==1,"Repeated release creates neither another controller nor another prisoner")
		var blocker: StaticBody3D
		if mode=="blocked":
			blocker = StaticBody3D.new()
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = Vector3(3.4,2.0,1.4)
			blocker.add_child(shape)
			raid.add_child(blocker)
			blocker.global_position = post.to_global(Vector3(0,1.0,0.9))
		for frame in 3:
			await physics_frame
			await process_frame
		_expect(not post.has_node("Man"),"Existing gameplay deletion still removes Man")
		_expect(model.find_children("PrisonerCuff_*","BoneAttachment3D",true,false).is_empty(),"Cuffs remove and deferred chains cannot recreate them after release")
		_expect(post.get_node("WorldPrisonerPost/FreedShackles").visible,"Loose shackles remain at the post")
		if blocker: blocker.hide() # Physics remains: the route must reject a real obstruction.
		controller._physics_process(0.01)
		if mode=="blocked":
			_expect(controller.route.is_empty() and not controller.walking and controller.travelled==0.0,"Blocked initial exit leaves the rescued figure safely idle")
			blocker.free()
		else:
			_expect(not controller.route.is_empty() and controller.walking,"District fixture supplies a bounded escape path: %s seed %d" % [case.district,seed])
			var length := 0.0
			var previous := start
			for point: Vector3 in controller.route:
				var local: Vector3 = post.get_parent().to_local(point)
				_expect(absf(local.x)<=10.5 and absf(local.z)<=10.5,"Every path segment remains inside the section, away from closed gates")
				_expect(is_equal_approx(point.y,original_floor),"Navigation voxel height does not lift or sink the figure")
				length += previous.distance_to(point)
				previous = point
			_expect(length>=3.5 and length<=10.5,"Escape stays a short visual movement")
			print("PRISONER ROUTE ",case.district," seed ",seed,": ",snappedf(length,0.01),"m, ",controller.route.size()," checked waypoints (",mode,")")
			for frame in 80: controller._physics_process(0.1)
			_expect(not controller.walking and controller.travelled>3.4,"Prisoner reaches the safe destination and stops")
			if not controller.route.is_empty(): _expect(model.global_position.distance_to(controller.route[-1])<0.01,"The existing puppet follows the checked waypoints")
			_expect(model._player.current_animation=="Idle","Destination uses the original idle animation")
		_expect(_shapes(raid)==shapes and get_nodes_in_group("nav_source").size()==sources,"Release leaves every original collider and navigation source unchanged")
		_expect(raid.region.navigation_mesh==navmesh and navmesh.get_polygon_count()==polygon_count,"No navigation rebuild or replacement")
		_expect(not model.is_in_group("player") and not model.is_in_group("enemies") and not model.is_in_group("interactable"),"Escaping visual cannot trigger fights or interactions")
		raid.queue_free()
		await process_frame
		await process_frame
		_expect(not is_instance_valid(model) and not is_instance_valid(controller),"Raid exit cleans up both visual and controller")
		state.end()
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D: sound.stop()
	for sound in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false): sound.stop()
	await create_timer(0.2).timeout
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("PRISONER RELEASE ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _shapes(parent: Node) -> Dictionary:
	var result := {}
	for shape in parent.find_children("*","CollisionShape3D",true,false): result[shape.get_instance_id()] = [shape.shape,shape.transform,shape.disabled]
	return result
func _expect(ok: bool,message: String) -> void:
	if not ok and message not in failures: failures.append(message)
