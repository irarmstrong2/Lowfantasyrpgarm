extends Control
## Title screen: continue the saved campaign, start a new one, or quit.

const HUB := "res://scenes/old_baths.tscn"


func _ready() -> void:
	theme = UiTheme.make()
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.018, 0.022)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(520, 0)
	box.set_anchors_preset(Control.PRESET_CENTER)
	add_child(box)
	var title := UiTheme.label("Corvasse", 96)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var line := UiTheme.label("A year ago the gate opened. Somebody opened it.", 24, UiTheme.DIM)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	box.add_child(Control.new())

	if Campaign.has_save():
		box.add_child(UiTheme.button("Continue", _continue))
	box.add_child(UiTheme.button("New campaign", _new))
	box.add_child(UiTheme.button("Quit", get_tree().quit))
	(box.get_child(3) as Button).grab_focus.call_deferred()
	UiTheme.center_later(box)


func _continue() -> void:
	if Campaign.load_game():
		get_tree().change_scene_to_file(HUB)
	else:
		_new()


func _new() -> void:
	Campaign.new_campaign()
	Campaign.save_game()
	get_tree().change_scene_to_file(HUB)
