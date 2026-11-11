extends SceneTree
## Halm's rings fit the stock fists and follow the existing two-handed animation rig.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://halm_rings_art_%d.json" % Time.get_ticks_usec()
	var scene := load("res://scenes/enemies/officer.tscn") as PackedScene
	var data: Script = load("res://scripts/raid/district_data.gd")
	for id: StringName in data.DISTRICTS:
		var signature: Dictionary = data.DISTRICTS[id].officer_signature.duplicate(true)
		var control: Node3D = scene.instantiate()
		control.signature = signature.duplicate(true)
		root.add_child(control)
		control.set_physics_process(false)
		control.bt_player.active = false
		var actor: Node3D = scene.instantiate()
		actor.signature = signature.merged({"district":id})
		root.add_child(actor)
		actor.set_physics_process(false)
		actor.bt_player.active = false
		await process_frame
		var model: Node3D = actor.model
		var rings := model.find_children("HalmRingBand*","MeshInstance3D",true,false)
		_expect(rings.size() == (6 if id == &"goldsmiths_walk" else 0),"Ring fittings are exclusive to Halm: " + String(id))
		_expect(model.find_children("HalmThumbSignet","MeshInstance3D",true,false).size() == (2 if id == &"goldsmiths_walk" else 0),"Both exposed glove faces have Halm's side signets only")
		_expect(actor.melee_actions == control.melee_actions and actor.max_health == control.max_health and actor.max_poise == control.max_poise and actor.move_speed == control.move_speed,"Unchanged officer combat profile: " + String(id))
		_expect(actor.find_children("*","CollisionShape3D",true,false).size() == control.find_children("*","CollisionShape3D",true,false).size(),"No new collision: " + String(id))
		if id == &"goldsmiths_walk":
			var skeleton: Skeleton3D = model.find_child("Skeleton3D",true,false)
			var anchors: Array[BoneAttachment3D] = []
			for child in skeleton.get_children():
				if child is BoneAttachment3D and child.bone_name in ["hand.l","hand.r"] and child.find_child("HalmRingBand0",false,false): anchors.append(child)
			_expect(anchors.size() == 2,"Both ring groups attach to the actual hand bones")
			_expect(skeleton.get_bone_count() == 41,"Original rig remains intact")
			for part_name in ["Knight_ArmLeft","Knight_ArmRight","Knight_Body","2H_Sword"]:
				var part: MeshInstance3D = model.find_child(part_name,true,false)
				var original: MeshInstance3D = control.model.find_child(part_name,true,false)
				_expect(part.mesh == original.mesh and part.skin == original.skin and part.transform == original.transform,"Original mesh, skin and fit: "+part_name)
			var ledger: Node3D = model.find_child("HalmLedger",true,false)
			_expect(ledger.position.is_equal_approx(Vector3(0.42,-0.42,0.46)),"Ledger mounting remains unchanged")
			var head: MeshInstance3D = model.find_child("Knight_Head",true,false)
			var head_mesh: Mesh = head.mesh
			for anchor in anchors:
				var fist := _hand_bounds(model,skeleton,anchor.bone_name)
				var thumb: MeshInstance3D = anchor.get_node("HalmThumbSignet")
				var outward := 1.0 if anchor.bone_name=="hand.l" else -1.0
				_expect(thumb.position.x*outward > 0.11 and thumb.basis.y.dot(Vector3(outward,0,0))>0.99,"Each side signet faces out from its own glove")
				var total := AABB()
				for part: MeshInstance3D in anchor.find_children("*","MeshInstance3D",true,false):
					_expect(part.material_overlay == model._overlay,"Rings share officer telegraph/hit overlay")
					if part.name == "HalmSealCut": continue
					var bounds: AABB = part.transform * part.mesh.get_aabb()
					total = bounds if total.size == Vector3.ZERO else total.merge(bounds)
					_expect(bounds.intersects(fist),"Each ring touches the measured stock fist, rather than floating")
					if String(part.name).begins_with("HalmSignet"):
						_expect(bounds.end.z > fist.end.z,"Signet face clears glove surface")
						_expect(not part.material_override.emission_enabled,"Readability uses metal, not emissive jewellery")
				_expect(total.size.x < 0.29 and total.size.y < 0.25 and total.size.z < 0.31,"Rings retain normal hand proportions")
			var idle_positions: Array[Vector3] = []
			for clip in ["2H_Melee_Idle","2H_Melee_Attack_Slice","2H_Melee_Attack_Stab","Death_A"]:
				model._tree.active = false
				model._player.play(clip)
				model._player.seek(0.3,true)
				model._player.pause()
				await process_frame
				await process_frame
				for index in anchors.size():
					var anchor := anchors[index]
					var pose := skeleton.get_bone_global_pose(skeleton.find_bone(anchor.bone_name))
					_expect(anchor.global_transform.is_equal_approx(skeleton.global_transform*pose),"Rings track hand pose: " + clip)
					if clip == "2H_Melee_Idle": idle_positions.append(anchor.global_position)
					else: _expect(anchor.global_position.distance_to(idle_positions[index]) > 0.01,"Existing animation moves the rings: " + clip)
				_expect(head.mesh == head_mesh,"Ring posing does not rebuild or reshape Halm's head")
				_expect(model.find_child("2H_Sword",true,false).visible,"Existing sword remains the sole equipped weapon")
		actor.queue_free()
		control.queue_free()
		await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures: printerr("FAIL: "+failure)
	if failures.is_empty(): print("HALM RINGS ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _hand_bounds(model: Node3D,skeleton: Skeleton3D,bone_name: String) -> AABB:
	var arm: MeshInstance3D = model.find_child("Knight_ArmLeft" if bone_name == "hand.l" else "Knight_ArmRight",true,false)
	var inverse := skeleton.get_bone_global_rest(skeleton.find_bone(bone_name)).affine_inverse()
	var low := Vector3(INF,INF,INF)
	var high := -low
	for surface in arm.mesh.get_surface_count():
		var arrays: Array = arm.mesh.surface_get_arrays(surface)
		for index in arrays[Mesh.ARRAY_VERTEX].size():
			for weight in 4:
				var bind: int = arrays[Mesh.ARRAY_BONES][index*4+weight]
				if arm.skin.get_bind_name(bind)==bone_name and arrays[Mesh.ARRAY_WEIGHTS][index*4+weight]>.8:
					var point: Vector3 = inverse*arrays[Mesh.ARRAY_VERTEX][index]
					low = low.min(point)
					high = high.max(point)
	return AABB(low,high-low)
func _expect(ok: bool,message: String) -> void:
	if not ok and message not in failures: failures.append(message)
