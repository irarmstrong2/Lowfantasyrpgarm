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

var path := PATH
var master_volume := 0.8
var music_volume := 0.6
var effects_volume := 0.9
var fullscreen := false
var shake := 1.0
var damage_numbers := true
var amber_telegraphs := false
## action -> event description ({"key": physical keycode} or {"mouse": button}), for rebinds only.
var bindings := {}


func _ready() -> void:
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


## The first key or button bound to an action, as the player would name it.
func key_text(action: String) -> String:
	if not InputMap.has_action(action):
		return "—"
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
	InputMap.action_erase_events(action)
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
	for key in ["master_volume", "music_volume", "effects_volume", "fullscreen", "shake", "damage_numbers", "amber_telegraphs"]:
		config.set_value("settings", key, get(key))
	for action: String in bindings:
		config.set_value("bindings", action, bindings[action])
	config.save(path)


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	for key in ["master_volume", "music_volume", "effects_volume", "fullscreen", "shake", "damage_numbers", "amber_telegraphs"]:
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
				InputMap.action_erase_events(action)
				InputMap.action_add_event(action, event)
				bindings[action] = saved
