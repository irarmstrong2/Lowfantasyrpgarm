extends Node
## Esc pauses play anywhere but the title and the opening cards, and opens the pause screen.
## J opens the journal the same way, and I the stores (in the Old Baths) or the pack (in a raid).

const SCREEN := "res://scripts/ui/pause_screen.gd"
const JOURNAL := "res://scripts/ui/journal.gd"
const STORES := "res://scripts/ui/stores_screen.gd"
const NOT_IN := ["Title", "Intro"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	# On a pad, Start pauses; B (ui_cancel) only backs out of screens, and is the pack in play.
	var pause := (event.is_action_pressed("ui_cancel") and not event is InputEventJoypadButton) \
		or (InputMap.has_action("pause") and event.is_action_pressed("pause"))
	var journal := InputMap.has_action("journal") and event.is_action_pressed("journal")
	var stores := InputMap.has_action("stores") and event.is_action_pressed("stores")
	if not pause and not journal and not stores:
		return
	var scene := get_tree().current_scene
	if scene == null or scene.name in NOT_IN or UiScreen.any_open() or get_tree().paused:
		return
	if stores:
		if scene.name == "OldBaths" or Raid.active:
			get_viewport().set_input_as_handled()
			var pack: UiScreen = load(STORES).new()
			scene.add_child(pack)
			pack.open(scene.name != "OldBaths")
		return
	get_viewport().set_input_as_handled()
	var screen: UiScreen = load(SCREEN if pause else JOURNAL).new()
	scene.add_child(screen)
	screen.open()
