extends SceneTree
## Headless checks for the save slots (cycle 4 frame 9): slot paths; the old save.json moving
## into slot 1 with its .bak; saving into a slot; summaries read without loading; Continue taking
## the latest save; play time counted, saved and shown; and the title's Load and New campaign
## panels, including asking before a used slot is replaced. Everything lives in user://test_slots
## and is removed afterwards. The real saves are never touched, and the test checks that.
## Run: godot --headless --path . -s res://tests/slots_test.gd

const DIR := "user://test_slots"
const TITLE := "res://scenes/title.tscn"
const TITLE_SCRIPT := "res://scripts/ui/title.gd"

var failures: Array[String] = []
var campaign: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	campaign = root.get_node("Campaign")
	var real_saves := _real_saves()
	_clean()
	DirAccess.make_dir_recursive_absolute(DIR)
	campaign.saves_dir = DIR
	campaign.legacy_save_path = DIR.path_join("save.json")

	_paths()
	_migration()
	_summaries()
	_saving_and_latest()
	await _play_time()
	await _title_load()
	await _title_new()
	# A script error would cut the checks short without failing one, so they report reaching the end.
	var finished = await _title_first_run()
	_expect(finished == true, "the title checks ran to the end")

	_clean()
	_expect(_real_saves() == real_saves, "the real saves were never touched")
	if failures.is_empty():
		print("SLOTS TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _paths() -> void:
	var fresh: Node = load("res://scripts/autoload/campaign.gd").new()
	_expect(fresh.saves_dir == "user://saves" and fresh.slot_path(1) == "user://saves/slot_1.json"
		and fresh.slot_path(3) == "user://saves/slot_3.json" and fresh.legacy_save_path == "user://save.json",
		"the game's slots are user://saves/slot_1.json to slot_3.json, and the old save user://save.json")
	fresh.free()
	_expect(campaign.slot == 0 and campaign.save_path == "", "a cold start has no slot in play (slot %d)" % campaign.slot)
	campaign.save_game()
	_expect(DirAccess.get_files_at(DIR).is_empty(), "so the blank campaign saves nowhere")
	_expect(not campaign.has_save() and campaign.latest_slot() == 0, "no saves, nothing to continue")
	campaign.slot = 2
	_expect(campaign.save_path == DIR.path_join("slot_2.json"), "save_path follows the slot in play (%s)" % campaign.save_path)
	campaign.slot = 7
	_expect(campaign.slot == 3, "the slot stays within 1 to 3")
	campaign.slot = 0


func _migration() -> void:
	var legacy: String = campaign.legacy_save_path
	var old_save := _old_save(9, 212, [&"quays", &"saltmarket", &"tanners_row"], &"sergeant")
	_write(legacy, old_save)
	_expect(campaign.migrate_legacy_save() == 1, "the old save.json moves into slot 1")
	_expect(_read(campaign.slot_path(1)) == old_save, "slot 1 holds the old save byte for byte")
	_expect(not FileAccess.file_exists(legacy) and _read(legacy + ".bak") == old_save, "and the old file stays as save.json.bak")
	_expect(campaign.migrate_legacy_save() == 0 and _read(legacy + ".bak") == old_save, "once moved, it doesn't move again")

	# An older build wrote save.json again: the next empty slot, and the first backup is kept.
	var older := _old_save(3, 40, [], &"recruit")
	_write(legacy, older)
	_expect(campaign.migrate_legacy_save() == 2 and _read(campaign.slot_path(2)) == older, "a second old save goes to the next empty slot")
	_expect(_read(legacy + ".bak") == old_save and _read(legacy + ".bak2") == older, "without writing over the first backup")
	# With every slot taken, it stays where it is.
	_write(campaign.slot_path(3), older)
	_write(legacy, older)
	_expect(campaign.migrate_legacy_save() == 0 and _read(legacy) == older, "with every slot taken, the old save stays put")
	for path in [campaign.slot_path(2), campaign.slot_path(3), legacy, legacy + ".bak2"]:
		_remove(path)

	_expect(campaign.load_slot(1) and campaign.slot == 1 and campaign.week == 9 and campaign.coin == 212
		and campaign.play_seconds == 0, "the moved save loads from slot 1, with no play time yet (week %d)" % campaign.week)


func _summaries() -> void:
	# The campaign in play is another one entirely; reading the slots mustn't change it.
	campaign.slot = 2
	campaign.new_campaign(&"veteran")
	campaign.week = 5
	campaign.coin = 7
	campaign.play_seconds = 99
	var live := _live()
	var one: Dictionary = campaign.slot_summary(1)
	_expect(one.used and one.readable and one.week == 9 and one.coin == 212 and one.free == 3
		and one.difficulty == &"sergeant" and one.play_seconds == 0 and one.saved_at > 0,
		"slot 1's summary has its week, coin, districts free, difficulty, play time and save time (%s)" % [one])
	var three: Dictionary = campaign.slot_summary(3)
	_expect(not three.used and not three.readable, "an empty slot says so")
	_write(campaign.slot_path(3), "{ not a save")
	var bad: Dictionary = campaign.slot_summary(3)
	_expect(bad.used and not bad.readable, "a damaged save shows as used but unreadable")
	_expect(not campaign.load_slot(3) and campaign.slot == 2, "and won't load")
	_remove(campaign.slot_path(3))
	_expect(_live() == live, "summaries leave the campaign in play alone")


func _saving_and_latest() -> void:
	# saved_at counts whole seconds, so each save that has to be later waits one out.
	OS.delay_msec(1100)
	var slot_one := _read(campaign.slot_path(1))
	campaign.slot = 2
	campaign.new_campaign(&"recruit")
	campaign.week = 2
	campaign.play_seconds = 35 * 60
	campaign.save_game()
	_expect(FileAccess.file_exists(campaign.slot_path(2)) and _read(campaign.slot_path(1)) == slot_one,
		"saving with slot 2 in play writes slot 2 and leaves slot 1 alone")
	var data: Dictionary = JSON.parse_string(_read(campaign.slot_path(2)))
	_expect(int(data.get("slot", 0)) == 2 and int(data.get("play_seconds", -1)) == 2100, "the save records its slot and play time")
	_expect(campaign.latest_slot() == 2 and campaign.has_save(), "Continue takes the latest save: slot 2")

	OS.delay_msec(1100)
	_expect(campaign.load_slot(1), "slot 1 loads")
	campaign.play_seconds = 4 * 3600 + 10 * 60
	campaign.save_game()
	_expect(campaign.latest_slot() == 1, "slot 1, saved since, is now the latest")
	_expect(campaign.load_slot(2) and campaign.slot == 2 and campaign.week == 2 and campaign.difficulty == &"recruit"
		and campaign.play_seconds == 2100, "loading slot 2 brings back its campaign and play time")
	_expect(not campaign.load_slot(3) and campaign.slot == 2, "an empty slot doesn't load")


func _play_time() -> void:
	var title: GDScript = load(TITLE_SCRIPT)
	_expect(title.play_time_text(4 * 3600 + 10 * 60) == "4h 10m" and title.play_time_text(35 * 60 + 59) == "35m"
		and title.play_time_text(0) == "0m" and title.play_time_text(3600) == "1h 0m",
		"play time reads as 4h 10m, 35m (%s, %s)" % [title.play_time_text(15000), title.play_time_text(2159)])
	campaign.slot = 3
	campaign.new_campaign()
	_expect(campaign.play_seconds == 0, "a new campaign starts with no time played")
	campaign.play_seconds = 754
	campaign.save_game()
	campaign.play_seconds = 0
	_expect(campaign.load_slot(3) and campaign.play_seconds == 754 and campaign.slot_summary(3).play_seconds == 754,
		"play time saves and loads with the campaign")
	_remove(campaign.slot_path(3))

	# The clock: not on the title or the opening cards, nor under the pause screen; yes in play,
	# and through dialogue and the other screens that pause play.
	var scene := Node.new()
	scene.name = "Title"
	root.add_child(scene)
	current_scene = scene
	var start: int = campaign.play_seconds
	campaign._tick()
	scene.name = "Intro"
	campaign._tick()
	_expect(campaign.play_seconds == start, "no play time on the title or the opening cards")
	scene.name = "OldBaths"
	campaign._tick()
	_expect(campaign.play_seconds == start + 1, "a second in the Old Baths counts")
	var screen: CanvasLayer = load("res://scripts/ui/ui_screen.gd").new()
	scene.add_child(screen)
	campaign._tick()
	_expect(paused and campaign.play_seconds == start + 2, "time with a screen open (dialogue, the journal) still counts")
	screen.free()
	var pause_screen: CanvasLayer = load("res://scripts/ui/pause_screen.gd").new()
	scene.add_child(pause_screen)
	campaign._tick()
	_expect(paused and campaign.play_seconds == start + 2, "the pause screen stops the clock")
	pause_screen.free()
	_expect(not paused, "closing it lets play go on")
	# The waits above held one frame for two seconds; let that long frame pass before timing.
	await _frames(3)
	var was: int = campaign.play_seconds
	await create_timer(2.3, true, false, true).timeout
	_expect(campaign.play_seconds - was >= 2, "the clock runs by itself (%d s in 2.3 s)" % (campaign.play_seconds - was))
	current_scene = null
	scene.free()


## Frame 9a: six buttons, Continue naming its save, and the Load panel.
func _title_load() -> void:
	var title: Control = load(TITLE).instantiate()
	root.add_child(title)
	await _frames(2)
	var buttons := _menu_words(title)
	_expect(buttons == ["Continue", "Load", "New campaign", "Settings", "Credits", "Quit"], "with saves, the title has six buttons (%s)" % [buttons])
	var note: String = (title._menu_buttons["continue"].get_child(1) as Label).text
	_expect(note == "Week 9, slot 1", "Continue names the save it loads (%s)" % note)

	title._open_load()
	await _frames(2)
	var words := _words(title._slots)
	_expect(title._mode == "load" and title._picked == 1, "Load opens with the latest slot picked")
	_expect("Latest" in words and "Week 9  ·  212 coin  ·  3 of 12 free  ·  Sergeant  ·  4h 10m" in words
		and "Week 2  ·  Recruit  ·  35m" in words and "\nEmpty\n" in words, "Load lists the slots as frame 9a does (%s)" % words)
	_expect(_button_with(title._slots, "Load slot 1") != null, "its button loads slot 1")
	_expect(title.get_viewport().gui_get_focus_owner() == title._cards[0], "the keyboard starts on the latest slot")
	title._cards[1].grab_focus()
	await _frames(1)
	_expect(title._picked == 2 and _button_with(title._slots, "Load slot 2") != null, "moving the focus to slot 2 picks it")
	title._cards[2].grab_focus()
	await _frames(1)
	_expect(title._picked == 2, "an empty slot can't be picked to load")
	title._unhandled_input(_esc())
	await _frames(1)
	_expect(title._mode == "" and title._slots == null, "Esc closes Load")
	_expect(title.get_viewport().gui_get_focus_owner() == title._menu_buttons["load"], "and hands the keyboard back to Load")
	title.queue_free()
	await _frames(2)


## Frame 9b: which slot, asking before a used one is replaced, then How hard?.
func _title_new() -> void:
	var title: Control = load(TITLE).instantiate()
	root.add_child(title)
	await _frames(2)
	var slot_two := _read(campaign.slot_path(2))
	title._new_menu()
	await _frames(2)
	_expect(title._mode == "new" and "Which slot?" in _words(title._slots) and "Empty: starts straight away" in _words(title._slots),
		"New campaign asks which slot")
	_expect(title.get_viewport().gui_get_focus_owner() == title._cards[2], "the keyboard starts on the empty slot")

	title._unhandled_input(_key(KEY_2))
	await _frames(2)
	var words := _words(title._slots)
	_expect(title._replacing == 2 and "This replaces Week 2 in slot 2." in words and "The old save can't be brought back." in words,
		"key 2 picks the used slot, which asks first, naming what it replaces (%s)" % words)
	_expect(not title._in_difficulty and _read(campaign.slot_path(2)) == slot_two, "asking changes nothing yet")
	_expect(title.get_viewport().gui_get_focus_owner() == _button_with(title._slots, "Replace it"), "Enter means Replace it")
	title._unhandled_input(_esc())
	await _frames(2)
	_expect(title._replacing == 0 and title._mode == "new" and not "This replaces" in _words(title._slots), "Esc picks another")

	title._slot_pressed(3)
	await _frames(2)
	_expect(title._in_difficulty and title._target_slot == 3 and title._hardness != null and title._slots == null,
		"an empty slot goes straight to How hard?")
	_expect("This campaign saves in slot 3." in _words(title._menu), "which says where it saves")
	title._unhandled_input(_esc())
	await _frames(2)
	_expect(title._mode == "new" and not title._in_difficulty and title._hardness == null, "Esc on How hard? goes back to Which slot?")

	title._slot_pressed(2)
	await _frames(1)
	_button_with(title._slots, "Replace it").pressed.emit()
	await _frames(2)
	_expect(title._in_difficulty and title._target_slot == 2 and "Starting replaces Week 2 in slot 2." in _words(title._menu),
		"Replace it goes on to How hard?, still saying what goes")
	_expect(_read(campaign.slot_path(2)) == slot_two, "the old save stays until the campaign begins")
	title._difficulty = &"veteran"
	title._start_campaign(true)
	var two: Dictionary = campaign.slot_summary(2)
	_expect(campaign.slot == 2 and two.week == 1 and two.difficulty == &"veteran" and two.play_seconds == 0,
		"beginning puts the new campaign in slot 2 (%s)" % [two])
	_expect(campaign.slot_summary(1).week == 9, "and leaves slot 1 alone")
	title.queue_free()
	await _frames(2)


## No saves at all: four buttons, and New campaign skips the question. Then an old save.json:
## opening the title moves it into slot 1, ready to continue.
func _title_first_run() -> bool:
	for n in range(1, 4):
		_remove(campaign.slot_path(n))
	var title: Control = load(TITLE).instantiate()
	root.add_child(title)
	await _frames(2)
	_expect(_menu_words(title) == ["New campaign", "Settings", "Credits", "Quit"], "with no saves the title keeps its four buttons (%s)" % [_menu_words(title)])
	title._new_menu()
	await _frames(1)
	_expect(title._in_difficulty and title._target_slot == 1 and title._slots == null, "and with every slot empty, New campaign skips the question")
	title.queue_free()
	await _frames(2)

	_write(campaign.legacy_save_path, _old_save(9, 212, [&"quays"], &"sergeant"))
	title = load(TITLE).instantiate()
	root.add_child(title)
	await _frames(2)
	_expect(campaign.slot_summary(1).week == 9 and FileAccess.file_exists(campaign.legacy_save_path + ".bak")
		and not FileAccess.file_exists(campaign.legacy_save_path), "opening the title moves an old save.json into slot 1")
	_expect(_menu_words(title).slice(0, 2) == ["Continue", "Load"], "ready to continue")
	title.queue_free()
	await _frames(2)
	return true


# --- Helpers -------------------------------------------------------------------------

## A save as the build before slots wrote it: no play time and no slot.
func _old_save(week: int, coin: int, free: Array, difficulty: StringName) -> String:
	campaign.new_campaign(difficulty)
	campaign.week = week
	campaign.coin = coin
	for id in free:
		campaign.hold[id] = 0
	var scratch := DIR.path_join("scratch.json")
	campaign.save_path = scratch
	campaign.save_game()
	campaign.save_path = ""
	var data: Dictionary = JSON.parse_string(_read(scratch))
	_remove(scratch)
	data.erase("play_seconds")
	data.erase("slot")
	return JSON.stringify(data, "\t")


func _live() -> String:
	return var_to_str([campaign.slot, campaign.week, campaign.coin, campaign.difficulty, campaign.hold, campaign.play_seconds])


## What's in the real save folder, by name and modified time (read only).
func _real_saves() -> String:
	var state := ""
	for path in ["user://save.json", "user://save.json.bak"]:
		state += "%s %d\n" % [path, FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0]
	if DirAccess.dir_exists_absolute("user://saves"):
		for file in DirAccess.get_files_at("user://saves"):
			state += "%s %d\n" % [file, FileAccess.get_modified_time("user://saves".path_join(file))]
	return state


func _menu_words(title: Control) -> Array:
	var words := []
	for button in title._menu.get_children():
		if button is Button and not button.is_queued_for_deletion():
			var row: Node = button.get_child(0)
			words.append((row.get_child(row.get_child_count() - 1) as Label).text)
	return words


## Every label's words under a node, one per line.
func _words(node: Node) -> String:
	if node == null:
		return ""
	var words := "\n"
	for label in node.find_children("*", "Label", true, false):
		words += (label as Label).text + "\n"
	return words


func _button_with(node: Node, words: String) -> Button:
	if node == null:
		return null
	for button in node.find_children("*", "Button", true, false):
		if words in _words(button):
			return button
	return null


func _esc() -> InputEvent:
	var event := InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	return event


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Empties and removes user://test_slots.
func _clean() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR.path_join(file)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
