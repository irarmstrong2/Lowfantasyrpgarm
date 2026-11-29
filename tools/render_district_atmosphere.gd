extends SceneTree
const CASES := {&"goldsmiths_walk": ["Moths"], &"outer_ward": ["Banner"]}
const OUT := "C:/Users/irarm/Documents/Corvasse-review/14c-atmosphere-delivered"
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
			if nodes.is_empty():
				print("REVIEW MISSING ", id, " ", label)
				continue
			var target: Vector3 = nodes[0].global_position
			# Stand near the existing effect, retaining the live camera's lens, angle and follow distance.
			var ground: Vector3 = raid.player.global_position
			var nearest := INF
			for section in raid.sections:
				for spawn: Vector3 in section.spawns:
					var distance := Vector2(spawn.x - target.x, spawn.z - target.z).length_squared()
					if distance < nearest:
						nearest = distance
						ground = spawn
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
			pair.save_png(OUT.path_join(String(id) + "-" + label + ".png"))
			print("REVIEW CAPTURE ", id, " ", label, " at ", target)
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
