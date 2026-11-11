extends RefCounted
## Approved district trades, built inside a nominal 2.4 m square existing cover footprint.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const WOOD := Color("544231")
const IRON := Color("424946")
const STONE := Color("66695e")
const ROPE := Color("827254")

static func build(parent: Node3D, district: StringName) -> void:
	match district:
		&"quays": _quays(parent)
		&"saltmarket": _salt(parent)
		&"tanners_row": _tannery(parent)
		&"shambles": _shambles(parent)
		&"weavers_steps": _weavers(parent)
		&"candle_lane": _candles(parent)
		&"goldsmiths_walk": _goldsmith(parent)
		&"bourse": _bourse(parent)
		&"lindenhall": _garden(parent)
		&"outer_ward": _winch(parent)
		&"treasury": _vault(parent)
		&"keep": _throne(parent)

static func _box(root: Node3D,size: Vector3,at: Vector3,colour := WOOD) -> MeshInstance3D:
	return P.box(root,size,at,colour)

static func _frame(root: Node3D,height: float,depth := -0.65,colour := WOOD) -> void:
	for side in [-1.0,1.0]:
		_box(root,Vector3(0.16,height,0.18),Vector3(side*0.95,height*0.5,depth),colour)
	_box(root,Vector3(2.12,0.18,0.22),Vector3(0,height,depth),colour)

static func _vat(root: Node3D,at: Vector3,radius: float,liquid: Color) -> void:
	P.cylinder(root,radius,0.65,at+Vector3(0,0.33,0),WOOD)
	for y in [0.12,0.57]: P.ring(root,radius*1.02,at+Vector3(0,y,0),IRON)
	P.cylinder(root,radius*0.87,0.02,at+Vector3(0,0.66,0),liquid)

static func _lump(root: Node3D,size: Vector3,at: Vector3,colour: Color) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1
	shape.radial_segments = 8
	shape.rings = 4
	var part := P.mesh(root,shape,at,colour)
	part.scale = size
	return part

static func _crate(root: Node3D,at: Vector3,size: Vector3) -> void:
	_box(root,size,at+Vector3(0,size.y/2,0))
	for x in [-0.38,0.38]:
		_box(root,Vector3(size.x*0.11,size.y*1.04,size.z*1.03),at+Vector3(x*size.x,size.y/2,0),WOOD.lightened(0.08))

static func _quays(root: Node3D) -> void:
	_crate(root,Vector3(-0.38,0,0.25),Vector3(1.32,0.72,1.52))
	_box(root,Vector3(0.24,2.85,0.25),Vector3(-0.75,1.43,-0.70))
	var boom := _box(root,Vector3(1.85,0.18,0.20),Vector3(0.03,2.67,-0.70))
	boom.rotation.z = 0.08
	A.bar(root,Vector3(-0.75,1.45,-0.70),Vector3(0.60,2.70,-0.70),0.065,WOOD.lightened(0.08))
	A.bar(root,Vector3(0.79,2.72,-0.70),Vector3(0.79,1.05,-0.70),0.023,ROPE)
	P.ring(root,0.12,Vector3(0.79,1.0,-0.70),IRON).rotation.x = PI/2
	# Loose diamond net against the cargo, not a blocking wall across the lane.
	for i in 6:
		var x := -0.98+i*0.24
		A.bar(root,Vector3(x,0.12,1.05),Vector3(minf(x+0.54,0.44),0.73,1.05),0.012,ROPE)
		A.bar(root,Vector3(x,0.73,1.05),Vector3(minf(x+0.54,0.44),0.12,1.05),0.012,ROPE)
	for y in [0.12,0.35,0.58,0.73]: A.bar(root,Vector3(-0.98,y,1.05),Vector3(0.44,y,1.05),0.012,ROPE)
	for i in 3: P.ring(root,0.18+i*0.04,Vector3(0.73,0.06+i*0.035,0.50),ROPE)

static func _salt(root: Node3D) -> void:
	_box(root,Vector3(2.20,0.34,2.05),Vector3(0,0.18,0))
	var heap := CylinderMesh.new()
	heap.top_radius = 0.18
	heap.bottom_radius = 0.90
	heap.height = 0.85
	heap.radial_segments = 7
	P.mesh(root,heap,Vector3(-0.18,0.74,0.15),Color("b9b5a2"))
	_box(root,Vector3(0.75,0.10,0.64),Vector3(0.67,1.27,-0.58))
	A.bar(root,Vector3(0.64,0.4,-0.57),Vector3(0.64,2.02,-0.57),0.045,IRON)
	A.bar(root,Vector3(0.03,1.87,-0.57),Vector3(1.11,1.87,-0.57),0.035,IRON)
	for x in [0.11,1.02]:
		A.bar(root,Vector3(x,1.87,-0.57),Vector3(x,1.48,-0.57),0.012,ROPE)
		P.cylinder(root,0.20,0.04,Vector3(x,1.45,-0.57),IRON)

static func _tannery(root: Node3D) -> void:
	_frame(root,2.55,-0.67)
	var hide := PackedVector3Array([Vector3(-0.72,2.34,-0.56),Vector3(-0.33,2.22,-0.50),Vector3(0.27,2.22,-0.50),Vector3(0.70,2.35,-0.56),Vector3(0.49,1.91,-0.43),Vector3(0.64,1.04,-0.39),Vector3(0.25,1.20,-0.35),Vector3(-0.18,1.18,-0.35),Vector3(-0.62,0.96,-0.39),Vector3(-0.48,1.84,-0.43)])
	P.panel(root,hide,Color("786046"))
	for x in [-0.69,0.69]: A.bar(root,Vector3(x,2.51,-0.65),Vector3(x,2.30,-0.56),0.015,ROPE)
	_vat(root,Vector3(0,0,0.33),0.81,Color("40452c"))
	A.bar(root,Vector3(-0.62,0.55,0.07),Vector3(0.52,1.45,0.54),0.034,WOOD.lightened(0.12))

static func _shambles(root: Node3D) -> void:
	_frame(root,2.58,-0.58)
	for x in [-0.40,0.35]:
		A.bar(root,Vector3(x,2.56,-0.58),Vector3(x,2.22,-0.58),0.025,IRON)
		P.ring(root,0.105,Vector3(x,2.15,-0.58),IRON).rotation.x = PI/2
	_lump(root,Vector3(0.72,1.20,0.55),Vector3(-0.28,1.52,-0.51),Color("765047"))
	for x in [-0.48,-0.12]:
		A.bar(root,Vector3(x,1.77,-0.50),Vector3(x+0.06,2.12,-0.55),0.085,Color("9b8066"))
	_box(root,Vector3(1.65,0.68,1.08),Vector3(0,0.35,0.43),WOOD.darkened(0.12))
	_box(root,Vector3(1.77,0.10,1.16),Vector3(0,0.74,0.43),Color("594333"))
	A.residue(root,Vector3(0,0.80,0.43),Vector2(1.45,0.84),Color(0.26,0.08,0.055,0.60))

static func _weavers(root: Node3D) -> void:
	_frame(root,2.58,-0.72)
	for side in [-1.0,1.0]:
		var x: float = side*0.43
		var cloth := Color("465e5a") if side < 0 else Color("786554")
		P.panel(root,PackedVector3Array([Vector3(x-0.36,2.49,-0.66),Vector3(x+0.36,2.49,-0.66),Vector3(x+0.32,1.04,-0.53),Vector3(x-0.32,1.16,-0.53)]),cloth)
		P.panel(root,PackedVector3Array([Vector3(x-0.05,2.49,-0.63),Vector3(x+0.10,2.49,-0.63),Vector3(x+0.09,1.08,-0.49),Vector3(x-0.04,1.11,-0.49)]),cloth.lightened(0.08))
	_vat(root,Vector3(-0.48,0,0.35),0.54,Color("354e54"))
	_vat(root,Vector3(0.64,0,0.36),0.45,Color("5b3d47"))

static func _candles(root: Node3D) -> void:
	_frame(root,2.34,-0.62)
	for side in [-1.0,1.0]:
		var at := Vector3(side*0.53,0,0.20)
		_vat(root,at,0.51,Color("a2936e"))
		for i in 3: _box(root,Vector3(0.05,0.19+i*0.025,0.04),at+Vector3(-0.25+i*0.21,0.57,0.45),Color("9d8f6c"))
	for i in 6:
		var x := -0.76+i*0.30
		A.bar(root,Vector3(x,2.30,-0.62),Vector3(x,2.02,-0.62),0.012,ROPE)
		P.cylinder(root,0.065,0.61+(i%2)*0.12,Vector3(x,1.73,-0.62),Color("b0a27c"))

static func _strongbox(root: Node3D,at: Vector3,size: Vector3) -> void:
	_box(root,size,at+Vector3(0,size.y/2,0),Color("4e4f41"))
	for x in [-0.37,0.37]: _box(root,Vector3(size.x*0.09,size.y*1.04,size.z*1.03),at+Vector3(x*size.x,size.y/2,0),IRON.lightened(0.09))
	_box(root,Vector3(0.17,0.22,0.07),at+Vector3(0,size.y*0.60,size.z*0.53),Color("8d794e"))

static func _goldsmith(root: Node3D) -> void:
	_frame(root,2.62,-0.66,Color("575641"))
	_box(root,Vector3(1.37,0.70,0.12),Vector3(0,2.03,-0.59),Color("3d4942"))
	for x in [-0.45,0.45]: A.bar(root,Vector3(x,2.59,-0.65),Vector3(x,2.30,-0.59),0.017,IRON)
	var sign := P.ring(root,0.25,Vector3(0,2.05,-0.50),Color("a68c55"))
	sign.rotation.x = PI/2
	_strongbox(root,Vector3(-0.15,0,0.30),Vector3(1.73,0.80,1.05))

static func _table(root: Node3D) -> void:
	_box(root,Vector3(2.18,0.12,1.98),Vector3(0,0.82,0))
	for x in [-0.88,0.88]:
		for z in [-0.74,0.74]: _box(root,Vector3(0.15,0.77,0.15),Vector3(x,0.39,z))

static func _bourse(root: Node3D) -> void:
	_table(root)
	for i in 3: A.book(root,Vector3(-0.52,0.89+i*0.15,-0.27),Color("485143") if i%2 == 0 else Color("65533c"),1.14)
	var open_book := A.book(root,Vector3(0.55,0.91,0.45),Color("514832"),1.1)
	open_book.rotation.y = -0.26
	for i in 7:
		P.cylinder(root,0.10,0.04+(i%3)*0.055,Vector3(0.18+(i%3)*0.23,0.93+(i%3)*0.027,-0.44+floorf(i/3.0)*0.24),Color("9b8453"))
	_box(root,Vector3(0.20,0.30,0.20),Vector3(-0.65,1.05,0.45),IRON)

static func _garden(root: Node3D) -> void:
	_box(root,Vector3(2.30,0.88,2.30),Vector3(0,0.45,0),STONE.darkened(0.12))
	for y in [0.30,0.58]:
		for side in [-1.0,1.0]:
			_box(root,Vector3(2.30,0.018,0.012),Vector3(0,y,side*1.154),STONE.darkened(0.28))
			_box(root,Vector3(0.012,0.018,2.30),Vector3(side*1.154,y,0),STONE.darkened(0.28))
	for i in 3:
		for side in [-1.0,1.0]:
			_box(root,Vector3(0.014,0.86,0.012),Vector3(-0.58+i*0.58,0.45,side*1.154),STONE.darkened(0.24))
			_box(root,Vector3(0.012,0.86,0.014),Vector3(side*1.154,0.45,-0.58+i*0.58),STONE.darkened(0.24))
	for side in [-1.0,1.0]:
		P.cylinder(root,0.13,1.60,Vector3(side*0.89,1.69,-0.73),STONE)
		for y in [0.96,2.46]: _box(root,Vector3(0.35,0.13,0.42),Vector3(side*0.89,y,-0.73),STONE.lightened(0.06))
	_box(root,Vector3(2.25,0.19,0.68),Vector3(0,2.60,-0.72),STONE)
	P.panel(root,PackedVector3Array([Vector3(-1.12,2.69,-0.36),Vector3(1.12,2.69,-0.36),Vector3(0,3.06,-0.36)]),STONE.lightened(0.08))
	for side in [-1.0,1.0]:
		P.panel(root,PackedVector3Array([Vector3(side*1.12,2.69,-0.36),Vector3(0,3.06,-0.36),Vector3(0,3.06,-1.06),Vector3(side*1.12,2.69,-1.06)]),STONE)
	_box(root,Vector3(0.62,0.58,0.62),Vector3(0,1.18,0.20),STONE)
	_lump(root,Vector3(0.90/root.scale.x,0.50,0.60/root.scale.z),Vector3(0,1.70,0.20),STONE.lightened(0.08))
	var donor: Node = load("res://assets/characters/Knight.glb").instantiate()
	var head := donor.find_child("Knight_Head",true,false) as MeshInstance3D
	var statue := P.mesh(root,head.mesh,Vector3(0,1.10,0.18),STONE.lightened(0.08))
	statue.scale = Vector3(0.64/root.scale.x,0.64,0.64/root.scale.z)
	donor.free()

static func _winch(root: Node3D) -> void:
	_box(root,Vector3(2.20,0.27,2.10),Vector3(0,0.15,0))
	for side in [-1.0,1.0]:
		A.bar(root,Vector3(side*0.83,0.27,-0.72),Vector3(side*0.83,1.54,0.0),0.09,WOOD.lightened(0.06))
		A.bar(root,Vector3(side*0.83,0.27,0.72),Vector3(side*0.83,1.54,0.0),0.09,WOOD.lightened(0.06))
	A.bar(root,Vector3(-1.05,1.50,0),Vector3(1.05,1.50,0),0.14,WOOD)
	for i in 6:
		var ring := P.ring(root,0.24,Vector3(-0.30+i*0.12,1.50,0),ROPE)
		ring.rotation.z = PI/2
	var wheel := P.ring(root,0.47,Vector3(0.96,1.50,0),IRON)
	wheel.rotation.z = PI/2
	for i in 6:
		var angle := TAU*i/6
		A.bar(root,Vector3(0.96,1.50,0),Vector3(0.96,1.50+cos(angle)*0.43,sin(angle)*0.43),0.028,IRON)
	for i in 3:
		var at := Vector3(-0.68+i*0.52,0.70,-0.86)
		_box(root,Vector3(0.09,1.10,0.09),at,WOOD.lightened(0.09))
		var spike := CylinderMesh.new(); spike.top_radius = 0; spike.bottom_radius = 0.065; spike.height = 0.24; spike.radial_segments = 4
		P.mesh(root,spike,at+Vector3(0,0.66,0),WOOD.lightened(0.18))

static func _vault(root: Node3D) -> void:
	_box(root,Vector3(2.27,2.60,0.72),Vector3(0,1.31,-0.70),STONE)
	_box(root,Vector3(1.55,2.20,0.14),Vector3(0,1.13,-0.26),IRON.darkened(0.18))
	for x in [-0.65,0.65]: _box(root,Vector3(0.08,2.08,0.16),Vector3(x,1.13,-0.17),IRON.lightened(0.12))
	for y in [0.38,1.78]: _box(root,Vector3(1.54,0.10,0.17),Vector3(0,y,-0.16),IRON.lightened(0.08))
	var wheel := P.ring(root,0.32,Vector3(0.20,1.24,-0.03),Color("8d7d57"))
	wheel.rotation.x = PI/2
	for i in 6:
		var angle := TAU*i/6
		A.bar(root,Vector3(0.20,1.24,-0.03),Vector3(0.20+cos(angle)*0.29,1.24+sin(angle)*0.29,-0.03),0.025,IRON.lightened(0.1))
	_strongbox(root,Vector3(-0.55,0,0.60),Vector3(0.94,0.57,0.86))

static func _throne(root: Node3D) -> void:
	_box(root,Vector3(2.26,0.22,2.24),Vector3(0,0.12,0),STONE.darkened(0.14))
	_box(root,Vector3(1.12,0.23,1.03),Vector3(0,0.77,0.20),WOOD.darkened(0.13))
	_box(root,Vector3(1.14,1.95,0.20),Vector3(0,1.44,-0.37),WOOD.darkened(0.13))
	_box(root,Vector3(0.82,1.43,0.08),Vector3(0,1.51,-0.23),Color("62604b"))
	for side in [-1.0,1.0]:
		_box(root,Vector3(0.16,0.72,0.17),Vector3(side*0.50,0.57,0.57))
		_box(root,Vector3(0.19,0.13,1.10),Vector3(side*0.53,1.10,0.20))
		A.bar(root,Vector3(side*0.95,0.25,-0.93),Vector3(side*0.95,2.94,-0.93),0.035,IRON)
		P.panel(root,PackedVector3Array([Vector3(side*0.95-0.24,2.81,-0.91),Vector3(side*0.95+0.24,2.81,-0.91),Vector3(side*0.95+0.24,1.42,-0.91),Vector3(side*0.95,1.17,-0.91),Vector3(side*0.95-0.24,1.42,-0.91)]),Color("676345"))
		_box(root,Vector3(0.06,0.77,0.025),Vector3(side*0.95,2.15,-0.89),Color("99875a"))
