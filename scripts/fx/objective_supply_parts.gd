extends RefCounted
## The approved district goods, kept within the existing 2.4 x 2.2 metre depot footprint.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const WOOD := Color("554334")
const IRON := Color("444a45")
const CLOTH := Color("80745a")

static func build(parent: Node3D, district: StringName) -> void:
	_pallet(parent)
	match district:
		&"quays":
			for layer in 3:
				for side in [-1.0,1.0]:
					_parcel(parent,Vector3(side*0.48,0.24+layer*0.32,0),Vector3(0.88,0.32,1.24),Color("82775e").darkened(layer*0.035))
			_tag(parent,Vector3(0,0.70,0.65),Color("8b7e5e"),3)
		&"saltmarket":
			for at in [Vector3(-0.58,0.17,-0.38),Vector3(0.48,0.17,-0.38),Vector3(0,0.17,0.47)]:
				_sack(parent,at,Color("99917b"))
			for i in 7: _lump(parent,Vector3(-0.75+i*0.22,0.20,0.86),Vector3(0.14,0.07,0.12),Color("c0bba6"))
		&"tanners_row":
			for layer in 6:
				var skin := _parcel(parent,Vector3((layer%2)*0.08-0.04,0.23+layer*0.16,0),Vector3(1.78,0.17,1.52),Color("76604a").darkened(layer*0.035))
				for side in [-1.0,1.0]:
					P.box(skin,Vector3(0.14,0.06,0.30),Vector3(side*0.82,-0.03,0.40),Color("574532"))
			for x in [-0.47,0.47]:
				P.box(parent,Vector3(0.055,0.025,1.56),Vector3(x,1.12,0),Color("463d30"))
				for z in [-0.77,0.77]: P.box(parent,Vector3(0.055,0.92,0.025),Vector3(x,0.66,z),Color("463d30"))
		&"shambles":
			_crate(parent,Vector3(-0.45,0.18,0),Vector3(1.14,0.82,1.48))
			P.box(parent,Vector3(1.01,0.56,1.34),Vector3(-0.45,0.55,0),Color("9e9277"))
			for i in 3: _meat(parent,Vector3(-0.64+(i%2)*0.38,0.96, -0.43+i*0.39))
			_barrel(parent,Vector3(0.66,0.18,0.05),0.43,Color("815d50"))
			for i in 4: _lump(parent,Vector3(0.50+(i%2)*0.25,1.06,-0.1+(i/2)*0.22),Vector3(0.12,0.065,0.12),Color("c0b69a"))
		&"weavers_steps":
			_barrel(parent,Vector3(-0.57,0.18,-0.13),0.49,Color("364653"))
			_barrel(parent,Vector3(0.56,0.18,0.17),0.43,Color("6e603c"))
			for i in 3: _parcel(parent,Vector3(0.55,1.11+i*0.10,0.21),Vector3(0.64,0.11,0.61),Color("3f4b58") if i%2==0 else Color("84714a"))
		&"candle_lane":
			for at in [Vector3(-0.55,0.18,-0.12),Vector3(0.55,0.18,0.16)]:
				_barrel(parent,at,0.45,Color("a18f60"))
				for i in 6:
					var angle := TAU*i/6.0
					var length := 0.18+(i%3)*0.055
					P.box(parent,Vector3(0.07,length,0.07),at+Vector3(sin(angle)*0.43,1.02-length*0.5,cos(angle)*0.43),Color("a18f60"))
			for i in 3: P.box(parent,Vector3(0.42,0.16,0.32),Vector3(-0.58,1.12+i*0.17,-0.10),Color("a18d5a"))
		&"goldsmiths_walk":
			_crate(parent,Vector3(0,0.18,0),Vector3(1.9,0.78,1.55))
			P.box(parent,Vector3(1.76,0.56,1.41),Vector3(0,0.56,0),Color("292d2b"))
			for row in 3:
				for col in 5: _lump(parent,Vector3(-0.72+col*0.34,0.91+((row+col)%2)*0.10,-0.50+row*0.48),Vector3(0.36,0.30,0.42),Color("292d2b").lightened((col%2)*0.035))
		&"bourse":
			_crate(parent,Vector3(0,0.18,0),Vector3(1.9,0.72,1.55))
			P.box(parent,Vector3(1.89,0.06,1.54),Vector3(0,0.87,0),WOOD)
			for row in 2:
				for col in 3:
					_bundle(parent,Vector3(-0.61+col*0.61,0.90,-0.39+row*0.72),Vector3(0.48,0.25,0.60),Color("797049"))
		&"lindenhall":
			_crate(parent,Vector3(-0.48,0.18,0),Vector3(1.08,0.65,1.45))
			P.box(parent,Vector3(0.94,0.46,1.31),Vector3(-0.48,0.52,0),Color("5c503b"))
			for i in 4: _lump(parent,Vector3(-0.75+(i%2)*0.43,0.89,-0.36+(i/2)*0.62),Vector3(0.40,0.26,0.53),Color("977348"))
			_barrel(parent,Vector3(0.63,0.18,0.12),0.44,WOOD)
			for i in 3: A.bottle(parent,Vector3(0.48+(i%2)*0.23,1.08,-0.06+(i/2)*0.27),Color("414c37"))
		&"outer_ward":
			_crate(parent,Vector3(0,0.18,0),Vector3(1.9,0.62,1.55))
			for z in [-0.43,0.43]:P.box(parent,Vector3(1.80,0.05,0.08),Vector3(0,0.83,z),WOOD)
			for i in 8:
				var x := -0.76+i*0.215
				A.bar(parent,Vector3(x,0.88,-0.66),Vector3(x,0.88,0.61),0.025,Color("6a5840"))
				var head := P.mesh(parent,_cone(0.075,0.20),Vector3(x,0.88,-0.69),IRON)
				head.rotation.x = -PI/2
				P.box(parent,Vector3(0.12,0.025,0.16),Vector3(x,0.88,0.52),Color("7a7867"))
		&"treasury":
			_crate(parent,Vector3(0,0.18,0),Vector3(1.9,0.57,1.55))
			P.box(parent,Vector3(1.89,0.06,1.54),Vector3(0,0.75,0),WOOD)
			for row in 2:
				for col in 3:
					for level in 2:
						A.book(parent,Vector3(-0.63+col*0.62,0.78+level*0.17,-0.38+row*0.71),Color("3e4a3e") if col%2==0 else Color("4e4436"),1.1)
		&"keep", _:
			_crate(parent,Vector3(-0.44,0.18,0),Vector3(1.18,0.85,1.55))
			P.box(parent,Vector3(1.17,0.06,1.54),Vector3(-0.44,1.02,0),WOOD)
			for i in 3:
				var roll := P.cylinder(parent,0.24,1.40,Vector3(0.64,0.45+i*0.40,0),Color("5c6259").darkened(i*0.04))
				roll.rotation.x = PI/2
				for z in [-0.44,0.44]:
					var strap := P.ring(parent,0.25,Vector3(0.64,0.45+i*0.40,z),Color("40392e"))
					strap.rotation.x = PI/2
			_helmet(parent,Vector3(-0.45,1.05,0))

static func _pallet(parent: Node3D) -> void:
	for x in [-0.80,0.80]: P.box(parent,Vector3(0.18,0.16,1.80),Vector3(x,0.08,0),WOOD.darkened(0.15))
	for i in 5: P.box(parent,Vector3(2.1,0.09,0.29),Vector3(0,0.16,-0.68+i*0.34),WOOD.lightened((i%2)*0.04))

static func _crate(parent: Node3D, at: Vector3, size: Vector3) -> void:
	P.box(parent,Vector3(size.x,0.08,size.z),at+Vector3(0,0.04,0),WOOD.darkened(0.15))
	for layer in 3:
		var y := size.y*(layer+0.5)/3.0
		for side in [-1.0,1.0]:
			P.box(parent,Vector3(size.x, size.y/3.0-0.018,0.07),at+Vector3(0,y,side*size.z*0.5),WOOD.lightened(layer*0.025))
			P.box(parent,Vector3(0.07,size.y/3.0-0.018,size.z),at+Vector3(side*size.x*0.5,y,0),WOOD)
	for side in [-1.0,1.0]:
		for front in [-1.0,1.0]: P.box(parent,Vector3(0.09,size.y+0.04,0.09),at+Vector3(side*(size.x*0.5-0.05),size.y*0.5,front*(size.z*0.5-0.04)),WOOD.darkened(0.12))

static func _parcel(parent: Node3D, at: Vector3, size: Vector3, colour: Color) -> Node3D:
	var root := Node3D.new()
	root.position = at
	parent.add_child(root)
	_lump(root,Vector3.ZERO,size,colour)
	# The folded seam belongs to the cloth bundle itself, rather than hovering decoration.
	P.box(root,Vector3(size.x*0.88,0.025,size.z*0.04),Vector3(0,size.y*0.08,size.z*0.45),colour.darkened(0.19))
	return root

static func _sack(parent: Node3D, at: Vector3, colour: Color) -> void:
	_lump(parent,at+Vector3(0,0.46,0),Vector3(0.72,0.92,0.68),colour)
	P.cylinder(parent,0.09,0.14,at+Vector3(0,0.93,0),colour.darkened(0.16))
	P.mesh(parent,_cone(0.17,0.16),at+Vector3(0,1.05,0),colour)
	P.ring(parent,0.11,at+Vector3(0,0.93,0),Color("534833"))

static func _lump(parent: Node3D, at: Vector3, size: Vector3, colour: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var rings := [-0.5,-0.30,0.30,0.5]
	var widths := [0.52,1.0,0.94,0.48]
	for row in 3:
		for col in 8:
			var a := TAU*col/8.0
			var b := TAU*(col+1)/8.0
			var corners := [Vector3(sin(a)*widths[row]*0.5,rings[row],cos(a)*widths[row]*0.5)*size,Vector3(sin(b)*widths[row]*0.5,rings[row],cos(b)*widths[row]*0.5)*size,Vector3(sin(b)*widths[row+1]*0.5,rings[row+1],cos(b)*widths[row+1]*0.5)*size,Vector3(sin(a)*widths[row+1]*0.5,rings[row+1],cos(a)*widths[row+1]*0.5)*size]
			for i in [0,2,1,0,3,2]: tool.add_vertex(corners[i])
	for row in [0,3]:
		for col in 8:
			for index in ([col,col+1] if row==0 else [col+1,col]):
				var a: float = TAU*index/8.0
				tool.add_vertex(Vector3(sin(a)*widths[row]*0.5,rings[row],cos(a)*widths[row]*0.5)*size)
			tool.add_vertex(Vector3(0,rings[row],0)*size)
	tool.generate_normals()
	P.mesh(parent,tool.commit(),at,colour)

static func _barrel(parent: Node3D, at: Vector3, radius: float, contents: Color) -> void:
	var scale := radius/0.9
	A.kit(parent,"dungeon/barrel_large.gltf.glb",at,scale)
	P.cylinder(parent,radius*0.94,0.03,at+Vector3(0,2.0*scale+0.015,0),contents)
	var rim := TorusMesh.new()
	rim.inner_radius=radius*0.91
	rim.outer_radius=radius*1.02
	rim.rings=12
	rim.ring_segments=4
	P.mesh(parent,rim,at+Vector3(0,2.0*scale,0),WOOD.lightened(0.12))

static func _meat(parent: Node3D, at: Vector3) -> void:
	_lump(parent,at,Vector3(0.42,0.23,0.42),Color("79574e"))
	P.box(parent,Vector3(0.08,0.025,0.32),at+Vector3(0,0.12,0),Color("b1a489"))

static func _bundle(parent: Node3D, at: Vector3, size: Vector3, binding: Color) -> void:
	P.box(parent,size,at+Vector3(0,size.y*0.5,0),Color("b5a98c"))
	P.box(parent,Vector3(0.05,size.y+0.01,size.z+0.01),at+Vector3(0,size.y*0.5,0),binding)
	for y in [0.06,0.13,0.20]:
		if y<size.y: P.box(parent,Vector3(size.x,0.012,0.012),at+Vector3(0,y,size.z*0.5),Color("8d8066"))

static func _tag(parent: Node3D, at: Vector3, colour: Color, marks: int) -> void:
	P.box(parent,Vector3(0.38,0.23,0.025),at,colour)
	for i in marks: P.box(parent,Vector3(0.018,0.13,0.008),at+Vector3(-0.10+i*0.075,0,0.018),WOOD.darkened(0.2))

static func _helmet(parent: Node3D, at: Vector3) -> void:
	var donor: Node3D = load("res://assets/characters/Knight.glb").instantiate()
	var source: MeshInstance3D = donor.find_child("Knight_Helmet",true,false)
	var copy := P.mesh(parent,source.mesh,at,IRON)
	copy.scale = Vector3.ONE*0.42
	copy.position -= source.mesh.get_aabb().position*0.42
	copy.position.x -= source.mesh.get_aabb().size.x*0.21
	copy.position.z -= source.mesh.get_aabb().size.z*0.21
	donor.free()

static func _cone(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	return mesh
