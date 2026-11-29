extends RefCounted
## Temporary, visual-only inserts for named-enemy scenes. No physics or navigation nodes.

static func make(kind: StringName) -> Node3D:
	var root := Node3D.new()
	root.name = "OfficerSceneInsert"
	match kind:
		&"strand_tally":
			_box(root, Vector3(0.42, 0.025, 0.22), Vector3.ZERO, Color("796047"))
			for i in 6:
				_box(root, Vector3(0.014, 0.004, 0.11), Vector3(-0.14 + i * 0.052, 0.015, 0), Color("2e2722"))
		&"kask_list":
			_box(root, Vector3(0.30, 0.012, 0.22), Vector3.ZERO, Color("b7a987"))
			for i in 5:
				_box(root, Vector3(0.18 - 0.012 * (i % 2), 0.003, 0.008), Vector3(0, 0.008, -0.075 + i * 0.035), Color("514639"))
				if i < 4:
					_box(root, Vector3(0.20, 0.003, 0.004), Vector3(0, 0.010, -0.075 + i * 0.035), Color("844e3b"))
		_:
			root.free()
			return null
	return root

static func _box(parent: Node3D, dimensions: Vector3, at: Vector3, tint: Color) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 1.0
	part.material_override = material
	part.position = at
	parent.add_child(part)
