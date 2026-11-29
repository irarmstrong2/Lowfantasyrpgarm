extends SceneTree
## Matched captures of the proposed cell dressing on all three actual Quays routes.
const ART := preload("res://scripts/fx/quays_cells_art.gd")
const OUT := "C:/Users/irarm/Documents/Corvasse-review/quays-cells"
var raid: Node3D
var camera: Camera3D
var seen := {}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.get_node("Campaign").save_path = "user://quays_cells_review.json"
	root.get_node("Campaign").new_campaign()
	root.get_node("Raid").end()
	for stage in [1, 2, 3]:
		ART.enabled = false
		paused = false
		raid = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = &"quays"
		raid.raid_seed = 4242
		raid.stage = stage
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
		var selected: Array = raid.layout.cells.filter(func(c: Dictionary) -> bool: return not seen.has(c.template))
		for cell: Dictionary in selected: await _shot(cell, "before")
		var shapes := _shapes()
		var navigation: NavigationMesh = raid.region.navigation_mesh
		var polygons := navigation.get_polygon_count()
		ART.enabled = true
		var art: Node3D = ART.dress(raid)
		assert(art != null and art.placements > 0)
		assert(ART.dress(raid) == art)
		assert(_shapes() == shapes and raid.region.navigation_mesh == navigation and navigation.get_polygon_count() == polygons)
		for cell: Dictionary in selected:
			await _shot(cell, "after")
			seen[cell.template] = true
		print("QUAYS CELLS REVIEW stage=", stage, " replacements=", art.placements, " collision and nav unchanged")
		raid.queue_free()
		await process_frame
		await process_frame
	print("QUAYS CELLS REVIEW COMPLETE: ", seen.size(), " templates")
	quit()

func _shot(cell: Dictionary, tag: String) -> void:
	var target := RaidGenerator.cell_center(cell.pos) + Vector3(0, 0.65, 0)
	camera.position = target + Vector3(19, 20, 19)
	camera.look_at(target)
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join(String(cell.template) + "-" + tag + ".png"))
	if String(cell.template) in ["quays_warehouse", "quays_crane_wharf", "quays_long_quay_w", "quays_customs_house", "quays_fish_market_n"]:
		var near := target + Vector3(0, 0, -4)
		camera.position = near + Vector3(12, 12, 12)
		camera.fov = 32
		camera.look_at(near)
		for frame in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT.path_join(String(cell.template) + "-" + tag + "-raid.png"))
		camera.fov = 42

func _shapes() -> Array:
	var result := []
	for shape: CollisionShape3D in raid.find_children("*", "CollisionShape3D", true, false):
		result.append([shape, shape.shape, shape.transform, shape.disabled])
	return result

func _freeze() -> void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active = false
