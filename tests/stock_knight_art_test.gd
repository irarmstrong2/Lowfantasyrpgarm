extends SceneTree
## The user's chosen base remains the stock Knight under every armour tier.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var items: Node = root.get_node("Items")
	items.reset()
	var stock: Node3D = load("res://assets/characters/Knight.glb").instantiate()
	var stock_head: MeshInstance3D = stock.find_child("Knight_Head",true,false)
	var stock_rig: Skeleton3D = stock.find_child("Skeleton3D",true,false)
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	for tier in 4:
		items.wearing("brenner").armour = ItemData.gear(&"jack",tier)
		items.changed.emit()
		await process_frame
		var head: MeshInstance3D = player.model._instance.find_child("Knight_Head",true,false)
		var rig: Skeleton3D = player.model._instance.find_child("Skeleton3D",true,false)
		_expect(head.mesh == stock_head.mesh and head.skin == stock_head.skin,"Original face shape, haircut and skin weights at tier %d" % tier)
		for surface in head.mesh.get_surface_count():
			var material := head.get_active_material(surface) as ShaderMaterial
			var original := stock_head.get_active_material(surface) as BaseMaterial3D
			_expect(material != null and material.shader.resource_path.ends_with("brenner_head_details.gdshader"),"Only the requested hair and scar surface details")
			if material:
				_expect(material.get_shader_parameter("stock_texture") == original.albedo_texture and material.get_shader_parameter("stock_tint") == original.albedo_color,"Original skin texture and tint remain beneath selective hair/scar details")
		for bone in stock_rig.get_bone_count():
			_expect(rig.get_bone_rest(bone) == stock_rig.get_bone_rest(bone),"Original rig proportions")
		for modifier in rig.find_children("*","SkeletonModifier3D",true,false):
			_expect(modifier.get_script() == null or not modifier.get_script().resource_path.ends_with("brenner_proportions.gd"),"No custom anatomy modifier")
		_expect(player.model._instance.find_child("BrennerEquipment",true,false) != null,"Approved equipment retained")
	player.set_crew("nell")
	player.set_crew("brenner")
	_expect(player.model._instance.find_child("Knight_Head",true,false).mesh == stock_head.mesh,"Crew switching preserves stock head geometry")
	stock.free()
	player.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("STOCK KNIGHT ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool, message: String) -> void:
	if not ok and message not in failures: failures.append(message)
