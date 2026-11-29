extends Control
## Title screen (cycle 4 frame 9): Continue (the latest save), Load (three slots), New campaign
## (which slot, asking first before it replaces a save, then how hard, then the opening cards and
## the "Thursday" breakout, or straight to the Old Baths for repeat players), settings, credits,
## quit. On the slot panels, a click or 1-3 picks a slot and Esc steps back.

const HUB := "res://scenes/old_baths.tscn"
## The opening film (scripts/cutscene/opening.gd); it falls back to scenes/intro.tscn's cards.
const INTRO := "res://scenes/opening.tscn"
const PROLOGUE := "res://scenes/prologue/prologue.tscn"
## What each difficulty means, in plain words (cycle 3 frame 9).
const DIFFICULTY_LINES := {
	&"recruit": "You take a quarter less damage, and the Varn are slower to swing.",
	&"sergeant": "The fights as they were made.",
	&"veteran": "You take a quarter more damage, and every ambush brings one more Varn.",
}
## Frame 9's colours: a picked slot's words, the warning box, its Replace button, and the
## warning words on How hard?.
const PICKED_WORDS := Color(0.85, 0.81, 0.71)
const WARN_FILL := Color(0.118, 0.059, 0.043)
const WARN_EDGE := Color(0.7, 0.25, 0.165)
const REPLACE_FILL := Color(0.227, 0.094, 0.063)
const REPLACE_EDGE := Color(0.77, 0.33, 0.227)
const WARN_WORDS := Color(0.79, 0.25, 0.16)

var _menu: VBoxContainer
var _settings: Control
var _hardness: PanelContainer
var _difficulty: StringName = &"sergeant"
## Continue, Load and New campaign, for the picked look.
var _menu_buttons := {}
## The slot panel beside the menu: "load", "new" (Which slot?), or "" when none is open.
var _mode := ""
var _slots: PanelContainer
var _cards: Array[Button] = []
var _load_button: Button
## Load's picked slot.
var _picked := 0
## The used slot New campaign is asking about replacing, or 0.
var _replacing := 0
## The slot a new campaign will start in, once picked.
var _target_slot := 0
## On How hard?, with the two ways to begin in place of the menu.
var _in_difficulty := false


func _ready() -> void:
	get_tree().paused = false
	Music.play(&"title")
	Music.ambience([&"wind"])
	# The one save from before slots becomes slot 1, with the old file kept as save.json.bak.
	Campaign.migrate_legacy_save()
	theme = UiTheme.make()
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.018, 0.022)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var art := UiTheme.backdrop("res://assets/ui/title/harbour_gate.png", 1.0, false)
	if art:
		add_child(art)
		# A slow shift in lamplight keeps the harbour alive without distracting from the menu.
		var light := create_tween().set_loops()
		light.tween_property(art, "modulate", Color(0.94, 0.94, 0.96), 6.0).set_trans(Tween.TRANS_SINE)
		light.tween_property(art, "modulate", Color.WHITE, 6.0).set_trans(Tween.TRANS_SINE)
	_add_proclamation()

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(560, 0)
	box.position = Vector2(100, 105)
	add_child(box)
	box.add_child(UiTheme.text("CORVASSE", 100, UiTheme.PARCHMENT, "sc", false))
	box.add_child(UiTheme.text("WHO OPENED THE HARBOUR GATE?", 23, Color("c9ad80"), "sc", false))
	var space := Control.new()
	space.custom_minimum_size.y = 36
	box.add_child(space)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 12)
	box.add_child(_menu)
	_main_menu()

	_settings = load("res://scripts/ui/settings_panel.gd").new()
	_settings.position = Vector2(760, 90)
	_settings.visible = false
	add_child(_settings)


## Live text keeps the charge accurate and localisable over the illustrated notice.
func _add_proclamation() -> void:
	var notice := VBoxContainer.new()
	notice.position = Vector2(1250, 220)
	notice.rotation = -0.12
	notice.custom_minimum_size.x = 230
	notice.add_theme_constant_override("separation", 18)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(notice)
	for line in [
		["THE COMMISSION", 19, "sc"],
		["NOTICE OF EXECUTION", 20, "sc"],
		["HASK BRENNER", 24, "sc"],
		["Sergeant of the palace guard,\ncharged with opening\nthe Harbour Gate.", 17, "body"],
		["TO HANG THURSDAY", 20, "sc"],
	]:
		var label := UiTheme.text(line[0], line[1], Color("2d2119"), line[2], false)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		notice.add_child(label)


## Continue and Load when there are saves, then New campaign, Settings, Credits and Quit.
func _main_menu() -> void:
	_clear()
	var latest: int = Campaign.latest_slot()
	if latest > 0:
		_menu_buttons["continue"] = _add(_continue_button(Campaign.slot_summary(latest)))
	if _any_used():
		_menu_buttons["load"] = _add(UiTheme.key_button("", "Load", _open_load))
	_menu_buttons["new"] = _add(UiTheme.key_button("", "New campaign", _new_menu, latest == 0))
	_add(UiTheme.key_button("", "Settings", _toggle_settings))
	_add(UiTheme.key_button("", "Credits", _credits))
	_add(UiTheme.key_button("", "Quit", get_tree().quit))
	for child in _menu.get_children():
		if child is Button:
			_style_main_button(child)
	(_menu.get_child(0) as Button).grab_focus.call_deferred()


## The title's controls remain real buttons with normal keyboard and pad focus.
func _style_main_button(button: Button) -> void:
	button.custom_minimum_size.x = 520
	for state in ["normal", "pressed", "hover", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var row := button.get_child(0) as HBoxContainer
	row.position.x = 32
	var label := row.get_child(row.get_child_count() - 1) as Label
	label.add_theme_font_size_override("font_size", 27)
	label.add_theme_color_override("font_color", Color("bca98d"))
	var marker := UiTheme.text("◆", 14, Color("e4be7b"), "body", false)
	marker.position = Vector2(5, 12)
	marker.visible = false
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(marker)
	var update := func(active: bool) -> void:
		if is_instance_valid(label):
			label.add_theme_color_override("font_color", Color("f4d9a4") if active else Color("bca98d"))
			marker.visible = active
	button.focus_entered.connect(func() -> void: update.call(true))
	button.focus_exited.connect(func() -> void: update.call(false))
	button.mouse_entered.connect(func() -> void: update.call(true))
	button.mouse_exited.connect(func() -> void: update.call(button.has_focus()))


## Continue, with the save it loads in small italics at its right end: "Week 9, slot 1".
func _continue_button(summary: Dictionary) -> Button:
	var button := UiTheme.key_button("", "Continue", _continue, true)
	var which := UiTheme.text(continue_note(summary), 17, UiTheme.DIM, "italic", false)
	which.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	which.offset_left = -260
	which.offset_right = -18
	which.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	which.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	which.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(which)
	return button


static func continue_note(summary: Dictionary) -> String:
	return "Week %d, slot %d" % [summary.week, summary.slot]


func _continue() -> void:
	if Campaign.load_slot(Campaign.latest_slot()):
		_play()
	else:
		_open_load()


## Into a loaded campaign: the Old Baths, or the breakout if it was left unfinished.
func _play() -> void:
	Campaign.resumed = true
	get_tree().change_scene_to_file(HUB if Campaign.flags.has("prologue_done") else PROLOGUE)


func _toggle_settings() -> void:
	var opening := not _settings.visible
	_close_slots()
	_settings.visible = opening


# --- The slot panels (frame 9) --------------------------------------------------------

## Load (9a): the three slots with the latest picked. A click or 1-3 loads a slot, Enter the
## picked one.
func _open_load() -> void:
	var latest: int = Campaign.latest_slot()
	_open_slots("load", latest, latest)


## New campaign (9b): which slot first. With every slot empty there's nothing to choose, so it
## goes straight to How hard? in slot 1.
func _new_menu() -> void:
	if not _any_used():
		_choose_difficulty(1)
		return
	_open_slots("new", 0, _first_empty())


func _open_slots(mode: String, picked: int, focus_slot: int) -> void:
	if _in_difficulty or _menu_buttons.is_empty():
		_main_menu()
	_settings.visible = false
	_mode = mode
	_picked = picked
	_replacing = 0
	_mark_on(mode)
	_build_slots(focus_slot)


## Builds the open slot panel afresh, and puts the keyboard focus on slot `focus_slot`'s card
## (or on Replace it while asking, or Back when Load has nothing to pick).
func _build_slots(focus_slot := 0) -> void:
	if _slots:
		_slots.queue_free()
	var edge := UiTheme._box(Color(0.063, 0.055, 0.047, 0.95), UiTheme.IRON, 1, 28)
	edge.content_margin_left = 32
	edge.content_margin_right = 32
	_slots = PanelContainer.new()
	_slots.name = "Slots"
	_slots.add_theme_stylebox_override("panel", edge)
	_slots.position = Vector2(800, 290 if _mode == "load" else 200)
	_slots.custom_minimum_size.x = 650
	add_child(_slots)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_slots.add_child(column)
	column.add_child(UiTheme.text("Load" if _mode == "load" else "Which slot?", 34, UiTheme.PARCHMENT, "sc", false))
	_cards.clear()
	var latest: int = Campaign.latest_slot() if _mode == "load" else 0
	for n in range(1, Campaign.SLOTS + 1):
		var card := _slot_card(Campaign.slot_summary(n), n == latest)
		column.add_child(card)
		_cards.append(card)
	var focus: Control = _cards[clampi(focus_slot, 1, _cards.size()) - 1]
	if _mode == "load":
		var row := _button_row()
		var back := _quiet(UiTheme.key_button("Esc", "Back", _back))
		row.add_child(back)
		_load_button = UiTheme.key_button("Enter", "Load slot %d" % _picked if _picked > 0 else "Load", func() -> void: _slot_pressed(_picked), true)
		_load_button.disabled = _picked == 0
		row.add_child(_load_button)
		column.add_child(row)
		if _picked == 0:
			focus = back
	elif _replacing > 0:
		var ask := _replace_box(Campaign.slot_summary(_replacing))
		column.add_child(ask)
		focus = ask.find_child("ReplaceIt", true, false) as Control
	focus.grab_focus.call_deferred()
	_fit_later(_slots)


## A slot as a card: "Slot 2" (and "Latest" on Load), then what's in it.
func _slot_card(summary: Dictionary, latest: bool) -> Button:
	var n: int = summary.slot
	var on: bool = n == (_picked if _mode == "load" else _replacing)
	var card := Button.new()
	card.name = "Slot%d" % n
	card.focus_mode = Control.FOCUS_ALL
	card.custom_minimum_size.x = 586
	card.set_meta("slot", n)
	card.set_meta("used", summary.used)
	_style_card(card, summary.used, on)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 4)
	words.position = Vector2(18, 13)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(UiTheme.text("Slot %d" % n, 24, UiTheme.PARCHMENT if summary.used else UiTheme.DIM, "sc", false))
	if latest:
		head.add_child(_chip("Latest"))
	words.add_child(head)
	var detail := UiTheme.text(slot_line(summary, _mode == "new"), 20, PICKED_WORDS if on else UiTheme.DIM,
		"body" if summary.readable else "italic", false)
	card.set_meta("detail", detail)
	words.add_child(detail)
	card.add_child(words)
	# Labels measure with their own fonts once they're in the tree, so fit again then.
	var fit := func() -> void: card.custom_minimum_size.y = words.get_combined_minimum_size().y + 26
	fit.call()
	words.minimum_size_changed.connect(fit)
	if not summary.used:
		_dashed_edge(card)
	card.pressed.connect(_slot_pressed.bind(n))
	if _mode == "load" and summary.readable:
		card.focus_entered.connect(_pick.bind(n))
	return card


## Frame 9's slot looks: picked (ochre, with a bar on its left), used, or empty (darker, with a
## dashed edge drawn over it).
static func _style_card(card: Button, used: bool, on: bool) -> void:
	var fill := Color(0.17, 0.13, 0.09) if on else (Color(0.11, 0.094, 0.078) if used else Color(0.078, 0.067, 0.063))
	var normal := UiTheme._box(fill, UiTheme.OCHRE if on else UiTheme.IRON, 1, 0)
	if on:
		normal.border_width_left = 3
	elif not used:
		normal.set_border_width_all(0)
	var hover := normal.duplicate() as StyleBoxFlat
	if not on:
		hover.bg_color = fill.lightened(0.05)
		hover.border_color = Color(0.62, 0.45, 0.28)
	for state in ["normal", "pressed", "disabled"]:
		card.add_theme_stylebox_override(state, normal)
	card.add_theme_stylebox_override("hover", hover)


## Load's pick follows the keyboard focus, and the Load button names it.
func _pick(n: int) -> void:
	if _mode != "load" or _picked == n:
		return
	_picked = n
	for card in _cards:
		var on: bool = card.get_meta("slot") == n
		_style_card(card, card.get_meta("used"), on)
		(card.get_meta("detail") as Label).add_theme_color_override("font_color", PICKED_WORDS if on else UiTheme.DIM)
	_relabel(_load_button, "Load slot %d" % n)
	_load_button.disabled = false


## A slot clicked, or its number key: Load loads it; New campaign starts in it when it's empty
## and asks first when it isn't.
func _slot_pressed(n: int) -> void:
	if n < 1 or n > Campaign.SLOTS:
		return
	var summary: Dictionary = Campaign.slot_summary(n)
	if _mode == "load":
		if summary.readable and Campaign.load_slot(n):
			_play()
	elif _mode == "new":
		if summary.used:
			_replacing = n
			_build_slots(n)
		else:
			_choose_difficulty(n)


## Asking before New campaign replaces a used slot (9b).
func _replace_box(summary: Dictionary) -> PanelContainer:
	var box := PanelContainer.new()
	box.name = "Replace"
	var style := UiTheme._box(WARN_FILL, WARN_EDGE, 1, 16)
	style.content_margin_left = 20
	style.content_margin_right = 20
	box.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	box.add_child(column)
	column.add_child(UiTheme.text(replace_warning(summary), 24, UiTheme.PARCHMENT, "body", false))
	column.add_child(UiTheme.text("The old save can't be brought back.", 18, UiTheme.DIM, "italic", false))
	var row := _button_row()
	row.add_child(_quiet(UiTheme.key_button("Esc", "Pick another", _pick_another)))
	var replace := UiTheme.key_button("Enter", "Replace it", _replace_confirmed)
	replace.name = "ReplaceIt"
	var lit := REPLACE_EDGE.lightened(0.15)
	replace.add_theme_stylebox_override("normal", UiTheme._box(REPLACE_FILL, REPLACE_EDGE, 1, 10))
	replace.add_theme_stylebox_override("hover", UiTheme._box(REPLACE_FILL.lightened(0.06), lit, 1, 10))
	replace.add_theme_stylebox_override("pressed", UiTheme._box(REPLACE_FILL.lightened(0.1), lit, 1, 10))
	# It starts with the keyboard focus (Enter means Replace it), so its focus edge stays red.
	replace.add_theme_stylebox_override("focus", UiTheme._box(Color(0, 0, 0, 0), lit, 1, 10))
	row.add_child(replace)
	column.add_child(row)
	return box


## "This replaces Week 2 in slot 2."
static func replace_warning(summary: Dictionary) -> String:
	if summary.readable:
		return "This replaces Week %d in slot %d." % [summary.week, summary.slot]
	return "This replaces the save in slot %d." % summary.slot


## Replace it: on to How hard? for that slot. The old save goes only when the campaign begins.
func _replace_confirmed() -> void:
	if _mode == "new" and _replacing > 0:
		_choose_difficulty(_replacing)


func _pick_another() -> void:
	var asked := _replacing
	_replacing = 0
	_build_slots(asked)


# --- How hard? and the start ------------------------------------------------------------

## How hard? (cycle 3's frame 9, as built) beside the two ways to begin, for a new campaign
## in slot n.
func _choose_difficulty(n: int) -> void:
	_target_slot = n
	var summary: Dictionary = Campaign.slot_summary(n)
	_clear()
	_in_difficulty = true
	_add(UiTheme.key_button("", "Begin on Thursday", _begin.bind(false), true))
	_add(UiTheme.text("The opening, then the breakout from the hangman's cells. It teaches the fighting.", 19, UiTheme.DIM, "italic"))
	_add(UiTheme.key_button("", "Skip to the Old Baths", _begin.bind(true)))
	_add(UiTheme.text("For when you've played the breakout before.", 19, UiTheme.DIM, "italic"))
	if summary.used:
		_add(UiTheme.text(replace_warning(summary).replace("This replaces", "Starting replaces"), 19, WARN_WORDS, "italic"))
	else:
		_add(UiTheme.text("This campaign saves in slot %d." % n, 19, UiTheme.DIM, "italic"))
	_add(UiTheme.key_button("Esc", "Back", _back))
	(_menu.get_child(0) as Button).grab_focus.call_deferred()
	_show_hardness()


## How hard?: three choices beside the two ways to begin, set to Sergeant.
func _show_hardness() -> void:
	var had_focus := false
	if _hardness:
		var focused := get_viewport().gui_get_focus_owner()
		had_focus = focused != null and _hardness.is_ancestor_of(focused)
		_hardness.queue_free()
	_hardness = UiTheme.panel(26)
	_hardness.position = Vector2(830, 190)
	_hardness.custom_minimum_size.x = 620
	add_child(_hardness)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_hardness.add_child(column)
	column.add_child(UiTheme.text("How hard?", 30, UiTheme.PARCHMENT, "sc", false))
	for id: StringName in [&"recruit", &"sergeant", &"veteran"]:
		var card := Button.new()
		card.focus_mode = Control.FOCUS_ALL
		var chosen := id == _difficulty
		var style := UiTheme._box(Color(0.17, 0.13, 0.09) if chosen else Color(0.08, 0.07, 0.06), UiTheme.OCHRE if chosen else UiTheme.IRON, 1, 14)
		if chosen:
			style.border_width_left = 3
		for state in ["normal", "hover", "pressed"]:
			card.add_theme_stylebox_override(state, style)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 2)
		words.position = Vector2(16, 10)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(UiTheme.text(Campaign.DIFFICULTIES[id].name, 22, UiTheme.PARCHMENT, "sc", false))
		var line := UiTheme.text(DIFFICULTY_LINES[id], 18, UiTheme.PARCHMENT if chosen else UiTheme.DIM)
		line.custom_minimum_size.x = 540
		words.add_child(line)
		card.add_child(words)
		card.custom_minimum_size = Vector2(568, 100)
		card.pressed.connect(func() -> void:
			_difficulty = id
			_show_hardness())
		column.add_child(card)
		if chosen and had_focus:
			card.grab_focus.call_deferred()
	column.add_child(UiTheme.text("You can change this any time in Settings.", 16, UiTheme.DIM, "italic", false))


func _begin(skip_prologue: bool) -> void:
	_start_campaign(skip_prologue)
	get_tree().change_scene_to_file(HUB if skip_prologue else INTRO)


## The new campaign, saved into the slot picked for it. Only here does an old save in that slot
## go.
func _start_campaign(skip_prologue: bool) -> void:
	Campaign.slot = _target_slot if _target_slot > 0 else 1
	Campaign.new_campaign(_difficulty)
	if skip_prologue:
		Story.start_after_prologue()
	Campaign.save_game()


# --- Keys, and the rest -----------------------------------------------------------------

func _credits() -> void:
	var screen: UiScreen = load("res://scripts/ui/credits_screen.gd").new()
	add_child(screen)
	screen.open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
		return
	var n := _slot_key(event)
	if n > 0 and _mode != "":
		get_viewport().set_input_as_handled()
		_slot_pressed(n)


## Esc, Back and Pick another: one step back.
func _back() -> void:
	if _settings.visible:
		_settings.visible = false
	elif _replacing > 0:
		_pick_another()
	elif _in_difficulty:
		if _any_used():
			_open_slots("new", 0, _target_slot)
		else:
			_main_menu()
	elif _mode != "":
		var opener: Button = _menu_buttons.get(_mode)
		_close_slots()
		if opener:
			opener.grab_focus.call_deferred()


## 1, 2 or 3, on the top row or the keypad, as a slot number; 0 for anything else.
static func _slot_key(event: InputEvent) -> int:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return 0
	match key.keycode:
		KEY_1, KEY_KP_1:
			return 1
		KEY_2, KEY_KP_2:
			return 2
		KEY_3, KEY_KP_3:
			return 3
	return 0


## A slot's line on the slot panels, e.g. "Week 9  ·  212 coin  ·  3 of 12 free  ·  Sergeant
## ·  4h 10m". Coin and free districts are left out while there are none, as in frame 9.
static func slot_line(summary: Dictionary, starting := false) -> String:
	if not summary.used:
		return "Empty: starts straight away" if starting else "Empty"
	if not summary.readable:
		return "This save can't be read."
	var parts: Array[String] = ["Week %d" % summary.week]
	if summary.coin > 0:
		parts.append("%d coin" % summary.coin)
	if summary.free > 0:
		parts.append("%d of %d free" % [summary.free, DistrictData.DISTRICTS.size()])
	parts.append(Campaign.DIFFICULTIES[summary.difficulty].name)
	parts.append(play_time_text(summary.play_seconds))
	return "  ·  ".join(parts)


## Time played as the slots show it: "4h 10m", or "35m" under the hour.
static func play_time_text(seconds: int) -> String:
	var minutes := floori(seconds / 60.0)
	if minutes < 60:
		return "%dm" % minutes
	return "%dh %dm" % [floori(minutes / 60.0), minutes % 60]


func _any_used() -> bool:
	for n in range(1, Campaign.SLOTS + 1):
		if Campaign.slot_summary(n).used:
			return true
	return false


func _first_empty() -> int:
	for n in range(1, Campaign.SLOTS + 1):
		if not Campaign.slot_summary(n).used:
			return n
	return 1


## The menu button whose panel is open gets the picked look (frame 9); with none open, the
## first button keeps it, as built.
func _mark_on(_which: String) -> void:
	for key: String in _menu_buttons:
		var button: Button = _menu_buttons[key]
		if not is_instance_valid(button):
			continue
		# Focus and hover keep the title menu's marker; opening a panel does not add a box.
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())


func _close_slots() -> void:
	if _slots:
		_slots.queue_free()
		_slots = null
	_cards.clear()
	_load_button = null
	_mode = ""
	_replacing = 0
	_mark_on("")


func _add(control: Control) -> Control:
	if control is Label:
		control.custom_minimum_size.x = 520
	_menu.add_child(control)
	return control


func _clear() -> void:
	_close_slots()
	if _hardness:
		_hardness.queue_free()
		_hardness = null
	_in_difficulty = false
	_menu_buttons.clear()
	for child in _menu.get_children():
		_menu.remove_child(child)
		child.queue_free()


## Changes the words on a key button (its last label).
static func _relabel(button: Button, words: String) -> void:
	var row := button.get_child(0)
	(row.get_child(row.get_child_count() - 1) as Label).text = words


## A quiet button (frame 9's Back and Pick another): dim words.
static func _quiet(button: Button) -> Button:
	var row := button.get_child(0)
	(row.get_child(row.get_child_count() - 1) as Label).add_theme_color_override("font_color", UiTheme.DIM)
	return button


static func _button_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 14)
	return row


## A small teal tag, e.g. "Latest" on the newest save.
static func _chip(words: String) -> PanelContainer:
	var chip := PanelContainer.new()
	var box := UiTheme._box(Color(0.09, 0.075, 0.06), Color(0.235, 0.333, 0.322), 1, 0)
	box.content_margin_left = 9
	box.content_margin_right = 9
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	chip.add_theme_stylebox_override("panel", box)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(UiTheme.text(words, 14, UiTheme.TEAL, "sc", false))
	return chip


## The dashed edge of an empty slot, drawn over its card.
static func _dashed_edge(card: Control) -> void:
	var edge := Control.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.draw.connect(func() -> void:
		var r := Rect2(Vector2(0.5, 0.5), edge.size - Vector2.ONE)
		var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			edge.draw_dashed_line(corners[i], corners[(i + 1) % 4], UiTheme.IRON, 1.0, 4.0))
	card.add_child(edge)


## Shrinks a panel to its contents once its labels have measured with their own fonts.
func _fit_later(control: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(control):
		control.reset_size()
