extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var items: Node = root.get_node("Items")
	items.reset()
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var torso: MeshInstance3D = player.model._instance.find_child("Knight_Body",true,false)
	var source: ArrayMesh = torso.get_meta("castoff_original_mesh")
	var first: Mesh = torso.mesh
	for tier in [0,1,3,2,0]:
		items.wearing("brenner").armour = ItemData.gear(&"jack",tier)
		items.changed.emit()
		await process_frame
		var material := torso.get_active_material(0) as ShaderMaterial
		_expect(material.get_shader_parameter("castoff_cloth") == (tier < 2),"Wear is limited to starting clothing")
		_expect((torso.mesh == source) == (tier >= 2),"Later armour retains its original torso")
		for surface in source.get_surface_count():
			var a := source.surface_get_arrays(surface)
			var b := torso.mesh.surface_get_arrays(surface)
			_expect(a[Mesh.ARRAY_BONES] == b[Mesh.ARRAY_BONES] and a[Mesh.ARRAY_WEIGHTS] == b[Mesh.ARRAY_WEIGHTS],"Cloth retains skin weights")
			for i in a[Mesh.ARRAY_VERTEX].size():
				if a[Mesh.ARRAY_VERTEX][i].y >= 0.49:
					_expect(a[Mesh.ARRAY_VERTEX][i] == b[Mesh.ARRAY_VERTEX][i],"Hem changes do not reshape the body")
	_expect(torso.mesh == first,"Equipping stages does not compound hem edits")
	player.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("CASTOFFS ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool, message: String) -> void:
	if not ok and message not in failures: failures.append(message)
