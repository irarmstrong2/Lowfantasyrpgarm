extends SceneTree
## Headless walk through the first flashback, the keep stair, with the clock sped up: it opens
## from the Old Baths once Strand's roster is pinned, builds its two rooms and the duke's party,
## tells three waves, retells a wave Brenner falls in, ends on the closing card with 150
## experience and a skill point, and goes back to the Old Baths. Told again, it gives nothing
## more; "Leave the memory" goes back with nothing lost. Then Nell's first talk at the Old Baths.
## Run: godot --headless --path . -s res://tests/flashback_test.gd

const SPEED := 8.0

var failures: Array[String] = []
var story: Node
var campaign: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	campaign = root.get_node("Campaign")
	story = root.get_node("Story")
	campaign.save_path = "user://test_flashback_save.json"
	campaign.new_campaign()
	story.start_after_prologue()
	story.talked_to("pell")
	Engine.time_scale = SPEED

	# The Old Baths: no fire to sit by until the roster is pinned.
	change_scene_to_file("res://scenes/old_baths.tscn")
	await _scene("OldBaths")
	var hub: Node3D = current_scene
	_expect(not hub.stations[&"remember"].visible, "nothing to remember before Strand's roster")
	story.add_evidence("brenner_account")
	root.get_node("Items").take_keepsake(&"duty_roster")
	await _frames(2)
	_expect(hub.stations[&"remember"].visible, "Strand's roster puts \"Sit and remember\" by the fire")
	var xp_before: int = campaign.crew.brenner.xp + _xp_in_levels(campaign.crew.brenner.level)
	hub.remember(&"keep_stair")
	await _scene("KeepStair")
	var scene: Node3D = current_scene
	_expect(scene.sections.size() == 2, "the keep stair builds its two rooms (%d)" % scene.sections.size())
	_expect(scene._party.size() == 3, "the duke's party waits at the foot of the stair")
	_expect(is_equal_approx(scene.player.damage_taken_mult, scene.TELLING), "blows land softer in the telling (%.2f)" % scene.player.damage_taken_mult)
	_expect(scene.hud.context == "memory", "the HUD keeps only the vitals")

	# Three waves, each told as it comes.
	for index in 2:
		await _wave_starts(scene, index)
		_expect(campaign.flags.get("flashback_wave", -1) == index, "wave %d is the place to retell from" % (index + 1))
		_clear(scene)
	await _wave_starts(scene, 2)

	# Falling mid-wave tells that wave again.
	var old_id := scene.get_instance_id()
	scene.player.take_damage(99999.0, scene.player.global_position + Vector3.FORWARD)
	await _wait(func() -> bool: return current_scene != null and current_scene.get_instance_id() != old_id and current_scene.is_node_ready(), 2000)
	scene = current_scene
	_expect(scene != null and scene.name == "KeepStair" and scene.wave == 2, "falling retells the wave he fell in")
	await _wave_starts(scene, 2)
	_expect(not scene._party[0].visible, "by the third wave the duke's party is gone")
	_clear(scene)

	# The last stand, then the card.
	await _wait(func() -> bool: return scene.ending, 2000)
	var card: UiScreen = await _card(scene)
	_expect(card != null, "the memory ends on its closing card")
	var brenner: Dictionary = campaign.crew.brenner
	_expect(brenner.flashbacks == 1 and brenner.xp + _xp_in_levels(brenner.level) == xp_before + 150, "the first telling gives 150 experience and a skill point")
	_expect(story.flashback_done(&"keep_stair") and not campaign.flags.has("flashback_wave"), "the memory is recorded as told")
	if card:
		card.leave()
	await _scene("OldBaths")
	_expect(current_scene != null and current_scene.name == "OldBaths", "the card leads back to the Old Baths")

	# Told again from the fire, then left from the pause screen: nothing gained, nothing lost.
	current_scene.remember(&"keep_stair")
	await _scene("KeepStair")
	scene = current_scene
	var pause: UiScreen = load("res://scripts/ui/pause_screen.gd").new()
	scene.add_child(pause)
	pause.open()
	await _frames(2)
	var labels: Array = pause.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	_expect("Leave the memory" in labels, "the pause screen offers to leave the memory (%s)" % [labels])
	pause._try_abandon()
	await _scene("OldBaths")
	_expect(current_scene != null and current_scene.name == "OldBaths", "leaving the memory goes straight back")
	_expect(campaign.crew.brenner.flashbacks == 1, "leaving or retelling gives nothing more")

	# Nell, once the prisoners are out: her first talk pins her account and hands over the key.
	story.start_quest(&"pens")
	story.set_flag("pens_freed")
	change_scene_to_file("res://scenes/old_baths.tscn")
	await _scene("OldBaths")
	hub = current_scene
	_expect(hub.stations.has(&"nell"), "Nell is at the Old Baths once the pens are open")
	hub.talk(&"nell")
	await _talk_through(await _dialogue(hub), "Nell's first talk", 1)
	_expect(story.is_done(&"pens") and story.has_evidence(&"nell_account"), "Nell's talk finishes the pens and pins her account")
	_expect(&"pens_key" in root.get_node("Items").keepsakes, "Nell hands over the turnkey's key")
	_expect(story.notes.get(&"nell", []).any(func(note: Dictionary) -> bool: return note.remembered), "Nell remembers your promise about Tam")

	# The watch log puts her at the postern: her memory, as she tells it, played as Nell.
	_expect(not story.flashback_ready(&"postern"), "no postern memory on her account alone")
	story.add_evidence("postern")
	_expect(story.flashback_ready(&"postern") and campaign.crew.has("nell"), "the watch log opens Nell's memory of the postern")
	var nell_xp: int = campaign.crew.nell.xp + _xp_in_levels(campaign.crew.nell.level)
	hub.remember(&"postern")
	await _scene("Postern")
	scene = current_scene
	_expect(scene.sections.size() == 2 and scene.player.crew_id == "nell", "the postern builds its two rooms, and you're Nell")
	for index in 2:
		await _wave_starts(scene, index)
		_clear(scene)
	await _wait(func() -> bool: return scene.door.visible, 2000)
	_expect(scene.door.can_interact(), "with the scouts dealt with, the postern opens")
	scene.door.interact(scene.player)
	card = await _card(scene)
	_expect(card != null and story.flashback_done(&"postern"), "going through ends on her closing card")
	_expect(campaign.crew.nell.xp + _xp_in_levels(campaign.crew.nell.level) == nell_xp + 150, "her first telling gives her 150 experience")
	if card:
		card.leave()
	await _scene("OldBaths")

	# The scouts' orders: shown to Nell at the Old Baths, the postern as it was, in the cold look.
	_expect(not story.flashback_ready(&"postern_honest"), "no honest postern before the scouts' orders")
	story.add_evidence("postern_orders")
	_expect(story.flashback_ready(&"postern_honest"), "the scouts' orders open the postern as it was")
	hub = current_scene
	hub.talk(&"nell")
	await _talk_through(await _dialogue(hub), "Nell is shown the orders and tells it")
	await _scene("PosternHonest")
	scene = current_scene
	_expect(scene.honest and scene.overlay.look == "cold" and scene.player.damage_taken_mult >= 0.99,
		"the postern as it was: cold, and the blows land as hard as they did")
	await _wait(func() -> bool: return scene.bar.can_interact(), 2000)
	_expect(scene.bar.can_interact() and not scene.door.visible, "she lifts the bar herself before anyone comes through")
	scene.bar.interact(scene.player)
	for index in 2:
		await _wait(func() -> bool: return scene.wave == index and scene._alive > 0, 3000)
		_expect(scene._alive == scene.HONEST_WAVES[index].enemies.size(), "the ones she let in, wave %d (%d)" % [index + 1, scene._alive])
		_clear(scene)
	await _wait(func() -> bool: return scene.door.visible, 2000)
	_expect(scene.door.can_interact() and scene.door.prompt == "Go down to the quay", "then down to the quay to wait for Tam")
	nell_xp = campaign.crew.nell.xp + _xp_in_levels(campaign.crew.nell.level)
	scene.door.interact(scene.player)
	card = await _card(scene)
	_expect(card != null and story.flashback_done(&"postern_honest") and not campaign.flags.has("flashback_bar"), "it ends on her cold card")
	_expect(campaign.crew.nell.xp + _xp_in_levels(campaign.crew.nell.level) == nell_xp + 150, "the honest telling gives her 150 experience")
	_expect(story.what_we_know() == StoryData.FLASHBACKS.postern_honest.know, "the case board's what-we-know line moves on to the postern as it was")
	if card:
		card.leave()
	await _scene("OldBaths")

	# Oddo, once Nell's postern is out: he ran from the wall, and saw the signal fire.
	campaign.add_crew("oddo")
	campaign.flags["oddo_freed"] = true
	change_scene_to_file("res://scenes/old_baths.tscn")
	await _scene("OldBaths")
	hub = current_scene
	_expect(not story.has_evidence(&"signal_fire"), "no signal fire card before Oddo's asked")
	hub.talk(&"oddo")
	await _talk_through(await _dialogue(hub), "Oddo tells you about the wall")
	_expect(story.has_evidence(&"signal_fire"), "his account pins the signal fire card")
	await _scene("SignalFire")
	scene = current_scene
	_expect(scene.player.crew_id == "oddo" and scene.overlay.look == "cold", "the sea wall, as it was, played as Oddo")
	var oddo_xp: int = campaign.crew.oddo.xp + _xp_in_levels(campaign.crew.oddo.level)
	for index in 2:
		await _wait(func() -> bool: return scene.wave == index and scene._alive > 0, 3000)
		_expect(scene._alive == scene.WAVES[index].enemies.size(), "scouts on the wall-walk, wave %d" % [index + 1])
		_clear(scene)
	await _wait(func() -> bool: return scene.door.visible, 2000)
	_expect(scene.fire.light_energy > 0.0 and scene.door.can_interact(), "the signal fire burns, and he can run")
	scene.door.interact(scene.player)
	card = await _card(scene)
	_expect(card != null and story.flashback_done(&"signal_fire"), "it ends on his card")
	_expect(campaign.crew.oddo.xp + _xp_in_levels(campaign.crew.oddo.level) == oddo_xp + 150, "his telling gives him 150 experience")
	if card:
		card.leave()
	await _scene("OldBaths")

	# Ravel and the poppy ledger: the corpse cart, a sneak past the lookouts.
	campaign.add_crew("ravel")
	campaign.flags["ravel_file"] = true
	story.add_evidence("poppy_ledger")
	change_scene_to_file("res://scenes/old_baths.tscn")
	await _scene("OldBaths")
	hub = current_scene
	hub.talk(&"ravel")
	await _talk_through(await _dialogue(hub), "Ravel is shown the poppy ledger")
	await _scene("CorpseCart")
	scene = current_scene
	_expect(scene.player.crew_id == "ravel" and scene.lookouts.size() == 3 and scene.overlay.look == "cold", "the corpse cart: Ravel, three lookouts, the cold look")
	var lookout: Node3D = scene.lookouts[1]
	scene.player.global_position = lookout.global_position - lookout.body.global_basis.z * 3.0
	scene.player.reset_physics_interpolation()
	await _wait(func() -> bool: return scene.seen, 600)
	_expect(scene.seen and lookout.bt_player.active, "standing in a lookout's sight, he calls out and they come")
	scene.door.interact(scene.player)
	card = await _card(scene)
	_expect(card != null and story.flashback_done(&"corpse_cart"), "out through the postern ends on his card")
	if card:
		card.leave()
	await _scene("OldBaths")

	Engine.time_scale = 1.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty():
		print("FLASHBACK TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


## Experience it took to reach `level`, so totals compare across level-ups.
func _xp_in_levels(level: int) -> int:
	var total := 0
	for l in range(1, level):
		total += campaign.xp_needed(l)
	return total


## Waits until wave `index` has its enemies on the field.
func _wave_starts(scene: Node3D, index: int) -> void:
	await _wait(func() -> bool: return scene.wave == index and scene._alive > 0, 3000)
	_expect(scene.wave == index and scene._alive == scene.WAVES[index].enemies.size(), "wave %d comes up the stair (%d)" % [index + 1, scene._alive])


func _clear(scene: Node3D) -> void:
	for enemy: Node in scene.get_node("Enemies").get_children():
		if enemy.has_method("is_alive") and enemy.is_alive():
			enemy.take_damage(99999.0, enemy.global_position + Vector3.FORWARD)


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


func _scene(name: String) -> void:
	await _wait(func() -> bool: return current_scene != null and current_scene.name == name and current_scene.is_node_ready(), 2000)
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
