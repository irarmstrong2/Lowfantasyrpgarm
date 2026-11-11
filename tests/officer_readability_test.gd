extends SceneTree
## Costume fit and persistent held equipment, without changing officers' gameplay profiles.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var data: Script = load("res://scripts/raid/district_data.gd")
	for id in data.DISTRICTS:
		var actor: Node3D = load("res://scenes/enemies/officer.tscn").instantiate()
		actor.signature = data.DISTRICTS[id].officer_signature.duplicate(true).merged({"district":id})
		root.add_child(actor)
		actor.set_physics_process(false)
		actor.bt_player.active = false
		await process_frame
		var model: Node3D = actor.model
		var art: Node = model.find_child("OfficerArt",true,false)
		var sword: Node3D = model.find_child("2H_Sword",true,false)
		var before_shapes := actor.find_children("*","CollisionShape3D",true,false).size()
		var before_actions: Dictionary = actor.melee_actions.duplicate(true)
		if id in [&"shambles",&"outer_ward"]:
			_expect(art.stowed == null,"No duplicate stowed weapon: " + String(id))
			_expect(art.secondary.get_parent() == sword.get_parent() and art.secondary.transform == sword.transform,"Replacement occupies original animated grip")
			var initial: Transform3D = art.secondary.global_transform
			for action_name in actor.melee_actions:
				actor.state = actor.State.ACTION
				actor._action_name = action_name
				art._process(0.0)
				_expect(art.secondary.visible and not sword.visible,"Held equipment remains the only weapon during " + String(action_name))
			model._tree.active = false
			model._player.play("2H_Melee_Attack_Slice")
			model._player.seek(0.3,true)
			model._player.pause()
			await process_frame
			await process_frame
			_expect(not art.secondary.global_transform.is_equal_approx(initial),"Held equipment moves with the attack")
			_expect(actor.melee_actions == before_actions and actor.find_children("*","CollisionShape3D",true,false).size() == before_shapes,"Art leaves attacks and collision intact")
		if id == &"quays":
			var board: Node3D = model.find_child("StrandTallyBoard",true,false)
			_expect(board.position.z > 0.4 and board.scale.x > 1.2,"Tally board sits outside the coat and is readable")
		if id == &"saltmarket":
			var bow: Node3D = model.find_child("OfficerStowedCrossbow",true,false).get_child(0)
			_expect(bow.rotation.x < -1.5 and bow.scale.x > 0.85,"Crossbow limbs face up across Ferren's shoulders")
		if id in [&"candle_lane",&"treasury"]:
			var lantern: Node3D = model.find_child("OfficerLantern",true,false)
			_expect(lantern.position.z >= 0.4 and lantern.scale.x > 1.2,"Lantern clears the coat's silhouette")
		if id == &"goldsmiths_walk":
			_expect(model.find_child("HalmLedger",true,false) != null,"Halm has his chained ledger")
		if id == &"bourse":
			_expect(model.find_children("CorbelPurse*","MeshInstance3D",true,false).size() == 4,"Corbel has a complete purse belt")
		if id == &"treasury":
			_expect(model.find_child("VantKeyring",true,false) != null,"Vant has a visible keyring")
		actor.queue_free()
		await process_frame
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("OFFICER READABILITY TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool, message: String) -> void:
	if not ok and message not in failures: failures.append(message)
