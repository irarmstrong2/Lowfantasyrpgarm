extends SceneTree
## Review-only warehouse cladding and the already approved Quays hoists.
const A := preload("res://scripts/fx/environment_art_parts.gd")
const SHAPES := preload("res://scripts/fx/district_landmark_shapes.gd")
const REPLACE := preload("res://scripts/fx/district_landmark_art.gd")
const OUT := "C:/Users/irarm/Documents/Corvasse-review/quays-trade-proposal"
var raid: Node3D
var camera: Camera3D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://quays_trade_preview.json"
	campaign.new_campaign()
	root.get_node("Raid").end()
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"quays"
	raid.raid_seed = 4242
	raid.stage = 1
	raid.event = ""
	raid.show_card = false
	root.add_child(raid)
	current_scene = raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished: break
	assert(raid.nav_ready)
	paused = true
	for layer in raid.find_children("*", "CanvasLayer", true, false): layer.visible = false
	for words in raid.find_children("*", "Label3D", true, false): words.visible = false
	raid.player.visible = false
	camera = Camera3D.new()
	raid.add_child(camera)
	camera.fov = 42
	camera.make_current()
	var warehouse: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "objective")[0]
	var wharf: Node3D = raid.sections.filter(func(s: Node3D) -> bool: return s.name.ends_with("_1_3"))[0]
	await _view(warehouse.global_position, "warehouse-before")
	await _view(wharf.global_position, "wharf-before")
	var collision_nodes := raid.find_children("*", "CollisionShape3D", true, false)
	var nav_mesh: NavigationMesh = raid.region.navigation_mesh
	var polygon_count := nav_mesh.get_polygon_count()
	var helper := REPLACE.new()
	var art := Node3D.new()
	art.name = "TradeProposalOnly"
	raid.add_child(art)
	var harbour_fill := DirectionalLight3D.new()
	harbour_fill.light_color = Color("9eafc4")
	harbour_fill.light_energy = 0.65
	harbour_fill.rotation_degrees = Vector3(-55, -35, 0)
	art.add_child(harbour_fill)
	for cell: Dictionary in raid.layout.cells:
		var template: Dictionary = SectionTemplates.TEMPLATES[cell.template]
		for row in 8:
			for column in 8:
				var mark: String = template.rows[row][column]
				var at := RaidGenerator.cell_center(cell.pos) + Vector3(-10.5 + column * 3, 0, -10.5 + row * 3)
				if cell.template == &"quays_warehouse" and mark == "#":
					for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
						var adjacent: Vector2i = Vector2i(column, row) + direction
						if adjacent.x < 0 or adjacent.y < 0 or adjacent.x > 7 or adjacent.y > 7: continue
						if not template.rows[adjacent.y][adjacent.x] in ".Gdx": continue
						_facade(art, at, direction, RaidGenerator._street_beyond(template, row, column))
				if mark == "K":
					var plan: Dictionary = helper._replacement_plan(raid, {"at": at, "yaw": 0.0, "piece": "town/poles"})
					if plan.is_empty(): continue
					for batch: MultiMeshInstance3D in plan:
						var old := batch.multimesh
						var kept: Array[Transform3D] = []
						for index in old.instance_count:
							if not index in plan[batch]: kept.append(old.get_instance_transform(index))
						var replacement := MultiMesh.new()
						replacement.transform_format = MultiMesh.TRANSFORM_3D
						replacement.mesh = old.mesh
						replacement.instance_count = kept.size()
						for index in kept.size(): replacement.set_instance_transform(index, kept[index])
						batch.multimesh = replacement
					var hoist := Node3D.new()
					art.add_child(hoist)
					hoist.position = at
					hoist.scale = Vector3(0.62, 0.85, 0.62)
					SHAPES.build(hoist, &"quays")
	helper.free()
	assert(collision_nodes == raid.find_children("*", "CollisionShape3D", true, false))
	assert(raid.region.navigation_mesh == nav_mesh and nav_mesh.get_polygon_count() == polygon_count)
	await _view(warehouse.global_position, "warehouse-proposal")
	await _view(wharf.global_position, "wharf-proposal")
	print("QUAYS TRADE PROPOSAL: original collision and baked navigation retained")
	quit()

func _facade(parent: Node3D, at: Vector3, direction: Vector2i, cutaway: bool) -> void:
	var mount := Node3D.new()
	parent.add_child(mount)
	mount.position = at + Vector3(direction.x, 0, direction.y) * 1.505
	mount.rotation.y = atan2(direction.x, direction.y)
	var asset := "town/wall-wood.glb" if cutaway else "town/wall-wood-window-shutters.glb"
	var prop: Node3D = A.kit(mount, asset, Vector3.ZERO, 1.0)
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		var local := prop.global_transform.affine_inverse() * mesh.global_transform
		var box := local * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	assert(not first and bounds.size.x > 0 and bounds.size.y > 0 and bounds.size.z > 0)
	var height := 1.40 if cutaway else 2.80
	prop.scale = Vector3(2.95, height, 0.10) / bounds.size
	prop.position = -bounds.position * prop.scale + Vector3(-1.475, 0.03, -0.05)

func _view(at: Vector3, file: String) -> void:
	var target := at + Vector3(0, 0.65, 0)
	camera.position = target + Vector3(19, 20, 19)
	camera.look_at(target)
	for frame in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join(file + ".png"))

func _freeze() -> void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active = false
