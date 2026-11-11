extends RefCounted
## Trim the existing tunic's hem; keep its skeleton, skin weights and every later armour mesh.
static var _meshes := {}
static func apply(instance: Node, tier: int) -> void:
	var body := instance.find_child("Knight_Body",true,false) as MeshInstance3D
	if body == null: return
	if not body.has_meta("castoff_original_mesh"):
		body.set_meta("castoff_original_mesh",body.mesh)
	var original := body.get_meta("castoff_original_mesh") as ArrayMesh
	if tier >= 2:
		body.mesh = original
		return
	var key := [original,tier]
	if not _meshes.has(key):
		var changed := ArrayMesh.new()
		for surface in original.get_surface_count():
			var arrays := original.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			for i in vertices.size():
				var v := vertices[i]
				var cell := Vector2i(floori(uv[i].x*8),floori(uv[i].y*4))
				if cell == Vector2i(3,0) and v.y < 0.49:
					var tear := maxf(0.0,1.0-absf(v.x-0.20)/0.14)
					v.y += (0.055 + tear*0.045) * (1.0 if tier == 0 else 0.45)
				vertices[i] = v
			arrays[Mesh.ARRAY_VERTEX] = vertices
			changed.add_surface_from_arrays(original.surface_get_primitive_type(surface),arrays,[],{},original.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			changed.surface_set_material(surface,original.surface_get_material(surface))
		_meshes[key] = changed
	body.mesh = _meshes[key]
