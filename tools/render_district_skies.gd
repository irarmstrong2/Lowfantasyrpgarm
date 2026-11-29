extends SceneTree
## Matched, frozen raid views with the live explore camera's lens, angle and distance.
const SKY := preload("res://scripts/raid/district_sky.gd")
const OUT := "C:/Users/irarm/Documents/Corvasse-review/district-skies"
var tier := 1
var raid: Node3D
func _initialize() -> void:
	# Other review windows can cover this one; captures must not depend on window focus.
	RenderingServer.viewport_set_update_mode(root.get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ALWAYS)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tier="): tier = int(arg.trim_prefix("--tier="))
	_run.call_deferred()
func _run() -> void:
	assert(tier in [1, 2, 3, 4], "Choose a district tier from 1 to 4")
	assert(DirAccess.make_dir_recursive_absolute(OUT) == OK)
	root.get_node("Campaign").save_path = "user://district_sky_review.json"
	root.get_node("Campaign").new_campaign()
	root.get_node("Raid").end()
	var original: PackedScene = load("res://scenes/night_environment.tscn")
	var original_node := original.instantiate()
	var shared: Environment = original_node.get_node("WorldEnvironment").environment
	var baseline := _environment_values(shared)
	var captured := 0
	# Walk the district list, not the profile list: a missing profile must fail the review.
	for id: StringName in DistrictData.DISTRICTS:
		if DistrictData.get_district(id).tier != tier: continue
		assert(DistrictData.SKIES.has(id), "Missing sky for " + String(id))
		raid = load("res://scenes/raid/raid.tscn").instantiate()
		raid.district = id
		raid.stage = 2
		# Dry weather isolates the sky; rain legitimately multiplies fog and dims the moon.
		raid.raid_seed = 4243
		assert(not raid.raining(), "Matched captures require a dry raid")
		raid.show_card = false
		raid.event = ""
		root.add_child(raid)
		current_scene = raid
		var night: Node = raid.get_node("NightEnvironment")
		var world: WorldEnvironment = night.get_node("WorldEnvironment")
		var moon: DirectionalLight3D = night.get_node("Moon")
		var weather: Node = night.get_node("Weather")
		# Verify the real raid-start hook before deferred lighting/weather can adjust it.
		assert(_sky_matches(world, moon, id, shared), "Raid startup did not apply " + String(id))
		assert(_environment_values(shared) == baseline, "Raid start changed shared night")
		# Hidden CanvasLayers still process. Stop the exit marker before the first frame.
		for layer in raid.find_children("*", "CanvasLayer", true, false):
			layer.visible = false
			layer.process_mode = Node.PROCESS_MODE_DISABLED
		for frame in 900:
			_freeze()
			await process_frame
			if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished: break
		assert(raid.nav_ready and raid.get_node("RaidWorldArt").dressed
			and raid.get_node("DistrictLandmarkArt").finished, "Raid art did not finish")
		# Let deferred surface/objective work finish before freezing both sides of the pair.
		for frame in 12:
			_freeze()
			await process_frame
		assert(_sky_matches(world, moon, id, shared, weather.raining),
			"Deferred raid lighting/weather changed the district profile: " + String(id))
		assert(not weather.raining, "Matched captures unexpectedly started in rain")
		assert(_environment_values(shared) == baseline, "Deferred lighting changed shared night")
		print("DISTRICT SKY STARTUP PERSISTENCE PASSED ", id)
		raid.process_mode = Node.PROCESS_MODE_DISABLED
		var explore: Camera3D = raid.get_node("PlayerRig/Camera3D")
		var camera := Camera3D.new()
		raid.add_child(camera)
		camera.fov = explore.fov
		camera.keep_aspect = explore.keep_aspect
		camera.near = explore.near
		camera.far = explore.far
		var cell: Dictionary = raid.layout.cells[mini(2,raid.layout.cells.size()-1)]
		var target := RaidGenerator.cell_center(cell.pos)
		# Use an actual walkable spawn rather than putting Brenner inside a trade fixture.
		var section: Node3D = raid.sections[mini(2, raid.sections.size() - 1)]
		if not section.spawns.is_empty(): target = section.spawns[0]
		# The first garden spawn is behind its summer-house roof from the explore angle.
		if id == &"lindenhall" and section.spawns.size() > 1: target = section.spawns[-1]
		raid.player.global_position = target
		raid.player.reset_physics_interpolation()
		# Settle the real explore camera's open-street pullback at this review position.
		raid.get_node("PlayerRig/CameraRig")._physics_process(10.0)
		camera.global_basis = explore.global_basis
		camera.global_position = target + raid.get_node("PlayerRig/PlayerCam").follow_offset
		camera.current = true
		# Preserve the actual post-startup state, including exposure, SSAO and local grade.
		# The AFTER must restore this state; applying SKY here could hide a runtime regression.
		var startup_environment := world.environment
		var startup_moon_color := moon.light_color
		var startup_moon_energy := moon.light_energy
		var startup_moon_rotation := moon.rotation
		var original_moon: DirectionalLight3D = original_node.get_node("Moon")
		world.environment = shared
		moon.light_color = original_moon.light_color
		moon.light_energy = original_moon.light_energy
		moon.rotation = original_moon.rotation
		var before := await _shot(String(id)+"-before")
		world.environment = startup_environment
		moon.light_color = startup_moon_color
		moon.light_energy = startup_moon_energy
		moon.rotation = startup_moon_rotation
		assert(_sky_matches(world, moon, id, shared, weather.raining), "Startup values differ for " + String(id))
		assert(_environment_values(shared) == baseline, "Startup profile changed shared night")
		var after := await _shot(String(id)+"-after")
		var pair := Image.create(before.get_width() * 2, before.get_height(), false, before.get_format())
		pair.blit_rect(before, Rect2i(Vector2i.ZERO, before.get_size()), Vector2i.ZERO)
		pair.blit_rect(after, Rect2i(Vector2i.ZERO, after.get_size()), Vector2i(before.get_width(), 0))
		assert(pair.save_png(OUT.path_join(String(id)+"-before-after.png")) == OK)
		# Reapplication copies again; an unprofiled location leaves its resource alone.
		var previous := world.environment
		SKY.apply(night, id)
		assert(world.environment != previous)
		assert(_sky_matches(world, moon, id, shared), "Repeated application differs for " + String(id))
		previous = world.environment
		SKY.apply(night, &"review_unprofiled")
		assert(world.environment == previous)
		SKY.apply(null, id)
		# Existing rain FX must also keep the source resource untouched.
		weather.start()
		for frame in 12: await process_frame
		assert(weather.raining and _sky_matches(world, moon, id, shared, weather.raining),
			"Rain did not preserve the district mood")
		assert(_environment_values(shared) == baseline, "Rain changed shared night")
		print("DISTRICT SKY CHECK PASSED ",id)
		captured += 1
		raid.queue_free()
		await process_frame
		await process_frame
	assert(captured == 3, "Expected three districts in the selected tier")
	var fresh_night := original.instantiate()
	assert(_environment_values(fresh_night.get_node("WorldEnvironment").environment) == baseline)
	assert(_environment_values(shared) == baseline)
	fresh_night.free()
	original_node.free()
	print("DISTRICT SKY TIER REVIEW PASSED ",tier)
	quit()
func _environment_values(environment: Environment) -> Dictionary:
	var values := {}
	for property in environment.get_property_list():
		if int(property.usage) & PROPERTY_USAGE_STORAGE:
			values[property.name] = environment.get(property.name)
	return values

func _sky_matches(world: WorldEnvironment, moon: DirectionalLight3D, id: StringName, shared: Environment, raining := false) -> bool:
	var profile: Dictionary = DistrictData.SKIES[id]
	return (world.environment != shared
		and world.environment.fog_light_color == profile.fog_color
		and is_equal_approx(world.environment.fog_density, profile.fog_density * (1.4 if raining else 1.0))
		and world.environment.ambient_light_color == profile.ambient_color
		and is_equal_approx(world.environment.ambient_light_energy, profile.ambient_energy)
		and moon.light_color == profile.moon_color
		and is_equal_approx(moon.light_energy, profile.moon_energy * (0.8 if raining else 1.0))
		and moon.rotation_degrees.is_equal_approx(Vector3(-profile.moon_pitch, profile.moon_yaw, 0))
		and world.environment.fog_enabled and world.environment.volumetric_fog_enabled)

func _shot(file: String) -> Image:
	for frame in 5:
		_freeze()
		await process_frame
	RenderingServer.force_draw(false)
	var shot := root.get_texture().get_image()
	assert(shot.save_png(OUT.path_join(file+".png")) == OK)
	return shot
func _freeze() -> void:
	raid.player.set_physics_process(false)
	for actor in raid.get_node("Enemies").get_children():
		actor.set_physics_process(false)
		actor.bt_player.active = false
