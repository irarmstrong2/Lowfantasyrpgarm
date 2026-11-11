extends SceneTree
## The light set replaces all plate geometry and can be swapped back without touching the head.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var items: Node = root.get_node("Items")
	items.reset()
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var model: Node3D = player.model
	var instance: Node = model._instance
	var head: MeshInstance3D = instance.find_child("Knight_Head", true, false)
	var face := head.mesh
	var head_skin := head.skin
	var stock: Node3D = load("res://assets/characters/Knight.glb").instantiate()
	var stock_head: MeshInstance3D = stock.find_child("Knight_Head",true,false)
	_expect(face == stock_head.mesh and head_skin == stock_head.skin, "Brenner uses the untouched stock Knight head")
	stock.free()
	var body: MeshInstance3D = instance.find_child("Knight_Body", true, false)
	var original_body := body.mesh
	var collision: Shape3D = player.get_node("Collision").shape
	var skeleton: Skeleton3D = instance.find_child("Skeleton3D", true, false)
	var bones := skeleton.get_bone_count()
	for modifier in skeleton.find_children("*","SkeletonModifier3D",true,false):
		_expect(modifier.get_script() == null or not modifier.get_script().resource_path.ends_with("brenner_proportions.gd"), "no custom proportion modifier changes the stock rig")
	for entry in [[&"leathers",0],[&"leathers",3],[&"jack",3],[&"leathers",1],[&"leathers",2],[&"jack",0]]:
		items.wearing("brenner").armour = ItemData.gear(entry[0], entry[1])
		items.changed.emit()
		await process_frame
		_expect(head.mesh == face and head.skin == head_skin, "the existing head is unchanged by %s" % str(entry))
		_expect(skeleton.get_bone_count() == bones and player.get_node("Collision").shape == collision, "rig and collision stay intact")
		var light: bool = entry[0] == &"leathers"
		if light:
			_expect(body.mesh != original_body, "the leather torso replaces the heavy torso")
		else:
			_expect(body.mesh == original_body if entry[1] == 0 else body.mesh == body.get_meta("castoff_original_mesh"), "the heavy torso restores at its equipped tier")
		for suffix in ["ArmLeft", "ArmRight", "LegLeft", "LegRight"]:
			var plate: Node3D = instance.find_child("Knight_" + suffix, true, false)
			var leather: MeshInstance3D = instance.find_child("BrennerLeather" + suffix, true, false)
			_expect(plate.visible != light, "every plate limb is hidden only in leathers: " + suffix)
			_expect((leather != null) == light, "the complete leather limb set swaps cleanly: " + suffix)
			if leather: _expect(leather.skin != null and leather.get_node(leather.skeleton) == skeleton, "leather limbs use the live skeleton")
		if light:
			_expect(instance.find_child("BrennerFittedArmor",true,false) == null, "no mail or plate remains over leathers")
			_expect(instance.find_child("BrennerShoulder",true,false) == null, "no heavy shoulder fittings remain")
			_expect(not instance.find_child("Knight_Cape",true,false).visible, "heavy cape is hidden")
			_expect(not instance.find_child("Badge_Shield",true,false).visible, "the plate shield is hidden")
			var hood: MeshInstance3D = instance.find_child("BrennerLeatherHood",true,false)
			_expect(hood != null and hood.skin != null, "the hood is skinned to the unchanged rig")
			if hood:
				for s in hood.mesh.get_surface_count():
					var arrays := hood.mesh.surface_get_arrays(s)
					for i in arrays[Mesh.ARRAY_INDEX]:
						var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][i]
						_expect(Vector2i(floori(uv.x*8),floori(uv.y*4)) == Vector2i(1,1), "hood contains no donor face")
		else:
			_expect(instance.find_child("BrennerLeatherHood",true,false) == null, "hood removes when heavy armour is restored")
	player.queue_free()
	await process_frame
	if failures.is_empty(): print("LEATHERS ART TEST PASSED")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)
func _expect(condition: bool, message: String) -> void:
	if not condition and message not in failures: failures.append(message)
