extends SceneTree
## Small standalone scenes for the five former drawn shapes, using the existing art parts.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const DEST := "res://assets/items/trade"
const OUT := "C:/Users/irarm/Documents/Corvasse-review/trade-items"
const SHAPES := {&"strands_tally":"tally_stick",&"dressing":"bandage",&"commission_seal":"seal",&"sorns_apron":"apron",&"vanes_thimble":"thimble"}
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(DEST)
	DirAccess.make_dir_recursive_absolute(OUT)
	for id: StringName in SHAPES:
		var item := Node3D.new()
		item.name = String(id).to_pascal_case()
		_build(item,SHAPES[id])
		for part in item.find_children("*","Node",true,false): part.owner = item
		var packed := PackedScene.new()
		assert(packed.pack(item) == OK)
		assert(ResourceSaver.save(packed,DEST.path_join(String(id)+".scn"),ResourceSaver.FLAG_COMPRESS) == OK)
		item.free()
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("292f2d")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("a4afa9")
	world.environment.ambient_light_energy = 0.7
	stage.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40,-30,0)
	stage.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.6
	camera.position = Vector3(1.3,1.1,2.5)
	stage.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	for id: StringName in SHAPES:
		for tag in ["before","after"]:
			var model: Node3D
			if tag == "before":
				model = Node3D.new()
				var shape := ItemModel._shape(SHAPES[id])
				model.add_child(shape)
				ItemModel._fit(model,shape)
			else:
				model = ItemModel.build(id)
				assert(ItemData.model_path(id).begins_with(DEST))
				assert(not model.find_children("*","MeshInstance3D",true,false).is_empty())
			stage.add_child(model)
			for frame in 5: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OUT.path_join(String(id)+"-"+tag+".png"))
			model.free()
	print("TRADE ITEM EXPORT AND METADATA RENDER PASSED: all five standalone scenes")
	quit()
func _build(item: Node3D, kind: String) -> void:
	var wood := Color("715239")
	var linen := Color("b4ac92")
	var iron := Color("7b8181")
	match kind:
		"tally_stick":
			for side in [-1.0,1.0]:
				P.box(item,Vector3(0.07,0.065,1.1),Vector3(side*0.045,0,0),wood)
				for i in 12:
					var cut := P.box(item,Vector3(0.05,0.008,0.018),Vector3(side*0.045,0.035,-0.45+i*0.066),Color("312920"))
					cut.rotation.y = 0.35
			for z in [-0.37,0.39]:
				for y in [-0.042,0.042]: P.box(item,Vector3(0.19,0.015,0.04),Vector3(0,y,z),Color("8c8062"))
			P.box(item,Vector3(0.025,0.10,0.055),Vector3(-0.09,0,0.39),Color("8c8062"))
		"bandage":
			for x in [-0.17,0.17]:
				P.cylinder(item,0.21,0.29,Vector3(x,0,0),linen).rotation.z = PI/2
				for side in [-1.0,1.0]:
					P.cylinder(item,0.035,0.008,Vector3(x+side*0.149,0,0),Color("716c5b")).rotation.z = PI/2
					for ring in [0.08,0.13,0.18]: P.ring(item,ring,Vector3(x+side*0.15,0,0),linen.darkened(0.12)).rotation.z = PI/2
			P.panel(item,PackedVector3Array([Vector3(-0.3,-0.20,0),Vector3(0.30,-0.20,0),Vector3(0.30,-0.20,0.46),Vector3(-0.30,-0.20,0.46)]),linen.darkened(0.1))
			for x in [-0.06,0.06]: P.box(item,Vector3(0.025,0.44,0.025),Vector3(x,0,0.04),Color("695443"))
		"seal":
			for x in [-0.18,0.18]:
				var tab := P.box(item,Vector3(0.16,0.012,0.85),Vector3(x,-0.05,0.16),linen)
				tab.rotation.y = x
				P.cylinder(item,0.23,0.075,Vector3(x,0,0),Color("713d30"))
				P.ring(item,0.205,Vector3(x,0.045,0),Color("8a4d3a"))
				for dx in [-0.075,0,0.075]: P.box(item,Vector3(0.025,0.014,0.19),Vector3(x+dx,0.045,0),Color("492c26"))
				for z in [-0.09,0.09]: P.box(item,Vector3(0.20,0.014,0.025),Vector3(x,0.045,z),Color("492c26"))
		"apron":
			P.panel(item,PackedVector3Array([Vector3(-0.20,0.45,0),Vector3(0.20,0.45,0),Vector3(0.23,0.10,0.02),Vector3(0.34,-0.48,0.03),Vector3(0,-0.52,0.01),Vector3(-0.34,-0.48,0.03),Vector3(-0.23,0.10,0.02)]),Color("604333"))
			for x in [-0.19,0.19]: A.bar(item,Vector3(x,0.44,0),Vector3(x*0.75,0.64,-0.02),0.025,Color("3c3027"))
			A.bar(item,Vector3(-0.14,0.64,-0.02),Vector3(0.14,0.64,-0.02),0.025,Color("3c3027"))
			for side in [-1.0,1.0]: A.bar(item,Vector3(side*0.22,0.1,0.02),Vector3(side*0.47,-0.03,0),0.018,Color("3c3027"))
			P.panel(item,PackedVector3Array([Vector3(-0.02,-0.02,0.035),Vector3(0.21,-0.10,0.04),Vector3(0.16,-0.40,0.045),Vector3(-0.11,-0.29,0.04)]),Color("492925"))
			for side in [-1.0,1.0]:
				for i in 7: P.box(item,Vector3(0.018,0.015,0.012),Vector3(side*(0.24+i*0.011),0.02-i*0.067,0.045),Color("9d8867"))
		"thimble":
			var shell := CylinderMesh.new()
			shell.top_radius = 0.21
			shell.bottom_radius = 0.28
			shell.height = 0.43
			shell.cap_bottom = false
			shell.radial_segments = 16
			P.mesh(item,shell,Vector3.ZERO,iron)
			P.ring(item,0.29,Vector3(0,-0.21,0),iron.darkened(0.18))
			var top := SphereMesh.new()
			top.radius = 0.21
			top.height = 0.14
			P.mesh(item,top,Vector3(0,0.21,0),iron)
			for row in 4:
				var y := -0.10+row*0.09
				var radius := lerpf(0.28,0.21,(y+0.215)/0.43)
				for i in 12:
					var angle := i*TAU/12+row*0.12
					var dot := P.cylinder(item,0.018,0.004,Vector3(sin(angle)*radius,y,cos(angle)*radius),Color("414747"))
					dot.quaternion = Quaternion(Vector3.UP,Vector3(sin(angle),0,cos(angle)))
			for i in 4: P.ring(item,0.055,Vector3(-0.26-i*0.055,0.19+i*0.055,0),iron).rotation.x = PI/2
