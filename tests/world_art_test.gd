extends SceneTree
## Art follows the actual raid interactions and cannot change collision, prompts or navmesh.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://world_art_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	for event in ["bell","prisoner"]:
		root.get_node("Raid").end()
		var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = &"quays"
		raid.raid_seed = 4242
		raid.event = event
		raid.show_card = false
		for child in raid.get_children():
			if child.get_script() and child.get_script().resource_path.ends_with("raid_world_art.gd"): child.free()
		root.add_child(raid)
		current_scene = raid
		raid.player.set_physics_process(false)
		for area in raid.find_children("*","Area3D",true,false): area.set_deferred("monitoring",false)
		while not raid.nav_ready: await process_frame
		for enemy in raid.get_node("Enemies").get_children():
			enemy.set_physics_process(false)
			enemy.bt_player.active = false
		var shapes := _shapes(raid)
		var region: NavigationRegion3D = raid.get_node("NavigationRegion3D")
		var navmesh := region.navigation_mesh
		var polygons := navmesh.get_polygon_count()
		var things: Array = [raid.world.board,raid.world.satchel,raid.events.thing]+raid.world.crates
		var prompts: Array = things.map(func(thing: Node3D): return thing.prompt)
		var art: Node3D = load("res://scripts/fx/raid_world_art.gd").new()
		raid.add_child(art)
		while not art.dressed: await process_frame
		_expect(_shapes(raid)==shapes,"Art does not replace, add, move or disable collision")
		_expect(region.navigation_mesh==navmesh and navmesh.get_polygon_count()==polygons,"Art leaves baked navigation intact")
		_expect(things.map(func(thing: Node3D): return thing.prompt)==prompts,"Prompts stay owned by the existing interactables")
		_expect(raid.world.board.has_node("WorldNoticeArt") and raid.world.satchel.has_node("WorldSatchelArt"),"Board and satchel dressed")
		var mesh_count := raid.find_children("*","MeshInstance3D",true,false).size()
		art.dress()
		_expect(raid.find_children("*","MeshInstance3D",true,false).size()==mesh_count,"Repeated dress is idempotent")
		var crate: Node3D = raid.world.crates[0]
		_expect(crate.has_node("Crate/WorldCrateWear"),"Intact crate art shares the original crate lifecycle")
		crate.interact(raid.player)
		await process_frame
		await process_frame
		_expect(not crate.has_node("Crate") and crate.get_node("WorldCrateSplinters").visible,"Smashing removes intact crate and leaves low splinters")
		for shape in crate.find_children("*","CollisionShape3D",true,false): _expect(shape.disabled,"Existing smash action clears collision")
		if event=="bell":
			var bell: Node3D = raid.events.thing.get_node("WorldBellArt")
			_expect(bell.get_node("IntactRope").visible and not bell.get_node("CutRope").visible,"Bell starts with reachable rope")
			raid.events.thing.interact(raid.player)
			await process_frame
			_expect(raid.events.kind=="cut" and raid.events.bell_left<0,"Original cut action stops the alarm")
			_expect(not bell.get_node("IntactRope").visible and bell.get_node("CutRope").visible,"Cut state shows stub and fallen rope")
		else:
			var post: Node3D = raid.events.thing
			_expect(post.has_node("Man/WorldPrisoner"),"Real unarmed kit figure is under the removable Man node")
			var model: Node3D = post.get_node("Man/WorldPrisoner")
			_expect(model.gear.is_empty(),"Prisoner has no weapon")
			post.interact(raid.player)
			await process_frame
			await process_frame
			_expect(not post.has_node("Man") and post.get_node("WorldPrisonerPost/FreedShackles").visible,"Freeing removes the prisoner and attached chains, leaving post and loose shackles")
		raid.queue_free()
		await process_frame
		await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("WORLD ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _shapes(parent: Node) -> Dictionary:
	var result := {}
	for shape in parent.find_children("*","CollisionShape3D",true,false): result[shape.get_instance_id()] = [shape.shape,shape.transform,shape.disabled]
	return result
func _expect(ok: bool,message: String) -> void:
	if not ok and message not in failures: failures.append(message)
