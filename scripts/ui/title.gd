extends Control
## Title screen: continue the saved campaign, start a new one (with the opening cards and the
## "Thursday" breakout, or straight to the Old Baths for repeat players), settings, or quit.

const HUB := "res://scenes/old_baths.tscn"
const INTRO := "res://scenes/intro.tscn"
const PROLOGUE := "res://scenes/prologue/prologue.tscn"
## What each difficulty means, in plain words (frame 9).
const DIFFICULTY_LINES := {
	&"recruit": "You take a quarter less damage, and the Varn are slower to swing.",
	&"sergeant": "The fights as they were made.",
	&"veteran": "You take a quarter more damage, and every ambush brings one more Varn.",
}

var _menu: VBoxContainer
var _settings: Control
var _hardness: PanelContainer
var _difficulty: StringName = &"sergeant"


func _ready() -> void:
	get_tree().paused = false
	Music.play(&"title")
	Music.ambience([&"wind"])
	theme = UiTheme.make()
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.018, 0.022)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var art := UiTheme.backdrop("res://assets/ui/intro/fall.jpg", 0.72, false)
	if art:
		add_child(art)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(560, 0)
	box.position = Vector2(150, 250)
	add_child(box)
	box.add_child(UiTheme.text("Corvasse", 104, UiTheme.PARCHMENT, "sc", false))
	box.add_child(UiTheme.text("A year ago the gate opened. Somebody opened it.", 26, UiTheme.DIM, "italic", false))
	box.add_child(Control.new())
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 12)
	box.add_child(_menu)
	_main_menu()

	_settings = load("res://scripts/ui/settings_panel.gd").new()
	_settings.position = Vector2(760, 90)
	_settings.visible = false
	add_child(_settings)


func _main_menu() -> void:
	_clear()
	if Campaign.has_save():
		_add(UiTheme.key_button("", "Continue", _continue, true))
	_add(UiTheme.key_button("", "New campaign", _new_menu, not Campaign.has_save()))
	_add(UiTheme.key_button("", "Settings", func() -> void: _settings.visible = not _settings.visible))
	_add(UiTheme.key_button("", "Credits", _credits))
	_add(UiTheme.key_button("", "Quit", get_tree().quit))
	(_menu.get_child(0) as Button).grab_focus.call_deferred()


func _new_menu() -> void:
	_clear()
	_add(UiTheme.key_button("", "Begin on Thursday", _begin.bind(false), true))
	_add(UiTheme.text("The opening, then the breakout from the hangman's cells. It teaches the fighting.", 19, UiTheme.DIM, "italic"))
	_add(UiTheme.key_button("", "Skip to the Old Baths", _begin.bind(true)))
	_add(UiTheme.text("For when you've played the breakout before.", 19, UiTheme.DIM, "italic"))
	if Campaign.has_save():
		_add(UiTheme.text("Starting over replaces the saved campaign.", 19, Color(0.79, 0.25, 0.16), "italic"))
	_add(UiTheme.key_button("Esc", "Back", _main_menu))
	(_menu.get_child(0) as Button).grab_focus.call_deferred()
	_show_hardness()


## How hard? (frame 9a): three choices beside the two ways to begin, set to Sergeant.
func _show_hardness() -> void:
	if _hardness:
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
		card.focus_mode = Control.FOCUS_NONE
		var chosen := id == _difficulty
		var style := UiTheme._box(Color(0.17, 0.13, 0.09) if chosen else Color(0.08, 0.07, 0.06), UiTheme.OCHRE if chosen else UiTheme.IRON, 1, 14)
		if chosen:
			style.border_width_left = 3
		for state in ["normal", "hover", "pressed", "focus"]:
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
	column.add_child(UiTheme.text("You can change this any time in Settings.", 16, UiTheme.DIM, "italic", false))


func _credits() -> void:
	var screen: UiScreen = load("res://scripts/ui/credits_screen.gd").new()
	add_child(screen)
	screen.open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _settings.visible:
			_settings.visible = false
		else:
			_main_menu()


func _continue() -> void:
	if not Campaign.load_game():
		_new_menu()
		return
	get_tree().change_scene_to_file(HUB if Campaign.flags.has("prologue_done") else PROLOGUE)


func _begin(skip_prologue: bool) -> void:
	Campaign.new_campaign(_difficulty)
	if skip_prologue:
		Story.start_after_prologue()
	Campaign.save_game()
	get_tree().change_scene_to_file(HUB if skip_prologue else INTRO)


func _add(control: Control) -> void:
	if control is Label:
		control.custom_minimum_size.x = 520
	_menu.add_child(control)


func _clear() -> void:
	if _hardness:
		_hardness.queue_free()
		_hardness = null
	for child in _menu.get_children():
		_menu.remove_child(child)
		child.queue_free()
