extends SceneTree
## Headless check of the opening film (docs/mockups/cycle14.html, SceneData.OPENING): the stage
## builds, the twelve shots play in order with the storyboard's words and timings (time is
## fast-forwarded), it ends on "Thursday" and hands over to the prologue, the campaign records it
## in scenes_seen, and holding Esc (or Start) for a second skips it.
## Run: godot --headless --path . -s res://tests/opening_test.gd

const OPENING := "res://scenes/opening.tscn"
const STEP := 0.05
## The storyboard (cycle14.html OPENING): seconds and words, shot by shot.
const STORYBOARD := [
	[4.0, "Corvasse. One year ago."],
	[8.0, "A city that sold everything, and trusted no one."],
	[6.0, "The Varn didn't come to the walls. They came to the water."],
	[6.0, "At midnight, a small door in the sea wall stood open."],
	[5.0, "On a warehouse roof, a fire."],
	[8.0, "Before dawn, the Harbour Gate opened. Hours early."],
	[8.0, "On the keep stair, the duke ran. Someone was meant to hold it."],
	[3.0, "One year later."],
	[12.0, "Jessen: \"Hask Brenner, sergeant of the palace guard, who opened the gate, will hang on Thursday.\""],
	[5.0, "Nobody has admitted it since. The Commission hangs someone every Thursday, to keep the rest honest."],
	[10.0, "Thursday, then."],
	[3.0, "Thursday"],
]

var failures: Array[String] = []
var campaign: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	campaign = root.get_node("Campaign")
	campaign.save_path = "user://test_opening_save.json"
	campaign.new_campaign()
	ScenePlayer.manual_time = true
	_expect(ScenePlayer.seen().is_empty(), "a new campaign has seen no scenes")

	# --- Played through ---------------------------------------------------------------
	var scene := await _load_opening()
	if scene == null:
		_report()
		return
	var player: ScenePlayer = scene.player
	_expect(scene.stage.sections.size() >= 10, "the Quays are built (%d squares)" % scene.stage.sections.size())
	_expect(scene.stage.away_sections.size() == 2, "the keep stair and the cell are built")
	_expect(scene.stage.find_children("*", "CharacterBody3D", true, false).is_empty(), "no enemies on the stage")
	_expect(player.shots().size() == STORYBOARD.size(), "twelve shots (%d)" % player.shots().size())
	_expect(is_equal_approx(player.length(), 78.0), "the shots add up to 78 seconds (%.1f)" % player.length())
	_expect(player._bars.size() == 2 and player._bars.all(func(bar: Control) -> bool: return bar.is_visible_in_tree()), "letterbox bars top and bottom")
	_expect(player._hint.is_visible_in_tree(), "a Hold to skip hint shows")
	_expect(player.camera.current, "the scene's camera is the one in use")
	# Codex's look hooks: a shot's "dof" sets the camera's depth of field; "off" clears it.
	player._apply_dof({"far": 30.0, "amount": 0.2, "exposure": 0.9})
	var attributes := player.camera.attributes as CameraAttributesPractical
	_expect(attributes != null and attributes.dof_blur_far_enabled and is_equal_approx(attributes.dof_blur_far_distance, 30.0)
		and is_equal_approx(attributes.exposure_multiplier, 0.9), "a shot's dof sets the camera's depth of field and exposure")
	player._apply_dof({"off": true})
	_expect(player.camera.attributes == null, "dof off clears it")
	var officer := OfficerScenes._shots([[3, "wide", "\"Hm.\"", {"dof": {"far": 12.0}, "look": "dusk"}]], "Strand", {}, "entrance")
	_expect(officer[0].get("look", "") == "dusk" and officer[0].get("dof", {}).get("far", 0.0) == 12.0, "an officer shot's fourth element passes look keys through")

	var starts: Array[float] = [player.elapsed]
	var words: Array[String] = [player.shown_words()]
	var order: Array[int] = [player.index]
	player.shot_started.connect(func(i: int) -> void:
		order.append(i)
		starts.append(player.elapsed)
		words.append(player.shown_words()))
	var ended := []
	player.finished.connect(func(skipped: bool) -> void: ended.append(skipped))
	var camera_moves := false
	var brenner_sits := false
	var cam_at := Vector3.ZERO
	while player.playing and player.elapsed < 120.0:
		player.advance(STEP)
		if player.index == 1:
			if cam_at != Vector3.ZERO and player.camera.global_position.distance_to(cam_at) > 0.01:
				camera_moves = true
			cam_at = player.camera.global_position
		if player.index == 10 and player.actors.has("brenner"):
			brenner_sits = player.actors.brenner.idle_animation == "Sit_Floor_Idle"
	_expect(Array(order) == range(STORYBOARD.size()), "the shots play in order (%s)" % str(order))
	var due := 0.0
	for i in mini(starts.size(), STORYBOARD.size()):
		_expect(absf(starts[i] - due) <= STEP * 2.0, "shot %d starts at %.1f s (%.2f)" % [i + 1, due, starts[i]])
		_expect(words[i] == STORYBOARD[i][1], "shot %d says %s (%s)" % [i + 1, STORYBOARD[i][1], words[i]])
		due += STORYBOARD[i][0]
	_expect(ended == [false], "it finishes once, not skipped (%s)" % str(ended))
	_expect(absf(player.elapsed - 78.0) <= STEP * 2.0, "it ends after 78 seconds (%.2f)" % player.elapsed)
	_expect(camera_moves, "the camera moves during the harbour shot")
	_expect(brenner_sits, "Brenner sits in his cell")
	_expect(ScenePlayer.seen() == ["opening"], "scenes_seen records the opening (%s)" % str(ScenePlayer.seen()))
	_expect(SceneData.replayable().size() == 1 and SceneData.replayable()[0].file == OPENING, "the journal can replay it")
	await _frames(4)
	_expect(current_scene != null and current_scene.name == "Prologue", "the prologue starts after it (%s)" % (current_scene.name if current_scene else "none"))

	# --- Skipped ------------------------------------------------------------------------
	scene = await _load_opening()
	if scene == null:
		_report()
		return
	player = scene.player
	ended = []
	player.finished.connect(func(skipped: bool) -> void: ended.append(skipped))
	for i in 20:
		player.advance(STEP)
	# Start on a pad counts too; letting go starts the count again.
	Input.action_press("pause")
	for i in 10:
		player.advance(STEP)
	_expect(player.skip_held > 0.4 and player.skip_fraction() > 0.4, "holding Start fills the skip hint (%.2f)" % player.skip_held)
	Input.action_release("pause")
	player.advance(STEP)
	_expect(player.skip_held == 0.0 and player.playing, "letting go doesn't skip")
	Input.action_press("ui_cancel")
	for i in 18:
		player.advance(STEP)
	_expect(player.playing, "a short hold doesn't skip yet")
	for i in 4:
		player.advance(STEP)
	Input.action_release("ui_cancel")
	_expect(not player.playing and ended == [true], "holding Esc for a second skips it (%s)" % str(ended))
	_expect(player.elapsed < 5.0, "the skip lands in the first shot (%.2f s)" % player.elapsed)
	_expect(ScenePlayer.seen() == ["opening"], "scenes_seen lists it once")
	await _frames(4)
	_expect(current_scene != null and current_scene.name == "Prologue", "after a skip the prologue starts (%s)" % (current_scene.name if current_scene else "none"))
	_report()


func _load_opening() -> Node:
	change_scene_to_file(OPENING)
	await _frames(3)
	var scene := current_scene
	_expect(scene != null and scene.name == "Intro", "the opening loads (%s)" % (scene.name if scene else "none"))
	if scene == null or scene.get("player") == null:
		_expect(false, "the opening's scene player runs (it fell back to the cards)")
		return null
	return scene


func _report() -> void:
	if failures.is_empty():
		print("OPENING TEST PASSED")
	for failure in failures:
		printerr("FAIL: ", failure)
	quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
