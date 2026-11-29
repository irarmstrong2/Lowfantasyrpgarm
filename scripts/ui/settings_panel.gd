extends PanelContainer
## The settings panel (frame 11), used by the pause screen and the title: sound, screen,
## and key rebinding for every action. Changes apply and save at once.

var _waiting_for := ""
var _key_buttons := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme._box(Color(0.063, 0.055, 0.047, 0.96), UiTheme.IRON, 1, 30))
	custom_minimum_size = Vector2(880, 700)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 44)
	add_child(columns)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 18)
	left.custom_minimum_size.x = 380
	columns.add_child(left)
	left.add_child(UiTheme.text("Sound", 30, UiTheme.PARCHMENT, "sc", false))
	_slider(left, "Master", "master_volume")
	_slider(left, "Music", "music_volume")
	_slider(left, "Effects", "effects_volume")
	left.add_child(UiTheme.text("Screen", 30, UiTheme.PARCHMENT, "sc", false))
	_toggle(left, "Fullscreen", "fullscreen")
	_slider(left, "Screen shake", "shake")
	_toggle(left, "Damage numbers", "damage_numbers")
	# The HUD's key hints fade after three raids unless this is on (cycle 13).
	_toggle(left, "Always show key hints", "always_hints")
	var colours := HBoxContainer.new()
	colours.add_theme_constant_override("separation", 12)
	var colour_label := UiTheme.text("Telegraph colour", 21, UiTheme.PARCHMENT, "body", false)
	colour_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colours.add_child(colour_label)
	for pair: Array in [["Red", false], ["Amber", true]]:
		var choice := Button.new()
		choice.text = pair[0]
		choice.toggle_mode = true
		choice.button_pressed = Settings.amber_telegraphs == pair[1]
		choice.add_theme_font_override("font", UiTheme.FONT)
		choice.add_theme_font_size_override("font_size", 18)
		choice.pressed.connect(func() -> void:
			Settings.amber_telegraphs = pair[1]
			Settings.save_settings()
			Settings.apply()
			for other in colours.get_children():
				if other is Button:
					other.button_pressed = other == choice)
		colours.add_child(choice)
	left.add_child(colours)
	# The campaign's difficulty only while one is in play. On the title screen the campaign in
	# memory is a blank one, and saving it would write over the real save; there, a new
	# campaign asks how hard instead.
	var scene := get_tree().current_scene
	if scene != null and scene.name not in ["Title", "Intro"]:
		_difficulty_row(left)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(UiTheme.text("Controls", 30, UiTheme.PARCHMENT, "sc", false))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 2)
	right.add_child(grid)
	for pair: Array in Settings.ACTIONS:
		if not InputMap.has_action(pair[0]):
			continue
		var name := UiTheme.text(pair[1], 20, UiTheme.PARCHMENT, "body", false)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(name)
		var key := Button.new()
		key.custom_minimum_size = Vector2(170, 28)
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			var box := UiTheme._box(Color(0.13, 0.11, 0.09) if state == "hover" else Color(0.08, 0.07, 0.06),
				UiTheme.OCHRE if state in ["focus", "pressed"] else UiTheme.IRON, 1, 3)
			box.draw_center = state != "focus"
			key.add_theme_stylebox_override(state, box)
		key.add_theme_font_override("font", UiTheme.FONT)
		key.add_theme_font_size_override("font_size", 17)
		key.pressed.connect(_listen.bind(pair[0]))
		grid.add_child(key)
		_key_buttons[pair[0]] = key
	_refresh_keys()
	var reset := Button.new()
	reset.text = "Reset to defaults"
	reset.add_theme_font_override("font", UiTheme.FONT)
	reset.add_theme_font_size_override("font_size", 19)
	reset.add_theme_color_override("font_color", UiTheme.DIM)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(func() -> void:
		Settings.reset_controls()
		_refresh_keys())
	right.add_child(reset)


func _slider(parent: Container, label: String, setting: String) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(UiTheme.text(label, 21, UiTheme.PARCHMENT, "body", false))
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Settings.get(setting)
	slider.custom_minimum_size.x = 380
	slider.value_changed.connect(func(value: float) -> void:
		Settings.set(setting, value)
		Settings.apply())
	slider.drag_ended.connect(func(_changed: bool) -> void: Settings.save_settings())
	row.add_child(slider)
	parent.add_child(row)


func _toggle(parent: Container, label: String, setting: String) -> void:
	var toggle := CheckButton.new()
	toggle.text = label
	toggle.button_pressed = Settings.get(setting)
	toggle.add_theme_font_override("font", UiTheme.BODY)
	toggle.add_theme_font_size_override("font_size", 21)
	toggle.toggled.connect(func(on: bool) -> void:
		Settings.set(setting, on)
		Settings.save_settings()
		Settings.apply())
	parent.add_child(toggle)


func _listen(action: String) -> void:
	_waiting_for = action
	_refresh_keys()


func _refresh_keys() -> void:
	for action: String in _key_buttons:
		var button: Button = _key_buttons[action]
		var waiting := action == _waiting_for
		button.text = "Press a key…" if waiting else Settings.key_text(action, true)
		button.add_theme_color_override("font_color", UiTheme.OCHRE if waiting else UiTheme.PARCHMENT)


func _input(event: InputEvent) -> void:
	if _waiting_for == "":
		return
	# Rebinds are keys and mouse only (pad buttons stay as they are); B gives up waiting.
	if event is InputEventJoypadButton and event.pressed and event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		_waiting_for = ""
		_refresh_keys()
		return
	var usable: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed)
	if not usable:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		_waiting_for = ""
	else:
		var clean: InputEvent
		if event is InputEventKey:
			clean = InputEventKey.new()
			clean.physical_keycode = event.physical_keycode
		else:
			clean = InputEventMouseButton.new()
			clean.button_index = event.button_index
		Settings.rebind(_waiting_for, clean)
		_waiting_for = ""
	_refresh_keys()

## Recruit, Sergeant or Veteran for the campaign in play; saved with it at once.
func _difficulty_row(left: VBoxContainer) -> void:
	left.add_child(UiTheme.text("Campaign", 30, UiTheme.PARCHMENT, "sc", false))
	var hardness := HBoxContainer.new()
	hardness.add_theme_constant_override("separation", 10)
	var hard_label := UiTheme.text("Difficulty", 21, UiTheme.PARCHMENT, "body", false)
	hard_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hardness.add_child(hard_label)
	for id: StringName in [&"recruit", &"sergeant", &"veteran"]:
		var pick := Button.new()
		pick.text = Campaign.DIFFICULTIES[id].name
		pick.toggle_mode = true
		pick.button_pressed = Campaign.difficulty == id
		pick.add_theme_font_override("font", UiTheme.FONT)
		pick.add_theme_font_size_override("font_size", 17)
		pick.pressed.connect(func() -> void:
			Campaign.difficulty = id
			Campaign.save_game()
			for other in hardness.get_children():
				if other is Button:
					other.button_pressed = other == pick)
		hardness.add_child(pick)
	left.add_child(hardness)
	left.add_child(UiTheme.text("A change applies from the next raid.", 16, UiTheme.DIM, "italic", false))
