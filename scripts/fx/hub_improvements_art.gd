extends Node3D
## The bought improvements dress existing work areas; no room or station is rebuilt.
const A := preload("res://scripts/fx/environment_art_parts.gd")
const P := preload("res://scripts/fx/art_parts.gd")
var _campaign: Node
var _bed_batches: Array[MultiMeshInstance3D] = []

func _init() -> void:
	name = "HubImprovementsArt"

func _ready() -> void:
	_campaign = get_node("/root/Campaign")
	# Match the actual bedroll mesh resource, not render-server instance transforms (which
	# the headless renderer does not retain). Other kit batches remain untouched.
	var bedroll: Node3D = load("res://assets/dungeon/bed_floor.gltf.glb").instantiate()
	var bed_meshes: Array[Mesh] = []
	for mesh in bedroll.find_children("*","MeshInstance3D",true,false):
		bed_meshes.append(mesh.mesh)
	for batch in get_parent().find_children("*","MultiMeshInstance3D",true,false):
		if batch.multimesh and batch.multimesh.mesh in bed_meshes:
			_bed_batches.append(batch)
	bedroll.free()
	_campaign.changed.connect(_sync)
	_sync()

func _sync() -> void:
	for batch in _bed_batches: batch.visible = not _campaign.has_built(&"infirmary")
	# Hide placeholder dressing that would cover the bought fixtures. Leave stations and bodies.
	var hub := get_parent()
	for station_id in [&"smith",&"map"]:
		if not hub.stations.has(station_id): continue
		for prop in hub.stations[station_id].get_children():
			if prop is Node3D and prop.scene_file_path.begins_with("res://assets/dungeon/"):
				if station_id == &"smith": prop.visible = not _campaign.has_built(&"forge")
				elif "coin_stack" in prop.scene_file_path: prop.visible = not _campaign.has_built(&"map_room")
	for id in [&"infirmary",&"forge",&"map_room"]:
		var old := get_node_or_null(String(id))
		if not _campaign.has_built(id):
			if old:
				remove_child(old)
				old.queue_free()
			continue
		if old: continue
		var root := Node3D.new()
		root.name = String(id)
		add_child(root)
		match id:
			&"infirmary": _infirmary(root)
			&"forge": _forge(root)
			&"map_room": _map(root)

func _infirmary(root: Node3D) -> void:
	# The existing west-side beds are the safe footprint until the east hall is built.
	for z in [0.5,-1.7]:
		A.kit(root,"dungeon/bed_frame.gltf.glb",Vector3(-7.4,0,z),0.75,PI/2)
		P.box(root,Vector3(1.65,0.09,0.62),Vector3(-7.4,0.48,z),Color("8a826e"))
		P.box(root,Vector3(0.35,0.12,0.56),Vector3(-8.0,0.55,z),Color("a19980"))
	P.box(root,Vector3(0.36,0.10,2.1),Vector3(-8.55,1.45,-0.5),A.WOOD)
	for i in 4:
		var roll := P.cylinder(root,0.09,0.18,Vector3(-8.52,1.60,-1.12+i*0.28),Color("b0a68b"))
		roll.rotation.z = PI/2
	for z in [-0.10,0.20]: A.bottle(root,Vector3(-8.52,1.52,z))
	A.kit(root,"dungeon/barrel_small.gltf.glb",Vector3(-8.0,0,1.6),0.40)
	A.pot(root,Vector3(-7.4,0.15,1.75))
	A.ember(root,Vector3(-7.4,0.12,1.75),Vector3(0.32,0.04,0.28))
	A.residue(root,Vector3(-7.6,0.12,0),Vector2(2.3,3.8),Color(0.25,0.24,0.19,0.52))

func _forge(root: Node3D) -> void:
	root.position = Vector3(7.45,0,-2.9)
	for x in [-0.48,0.48]: P.box(root,Vector3(0.17,0.62,1.0),Vector3(x,0.31,0),Color("44433e"))
	P.box(root,Vector3(1.1,0.20,0.18),Vector3(0,0.50,-0.44),Color("44433e"))
	P.box(root,Vector3(1.1,0.20,0.18),Vector3(0,0.50,0.44),Color("44433e"))
	A.ember(root,Vector3(0,0.48,0),Vector3(0.80,0.07,0.72))
	for i in 7:
		P.box(root,Vector3(0.13,0.07,0.15),Vector3(-0.28+(i%3)*0.25,0.54,-0.21+(i/3)*0.20),Color("33352f"))
	P.cylinder(root,0.30,0.48,Vector3(-0.75,0.24,0.76),A.WOOD)
	P.box(root,Vector3(0.60,0.15,0.25),Vector3(-0.75,0.64,0.76),A.IRON)
	P.box(root,Vector3(0.25,0.18,0.22),Vector3(-0.75,0.49,0.76),A.IRON)
	var horn := CylinderMesh.new()
	horn.bottom_radius = 0.10
	horn.top_radius = 0
	horn.height = 0.36
	horn.radial_segments = 6
	P.mesh(root,horn,Vector3(-0.30,0.62,0.76),A.IRON).rotation.z = -PI/2
	for y in [0.28,0.42]:
		P.panel(root,PackedVector3Array([Vector3(0.58,y,-0.12),Vector3(0.96,y,-0.34),Vector3(1.04,y,0.30),Vector3(0.58,y,0.12)]),Color("695340"))
	P.box(root,Vector3(0.34,0.13,0.39),Vector3(0.84,0.35,0),Color("42392d"))
	A.bar(root,Vector3(0.46,0.35,0),Vector3(0.70,0.35,0),0.055,A.IRON)
	A.residue(root,Vector3(0,0.12,0.25),Vector2(2.1,2.6),Color(0.055,0.055,0.047,0.86))
	var soot := Node3D.new()
	root.add_child(soot)
	soot.position = Vector3(1.15,1.0,0)
	soot.rotation.z = PI/2
	A.residue(soot,Vector3.ZERO,Vector2(2.1,1.5),Color(0.05,0.045,0.04,0.8))

func _map(root: Node3D) -> void:
	root.position = Vector3(-1.5,0,4.0)
	A.chart(root,Vector3(0,0.78,0),1.0)
	for i in 3:
		var slip := P.box(root,Vector3(0.23,0.012,0.36),Vector3(0.80,0.785+i*0.012,-0.25+i*0.18),A.PAPER.darkened(0.1))
		slip.rotation.y = -0.12+i*0.13
		for line in 3: P.box(slip,Vector3(0.14,0.002,0.012),Vector3(0,0.008,-0.09+line*0.06),Color("4b4a3e"))
	A.book(root,Vector3(-0.82,0.78,0.28),Color("3c4138"),0.62)
	for x in [-0.5,0.5]:
		for z in [-0.33,0.33]: P.box(root,Vector3(0.07,0.04,0.06),Vector3(x,0.81,z),A.IRON)
