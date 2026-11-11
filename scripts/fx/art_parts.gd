extends RefCounted
## Small, matte costume and environment parts. These meshes add no collision.

static func material(colour: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = colour
	result.roughness = 0.95
	return result

static func mesh(parent: Node3D, geometry: Mesh, at: Vector3, colour: Color, overlay: Material = null) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = geometry
	part.position = at
	part.material_override = material(colour)
	part.material_overlay = overlay
	parent.add_child(part)
	return part

static func box(parent: Node3D, size: Vector3, at: Vector3, colour: Color, overlay: Material = null) -> MeshInstance3D:
	var geometry := BoxMesh.new()
	geometry.size = size
	return mesh(parent, geometry, at, colour, overlay)

static func cylinder(parent: Node3D, radius: float, height: float, at: Vector3, colour: Color, overlay: Material = null) -> MeshInstance3D:
	var geometry := CylinderMesh.new()
	geometry.top_radius = radius
	geometry.bottom_radius = radius
	geometry.height = height
	geometry.radial_segments = 12
	return mesh(parent, geometry, at, colour, overlay)

static func ring(parent: Node3D, radius: float, at: Vector3, colour: Color, overlay: Material = null) -> MeshInstance3D:
	var geometry := TorusMesh.new()
	geometry.inner_radius = radius * 0.62
	geometry.outer_radius = radius
	geometry.rings = 12
	geometry.ring_segments = 6
	return mesh(parent, geometry, at, colour, overlay)

static func panel(parent: Node3D, vertices: PackedVector3Array, colour: Color, overlay: Material = null) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, vertices.size() - 1):
		for index in [0, i, i + 1]:
			tool.add_vertex(vertices[index])
	tool.generate_normals()
	var result := mesh(parent, tool.commit(), Vector3.ZERO, colour, overlay)
	(result.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	return result
