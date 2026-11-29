extends RefCounted
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")

static func apply(wrapper: Node3D) -> void:
	var sword: MeshInstance3D = wrapper._instance.find_child("1H_Sword",true,false)
	if sword == null or sword.has_node("StrandSabreGuard"): return
	var source := sword.mesh
	sword.set_meta("sabre_source", source)
	var curved := ArrayMesh.new()
	var bounds := source.get_aabb()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX].duplicate()
		for i in points.size():
			var along := clampf((points[i].y-0.25)/maxf(bounds.end.y-0.25,0.01),0,1)
			if points[i].y > 0.25: points[i].x *= 0.65
			points[i].x += 0.16*along*along
		arrays[Mesh.ARRAY_VERTEX] = points
		curved.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		curved.surface_set_material(surface,source.surface_get_material(surface))
	sword.mesh = curved
	var steel := ShaderMaterial.new()
	steel.shader = load("res://shaders/strand_sabre.gdshader")
	sword.material_override = steel
	var guard := Node3D.new()
	guard.name = "StrandSabreGuard"
	sword.add_child(guard)
	for pair in [[Vector3(-0.19,0.18,0),Vector3(-0.25,-0.10,0)],[Vector3(-0.25,-0.10,0),Vector3(0,-0.20,0)]]:
		A.bar(guard,pair[0],pair[1],0.025,Color("a58a55"))
	P.box(guard,Vector3(0.38,0.055,0.08),Vector3(0,0.18,0),Color("a58a55"))
