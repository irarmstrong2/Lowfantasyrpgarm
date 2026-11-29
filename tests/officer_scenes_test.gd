extends SceneTree
## Headless check of the named enemies' scenes (docs/mockups/cycle15.html; OfficerScenes,
## RaidScenes): the data (twelve entrances and falls, Morrow's two); an officer's entrance plays
## once as you step into his yard in his third raid, with every enemy frozen and the HUD hidden,
## then the camera and play come back (and they wait a beat longer than you); his fall plays at
## his death and the street before the raid's result; nothing plays on a second visit or in a
## quest job's rearguard raid; holding Esc skips; Morrow's warning plays once, and his fall.
## Run: godot --headless --path . -s res://tests/officer_scenes_test.gd

const STEP := 0.1

var failures: Array[String] = []
var campaign: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	campaign = root.get_node("Campaign")
	campaign.save_path = "user://test_officer_scenes_save.json"
	campaign.new_campaign()
	ScenePlayer.manual_time = true
	_check_data()
	await _check_first_visit()
	await _check_second_visit_and_morrow()
	await _check_rearguard()
	await _check_skip()
	_check_replayable()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	_report()


func _check_data() -> void:
	var ids := OfficerScenes.all_ids()
	_expect(ids.size() == 26, "twelve entrances, twelve falls and Morrow's two (%d)" % ids.size())
	for district: StringName in OfficerScenes.OFFICERS:
		var entrance := SceneData.get_scene(OfficerScenes.entrance_id(district))
		var fall := SceneData.get_scene(OfficerScenes.fall_id(district))
		var seconds := _length(entrance)
		_expect(seconds >= 13.0 and seconds <= 14.0, "%s's entrance is 13-14 s (%.0f)" % [district, seconds])
		var cards: Array = entrance.shots.filter(func(s: Dictionary) -> bool: return s.has("card"))
		_expect(cards.size() == 1 and cards[0].card.name == DistrictData.get_district(district).officer and cards[0].card.desc != "",
			"%s's entrance has his name card" % district)
		_expect(entrance.shots[-1].get("speaker", "") != "" and String(entrance.shots[-1].words).begins_with("\""), "%s's entrance ends on his line" % district)
		var death := OfficerScenes.part(fall, "death")
		var street := OfficerScenes.part(fall, "street")
		_expect(_length(death) >= 5.0 and _length(death) <= 6.0 and death.shots[0].has("speaker"), "%s's fall opens on his death line (%.0f s)" % [district, _length(death)])
		_expect(street.shots[-1].words == "%s · free" % DistrictData.get_district(district).name, "%s's street ends on the district's name (%s)" % [district, street.shots[-1].get("words", "")])
	var vant := OfficerScenes.entrance(&"treasury", "brenner")
	_expect(String(vant.shots[-1].words).begins_with("\"You. I know you."), "with Brenner in the crew Vant knows him")
	_expect(OfficerScenes.morrow_warning().shots.any(func(s: Dictionary) -> bool: return s.get("card", {}).get("name", "") == "Inquirer Morrow"), "Morrow's warning has his card")
	_expect(OfficerScenes.morrow_fall().shots[-1].words == "Varn notice falls by two", "Morrow's fall ends on the notice")


## Tanners' Row's third raid (Varga, alone in his yard): entrance, frozen fight, fall, street.
func _check_first_visit() -> void:
	var raid := await _stage_raid(&"tanners_row", 3, 77)
	var results := []
	raid.finished.connect(func(won: bool) -> void: results.append(won))
	var yard := _yard(raid)
	_expect(raid.scenes.entrance_due() and yard.officer_words == "", "his entrance is due, and says his yard line instead of a bark")
	var player: CharacterBody3D = raid.player
	var hud: CanvasLayer = raid.hud
	var player_cam := raid.get_viewport().get_camera_3d()
	await _teleport(player, yard.global_position)
	var scene := await _scene_of(raid)
	_expect(scene != null and scene.scene.id == OfficerScenes.entrance_id(&"tanners_row"), "stepping into the yard plays his entrance")
	if scene == null:
		raid.queue_free()
		await _frames(3)
		return
	var men: Array = yard.enemies.filter(func(e: Node3D) -> bool: return e.is_alive())
	var officer: Node3D = _officer(yard)
	_expect(officer != null and men.size() >= 1, "Varga is in his yard (%d men)" % men.size())
	_expect(not hud.visible and scene.camera.current, "the HUD hides and the scene's camera takes over")
	_expect(not player.can_process() and men.all(func(e: Node3D) -> bool: return not e.can_process()), "you and every man in the yard are frozen")
	var where: Array = men.map(func(e: Node3D) -> Vector3: return e.global_position)
	var health: float = player.health
	var words := await _play_out(raid)
	_expect(words.has("Lieutenant Joss Varga") and words[-1].begins_with("Varga: \"S-stay back!"), "his card, then his line (%s)" % [words])
	var still := true
	for i in men.size():
		if is_instance_valid(men[i]) and men[i].global_position.distance_to(where[i]) > 0.05:
			still = false
	_expect(still and is_equal_approx(player.health, health), "nobody moved or was hurt while it played (health %.0f -> %.0f)" % [health, player.health])
	_expect(ScenePlayer.seen().has("entrance_tanners_row"), "the entrance counts as seen")
	_expect(hud.visible and player_cam.current and player.can_process(), "the HUD, your camera and your hands come back")
	_expect(not raid.get_node("Enemies").can_process(), "they wait a beat longer than you")
	await create_timer(raid.scenes.BEAT + 0.3).timeout
	_expect(raid.get_node("Enemies").can_process(), "then the fight starts")

	# His fall: at his death, the death part only; the street waits for the end.
	if officer:
		officer.health = 0.0
		officer._die()
	scene = await _scene_of(raid)
	_expect(scene != null and scene.scene.id == OfficerScenes.fall_id(&"tanners_row") and scene.shots().size() == 2, "his death plays his fall's first part")
	words = await _play_out(raid)
	_expect(words.size() >= 1 and words[0] == "Varga: \"I want to go home.\"", "his death line (%s)" % [words])
	_expect(ScenePlayer.seen().has("fall_tanners_row") and raid.outcome == "" and results.is_empty(), "seen, and the raid isn't over yet")
	# The raid ends itself after its beat: the street first, then the result.
	await create_timer(raid.END_BEAT + 0.5).timeout
	scene = raid.scenes.scene_player
	_expect(scene != null and scene.playing and results.is_empty(), "the street plays before the raid's result")
	words = await _play_out(raid)
	_expect(not words.is_empty() and words[-1] == "Tanners' Row · free", "it ends on the district's name (%s)" % [words])
	await _frames(3)
	_expect(results == [true], "then the raid ends, won (%s)" % [results])
	raid.queue_free()
	await _frames(3)


## The same yard again: no entrance, his bark back, no fall. Morrow joins a fight: his warning
## once, then not again; his fall when he dies.
func _check_second_visit_and_morrow() -> void:
	# Morrow on random rooms (a hand-built map's men are posted before you come, so he can't be added).
	var raid := await _stage_raid(&"candle_lane", 1, 78)
	var fights: Array = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "combat" and not s.enemy_ids.is_empty() and not s.posted)
	_expect(fights.size() >= 2, "two fights to bring Morrow into (%d)" % fights.size())
	if fights.size() >= 2:
		fights[0].enemy_ids.append(&"hunter")
		fights[1].enemy_ids.append(&"hunter")
		_expect(not fights[0].hunter_words, "his first shout waits for the warning")
		await _teleport(raid.player, fights[0].global_position)
		var scene := await _scene_of(raid)
		_expect(scene != null and scene.scene.id == OfficerScenes.MORROW_WARNING, "his first fight plays Morrow's warning")
		var hunter: Node3D = null
		for e: Node3D in fights[0].enemies:
			if e.get("hunter") == true:
				hunter = e
		_expect(hunter != null and not hunter.can_process(), "and he's frozen for it")
		var words := await _play_out(raid)
		_expect(words.has("Inquirer Morrow") and words[-1].begins_with("Morrow: \"Your name's on my warrant."), "his card and his warrant line (%s)" % [words])
		await create_timer(raid.scenes.BEAT + 0.3).timeout
		if hunter:
			hunter.health = 0.0
			hunter._die()
		scene = await _scene_of(raid)
		_expect(scene != null and scene.scene.id == OfficerScenes.MORROW_FALL, "his death plays his fall")
		words = await _play_out(raid)
		_expect(not words.is_empty() and words[-1] == "Varn notice falls by two", "whole, to the notice (%s)" % [words])
		await _clear(fights[0])
		await _teleport(raid.player, fights[1].global_position)
		scene = await _scene_of(raid)
		_expect(scene == null and fights[1].state == fights[1].State.FIGHTING, "his next fight has no warning")
		await _clear(fights[1])
	raid.queue_free()
	await _frames(3)
	raid = await _stage_raid(&"tanners_row", 3, 78)
	var yard := _yard(raid)
	_expect(not raid.scenes.entrance_due() and yard.officer_words != "", "a second visit: no entrance, and his yard line is a bark again")
	await _teleport(raid.player, yard.global_position)
	var none := await _scene_of(raid)
	_expect(none == null and yard.state == yard.State.FIGHTING, "the yard springs with no scene")
	var officer := _officer(yard)
	if officer:
		officer.health = 0.0
		officer._die()
	none = await _scene_of(raid)
	_expect(none == null and not raid.scenes.street_due, "his fall was seen: nothing at his death")
	raid.queue_free()
	await _frames(3)


## A quest job's raid ends at the cellar rearguard: no officer, no scenes (the Shambles, unseen).
func _check_rearguard() -> void:
	var raid := await _stage_raid(&"shambles", 3, 79, &"pens")
	var yard := _yard(raid)
	_expect(raid.quest_rearguard and not raid.scenes.officer_raid() and not raid.scenes.entrance_due(), "a rearguard raid has no officer scenes")
	await _teleport(raid.player, yard.global_position)
	var none := await _scene_of(raid)
	_expect(none == null and not ScenePlayer.seen().has("entrance_shambles"), "the yard plays nothing")
	raid.queue_free()
	await _frames(3)


## The Shambles' own third raid: holding Esc for a second skips Sorn's entrance; it counts as seen.
func _check_skip() -> void:
	var raid := await _stage_raid(&"shambles", 3, 80)
	var yard := _yard(raid)
	await _teleport(raid.player, yard.global_position)
	var scene := await _scene_of(raid)
	_expect(scene != null and scene.scene.id == OfficerScenes.entrance_id(&"shambles"), "Sorn's entrance plays")
	if scene:
		Input.action_press("ui_cancel")
		var t := 0.0
		while scene.playing and t < 3.0:
			scene.advance(0.05)
			t += 0.05
		Input.action_release("ui_cancel")
		_expect(scene.skipped and not scene.playing and t < 1.3, "holding Esc for a second skips it (%.2f s)" % t)
		await _frames(2)
		_expect(ScenePlayer.seen().has("entrance_shambles") and raid.player.can_process() and raid.hud.visible, "skipped, it counts as seen and play comes back")
	raid.queue_free()
	await _frames(3)


func _check_replayable() -> void:
	var listed := SceneData.replayable()
	var ids: Array = listed.map(func(e: Dictionary) -> String: return String(e.id))
	_expect(ids.has("entrance_tanners_row") and ids.has("fall_tanners_row") and ids.has("morrow_warning") and ids.has("morrow_fall") and ids.has("entrance_shambles"),
		"the journal's list has every scene seen (%s)" % [ids])
	_expect(listed.all(func(e: Dictionary) -> bool: return e.get("officer", "") != ""), "each under the man's name")


# --- Helpers ------------------------------------------------------------------------

func _stage_raid(district: StringName, stage: int, seed: int, objective := &"") -> Node3D:
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed = seed
	raid.district = district
	raid.stage = stage
	raid.objective = objective
	raid.event = ""
	raid.show_card = false
	raid.story_scenes = true
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	for i in 600:
		await physics_frame
		if raid.nav_ready:
			break
	await _frames(3)
	raid.player.damage_taken_mult = 0.0
	return raid


func _yard(raid: Node3D) -> Node3D:
	return raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")[0]


func _officer(section: Node3D) -> Node3D:
	for e: Node3D in section.enemies:
		if is_instance_valid(e) and e.is_alive() and e.scene_file_path.ends_with("officer.tscn") and e.get("hunter") != true:
			return e
	return null


## The scene that starts within a few frames, or null.
func _scene_of(raid: Node3D) -> ScenePlayer:
	for i in 8:
		if raid.scenes.scene_player and raid.scenes.scene_player.playing:
			return raid.scenes.scene_player
		await physics_frame
	return null


## Runs the playing scene to its end, the world ticking alongside; the words it showed, in order.
func _play_out(raid: Node3D) -> Array[String]:
	var words: Array[String] = []
	var scene: ScenePlayer = raid.scenes.scene_player
	var t := 0.0
	while scene and scene.playing and t < 40.0:
		var said := scene.shown_words()
		if said != "" and (words.is_empty() or words[-1] != said):
			words.append(said)
		scene.advance(STEP)
		t += STEP
		await physics_frame
	await _frames(2)
	return words


func _clear(section: Node3D) -> void:
	for enemy: Node3D in section.enemies.duplicate():
		if is_instance_valid(enemy) and enemy.is_alive():
			enemy.health = 0.0
			enemy._die()
	await _frames(2)


func _teleport(player: CharacterBody3D, at: Vector3) -> void:
	player.global_position = at + Vector3(0, 0.2, 0)
	player.reset_physics_interpolation()
	await _frames(4)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _length(scene: Dictionary) -> float:
	var total := 0.0
	for shot: Dictionary in scene.get("shots", []):
		total += float(shot.t)
	return total


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _report() -> void:
	if failures.is_empty():
		print("OFFICER SCENES TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: ", f)
	quit(1 if failures else 0)
