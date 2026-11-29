extends Node
## The player's settings: volume, fullscreen, screen shake, damage numbers, telegraph colour
## and key bindings. Saved to user://settings.cfg and applied at start.

signal changed

const PATH := "user://settings.cfg"
## Rebindable actions, in the order the settings screen lists them.
const ACTIONS := [
	["move_up", "Move up"], ["move_down", "Move down"], ["move_left", "Move left"], ["move_right", "Move right"],
	["attack", "Attack"], ["dodge", "Roll"], ["sprint", "Sprint"], ["block", "Block"], ["shove", "Shove"],
	["lock_on", "Lock on"], ["bind", "Bind wounds"], ["throw", "Throw a fire pot"], ["drink", "Drink a flask"],
	["smoke", "Throw a smoke bomb"], ["draught", "Drink a bitter draught"], ["call_in", "Call in the crew"],
	["interact", "Interact"], ["stores", "Pack / stores"], ["journal", "Journal"], ["raid_map", "Raid map"],
]
const MOUSE_NAMES := {1: "Left mouse", 2: "Right mouse", 3: "Middle mouse"}
## Default gamepad layout (project.godot [input]), Xbox names on Godot's JoyButton / JoyAxis
## indices, so a PlayStation pad maps the same (A = cross, B = circle, X = square, Y = triangle):
##   Left stick  move (analog)            Right stick  aim the shield, a fire pot, the lock-on
##   RT  attack (hold: the hold move)     LT  block / catch (hold)
##   A   roll                             B   pack / stores (and back, in screens)
##   X   interact                         Y   bind wounds
##   RB  shove / F moves                  LB  sprint (hold)
##   R3  lock on                          L3  call in the crew
##   D-pad up drink, down draught, left smoke bomb, right fire pot (hold to aim)
##   Back  raid map in a raid, the journal elsewhere      Start  pause
## Screens: A accepts, B backs out, the d-pad and left stick move between buttons.
const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}
const AXIS_NAMES := {
	JOY_AXIS_LEFT_X: "Left stick", JOY_AXIS_LEFT_Y: "Left stick",
	JOY_AXIS_RIGHT_X: "Right stick", JOY_AXIS_RIGHT_Y: "Right stick",
	JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT",
}

## True while the last input came from a gamepad: prompts name pad buttons, and the player
## aims with the right stick instead of the cursor.
var using_pad := false

var path := PATH
var master_volume := 0.8
var music_volume := 0.6
var effects_volume := 0.9
var fullscreen := false
var shake := 1.0
var damage_numbers := true
var amber_telegraphs := false
## Keep the HUD's key hints at full strength after the first raids (cycle 13).
var always_hints := false
## action -> event description ({"key": physical keycode} or {"mouse": button}), for rebinds only.
var bindings := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # sees pad input while a screen pauses the game
	_ensure_buses()
	load_settings()
	apply()


func _ensure_buses() -> void:
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, "Master")


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(master_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(music_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(effects_volume))
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
	changed.emit()


## Colour of attack telegraphs: red, or amber for colour-blind players.
func telegraph_color(alpha := 1.0) -> Color:
	return Color(0.95, 0.6, 0.08, alpha) if amber_telegraphs else Color(0.85, 0.06, 0.02, alpha)


## Follows the last device used. A stick has to be pushed well over and the mouse moved a
## little, so drift and a nudged desk don't flip the prompts back and forth.
func _input(event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton \
		or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5)
	var keys: bool = event is InputEventKey or event is InputEventMouseButton \
		or (event is InputEventMouseMotion and event.relative.length() > 3.0)
	if pad and not using_pad:
		using_pad = true
		changed.emit()
	elif keys and using_pad:
		using_pad = false
		changed.emit()
	if pad and _is_pad_nav(event) and _focus_first_button():
		get_viewport().set_input_as_handled()


func _is_pad_nav(event: InputEvent) -> bool:
	for action in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept"]:
		if event.is_action_pressed(action):
			return true
	return false


## A pad can't click: with a screen open and nothing focused, the first d-pad, stick or A press
## focuses its first visible button (and does nothing else), so the pad can work it. B still
## backs out at once.
func _focus_first_button() -> bool:
	if not UiScreen.any_open() or get_viewport().gui_get_focus_owner() != null:
		return false
	var screen := _top_screen(get_tree().current_scene)
	var button := _first_button(screen) if screen else null
	if button == null:
		return false
	button.grab_focus()
	return true


## The last-opened screen still on screen, in tree order.
func _top_screen(node: Node) -> UiScreen:
	if node == null:
		return null
	var found: UiScreen = node if node is UiScreen and node.visible else null
	for child in node.get_children():
		var deeper := _top_screen(child)
		if deeper:
			found = deeper
	return found


func _first_button(node: Node) -> BaseButton:
	if node is BaseButton and node.is_visible_in_tree() and not node.disabled and node.focus_mode != Control.FOCUS_NONE:
		return node
	for child in node.get_children():
		var found := _first_button(child)
		if found:
			return found
	return null


## The first key or button bound to an action, as the player would name it: a pad button
## when the last input came from a pad (and the action has one), else the key or mouse button.
func key_text(action: String, keys_only := false) -> String:
	if not InputMap.has_action(action):
		return "—"
	if using_pad and not keys_only:
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				return PAD_NAMES.get(event.button_index, "Button %d" % event.button_index)
			if event is InputEventJoypadMotion:
				return AXIS_NAMES.get(event.axis, "Stick")
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			return OS.get_keycode_string(code)
		if event is InputEventMouseButton:
			return MOUSE_NAMES.get(event.button_index, "Mouse %d" % event.button_index)
	return "—"


func rebind(action: String, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		return
	_erase_keys(action)
	InputMap.action_add_event(action, event)
	if event is InputEventKey:
		bindings[action] = {"key": event.physical_keycode if event.physical_keycode != 0 else event.keycode}
	elif event is InputEventMouseButton:
		bindings[action] = {"mouse": event.button_index}
	save_settings()
	changed.emit()


func reset_controls() -> void:
	InputMap.load_from_project_settings()
	bindings.clear()
	save_settings()
	changed.emit()


func save_settings() -> void:
	var config := ConfigFile.new()
	for key in ["master_volume", "music_volume", "effects_volume", "fullscreen", "shake", "damage_numbers", "amber_telegraphs", "always_hints"]:
		config.set_value("settings", key, get(key))
	for action: String in bindings:
		config.set_value("bindings", action, bindings[action])
	config.save(path)


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	for key in ["master_volume", "music_volume", "effects_volume", "fullscreen", "shake", "damage_numbers", "amber_telegraphs", "always_hints"]:
		set(key, config.get_value("settings", key, get(key)))
	bindings.clear()
	if config.has_section("bindings"):
		for action in config.get_section_keys("bindings"):
			var saved: Dictionary = config.get_value("bindings", action)
			if not InputMap.has_action(action):
				continue
			var event: InputEvent
			if saved.has("key"):
				event = InputEventKey.new()
				event.physical_keycode = saved.key
			elif saved.has("mouse"):
				event = InputEventMouseButton.new()
				event.button_index = saved.mouse
			if event:
				_erase_keys(action)
				InputMap.action_add_event(action, event)
				bindings[action] = saved


## Drops an action's key and mouse events, keeping its pad buttons (rebinds are keys only).
func _erase_keys(action: String) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			InputMap.action_erase_event(action, event)
