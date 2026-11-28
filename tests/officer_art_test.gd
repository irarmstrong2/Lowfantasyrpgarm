extends SceneTree
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene := load("res://scenes/enemies/officer.tscn") as PackedScene
	var data: Script = load("res://scripts/raid/district_data.gd")
	var heads: Array[Mesh] = []
	for id: StringName in data.DISTRICTS:
		var signature: Dictionary = data.DISTRICTS[id].officer_signature.duplicate(true)
		var control = scene.instantiate()
		control.signature = signature.duplicate(true)
		root.add_child(control)
		control.set_physics_process(false)
		control.bt_player.active = false
		var officer = scene.instantiate()
		officer.signature = signature.merged({"district": id})
		root.add_child(officer)
		officer.set_physics_process(false)
		officer.bt_player.active = false
		await process_frame
		var model: Node3D = officer.model
		var art: Node = model.find_child("OfficerArt", true, false)
		_expect(art != null, str(id) + " selects its district costume")
		_expect(officer.melee_actions == control.melee_actions and officer.max_health == control.max_health and officer.max_poise == control.max_poise and officer.move_speed == control.move_speed, str(id) + " keeps combat profiles and stats")
		_expect(officer.find_children("*", "CollisionShape3D", true, false).size() == control.find_children("*", "CollisionShape3D", true, false).size(), str(id) + " adds no collision")
		var sword: MeshInstance3D = model.find_child("2H_Sword", true, false)
		var original_sword: MeshInstance3D = control.model.find_child("2H_Sword", true, false)
		_expect(sword.mesh == original_sword.mesh and sword.transform == original_sword.transform, str(id) + " retains the original hand-slot reference")
		_expect(sword.visible == (id not in [&"shambles",&"outer_ward",&"quays"]), str(id) + " shows exactly its equipped weapon")
		var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false)
		_expect(skeleton.get_bone_count() == 41, str(id) + " retains the original rig")
		for animation in ["2H_Melee_Attack_Slice", "2H_Melee_Attack_Stab", "Running_A", "Death_A"]:
			_expect(model._player.has_animation(animation), str(id) + " retains " + animation)
		var head: MeshInstance3D = model.find_child("Knight_Head", true, false)
		var original_head: MeshInstance3D = control.model.find_child("Knight_Head", true, false)
		_expect(not heads.has(head.mesh), str(id) + " has an individual head shape")
		heads.append(head.mesh)
		var shaped: Array = head.mesh.surface_get_arrays(0)
		var original: Array = original_head.mesh.surface_get_arrays(0)
		_expect(head.skin == original_head.skin and shaped[Mesh.ARRAY_BONES] == original[Mesh.ARRAY_BONES] and shaped[Mesh.ARRAY_WEIGHTS] == original[Mesh.ARRAY_WEIGHTS], str(id) + " preserves the head skin weights")
		_expect(model.find_child("Knight_Helmet", true, false).visible == (id in [&"tanners_row", &"lindenhall"]), str(id) + " uses the approved headwear")
		if id == &"outer_ward":
			var shield: Node = model.find_child("KaskWallShield", true, false)
			_expect(shield != null and shield.get_parent() == art.secondary and art.secondary.get_parent() == sword.get_parent(), "Kask's wall shield follows the actual hand slot")
		if art.secondary:
			var action: StringName = {&"saltmarket": &"shoot", &"shambles": &"chop", &"candle_lane": &"throw", &"outer_ward": &"lunge"}[id]
			officer.state = officer.State.ACTION
			officer._action_name = action
			officer._ranged_done = false
			art._process(0.0)
			_expect(art.secondary.visible and not sword.visible, str(id) + " shows its secondary weapon during its existing attack")
			if art.stowed:
				_expect(not art.stowed.visible, str(id) + " hides the stowed duplicate")
			if id == &"candle_lane":
				officer._ranged_done = true
				art._process(0.0)
				_expect(not art.secondary.visible and not sword.visible, "Dask releases the held pot before recovering")
			officer.state = officer.State.STAGGER
			art._process(0.0)
			if id in [&"shambles",&"outer_ward"]:
				_expect(not sword.visible and art.secondary.visible, str(id) + " keeps its equipped weapon after interruption")
			else:
				_expect(sword.visible and not art.secondary.visible, str(id) + " restores the sword after interruption")
		officer.queue_free()
		control.queue_free()
		await process_frame
	var hunter = scene.instantiate()
	hunter.hunter = true
	hunter.signature = {"district": &"keep"}
	root.add_child(hunter)
	hunter.set_physics_process(false)
	hunter.bt_player.active = false
	_expect(hunter.model.find_child("OfficerArt", true, false) == null and hunter.model.find_child("MorrowHat", true, false) != null, "Morrow keeps his separate costume")
	hunter.queue_free()
	await process_frame
	if failures.is_empty():
		print("OFFICER ART TEST PASSED")
	else:
		for failure in failures: printerr("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)

func _expect(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
