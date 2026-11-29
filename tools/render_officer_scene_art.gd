extends SceneTree
## Real generated third raids and their automatically triggered entrance scenes.
## Run windowed: --resolution 1600x900 -s res://tools/render_officer_scene_art.gd -- --out=<new dir>
const ART := preload("res://scripts/fx/officer_scene_art.gd")
var out := ""
var failures: Array[String] = []
var campaign: Node
var reference := {}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()

func _run() -> void:
	if out.is_empty() or DirAccess.dir_exists_absolute(out):
		printerr("Supply a new --out directory")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	campaign = root.get_node("Campaign")
	campaign.save_path = "user://officer_scene_art_%d.json" % Time.get_ticks_usec()
	ScenePlayer.manual_time = true
	for district in [&"quays", &"outer_ward"]:
		await _capture(district, false)
		await _capture(district, true)
	ScenePlayer.manual_time = false
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures: printerr("FAIL: ", failure)
	if failures.is_empty(): print("OFFICER SCENE ART CAPTURE PASSED")
	quit(1 if failures else 0)

func _capture(district: StringName, after: bool) -> void:
	campaign.new_campaign()
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = 4242
	raid.district = district
	raid.stage = 3
	raid.show_card = false
	raid.story_scenes = true
	root.add_child(raid)
	current_scene = raid
	for i in 1200:
		if raid.nav_ready: break
		await process_frame
	if not raid.nav_ready:
		failures.append("%s navigation timed out" % district)
		raid.queue_free()
		return
	var yards: Array = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")
	if yards.is_empty():
		failures.append("%s has no officer yard" % district)
		raid.queue_free()
		return
	var yard: Node3D = yards[0]
	raid.player.damage_taken_mult = 0.0
	raid.player.global_position = yard.global_position + Vector3(0, 0.2, 0)
	raid.player.reset_physics_interpolation()
	for i in 240:
		if raid.scenes.scene_player and raid.scenes.scene_player.playing: break
		await physics_frame
	var player: ScenePlayer = raid.scenes.scene_player
	if player == null or not player.playing:
		failures.append("%s real entrance did not start" % district)
		raid.queue_free()
		await process_frame
		return
	var officers: Array = yard.enemies.filter(func(e: Node3D) -> bool: return e.scene_file_path.ends_with("officer.tscn"))
	if officers.is_empty():
		failures.append("%s officer missing" % district)
		raid.queue_free()
		await process_frame
		return
	var stage: Node3D = raid.scenes.stage
	var collision_before := _collision_paths(raid)
	var nav_map: RID = raid.get_world_3d().navigation_map
	var initial_marks: Dictionary = stage.marks.duplicate(true)
	var shots: Array = player.shots().duplicate(true)
	var nav: bool = raid.nav_ready
	if after:
		var helper := ART.install(stage, player, officers[0], raid.player, district)
		if helper == null or ART.install(stage, player, officers[0], raid.player, district) != helper: failures.append("%s install failed or duplicated" % district)
		if collision_before != _collision_paths(raid) or nav != raid.nav_ready: failures.append("%s physics or nav changed" % district)
		if shots != reference.get(district, []): failures.append("%s shot data changed" % district)
	else:
		reference[district] = shots
	for i in shots.size():
		var duration: float = shots[i].t
		player.advance(maxf(0.0, duration * 0.5 - player.time))
		for frame in 4: await process_frame
		RenderingServer.force_draw()
		var name := "%s-%s-shot-%02d.png" % [district, "after" if after else "before", i + 1]
		if root.get_texture().get_image().save_png(out.path_join(name)) != OK: failures.append("could not save " + name)
		if i + 1 < shots.size(): player.advance(duration - player.time + 0.01)
	if after and (shots != player.shots() or collision_before != _collision_paths(raid)): failures.append("%s data or physics changed during playback" % district)
	if after:
		var helper := stage.get_node("OfficerSceneArt")
		helper.free()
		if stage.marks != initial_marks or stage.has_node("OfficerSceneArt") or raid.get_world_3d().navigation_map != nav_map: failures.append("%s cleanup failed" % district)
	player.advance(float(shots[-1].t) - player.time + 0.1)
	for i in 12: await physics_frame
	var officer: Node3D = officers[0]
	officer.health = 0.0
	officer._die()
	for i in 240:
		if raid.scenes.scene_player and raid.scenes.scene_player.playing: break
		await physics_frame
	var death: ScenePlayer = raid.scenes.scene_player
	if death == null or not death.playing or String(death.scene.id) != "fall_" + String(district):
		failures.append("%s real fall did not start" % district)
	else:
		var death_shots: Array = death.shots().duplicate(true)
		var physics_before := _collision_paths(raid)
		if after:
			var fall_art := ART.install(raid.scenes.stage, death, officer, raid.player, district)
			if fall_art == null or physics_before != _collision_paths(raid): failures.append("%s fall install changed physics" % district)
			if death_shots != reference.get(String(district) + "_fall", []): failures.append("%s fall data changed" % district)
		else:
			reference[String(district) + "_fall"] = death_shots
		for i in death_shots.size():
			var duration: float = death_shots[i].t
			death.advance(maxf(0.0, duration * 0.5 - death.time))
			if after and i == 1: print("INSERT ", district, " focus=", officer.global_position, " camera=", death.camera.global_position, " mark=", raid.scenes.stage.marks.get("insert_a"), " prop=", raid.scenes.stage.get_node("OfficerSceneArt").insert.global_position, " visible=", raid.scenes.stage.get_node("OfficerSceneArt").insert.visible)
			for frame in 4: await process_frame
			RenderingServer.force_draw()
			var path := out.path_join("%s-%s-fall-%02d.png" % [district, "after" if after else "before", i + 1])
			if root.get_texture().get_image().save_png(path) != OK: failures.append("could not save " + path)
			if i + 1 < death_shots.size(): death.advance(duration - death.time + 0.01)
		if after and (death_shots != death.shots() or physics_before != _collision_paths(raid)): failures.append("%s fall playback changed data or physics" % district)
		if after:
			Input.action_press("ui_cancel")
			for i in 15:
				if not death.playing: break
				death.advance(0.1)
			Input.action_release("ui_cancel")
			if death.playing or not death.skipped: failures.append("%s fall did not skip with helper installed" % district)
			for i in 4: await process_frame
			if raid.scenes.stage != null: failures.append("%s stage survived skip" % district)
	raid.queue_free()
	for i in 3: await process_frame

func _collision_paths(node: Node) -> Array:
	var paths := []
	for child: CollisionObject3D in node.find_children("*", "CollisionObject3D", true, false): paths.append("%s|%s|%s|%s" % [node.get_path_to(child), child.global_transform, child.collision_layer, child.collision_mask])
	for child: CollisionShape3D in node.find_children("*", "CollisionShape3D", true, false): paths.append("%s|%s|%s|%s" % [node.get_path_to(child), child.transform, child.disabled, child.shape])
	paths.sort()
	return paths
