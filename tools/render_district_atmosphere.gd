extends SceneTree
const CASES := {&"quays": ["Gull", "Mist"], &"tanners_row": ["Flies", "Steam", "Laundry"], &"shambles": ["Laundry", "TorchSmoke"], &"weavers_steps": ["DyeRunoff"], &"outer_ward": ["TorchSmoke"]}
const OUT := "C:/Users/irarm/Documents/Corvasse-review/14c-atmosphere-torch-clearance"
var raid: Node3D
func _initialize() -> void:
	RenderingServer.viewport_set_update_mode(root.get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ALWAYS)
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://atmosphere_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Raid").end()
	for id in CASES:
		raid = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = id
		raid.raid_seed = 4243
		raid.stage = 3
		raid.show_card = false
		raid.event = ""
		root.add_child(raid)
		current_scene = raid
		for frame in 1200:
			_freeze()
			await process_frame
			var a := raid.get_node_or_null("NightEnvironment/DistrictAtmosphere")
			if raid.nav_ready and a and a.finished and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished: break
		var fx := raid.get_node("NightEnvironment/DistrictAtmosphere")
		assert(raid.nav_ready and fx.finished)
		for label: String in CASES[id]:
			var nodes := fx.find_children(label + "*", "Node3D", true, false)
			var target: Vector3
			var capture_label := label
			if nodes.is_empty():
				print("REVIEW MISSING ", id, " ", label)
				if label != "Laundry": continue
				var alleys: Array = raid.layout.cells.filter(func(cell: Dictionary) -> bool: return cell.template == &"lowtown_alley")
				if alleys.is_empty(): continue
				target = RaidGenerator.cell_center(alleys[0].pos) + Vector3(0, 3.35, -8.9)
				capture_label = "Laundry-skipped"
			else:
				target = nodes[0].global_position
			# Stand near the existing effect, retaining the live camera's lens, angle and follow distance.
			var ground: Vector3 = raid.player.global_position
			var nearest := INF
			for cell: Dictionary in raid.layout.cells:
				var template: Dictionary = SectionTemplates.TEMPLATES.get(cell.template, {})
				if template.is_empty(): continue
				var center: Vector3 = RaidGenerator.cell_center(cell.pos)
				for row in 8:
					for col in 8:
						if template.rows[row][col] not in ".=": continue
						var point := center + Vector3(-10.5 + 3.0 * col, 0.12, -10.5 + 3.0 * row)
						if label == "Laundry" and not nodes.is_empty() and fx._laundry_near_actor(fx.to_local(target), fx.to_local(point)): continue
						var distance := Vector2(point.x - target.x, point.z - target.z).length_squared()
						if distance < nearest:
							nearest = distance
							ground = point
			raid.player.global_position = ground
			raid.player.reset_physics_interpolation()
			raid.get_node("PlayerRig/CameraRig")._physics_process(10.0)
			var explore: Camera3D = raid.get_node("PlayerRig/Camera3D")
			var camera := Camera3D.new()
			raid.add_child(camera)
			camera.fov = explore.fov
			camera.keep_aspect = explore.keep_aspect
			camera.near = explore.near
			camera.far = explore.far
			camera.global_basis = explore.global_basis
			camera.global_position = ground + raid.get_node("PlayerRig/PlayerCam").follow_offset
			camera.current = true
			for layer in raid.find_children("*", "CanvasLayer", true, false): layer.visible = false
			for frame in 20:
				_freeze()
				await process_frame
			fx.visible = false
			await process_frame
			RenderingServer.force_draw(false)
			var before := root.get_texture().get_image()
			fx.visible = true
			await process_frame
			RenderingServer.force_draw(false)
			var after := root.get_texture().get_image()
			var pair := Image.create(before.get_width() * 2, before.get_height(), false, before.get_format())
			pair.blit_rect(before, Rect2i(Vector2i.ZERO, before.get_size()), Vector2i.ZERO)
			pair.blit_rect(after, Rect2i(Vector2i.ZERO, after.get_size()), Vector2i(before.get_width(), 0))
			pair.save_png(OUT.path_join(String(id) + "-" + capture_label + ".png"))
			print("REVIEW CAPTURE ", id, " ", capture_label, " at ", target)
			camera.queue_free()
		raid.queue_free()
		await process_frame
		await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("REVIEW DONE")
	quit()
func _freeze() -> void:
	if raid.player: raid.player.set_physics_process(false)
	for actor in raid.get_node("Enemies").get_children():
		actor.set_physics_process(false)
		if actor.get("bt_player") != null: actor.bt_player.active = false
