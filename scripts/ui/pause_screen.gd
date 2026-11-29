extends UiScreen
## The pause screen (frame 11): resume, the journal, settings, abandoning a raid (it counts
## as a failed raid), and quitting to the title. Raids aren't saved midway, so in a raid both
## of the last two ask for a second click.

const TITLE := "res://scenes/title.tscn"

var _settings: Control
var _abandon: Button
var _abandon_armed := false
var _quit_button: Button
var _quit_armed := false


func open() -> void:
	toggle_action = &"pause"  # Start closes it again on a pad
	var root := make_root()
	var menu := UiTheme.panel(30)
	place(menu, Vector2(150, 160))
	menu.custom_minimum_size.x = 380
	root.add_child(menu)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	menu.add_child(column)
	column.add_child(UiTheme.text("Paused", 44, UiTheme.PARCHMENT, "sc", false))
	column.add_child(UiTheme.key_button("Esc", "Resume", close))
	if InputMap.has_action("journal"):
		column.add_child(UiTheme.key_button("J", "Journal", _journal))
	column.add_child(UiTheme.key_button("", "Settings", func() -> void: _settings.visible = not _settings.visible, true))
	var scene := get_tree().current_scene
	if _in_memory():
		# A flashback (frame 10): leaving costs nothing, so no second click.
		_abandon = UiTheme.key_button("", "Leave the memory", _try_abandon)
		column.add_child(_abandon)
		column.add_child(UiTheme.text("Back to the Old Baths. Nothing is lost.", 17, UiTheme.DIM, "italic", false))
	elif scene.has_method("abandon"):
		_abandon = UiTheme.key_button("", "Abandon raid", _try_abandon)
		column.add_child(_abandon)
		column.add_child(UiTheme.text("Counts as a failed raid.", 17, UiTheme.DIM, "italic", false))
	_quit_button = UiTheme.key_button("", "Quit to title", _quit)
	column.add_child(_quit_button)
	_settings = load("res://scripts/ui/settings_panel.gd").new()
	place(_settings, Vector2(580, 60))
	root.add_child(_settings)


func _journal() -> void:
	var journal: UiScreen = load("res://scripts/ui/journal.gd").new()
	get_parent().add_child(journal)
	journal.open()


func _try_abandon() -> void:
	if not _abandon_armed and not _in_memory():
		_abandon_armed = true
		_relabel(_abandon, "Click again to abandon")
		return
	var scene := get_tree().current_scene
	close()
	scene.abandon()


## In a flashback rather than a raid: the scene says so with `is_memory`.
func _in_memory() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.get("is_memory") == true


func _quit() -> void:
	var scene := get_tree().current_scene
	if scene.has_method("abandon") and not _quit_armed and not _in_memory():
		_quit_armed = true
		_relabel(_quit_button, "Again: the raid is lost")
		return
	if scene.has_method("abandon"):
		scene.abandon(false)
	else:
		Campaign.save_game()
	close()
	get_tree().change_scene_to_file(TITLE)


## Changes the words on a key button (its last label).
func _relabel(button: Button, words: String) -> void:
	var row := button.get_child(0)
	(row.get_child(row.get_child_count() - 1) as Label).text = words
