extends SceneTree
## Hair pigment and healed scar may change; stock shape, expression and skin texture may not.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var details := load("res://scripts/fx/brenner_head_details.gd")
	var stock: Node3D = load("res://assets/characters/Knight.glb").instantiate()
	var head: MeshInstance3D = stock.find_child("Knight_Head",true,false)
	var original := head.mesh
	var skin := head.skin
	var transform := head.transform
	var overlay := StandardMaterial3D.new()
	head.material_overlay = overlay
	var originals: Array[Material] = []
	for surface in original.get_surface_count(): originals.append(head.get_active_material(surface))
	details.apply(head)
	_expect(head.mesh==original,"The exact stock head mesh resource is retained")
	_expect(head.skin==skin and head.transform==transform,"Head skin weights and fitted transform remain stock")
	_expect(head.material_overlay==overlay,"Existing hit flash is retained")
	_expect(head.get_child_count()==0,"Scar adds no floating geometry")
	_expect(head.mesh.get_surface_count()==original.get_surface_count(),"No extra face surface")
	for surface in original.get_surface_count():
		var source := original.surface_get_arrays(surface)
		var result := head.mesh.surface_get_arrays(surface)
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
			_expect(result[channel]==source[channel],"Exact original geometry, expression and skinning channel %d" % channel)
		var material := head.get_active_material(surface) as ShaderMaterial
		var coordinates: Image = material.get_shader_parameter("bind_positions").get_image()
		for index in source[Mesh.ARRAY_VERTEX].size():
			var vertex: Vector3 = source[Mesh.ARRAY_VERTEX][index]
			var pixel := coordinates.get_pixel(index,0)
			_expect(Vector3(pixel.r,pixel.g,pixel.b)==vertex,"Scar coordinates stay attached to original bind-pose vertices")
		_expect(material.get_shader_parameter("stock_texture")==originals[surface].albedo_texture,"Original face texture retained")
		_expect(material.get_shader_parameter("stock_tint")==originals[surface].albedo_color,"No whole-face tint")
	var once := head.mesh
	var material_once := head.get_active_material(0)
	details.apply(head)
	_expect(head.mesh==once and head.get_active_material(0)==material_once,"Repeated dressing does not compound masks or materials")
	stock.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("BRENNER HEAD DETAILS TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool,message: String) -> void:
	if not ok and message not in failures: failures.append(message)
