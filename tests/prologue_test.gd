extends SceneTree
## Headless walk through "Thursday", the prologue, by teleport: the rooms build, the guard
## talks and the cell door gives, each room's tip shows once, the archive's far door waits
## for the case file, dying restarts the room you were in, and the yard gate leads to the
## Old Baths, where Pell's first conversation hands over the next quests.
## Run: godot --headless --path . -s res://tests/prologue_test.gd

var failures: Array[String] = []
var story: Node
var campaign: Node
var tips: Array[StringName] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	campaign = root.get_node("Campaign")
	story = root.get_node("Story")
	campaign.save_path = "user://test_prologue_save.json"
	campaign.new_campaign()
	story.tip_shown.connect(func(id: StringName) -> void: tips.append(id))

	change_scene_to_file("res://scenes/prologue/prologue.tscn")
	await _frames(3)
	var scene: Node3D = current_scene
	_expect(scene != null and scene.name == "Prologue", "the prologue scene loads")
	_expect(scene.sections.size() == 5, "the breakout builds five rooms (%d)" % scene.sections.size())
	_expect(story.is_step(&"thursday", 0), "Thursday starts at the cell")
	var door: Node3D = scene._gate_between(0, 1)
	_expect(door != null and door.is_closed(), "the cell door starts shut")
	var player: CharacterBody3D = scene.player
	_expect(player.global_position.distance_to(scene._start) < 1.0, "Brenner starts in his cell")
	_expect(is_equal_approx(player.damage_taken_mult, scene.GRACE), "blows land softer in the breakout")

	# The guard's taunt, then the riot: the door gives.
	await _talk_through(await _dialogue(scene), "the guard talks at the cell door")
	await _frames(2)
	_expect(not player.has_shield and String(player.combo[0].animation).begins_with("Unarmed"), "Brenner starts with nothing but his shackle's chain")
	_expect(door.is_closed() and scene.bar.can_interact(), "after the riot, the cell door's bar can be worked loose")
	scene.bar.interact(player)
	await _frames(2)
	_expect(not door.is_closed(), "working the bar loose opens the cell door")
	_expect(&"move" in tips, "the moving tip shows in the cell")

	# The guardroom: one footman.
	await _enter(scene, 1)
	_expect(story.is_step(&"thursday", 1), "leaving the cell ticks the first step")
	_expect(&"attack" in tips, "the striking tip shows in the guardroom")
	_expect(scene.sections[1].enemies.size() == 1, "one footman waits in the guardroom")
	await _clear(scene, 1)
	var armed_door: Node3D = scene._gate_between(1, 2)
	_expect(armed_door.is_closed() and scene.sword.can_interact() and scene.plank.can_interact(), "the gaoler's sword and the door plank wait; the archive door is shut till he has both")
	scene.sword.interact(player)
	await _talk_through(await _dialogue(scene), "Brenner takes the gaoler's sword")
	_expect(player.combo[0].animation == "1H_Melee_Attack_Slice_Diagonal" and not player.has_shield, "the sword is in his hand; no shield yet")
	scene.plank.interact(player)
	await _talk_through(await _dialogue(scene), "Brenner tears a plank off the cell door")
	await _frames(2)
	_expect(player.has_shield and not armed_door.is_closed(), "sword and plank: the archive door opens")

	# The archive: a crossbowman, then the case file, which holds the far door.
	await _enter(scene, 2)
	_expect(&"lock_on" in tips, "the lock-on tip shows in the archive")
	_expect(not scene.case_file.can_interact(), "the case file can't be taken mid-fight")
	await _clear(scene, 2)
	var far: Node3D = scene._gate_between(2, 3)
	_expect(far.is_closed(), "the archive's far door waits for the file")
	_expect(scene.case_file.can_interact(), "the case file can be taken once the archive is clear")
	scene.case_file.interact(player)
	await _frames(3)
	var close_up: Array = scene.get_children().filter(func(n: Node) -> bool: return n is UiScreen and n.get("item") == &"case_file")
	_expect(close_up.size() == 1 and paused, "taking the file opens its close-up")
	_expect(&"case_file" in root.get_node("Items").keepsakes and &"signet_ring" in root.get_node("Items").keepsakes, "the file and the duke's ring are kept")
	for view in close_up:
		view.close()
	await _talk_through(await _dialogue(scene), "Brenner reads his own file")
	await _frames(2)
	_expect(story.has_evidence(&"case_file") and story.evidence.size() == 1 and "The stair was unguarded." in StoryData.EVIDENCE.case_file.text,
		"the file pins one card to the case board, the Commission's note on the stair in it (%s)" % [story.evidence])
	_expect(story.is_step(&"thursday", 2), "taking the file ticks the second step")
	_expect(not far.is_closed(), "the far door opens once the file is taken")

	# Dying restarts the room you were in, with what's done kept.
	var old_id := scene.get_instance_id()
	player.take_damage(99999.0, player.global_position + Vector3.FORWARD)
	await _wait(func() -> bool: return current_scene != null and current_scene.get_instance_id() != old_id and current_scene.is_node_ready(), 600)
	await _frames(3)
	scene = current_scene
	player = scene.player
	_expect(scene.name == "Prologue", "dying reloads the breakout")
	_expect(player.global_position.distance_to(scene.sections[2].global_position) < 12.0, "dying in the archive restarts in the archive")
	_expect(scene.sections[1].state == scene.sections[1].State.CLEARED, "rooms behind you stay cleared")
	_expect(not scene.case_file.can_interact() and not scene._gate_between(2, 3).is_closed(), "the file stays taken and the far door open")
	await _frames(2)
	_expect(scene.player.has_shield, "he keeps his sword and plank after dying")
	await _frames(70)
	_expect(not story.is_step(&"thursday", 0), "no second guard talk after a checkpoint (%s)" % [story.quests.get(&"thursday", {})])
	_expect(not UiScreen.any_open(), "no dialogue opens after a checkpoint")

	# The yard: a free fight, then the gate.
	await _enter(scene, 3)
	_expect(&"sprint" in tips and &"block" in tips, "the sprint and shield tips show in the yard")
	_expect(scene.sections[3].enemies.size() == 3, "three wait in the yard")
	_expect(not scene.exit.can_interact(), "the yard gate is shut while they live")
	await _clear(scene, 3)
	_expect(scene.exit.can_interact(), "the yard gate opens once the yard is clear")
	scene.exit.interact(player)
	await _talk_through(await _dialogue(scene), "Brenner looks out at the alleys")
	await _wait(func() -> bool: return current_scene != null and current_scene.name == "OldBaths", 600)
	_expect(story.is_done(&"thursday") and story.is_active(&"roof"), "getting out finishes Thursday and starts A Roof Over Us")
	_expect(campaign.flags.has("prologue_done") and not campaign.flags.has("prologue_checkpoint"), "the breakout is recorded as done")
	_expect(campaign.has_save(), "the campaign saves on reaching the Old Baths")

	# The Old Baths: Pell comes over to talk.
	await _frames(3)
	var hub: Node3D = current_scene
	var pell := await _dialogue(hub)
	_expect(pell != null and pell._speaker == "Pell", "Pell greets you on arrival")
	await _talk_through(pell, "Pell's welcome", 2)
	_expect(story.is_done(&"roof") and story.is_step(&"bread_and_stores", 1), "Pell's welcome hands over Bread and Stores (%s)" % [story.quests])
	_expect(story.has_evidence(&"brenner_account"), "Brenner's account goes on the board")
	var notes: Array = story.notes.get(&"pell", [])
	_expect(notes.any(func(note: Dictionary) -> bool: return note.remembered), "Pell remembers what you told her")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty():
		print("PROLOGUE TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


## Teleports Brenner into room `index` and waits for its trigger.
func _enter(scene: Node3D, index: int) -> void:
	var player: CharacterBody3D = scene.player
	player.global_position = scene.sections[index].global_position + Vector3(0.6, 0.1, 2.0)
	player.reset_physics_interpolation()
	await _wait(func() -> bool: return scene.sections[index].state != scene.sections[index].State.DORMANT, 60)
	await _frames(2)


## Fells everything in room `index`.
func _clear(scene: Node3D, index: int) -> void:
	for enemy: Node3D in scene.sections[index].enemies:
		if enemy.is_alive():
			enemy.take_damage(99999.0, enemy.global_position + Vector3.FORWARD)
	await _wait(func() -> bool: return scene.sections[index].state == scene.sections[index].State.CLEARED, 300)
	await _frames(2)
	_expect(scene.sections[index].state == scene.sections[index].State.CLEARED, "room %d clears" % index)


## The dialogue window that `scene` opens next, or null after a few seconds.
func _dialogue(scene: Node) -> UiScreen:
	var found: UiScreen = null
	for i in 400:
		await physics_frame
		for child in scene.get_children():
			if child is UiScreen and child.has_method("advance") and not child.is_queued_for_deletion():
				found = child
		if found:
			await _frames(2)
			return found
	return null


## Presses on through a conversation, taking choice `choice` wherever there is one.
func _talk_through(window: UiScreen, what: String, choice := 0) -> void:
	_expect(window != null, what)
	if window == null:
		return
	var done := [false]
	window.finished.connect(func() -> void: done[0] = true)
	for i in 300:
		if done[0]:
			break
		window.advance(choice)
		await _frames(2)
	_expect(done[0], what + " (runs to its end)")
	await _frames(2)


func _wait(condition: Callable, frames: int) -> void:
	for i in frames:
		if condition.call():
			return
		await physics_frame


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
