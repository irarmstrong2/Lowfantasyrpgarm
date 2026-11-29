extends SceneTree
## Headless checks for the HUD in a fight (docs/mockups/cycle13.html): the move-ready chip in a
## riposte window and gone after it (never for an unlearned move); an edge marker for an aiming
## crossbowman off screen and none on screen; a tip held mid-fight and shown at the side after the
## clear, while a survival tip still shows at once; the arrival band; the key hints fading after
## three raids, back while Tab is held or with "Always show key hints", and pad names on a pad.
## Run: godot --headless --path . -s res://tests/hud_fight_test.gd

## Loaded at run time: the card names autoloads a SceneTree script can't see at compile time.
var tip_card: GDScript

var failures: Array[String] = []
var main: Node
var player: CharacterBody3D
var campaign: Node
var hud: CanvasLayer
var frame: Control
var settings: Node
var story: Node
var music: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	main = load("res://scenes/sandbox.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	player = main.get_node("PlayerRig/Player")
	campaign = root.get_node("Campaign")
	settings = root.get_node("Settings")
	story = root.get_node("Story")
	music = root.get_node("Music")
	tip_card = load("res://scripts/ui/tip_card.gd")
	hud = main.get_node("PlayerRig/HUD")
	frame = hud.frame
	for enemy in main.get_node("Enemies").get_children():
		enemy.bt_player.active = false

	await _chip()
	await _edges()
	await _tips()
	await _band()
	await _hints()

	if failures.is_empty():
		print("HUD FIGHT TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


# --- The move-ready chip ------------------------------------------------------------------

func _chip() -> void:
	# Unlearned, the riposte window is the plain combo's: no chip.
	campaign.crew["brenner"].skills = []
	player.apply_loadout(campaign.crew_bonus("brenner"))
	player.stamina = player.max_stamina
	player._riposte_left = player.RIPOSTE_TIME
	player._followed_up = false
	await _frames(2)
	_expect(not frame.ready_chip.visible, "no chip for a move not learned")

	campaign.crew["brenner"].skills = [&"shield_bash"]
	player.apply_loadout(campaign.crew_bonus("brenner"))
	player.stamina = player.max_stamina
	player._riposte_left = player.RIPOSTE_TIME
	player._followed_up = false
	await _frames(2)
	var move: Dictionary = player.ready_move()
	_expect(move.get("id", &"") == &"shield_bash" and move.get("window", 0.0) == player.RIPOSTE_TIME, "ready_move names the bash in the riposte window (%s)" % move)
	_expect(frame.ready_chip.visible, "the chip shows in the riposte window")
	_expect(frame._ready_name.text == "Shield bash", "the chip names the move (%s)" % frame._ready_name.text)
	_expect((frame._ready_key.get_child(0) as Label).text == settings.key_text("shove"), "the chip shows the move's key")
	for i in 240:
		if player._riposte_left <= 0.0:
			break
		await physics_frame
	await _frames(2)
	_expect(player.ready_move().is_empty() and not frame.ready_chip.visible, "the chip is gone once the window closes")
	campaign.crew["brenner"].skills = []
	player.apply_loadout(campaign.crew_bonus("brenner"))


# --- Edge markers -------------------------------------------------------------------------

func _edges() -> void:
	var bow: CharacterBody3D = main.get_node("Enemies/Crossbowman")
	_place(player, Vector3(0, 0, 1))
	await _frames(40)
	_place(bow, player.global_position + Vector3(45, 0, 0))
	bow.aim_line.visible = true
	await _frames(3)
	var shown: Array = frame.edge_markers.shown
	_expect(shown.size() == 1 and shown[0][3] == "Aiming", "an aiming crossbowman off screen gets an edge marker (%s)" % [shown])
	if shown.size() == 1:
		var view := frame.get_viewport().get_visible_rect().size
		var at: Vector2 = shown[0][0]
		_expect(at.x > view.x * 0.5 and Rect2(Vector2.ZERO, view).has_point(at), "the marker sits on the edge toward him (%s)" % at)
	_place(bow, player.global_position + Vector3(3, 0, 0))
	await _frames(3)
	_expect(frame.edge_markers.shown.is_empty(), "an aiming crossbowman on screen gets none")
	bow.aim_line.visible = false
	_place(bow, player.global_position + Vector3(45, 0, 0))
	await _frames(3)
	_expect(frame.edge_markers.shown.is_empty(), "none once he isn't aiming")


# --- Tips wait for the fight to end -------------------------------------------------------

func _tips() -> void:
	var card: CanvasLayer = tip_card.new()
	root.add_child(card)
	await _frames(1)
	story.tips_seen.erase(&"riposte")
	story.tips_seen.erase(&"telegraph")
	music.in_combat = true
	story.show_tip(&"riposte")
	await _frames(2)
	_expect(card._card == null, "a tip mid-fight is held")
	_expect(card.waiting.visible and card._waiting_words.text == "1 tip waiting", "it shows as \"1 tip waiting\" (%s)" % card._waiting_words.text)
	music.in_combat = false
	await _frames(2)
	_expect(card._card != null and not card.waiting.visible, "the held tip shows once the fight is clear")
	await _wait(0.7)
	if card._card:
		_expect(card._card.position.is_equal_approx(tip_card.SIDE), "it shows at the side (%s)" % card._card.position)
	card.queue_free()

	var again: CanvasLayer = tip_card.new()
	root.add_child(again)
	await _frames(1)
	music.in_combat = true
	story.show_tip(&"telegraph")
	await _frames(2)
	_expect(again._card != null and again._card.position == tip_card.BOTTOM, "a survival tip still shows at once, where it always did")
	music.in_combat = false
	again.queue_free()
	await _frames(1)


# --- The arrival band ---------------------------------------------------------------------

func _band() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/raid/raid.gd")
	_expect(source.contains("hud.show_band"), "the raid's arrival line goes to the band")
	hud.show_band("The Quays · Fire the warehouse and get out before it goes up")
	await _frames(2)
	var band: Control = hud.band
	_expect(band.visible and band.modulate.a > 0.9, "the band shows")
	_expect(band.position.y < 60.0 and band.size.y < 60.0, "it's a slim band at the top (%s, %s)" % [band.position, band.size])
	_expect(absf(band.position.x + band.size.x * 0.5 - 800.0) < 2.0, "centred")
	await _wait(3.5)
	_expect(band.visible and band.modulate.a > 0.9, "still there short of 4 seconds")
	await _wait(1.5)
	_expect(not band.visible, "gone after its 4 seconds and fade")


# --- Key hints step back ------------------------------------------------------------------

func _hints() -> void:
	var flags: Dictionary = campaign.flags.duplicate()
	var always: bool = settings.always_hints
	settings.always_hints = false
	campaign.flags["raids_won"] = 1
	campaign.flags["raids_lost"] = 0
	await _frames(2)
	_expect(frame.hints_full() and frame._hints.modulate.a > 0.99, "full key hints in the first raids")
	campaign.flags["raids_won"] = 2
	campaign.flags["raids_lost"] = 1
	await _wait(1.3)
	_expect(not frame.hints_full() and is_equal_approx(frame._hints.modulate.a, frame.HINTS_FADED), "faded to 25%% after three raids (%.2f)" % frame._hints.modulate.a)
	Input.action_press("raid_map")
	await _wait(0.4)
	_expect(frame._hints.modulate.a > 0.99, "back to full while Tab is held (%.2f)" % frame._hints.modulate.a)
	Input.action_release("raid_map")
	await _wait(1.3)
	_expect(frame._hints.modulate.a < 0.3, "faded again on letting go")
	var panel: Control = load("res://scripts/ui/settings_panel.gd").new()
	root.add_child(panel)
	var toggles := panel.find_children("*", "CheckButton", true, false).filter(func(b: CheckButton) -> bool: return b.text == "Always show key hints")
	_expect(toggles.size() == 1, "Settings has \"Always show key hints\"")
	panel.queue_free()
	settings.always_hints = true
	await _wait(0.4)
	_expect(frame._hints.modulate.a > 0.99, "\"Always show key hints\" keeps them full")
	# Pad names when the last input came from a pad.
	settings.using_pad = true
	settings.changed.emit()
	await _frames(2)
	var first: Control = frame._hints.get_child(0)
	var cap := (first.get_child(0).get_child(0) as Label).text
	_expect(cap == settings.key_text("dodge") and cap != settings.key_text("dodge", true), "pad button names on a pad (%s)" % cap)
	settings.using_pad = false
	settings.changed.emit()
	settings.always_hints = always
	campaign.flags = flags


func _place(body: CharacterBody3D, at: Vector3) -> void:
	body.global_position = at
	body.velocity = Vector3.ZERO
	body.reset_physics_interpolation()
