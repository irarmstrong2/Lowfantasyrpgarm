extends SceneTree
## Standalone garment previews load without any rig/scripts or unrelated character parts.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	for line in ["jack","leathers"]:
		for tier in 4:
			var path := "res://assets/items/crew_armour/%s_%d.scn" % [line,tier]
			_expect(ResourceLoader.exists(path),"Garment asset exists: "+path)
			if not ResourceLoader.exists(path): continue
			var item: Node3D = load(path).instantiate()
			var meshes := item.find_children("*","MeshInstance3D",true,false)
			_expect(not meshes.is_empty(),"Garment has visible geometry: "+path)
			_expect(item.find_children("*","Skeleton3D",true,false).is_empty(),"No character rig in item asset")
			_expect(item.find_children("*","AnimationPlayer",true,false).is_empty(),"No animation player in item asset")
			for node in item.find_children("*","Node",true,false):
				_expect(node.get_script() == null,"No arbitrary script carried into item scene")
			for mesh: MeshInstance3D in meshes:
				_expect(mesh.skin == null and mesh.material_overlay == null,"Static garment has no skin or combat overlay")
				_expect(not String(mesh.name).contains("Head") and not String(mesh.name).contains("Sword") and not String(mesh.name).contains("Shield") and not String(mesh.name).contains("Trophy"),"Garment excludes head, weapons and trophies")
				_expect(mesh.get_aabb().get_longest_axis_size() > 0.0,"Every exported part has finite geometry")
				for surface in mesh.mesh.get_surface_count():
					_expect(mesh.get_active_material(surface) != null,"Approved garment material retained")
			var fitted := Node3D.new()
			fitted.add_child(item)
			ItemModel._fit(fitted,item)
			var bounds := AABB()
			var first := true
			for mesh: MeshInstance3D in meshes:
				var part: AABB = ItemModel._relative(mesh,item)*mesh.get_aabb()
				bounds = part if first else bounds.merge(part)
				first = false
			_expect(absf(bounds.get_longest_axis_size()-1.0)<0.001,"ItemView receives a unit-sized garment")
			_expect(bounds.get_center().length()<0.001,"Garment is centred for the item camera")
			fitted.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("ARMOUR ITEM ASSETS TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool,message: String) -> void:
	if not ok and message not in failures: failures.append(message)
