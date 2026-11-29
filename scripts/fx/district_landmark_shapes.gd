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

static func build_small(root: Node3D,district: StringName) -> void:
	# Working objects at waist height: only the raid's main landmark carries the tall silhouette.
	match district:
		&"quays":
			_crate(root,Vector3.ZERO,Vector3(2.08,0.92,1.90))
			for i in 6:
				var x := -0.91+i*0.33
				A.bar(root,Vector3(x,0.10,0.98),Vector3(minf(x+0.55,1.02),0.89,0.98),0.024,ROPE)
				A.bar(root,Vector3(x,0.89,0.98),Vector3(minf(x+0.55,1.02),0.10,0.98),0.024,ROPE)
			for i in 4: P.ring(root,0.28+i*0.07,Vector3(-0.23,0.99+i*0.04,0.12),ROPE)
		&"saltmarket":
			_box(root,Vector3(2.2,0.25,2.0),Vector3(0,0.14,0))
			for side in [-1.0,1.0]:
				var heap := CylinderMesh.new()
				heap.top_radius = 0.08
				heap.bottom_radius = 0.54
				heap.height = 0.72 if side<0 else 1.08
				heap.radial_segments = 7
				P.mesh(root,heap,Vector3(side*0.53,0.25+heap.height*0.5,0),Color("b9b5a2"))
			for z in [-0.94,0.94]: _box(root,Vector3(2.2,0.35,0.09),Vector3(0,0.39,z))
		&"tanners_row":
			_vat(root,Vector3(-0.35,0,0.13),0.72,Color("40452c"))
			_box(root,Vector3(0.14,1.47,0.15),Vector3(0.83,0.74,-0.57))
			_box(root,Vector3(0.65,0.14,0.17),Vector3(0.78,1.48,-0.57))
			P.panel(root,PackedVector3Array([Vector3(0.48,1.43,-0.46),Vector3(1.04,1.43,-0.46),Vector3(0.95,0.63,-0.33),Vector3(0.58,0.76,-0.33)]),Color("8c7352"))
			A.bar(root,Vector3(-0.85,0.28,0.08),Vector3(0.16,1.27,0.46),0.05,WOOD.lightened(0.15))
		&"shambles":
			_box(root,Vector3(2.08,0.94,1.78),Vector3(0,0.47,0))
			_box(root,Vector3(2.18,0.15,1.88),Vector3(0,0.99,0),WOOD.lightened(0.06))
			A.residue(root,Vector3(0,1.08,0),Vector2(1.76,1.42),Color(0.26,0.08,0.055,0.72))
			_box(root,Vector3(0.08,0.43,0.53),Vector3(-0.35,1.28,-0.23),IRON.lightened(0.12))
			_box(root,Vector3(0.10,0.42,0.13),Vector3(-0.35,1.66,-0.36),WOOD.darkened(0.12))
			_lump(root,Vector3(0.67,0.25,0.60),Vector3(0.48,1.20,0.25),Color("765047"))
		&"weavers_steps":
			_vat(root,Vector3(-0.44,0,0.17),0.62,Color("354e54"))
			_crate(root,Vector3(0.63,0,-0.25),Vector3(0.96,0.67,1.24))
			for i in 4: _box(root,Vector3(0.86,0.12,1.10),Vector3(0.61,0.75+i*0.12,-0.24),Color("526f68") if i%2==0 else Color("8a735b"))
			A.bar(root,Vector3(-0.91,0.40,-0.16),Vector3(-0.09,1.35,0.63),0.045,WOOD.lightened(0.1))
		&"candle_lane":
			_vat(root,Vector3(-0.46,0,0.25),0.62,Color("a2936e"))
			_crate(root,Vector3(0.61,0,-0.12),Vector3(0.95,0.66,1.30))
			for i in 6:
				P.cylinder(root,0.095,0.45+(i%3)*0.16,Vector3(0.35+(i%2)*0.40,0.92+(i%3)*0.08,-0.51+floorf(i/2.0)*0.38),Color("b0a27c"))
		&"goldsmiths_walk":
			_strongbox(root,Vector3(0,0,0),Vector3(2.08,0.84,1.73))
			for x in [-0.57,0,0.57]: P.ring(root,0.20,Vector3(x,0.91,0.20),Color("b3985c"))
			_box(root,Vector3(0.11,0.73,0.12),Vector3(0,1.23,-0.50),IRON)
			_box(root,Vector3(1.37,0.09,0.11),Vector3(0,1.59,-0.50),IRON)
			for x in [-0.53,0.53]:
				A.bar(root,Vector3(x,1.59,-0.5),Vector3(x,1.16,-0.5),0.02,ROPE)
				P.cylinder(root,0.23,0.04,Vector3(x,1.15,-0.5),Color("938255"))
		&"bourse":
			_table(root)
			for i in 3: A.book(root,Vector3(-0.49,0.89+i*0.15,-0.27),Color("485143") if i%2==0 else Color("65533c"),1.22)
			for i in 7: P.cylinder(root,0.13,0.07+(i%3)*0.06,Vector3(0.12+(i%3)*0.29,0.96+(i%3)*0.03,-0.50+floorf(i/3.0)*0.37),Color("aa925b"))
			A.book(root,Vector3(-0.30,0.90,0.51),Color("65533c"),1.16)
		&"lindenhall":
			_box(root,Vector3(2.12,0.20,2.0),Vector3(0,0.11,0),STONE.darkened(0.10))
			_box(root,Vector3(1.15,0.74,1.08),Vector3(0,0.57,0),STONE)
			_lump(root,Vector3(1.49,0.37,0.86),Vector3(0,1.09,0),STONE.lightened(0.12))
			_lump(root,Vector3(0.62,0.64,0.62),Vector3(0,1.53,0),STONE.lightened(0.12))
			_box(root,Vector3(0.13,0.12,0.20),Vector3(0,1.55,0.34),STONE.lightened(0.08))
			_box(root,Vector3(0.64,0.10,0.66),Vector3(0,1.80,-0.02),STONE.darkened(0.10))
		&"outer_ward":
			_box(root,Vector3(2.20,0.22,2.10),Vector3(0,0.12,0))
			for side in [-1.0,1.0]:
				for z in [-0.70,0.70]: A.bar(root,Vector3(side*0.82,0.24,z),Vector3(side*0.82,1.08,0),0.10,WOOD.lightened(0.06))
			A.bar(root,Vector3(-1.04,1.06,0),Vector3(1.04,1.06,0),0.16,WOOD)
			for i in 5:
				var ring := P.ring(root,0.24,Vector3(-0.29+i*0.14,1.06,0),ROPE)
				ring.rotation.z = PI/2
			P.ring(root,0.46,Vector3(0.98,1.06,0),IRON).rotation.z = PI/2
			for i in 6:
				var angle := TAU*i/6
				A.bar(root,Vector3(0.98,1.06,0),Vector3(0.98,1.06+cos(angle)*0.42,sin(angle)*0.42),0.035,IRON)
			for x in [-0.60,0.0,0.60]: _box(root,Vector3(0.15,1.66,0.15),Vector3(x,0.85,-0.86),WOOD.lightened(0.14))
		&"treasury":
			_strongbox(root,Vector3(0,0,0.0),Vector3(2.16,1.05,1.83))
			for i in 6: P.cylinder(root,0.16,0.10+(i%3)*0.09,Vector3(-0.54+(i%3)*0.50,1.10+(i%3)*0.045,-0.30+floorf(i/3.0)*0.60),Color("9b8453"))
		&"keep":
			_box(root,Vector3(2.08,0.23,1.94),Vector3(0,0.12,0),STONE.darkened(0.10))
			for x in [-0.71,0.71]: _box(root,Vector3(0.15,1.81,0.16),Vector3(x,0.92,-0.25),IRON)
			_box(root,Vector3(1.68,0.12,0.16),Vector3(0,1.84,-0.25),IRON)
			P.panel(root,PackedVector3Array([Vector3(-0.64,1.76,-0.18),Vector3(0.64,1.76,-0.18),Vector3(0.64,0.49,-0.10),Vector3(0,0.26,-0.10),Vector3(-0.64,0.49,-0.10)]),Color("76724c"))
			_varn_chevron(root, Vector3(0,1.32,-0.06), 0.32, 0.23, 0.09)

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
	_box(root,Vector3(0.34,5.0,0.34),Vector3(-0.75,2.5,-0.70))
	var boom := _box(root,Vector3(2.03,0.28,0.30),Vector3(0.01,4.66,-0.70),WOOD.lightened(0.10))
	boom.rotation.z = 0.10
	A.bar(root,Vector3(-0.75,2.8,-0.70),Vector3(0.88,4.77,-0.70),0.10,WOOD.lightened(0.08))
	for y in [0.45,2.0,4.24]: _box(root,Vector3(0.39,0.17,0.39),Vector3(-0.75,y,-0.70),IRON)
	A.bar(root,Vector3(0.90,4.73,-0.70),Vector3(0.90,3.27,-0.70),0.039,ROPE)
	P.ring(root,0.23,Vector3(0.90,3.04,-0.70),IRON).rotation.x = PI/2
	# A broad suspended net identifies the hoist against the large generic cargo behind it.
	for i in 5:
		var x := -0.65+i*0.35
		A.bar(root,Vector3(x,1.28,0.22),Vector3(minf(x+0.48,0.82),2.63,0.22),0.020,ROPE)
		A.bar(root,Vector3(x,2.63,0.22),Vector3(minf(x+0.48,0.82),1.28,0.22),0.020,ROPE)
	for y in [1.28,1.62,1.96,2.30,2.63]: A.bar(root,Vector3(-0.65,y,0.22),Vector3(0.82,y,0.22),0.020,ROPE)
	for x in [-0.65,0.82]: A.bar(root,Vector3(0.90,3.04,-0.70),Vector3(x,2.63,0.22),0.035,ROPE)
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
	heap.bottom_radius = 1.02
	heap.height = 1.75
	heap.radial_segments = 7
	P.mesh(root,heap,Vector3(-0.09,1.20,0.07),Color("b9b5a2"))
	_frame(root,4.25,-0.83,WOOD.lightened(0.05))
	A.bar(root,Vector3(0,3.82,-0.62),Vector3(0,4.27,-0.62),0.055,IRON)
	A.bar(root,Vector3(-0.81,3.82,-0.62),Vector3(0.81,3.82,-0.62),0.065,IRON.lightened(0.12))
	for x in [-0.76,0.76]:
		for side in [-1.0,1.0]: A.bar(root,Vector3(x,3.82,-0.62),Vector3(x+side*0.24,2.84,-0.62),0.023,ROPE)
		P.cylinder(root,0.32,0.09,Vector3(x,2.80,-0.62),IRON)
	for x in [-0.80,0.73]: _lump(root,Vector3(0.56,0.61,0.59),Vector3(x,0.65,0.69),Color("8c8166"))

static func _tannery(root: Node3D) -> void:
	var rack := Node3D.new()
	root.add_child(rack)
	rack.scale.y = 1.72
	_frame(rack,2.55,-0.67)
	var hide := PackedVector3Array([Vector3(-0.72,2.34,-0.56),Vector3(-0.33,2.22,-0.50),Vector3(0.27,2.22,-0.50),Vector3(0.70,2.35,-0.56),Vector3(0.49,1.91,-0.43),Vector3(0.64,1.04,-0.39),Vector3(0.25,1.20,-0.35),Vector3(-0.18,1.18,-0.35),Vector3(-0.62,0.96,-0.39),Vector3(-0.48,1.84,-0.43)])
	P.panel(rack,hide,Color("8c7352"))
	for x in [-0.69,0.69]: A.bar(rack,Vector3(x,2.51,-0.65),Vector3(x,2.30,-0.56),0.025,ROPE)
	for side in [-1.0,1.0]:
		A.bar(rack,Vector3(side*0.95,0.9,-0.67),Vector3(side*0.48,1.15,-0.39),0.024,ROPE)
		A.bar(rack,Vector3(side*0.95,1.75,-0.67),Vector3(side*0.50,1.84,-0.43),0.024,ROPE)
	_vat(root,Vector3(0,0,0.33),0.81,Color("40452c"))
	A.bar(root,Vector3(-0.62,0.55,0.07),Vector3(0.52,1.45,0.54),0.034,WOOD.lightened(0.12))

static func _shambles(root: Node3D) -> void:
	_frame(root,4.50,-0.58)
	for x in [-0.40,0.35]:
		A.bar(root,Vector3(x,4.48,-0.58),Vector3(x,3.97,-0.58),0.035,IRON)
		P.ring(root,0.15,Vector3(x,3.83,-0.58),IRON).rotation.x = PI/2
	_lump(root,Vector3(0.78,2.04,0.60),Vector3(-0.40,2.54,-0.51),Color("8c5c4d"))
	_lump(root,Vector3(0.56,1.45,0.46),Vector3(0.52,2.72,-0.52),Color("705145"))
	A.bar(root,Vector3(0.35,3.83,-0.58),Vector3(0.52,3.42,-0.52),0.035,IRON)
	for x in [-0.61,-0.21]: A.bar(root,Vector3(x,3.07,-0.50),Vector3(x+0.06,3.85,-0.55),0.095,Color("aa8c71"))
	for y in [2.21,2.47,2.73]: A.bar(root,Vector3(-0.71,y,-0.18),Vector3(-0.14,y+0.09,-0.18),0.035,Color("aa8c71"))
	_box(root,Vector3(1.65,0.68,1.08),Vector3(0,0.35,0.43),WOOD.darkened(0.12))
	_box(root,Vector3(1.77,0.10,1.16),Vector3(0,0.74,0.43),Color("594333"))
	A.residue(root,Vector3(0,0.80,0.43),Vector2(1.45,0.84),Color(0.26,0.08,0.055,0.60))

static func _weavers(root: Node3D) -> void:
	var rack := Node3D.new()
	root.add_child(rack)
	rack.scale.y = 1.72
	_frame(rack,2.58,-0.72)
	for side in [-1.0,1.0]:
		var x: float = side*0.43
		var cloth := Color("465e5a") if side < 0 else Color("786554")
		P.panel(rack,PackedVector3Array([Vector3(x-0.36,2.49,-0.66),Vector3(x+0.36,2.49,-0.66),Vector3(x+0.32,1.04,-0.53),Vector3(x-0.32,1.16,-0.53)]),cloth.lightened(0.06))
		P.panel(rack,PackedVector3Array([Vector3(x-0.05,2.49,-0.63),Vector3(x+0.10,2.49,-0.63),Vector3(x+0.09,1.08,-0.49),Vector3(x-0.04,1.11,-0.49)]),cloth.lightened(0.14))
	_vat(root,Vector3(-0.48,0,0.35),0.54,Color("354e54"))
	_vat(root,Vector3(0.64,0,0.36),0.45,Color("5b3d47"))

static func _candles(root: Node3D) -> void:
	_frame(root,4.24,-0.62)
	_box(root,Vector3(2.05,0.14,0.18),Vector3(0,2.34,-0.62))
	_box(root,Vector3(1.84,1.23,0.16),Vector3(0,3.42,-0.57),Color("343e36"))
	for x in [-0.48,0.0,0.48]:
		_box(root,Vector3(0.20,0.70,0.06),Vector3(x,3.28,-0.45),Color("b6aa85"))
		var flame := _lump(root,Vector3(0.18,0.29,0.06),Vector3(x,3.78,-0.45),Color("b99755"))
		flame.rotation.z = 0.16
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
	_frame(root,4.65,-0.66,Color("575641"))
	_box(root,Vector3(1.82,1.65,0.18),Vector3(0,3.45,-0.59),Color("3d4942"))
	for x in [-0.63,0.63]: A.bar(root,Vector3(x,4.61,-0.65),Vector3(x,4.22,-0.59),0.035,IRON)
	var sign := P.ring(root,0.56,Vector3(0,3.42,-0.43),Color("b3985c"))
	sign.rotation.x = PI/2
	var stone := _lump(root,Vector3(0.38,0.35,0.18),Vector3(0,3.98,-0.38),Color("b8a475"))
	stone.rotation.z = PI/4
	for y in [2.70,4.21]: _box(root,Vector3(1.82,0.09,0.22),Vector3(0,y,-0.57),Color("8b7953"))
	_strongbox(root,Vector3(-0.15,0,0.30),Vector3(1.73,0.80,1.05))

static func _table(root: Node3D) -> void:
	_box(root,Vector3(2.18,0.12,1.98),Vector3(0,0.82,0))
	for x in [-0.88,0.88]:
		for z in [-0.74,0.74]: _box(root,Vector3(0.15,0.77,0.15),Vector3(x,0.39,z))

static func _bourse(root: Node3D) -> void:
	_table(root)
	_frame(root,4.50,-0.91)
	_box(root,Vector3(1.85,2.31,0.15),Vector3(0,3.10,-0.81),Color("39453e"))
	# Large rules and coin tallies, not tiny text: the exchange board reads across the yard.
	for x in [-0.79,-0.27,0.27,0.79]: _box(root,Vector3(0.035,1.94,0.035),Vector3(x,3.06,-0.71),Color("948d71"))
	for y in [2.13,2.65,3.17,3.69,4.04]: _box(root,Vector3(1.61,0.035,0.035),Vector3(0,y,-0.71),Color("948d71"))
	for i in 7:
		var coin := P.cylinder(root,0.12,0.035,Vector3(-0.53+(i%3)*0.53,3.88-floorf(i/3.0)*0.52,-0.68),Color("ab9258"))
		coin.rotation.x = PI/2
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
		P.cylinder(root,0.13,3.20,Vector3(side*0.89,2.49,-0.73),STONE)
		for y in [0.96,4.06]: _box(root,Vector3(0.35,0.13,0.42),Vector3(side*0.89,y,-0.73),STONE.lightened(0.06))
	_box(root,Vector3(2.25,0.22,0.68),Vector3(0,4.20,-0.72),STONE)
	P.panel(root,PackedVector3Array([Vector3(-1.12,4.29,-0.36),Vector3(1.12,4.29,-0.36),Vector3(0,4.76,-0.36)]),STONE.lightened(0.08))
	for side in [-1.0,1.0]:
		P.panel(root,PackedVector3Array([Vector3(side*1.12,4.29,-0.36),Vector3(0,4.76,-0.36),Vector3(0,4.76,-1.06),Vector3(side*1.12,4.29,-1.06)]),STONE)
	_box(root,Vector3(0.62,1.43,0.62),Vector3(0,1.61,0.20),STONE)
	_lump(root,Vector3(1.32/root.scale.x,0.68,0.90/root.scale.z),Vector3(0,2.64,0.20),STONE.lightened(0.08))
	var donor: Node = load("res://assets/characters/Knight.glb").instantiate()
	var head := donor.find_child("Knight_Head",true,false) as MeshInstance3D
	var statue := P.mesh(root,head.mesh,Vector3(0,1.86,0.18),STONE.lightened(0.08))
	statue.scale = Vector3(0.82/root.scale.x,0.82,0.82/root.scale.z)
	donor.free()

static func _winch(root: Node3D) -> void:
	_box(root,Vector3(2.20,0.27,2.10),Vector3(0,0.15,0))
	for side in [-1.0,1.0]:
		A.bar(root,Vector3(side*0.83,0.27,-0.72),Vector3(side*0.83,2.45,0.0),0.12,WOOD.lightened(0.06))
		A.bar(root,Vector3(side*0.83,0.27,0.72),Vector3(side*0.83,2.45,0.0),0.12,WOOD.lightened(0.06))
	A.bar(root,Vector3(-1.05,2.41,0),Vector3(1.05,2.41,0),0.20,WOOD)
	for i in 6:
		var ring := P.ring(root,0.34,Vector3(-0.30+i*0.12,2.41,0),ROPE)
		ring.rotation.z = PI/2
	var wheel := P.ring(root,0.76,Vector3(0.96,2.41,0),IRON.lightened(0.10))
	wheel.rotation.z = PI/2
	for i in 6:
		var angle := TAU*i/6
		A.bar(root,Vector3(0.96,2.41,0),Vector3(0.96,2.41+cos(angle)*0.70,sin(angle)*0.70),0.047,IRON)
	for i in 3:
		var height := 3.6+0.35*(i%2)
		var at := Vector3(-0.68+i*0.52,height*0.5,-0.86)
		_box(root,Vector3(0.19,height,0.19),at,WOOD.lightened(0.09))
		var spike := CylinderMesh.new(); spike.top_radius = 0; spike.bottom_radius = 0.14; spike.height = 0.45; spike.radial_segments = 4
		P.mesh(root,spike,at+Vector3(0,height*0.5+0.22,0),WOOD.lightened(0.18))
	for y in [0.70,3.0]: _box(root,Vector3(1.67,0.18,0.23),Vector3(-0.16,y,-0.86),IRON)

static func _vault(root: Node3D) -> void:
	_box(root,Vector3(2.27,4.47,0.72),Vector3(0,2.25,-0.70),STONE)
	_box(root,Vector3(2.37,0.22,0.83),Vector3(0,4.55,-0.70),STONE.lightened(0.08))
	_box(root,Vector3(1.70,3.65,0.14),Vector3(0,1.93,-0.26),IRON.darkened(0.18))
	for x in [-0.73,0.73]: _box(root,Vector3(0.12,3.51,0.16),Vector3(x,1.93,-0.17),IRON.lightened(0.12))
	for y in [0.38,1.78,3.37]: _box(root,Vector3(1.71,0.14,0.17),Vector3(0,y,-0.16),IRON.lightened(0.08))
	var wheel := P.ring(root,0.50,Vector3(0,2.52,-0.03),Color("9b895d"))
	wheel.rotation.x = PI/2
	for i in 6:
		var angle := TAU*i/6
		A.bar(root,Vector3(0,2.52,-0.03),Vector3(cos(angle)*0.46,2.52+sin(angle)*0.46,-0.03),0.045,IRON.lightened(0.1))
	_strongbox(root,Vector3(-0.55,0,0.60),Vector3(0.94,0.57,0.86))

static func _throne(root: Node3D) -> void:
	_box(root,Vector3(2.26,0.22,2.24),Vector3(0,0.12,0),STONE.darkened(0.14))
	_box(root,Vector3(1.65,0.23,1.03),Vector3(0,0.77,0.20),WOOD.darkened(0.13))
	_box(root,Vector3(1.78,3.63,0.24),Vector3(0,2.11,-0.37),WOOD.darkened(0.13))
	_box(root,Vector3(1.42,3.0,0.10),Vector3(0,2.11,-0.20),Color("62604b"))
	# Broad carved back and stepped crown; side banners rise above the seat rather than hiding edge-on.
	for x in [-0.67,0.0,0.67]:
		_box(root,Vector3(0.10,2.86,0.11),Vector3(x,2.16,-0.10),WOOD.lightened(0.06))
		P.panel(root,PackedVector3Array([Vector3(x-0.18,3.70,-0.10),Vector3(x+0.18,3.70,-0.10),Vector3(x,4.15+(0.22 if x==0.0 else 0.0),-0.10)]),WOOD.lightened(0.12))
	for y in [1.46,2.20,2.94]:
		var carving := _box(root,Vector3(0.36,0.36,0.11),Vector3(0,y,-0.07),Color("9a8759"))
		carving.rotation.z = PI/4
	for side in [-1.0,1.0]:
		_box(root,Vector3(0.16,0.72,0.17),Vector3(side*0.72,0.57,0.57))
		_box(root,Vector3(0.19,0.13,1.10),Vector3(side*0.76,1.10,0.20))
		A.bar(root,Vector3(side*0.73,0.25,-0.93),Vector3(side*0.73,5.10,-0.93),0.055,IRON)
		P.panel(root,PackedVector3Array([Vector3(side*0.73-0.43,4.98,-0.91),Vector3(side*0.73+0.43,4.98,-0.91),Vector3(side*0.73+0.43,2.71,-0.91),Vector3(side*0.73,2.39,-0.91),Vector3(side*0.73-0.43,2.71,-0.91)]),Color("76724c"))
		_varn_chevron(root, Vector3(side*0.73,4.25,-0.89), 0.27, 0.19, 0.09)


## The same upward chevron painted on the Varn pavisier's shield.
static func _varn_chevron(root: Node3D, at: Vector3, half_width: float, rise: float, thickness: float) -> void:
	for side in [-1.0, 1.0]:
		var inner := at + Vector3(0, rise * 0.5, 0)
		var outer := at + Vector3(side * half_width, -rise * 0.5, 0)
		var strip := P.panel(root, PackedVector3Array([inner, outer, outer + Vector3(0,-thickness,0), inner + Vector3(0,-thickness,0)]), Color("b09b64"))
		strip.name = "VarnChevron"
