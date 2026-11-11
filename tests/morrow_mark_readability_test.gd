extends SceneTree
## Campaign wear is cumulative, visible equipment follows bones, and the face is one surface.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://morrow_mark_art_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	var stock: Node3D = load("res://assets/characters/Knight.glb").instantiate()
	var stock_head: MeshInstance3D = stock.find_child("Knight_Head",true,false)
	for marks in 4:
		campaign.flags["hunter_marks"] = marks
		var hunter: Node3D = load("res://scenes/enemies/officer.tscn").instantiate()
		hunter.hunter = true
		root.add_child(hunter)
		hunter.bt_player.active = false
		hunter.set_physics_process(false)
		await process_frame
		var model: Node = hunter.model
		var bandage := model.find_child("MorrowBandage",true,false) as BoneAttachment3D
		var brace := model.find_child("MorrowBrace",true,false) as BoneAttachment3D
		_expect((bandage != null) == (marks >= 1),"Bandage starts at mark1 and persists")
		_expect((brace != null) == (marks >= 2),"Brace starts at mark2 and persists")
		_expect((model.find_child("MorrowTornTail",true,false) != null) == (marks == 3),"Only final mark loses a coat tail")
		if bandage: _expect(bandage.bone_name == "hand.r","Bandage follows the exposed sword hand")
		if brace: _expect(brace.bone_name == "lowerleg.r","Brace follows the lower leg")
		var body: MeshInstance3D = model.find_child("Knight_Body",true,false)
		_expect(body.material_override.get_shader_parameter("torn_coat") == (marks == 3),"Underlying skirt cannot fill the final torn silhouette")
		var head: MeshInstance3D = model.find_child("Knight_Head",true,false)
		_expect(head.get_child_count() == 0,"No floating face/scar overlay mesh")
		_expect(head.material_override.get_shader_parameter("marks") == marks,"The face material receives the same campaign marks")
		for s in stock_head.mesh.get_surface_count():
			_expect(head.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] == stock_head.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX],"Scar keeps original face vertices")
		var rig: Skeleton3D = model._instance.find_child("Skeleton3D",true,false)
		model._tree.active = false
		for action in ["Walking_A","2H_Melee_Attack_Slice"]:
			model._player.play(action)
			model._player.advance(0.3)
			model._player.pause()
			await process_frame
			for attachment in [bandage,brace]:
				if attachment == null: continue
				var expected: Transform3D = rig.global_transform * rig.get_bone_global_pose(rig.find_bone(attachment.bone_name))
				_expect(attachment.global_transform.is_equal_approx(expected),"Injury dressing follows the animated bone during " + action)
		_expect(model.find_children("*","CollisionShape3D",true,false).is_empty(),"Injury dressing adds no gameplay collision")
		hunter.queue_free()
		await process_frame
	stock.free()
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("MORROW MARK READABILITY TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool, message: String) -> void:
	if not ok and message not in failures: failures.append(message)
