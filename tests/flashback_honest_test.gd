extends SceneTree
## Headless walk through the second flashback, the keep stair as it was, with the clock sped up.
## Lieutenant Varga drops the treasury clerk's statement the first time he falls (a save from
## before that, with Tanners' Row free, gets it at the Old Baths); the memory opens only once
## Brenner has told it his own way, and the fire then offers both; the case board fits both
## contradictions with nothing overlapping. Then the memory: the cold look, the lad at the foot
## of the stair, the gallery the only way on, three strongboxes, the scouts, a fall told again
## from the scouts, the side passage back past the stair, the closing card and its reward once,
## and leaving it from the pause screen. Last, the bread line's rumour of a guardsman taken alive.
## Run: godot --headless --path . -s res://tests/flashback_honest_test.gd

const SPEED := 8.0
const HONEST := &"keep_stair_honest"
const CHECKPOINT := "flashback_honest_step"
const RUMOUR := "A palace guardsman was taken alive the night the gate opened. Nobody's seen him since."

var failures: Array[String] = []
var campaign: Node
var story: Node
var items: Node
var xp_before := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	campaign = root.get_node("Campaign")
	story = root.get_node("Story")
	items = root.get_node("Items")
	campaign.save_path = "user://test_flashback_honest_save.json"
	campaign.new_campaign()
	story.start_after_prologue()
	story.talked_to("pell")
	story.add_evidence("brenner_account")
	Engine.time_scale = SPEED

	await _statement()
	await _unlocking()
	await _board()
	var scene: Node3D = await _from_the_fire()
	if scene:
		scene = await _treasury(scene)
	if scene:
		await _way_out(scene)
	await _again_and_leave()
	_gazette()

	Engine.time_scale = 1.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty():
		print("FLASHBACK HONEST TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


## Varga's Commission file: taken with its close-up the first time he falls, never again; and an
## old save with Tanners' Row already free finds it on arriving at the Old Baths.
func _statement() -> void:
	var raid_state: Node = root.get_node("Raid")
	raid_state.begin(&"tanners_row", "brenner", 4242)
	change_scene_to_file("res://scenes/raid/raid.tscn")
	await _scene("RaidMap")
	await _wait(func() -> bool: return not paused, 3000)
	var raid: Node3D = current_scene
	raid._officer_drops()
	await _frames(2)
	var views := _close_ups(raid, &"treasury_statement")
	_expect(views.size() == 1 and &"treasury_statement" in items.keepsakes and story.has_evidence(&"treasury_statement"),
		"Varga drops the treasury clerk's statement, with its close-up")
	_expect(not views.is_empty() and _says(views[0], "Pinned to the case board"), "the close-up pins it to the case board")
	for view in views:
		view.close()
	await _frames(2)
	raid._officer_drops()
	await _frames(2)
	_expect(_close_ups(raid, &"treasury_statement").is_empty(), "only the first time he falls")
	# The scouts' orders: only once Nell has told the postern her way, and only from Low Town up.
	campaign.flags["flashback_postern"] = true
	raid._officer_drops()
	await _frames(2)
	_expect(&"postern_orders" not in items.keepsakes, "Varga (Tanners' Row, the Low Quarter) has no scouts' orders")
	raid.district = &"shambles"
	raid._officer_drops()
	await _frames(2)
	views = _close_ups(raid, &"postern_orders")
	_expect(views.size() == 1 and story.has_evidence(&"postern_orders"), "a Low Town officer carries the scouts' orders, with its close-up")
	for view in views:
		view.close()
	campaign.flags.erase("flashback_postern")
	items.keepsakes.erase(&"postern_orders")
	story.evidence.erase(&"postern_orders")
	raid.district = &"tanners_row"
	raid_state.end()

	items.keepsakes.erase(&"treasury_statement")
	story.evidence.erase(&"treasury_statement")
	campaign.hold[&"tanners_row"] = 0
	campaign.last_report = {}
	change_scene_to_file("res://scenes/old_baths.tscn")
	await _scene("OldBaths")
	var hub: Node3D = current_scene
	await _wait(func() -> bool: return not _close_ups(hub, &"treasury_statement").is_empty(), 600)
	views = _close_ups(hub, &"treasury_statement")
	_expect(views.size() == 1 and &"treasury_statement" in items.keepsakes, "with Tanners' Row already free, the statement turns up at the Old Baths")
	for view in views:
		view.close()
	await _frames(3)


## The honest stair needs the case file (the Commission's note is in it), his account, Strand's
## roster (a lead, off the board) and the clerk's statement, and his own telling first.
func _unlocking() -> void:
	_expect(not story.flashback_ready(HONEST), "without Strand's roster there's no remembering it yet")
	items.take_keepsake(&"duty_roster")
	_expect(story.flashback_ready(&"keep_stair") and not story.flashback_ready(HONEST), "the stair as it was waits until he's told it his way")
	campaign.finish_flashback(&"keep_stair")
	var ready: Array[StringName] = story.flashbacks_ready()
	_expect(story.flashback_ready(HONEST) and ready.size() == 2 and HONEST in ready, "told his way, the stair as it was opens (%s)" % [ready])
	await _frames(2)
	_expect(current_scene.stations[&"remember"].visible, "the fire is there to sit by")
	_expect(not story.met.has(&"arlan"), "Pim Arlan isn't met yet")


## Both contradictions on the case board, each with its stamp and a way to remember it, and every
## card, gap, stamp and button clear of the others, of the board's edge, and of the spot kept for
## Arlan's account until that card exists.
func _board() -> void:
	story.add_evidence("nell_account")
	# Arlan's account and its stamp, once Low Town has them, so they're checked too.
	if StoryData.EVIDENCE.has(&"arlan_account"):
		story.add_evidence("arlan_account")
	var hub: Node3D = current_scene
	var journal: UiScreen = load("res://scripts/ui/journal.gd").new()
	hub.add_child(journal)
	journal.open("Case board")
	await _frames(3)
	var board: Control = journal._body.get_child(0)
	var words: Array = board.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	_expect("Doesn't add up" in words and "Can't both be true" in words, "both contradictions are stamped")
	_expect("Remember it again" in words and "Remember it as it was" in words, "each stamp has its memory under it (%s)" % [words])
	_expect(not "Strand's duty roster" in words and not "The keep stair" in words, "Strand's roster is a lead and the Commission's note is in the case file: neither is a card")
	_expect("What we know" in words and StoryData.FLASHBACKS.keep_stair.know in words, "under the centre card, what we know since the stair as he tells it")
	var shapes := []
	for child in board.get_children():
		if child is Panel:
			continue  # pins
		var labels: Array = child.find_children("*", "Label", true, false)
		var name: String = child.text if child is Label else (labels[0].text if not labels.is_empty() else "?")
		if name == "?" and child is VBoxContainer:
			continue  # a gap's words, inside its gap
		shapes.append([name, _quad(child.position, child.size, child.rotation)])
	for gap: Rect2 in board.gaps:
		shapes.append(["gap at %s" % gap.position, _quad(gap.position, gap.size, 0.0)])
	if not StoryData.EVIDENCE.has(&"arlan_account"):
		shapes.append(["the spot for Arlan's account", _quad(Vector2(746, 36), Vector2(300, 170), 0.0)])
	var problems := []
	for i in shapes.size():
		for j in range(i + 1, shapes.size()):
			if not Geometry2D.intersect_polygons(shapes[i][1], shapes[j][1]).is_empty():
				problems.append("%s / %s" % [shapes[i][0], shapes[j][0]])
		for point: Vector2 in shapes[i][1]:
			if not Rect2(Vector2.ZERO, journal.BODY_SIZE).has_point(point):
				problems.append("%s off the board" % shapes[i][0])
				break
	_expect(shapes.size() >= 13 and problems.is_empty(), "nothing on the case board overlaps (%d things; %s)" % [shapes.size(), problems])
	journal.close()
	await _frames(2)


## By the Old Baths fire both memories are on offer; the second starts the stair as it was.
func _from_the_fire() -> Node3D:
	var hub: Node3D = current_scene
	hub.talk(&"remember")
	var window: UiScreen = await _dialogue(hub)
	if window == null:
		_expect(false, "the fire opens a conversation")
		return null
	for i in 40:
		if not window._choices.is_empty():
			break
		window.advance()
		await _frames(2)
	var offered: Array = window._choices.map(func(response: RefCounted) -> String: return response.text)
	_expect(offered == ["Remember the keep stair", "Remember it as it was", "Not tonight"], "the fire offers both memories (%s)" % [offered])
	var brenner: Dictionary = campaign.crew.brenner
	xp_before = brenner.xp + _xp_in_levels(brenner.level)
	window.advance(maxi(offered.find("Remember it as it was"), 0))
	await _scene("KeepStairHonest")
	if current_scene == null or current_scene.name != "KeepStairHonest":
		_expect(false, "choosing it starts the stair as it was")
		return null
	return current_scene


## The cold look and the set; the gallery to the treasury; three strongboxes; the scouts; a fall.
func _treasury(scene: Node3D) -> Node3D:
	var rooms: Dictionary = scene.Room
	var wash: ShaderMaterial = scene.overlay._wash.material
	_expect(scene.sections.size() == 4, "four rooms: the stair hall, the gallery, the treasury and the side passage")
	_expect(scene.overlay.look == "cold" and float(wash.get_shader_parameter("warmth")) == 0.0 and float(wash.get_shader_parameter("saturation")) < 0.5,
		"the cold look: no warmth, washed out")
	_expect(scene.arlan.visible and scene._party.size() == 3 and scene._party.all(func(model: Node3D) -> bool: return model.visible),
		"the lad at the foot of the stair, the duke's party at the top")
	_expect(scene.aftermath.all(func(node: Node3D) -> bool: return not node.visible), "the stair as he'll find it is out of sight")
	_expect(is_equal_approx(scene.player.damage_taken_mult, campaign.crew_bonus("brenner").damage_taken_mult), "the blows land as hard as they did")
	_expect(_tracker(scene) == "Fetch the others", "the tracker says what he told the lad (%s)" % _tracker(scene))
	_expect(scene.gate(rooms.FOOT, rooms.PASSAGE).is_closed() and scene.gate(rooms.TREASURY, rooms.PASSAGE).is_closed()
		and not scene.gate(rooms.FOOT, rooms.GALLERY).is_closed() and not scene.gate(rooms.GALLERY, rooms.TREASURY).is_closed(),
		"the gallery is the only way on")

	await _put(scene, scene.room(rooms.GALLERY).global_position)
	await _put(scene, scene.room(rooms.TREASURY).global_position + Vector3(2.0, 0.0, 2.0))
	await _wait(func() -> bool: return scene.phase == scene.Phase.TREASURY, 300)
	_expect(scene.phase == scene.Phase.TREASURY and _tracker(scene) == "Fill your coat 0 of 3", "in the treasury: fill your coat (%s)" % _tracker(scene))
	_expect(scene.boxes.size() == 3, "three strongboxes")
	for i in scene.boxes.size():
		var box: Node3D = scene.boxes[i]
		_expect(box.can_interact() and box.prompt == "Fill your coat", "strongbox %d can be emptied" % (i + 1))
		box.interact(scene.player)
		await _frames(2)
		if i < 2:
			_expect(_tracker(scene) == "Fill your coat %d of 3" % (i + 1), "the tracker counts the boxes (%s)" % _tracker(scene))
		_expect(scene.coat == [40, 95, 165][i] and scene.overlay.tally_text() == "In his coat: %d crowns" % scene.coat,
			"the tally adds up (%s)" % scene.overlay.tally_text())
	_expect(not scene.boxes.any(func(box: Node3D) -> bool: return box.can_interact()), "the strongboxes are empty")

	await _wait(func() -> bool: return scene._alive > 0, 3000)
	_expect(scene.phase == scene.Phase.SCOUTS and scene._alive == 3 and campaign.flags.get(CHECKPOINT, "") == "scouts",
		"after the third, three Varn scouts come in by the gallery (%d)" % scene._alive)
	_expect(scene.gate(rooms.GALLERY, rooms.TREASURY).is_closed() and scene.gate(rooms.TREASURY, rooms.PASSAGE).is_closed(), "the treasury is shut while they're in it")
	_expect(not scene.arlan.visible and scene.aftermath.all(func(node: Node3D) -> bool: return node.visible), "meanwhile, at the stair: what he'll find there")

	var old_id := scene.get_instance_id()
	scene.player.take_damage(99999.0, scene.player.global_position + Vector3.FORWARD)
	await _wait(func() -> bool: return current_scene != null and current_scene.get_instance_id() != old_id and current_scene.is_node_ready(), 3000)
	scene = current_scene
	if scene == null or scene.name != "KeepStairHonest":
		_expect(false, "falling tells it again")
		return null
	_expect(scene.phase == scene.Phase.SCOUTS and scene.opened == 3 and not scene.boxes.any(func(box: Node3D) -> bool: return box.can_interact()),
		"falling tells it again from the scouts, the coat already full")
	await _wait(func() -> bool: return scene._alive > 0, 3000)
	_expect(scene._alive == 3 and scene.overlay.tally_text() == "In his coat: 165 crowns", "the scouts come in again (%d)" % scene._alive)
	return scene


## The scouts down: the side passage, not the gallery; back past the stair, then away.
func _way_out(scene: Node3D) -> void:
	var rooms: Dictionary = scene.Room
	_clear(scene)
	await _wait(func() -> bool: return scene.phase == scene.Phase.ESCAPE, 600)
	_expect(not scene.gate(rooms.TREASURY, rooms.PASSAGE).is_closed() and not scene.gate(rooms.FOOT, rooms.PASSAGE).is_closed()
		and scene.gate(rooms.GALLERY, rooms.TREASURY).is_closed(), "the side passage opens; the gallery stays shut")
	_expect(not scene.exit.active and _tracker(scene) == "By the side passage, back past the stair", "the way out is back past the stair (%s)" % _tracker(scene))
	await _put(scene, scene.room(rooms.PASSAGE).global_position)
	await _put(scene, scene.room(rooms.FOOT).global_position + Vector3(0.0, 0.0, 7.0))
	_expect(scene.phase == scene.Phase.ESCAPE, "not until he's near the stair")
	await _put(scene, scene.room(rooms.FOOT).global_position + Vector3(-2.0, 0.0, 0.0))
	await _wait(func() -> bool: return scene.phase == scene.Phase.PAST_STAIR, 300)
	_expect(scene.exit.active and _tracker(scene) == "Slip away through the cellars", "past the stair, the cellar grate opens (%s)" % _tracker(scene))

	scene.exit.interact(scene.player)
	var card: UiScreen = await _card(scene)
	_expect(card != null and _says(card, "That's how it was."), "the memory ends on its closing card")
	var brenner: Dictionary = campaign.crew.brenner
	_expect(brenner.flashbacks == 2 and brenner.xp + _xp_in_levels(brenner.level) == xp_before + 150,
		"the first telling gives 150 experience and a skill point")
	_expect(card != null and _says(card, "a skill point"), "the card says what it earned")
	_expect(story.flashback_done(HONEST) and not campaign.flags.has(CHECKPOINT), "the memory is recorded as told")
	if card:
		card.leave()
	await _scene("OldBaths")
	_expect(current_scene != null and current_scene.name == "OldBaths", "the card leads back to the Old Baths")


## Told again from the fire and left from the pause screen in the scouts: nothing gained, nothing
## lost, nothing left behind.
func _again_and_leave() -> void:
	if current_scene == null or not current_scene.has_method("remember"):
		return
	current_scene.remember(HONEST)
	await _scene("KeepStairHonest")
	var scene: Node3D = current_scene
	var rooms: Dictionary = scene.Room
	_expect(scene.phase == scene.Phase.STAIR and scene.overlay.tally_text() == "", "told again, it starts at the foot of the stair")
	await _put(scene, scene.room(rooms.TREASURY).global_position + Vector3(2.0, 0.0, 2.0))
	for box: Node3D in scene.boxes:
		box.interact(scene.player)
	await _wait(func() -> bool: return scene._alive > 0, 3000)
	var pause: UiScreen = load("res://scripts/ui/pause_screen.gd").new()
	scene.add_child(pause)
	pause.open()
	await _frames(2)
	_expect(_says(pause, "Leave the memory"), "the pause screen offers to leave the memory")
	pause._try_abandon()
	await _scene("OldBaths")
	_expect(current_scene != null and current_scene.name == "OldBaths", "leaving the memory goes straight back")
	_expect(campaign.crew.brenner.flashbacks == 2 and not campaign.flags.has(CHECKPOINT), "leaving gives nothing and leaves nothing behind")
	var again: Dictionary = campaign.finish_flashback(HONEST)
	_expect(not again.first and again.xp == 0 and campaign.crew.brenner.flashbacks == 2, "telling it again gives nothing more")


## Some weeks the bread line talks about a guardsman taken alive.
func _gazette() -> void:
	var gazette: GDScript = load("res://scripts/ui/gazette.gd")
	var heard := false
	for week in range(1, 9):
		var issue: Dictionary = gazette.compose(week, 0, "", 0, "", [], true)
		_expect(issue.rumours.size() == 3, "every Gazette has three rumours")
		heard = heard or RUMOUR in issue.rumours
	_expect(heard, "the Gazette carries the rumour of a guardsman taken alive")


# --- Helpers ------------------------------------------------------------------------

func _close_ups(node: Node, item: StringName) -> Array:
	return node.get_children().filter(func(child: Node) -> bool: return child is UiScreen and child.get("item") == item and not child.is_queued_for_deletion())


func _says(node: Node, words: String) -> bool:
	return node.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return words in label.text)


## The memory's tracker as one line: its step and count.
func _tracker(scene: Node3D) -> String:
	return ("%s %s" % [scene.overlay._tracker_step.text, scene.overlay._tracker_count.text]).strip_edges()


func _quad(at: Vector2, size: Vector2, rotation: float) -> PackedVector2Array:
	var t := Transform2D(rotation, at)
	return PackedVector2Array([t * Vector2.ZERO, t * Vector2(size.x, 0), t * size, t * Vector2(0, size.y)])


## Puts Brenner somewhere in the memory and lets the physics catch up.
func _put(scene: Node3D, at: Vector3) -> void:
	scene.player.global_position = at + Vector3(0, 0.1, 0)
	scene.player.velocity = Vector3.ZERO
	scene.player.reset_physics_interpolation()
	for i in 6:
		await physics_frame


func _clear(scene: Node3D) -> void:
	for enemy: Node in scene.get_node("Enemies").get_children():
		if enemy.has_method("is_alive") and enemy.is_alive():
			enemy.take_damage(99999.0, enemy.global_position + Vector3.FORWARD)


## Experience it took to reach `level`, so totals compare across level-ups.
func _xp_in_levels(level: int) -> int:
	var total := 0
	for l in range(1, level):
		total += campaign.xp_needed(l)
	return total


func _card(scene: Node3D) -> UiScreen:
	for i in 3000:
		await process_frame
		if not is_instance_valid(scene):
			return null
		for child in scene.get_children():
			if child is UiScreen and child.has_method("leave"):
				return child
	return null


## The dialogue window that `scene` opens next, or null after a while.
func _dialogue(scene: Node) -> UiScreen:
	for i in 400:
		await physics_frame
		for child in scene.get_children():
			if child is UiScreen and child.has_method("advance") and not child.is_queued_for_deletion():
				await _frames(2)
				return child
	return null


func _scene(name: String) -> void:
	await _wait(func() -> bool: return current_scene != null and current_scene.name == name and current_scene.is_node_ready(), 3000)
	await _frames(3)


func _wait(condition: Callable, frames: int) -> void:
	for i in frames:
		if condition.call():
			return
		await process_frame


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
