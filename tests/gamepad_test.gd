extends SceneTree
## Headless checks for the default gamepad layout (Settings.PAD_NAMES): every rebindable action,
## pause, aim and the screens' accept / cancel have a pad event; no two gameplay actions share
## one (except Back: the raid map in a raid, the journal elsewhere); a pad trigger and button
## drive the actions through Input; the left stick moves in analog, not snapped; prompts
## (Settings.key_text) name pad buttons after pad input and keys again after the keyboard; and
## a key rebind keeps the action's pad button.
## Run: godot --headless --path . -s res://tests/gamepad_test.gd

const EXTRA := ["pause", "aim_up", "aim_down", "aim_left", "aim_right", "ui_accept", "ui_cancel"]
const SHARED_OK := [["journal", "raid_map"]]

var failures: Array[String] = []
var settings: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	settings = root.get_node("Settings")
	settings.path = "user://gamepad_test_settings.cfg"
	_bindings()
	await _drive()
	await _prompts()
	_rebind_keeps_pad()
	settings.reset_controls()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.path))

	if failures.is_empty():
		print("GAMEPAD TEST PASSED")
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


func _pad_events(action: String) -> Array:
	return InputMap.action_get_events(action).filter(func(e: InputEvent) -> bool:
		return e is InputEventJoypadButton or e is InputEventJoypadMotion)


func _event_id(event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		return "button %d" % event.button_index
	return "axis %d %s" % [event.axis, "+" if event.axis_value > 0.0 else "-"]


func _bindings() -> void:
	var actions: Array = []
	for pair in settings.ACTIONS:
		actions.append(pair[0])
	actions.append_array(EXTRA)
	var owner := {}
	for action: String in actions:
		var pads := _pad_events(action)
		_expect(not pads.is_empty(), "%s has a gamepad binding" % action)
		if action.begins_with("ui_"):
			continue
		for event in pads:
			var id := _event_id(event)
			if owner.has(id):
				var pair := [owner[id], action]
				pair.sort()
				_expect(pair in SHARED_OK, "%s and %s share %s" % [pair[0], pair[1], id])
			owner[id] = action
	_expect(InputMap.action_get_deadzone("move_left") >= 0.2 and InputMap.action_get_deadzone("move_left") <= 0.25,
		"stick deadzone is 0.2-0.25 (%.2f)" % InputMap.action_get_deadzone("move_left"))
	# Keyboard defaults survive the ui_accept / ui_cancel overrides.
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	_expect(InputMap.event_is_action(enter, "ui_accept") and InputMap.event_is_action(escape, "ui_cancel"), "Enter and Esc still accept and cancel")


func _axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _drive() -> void:
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _frames(2)
	_expect(Input.is_action_pressed("attack"), "RT pressed holds attack")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _frames(2)
	_expect(not Input.is_action_pressed("attack"), "RT let go releases attack")
	_button(JOY_BUTTON_A, true)
	await _frames(2)
	_expect(Input.is_action_pressed("dodge"), "A press is the roll")
	_button(JOY_BUTTON_A, false)
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _frames(2)
	_expect(Input.is_action_pressed("shove") and not Input.is_action_pressed("dodge"), "RB is the shove, and A is let go")
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	# Analog: a stick half over walks at part speed, at an angle, not snapped to 8 ways.
	_axis(JOY_AXIS_LEFT_X, 0.6)
	_axis(JOY_AXIS_LEFT_Y, -0.3)
	await _frames(2)
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_expect(move.length() > 0.3 and move.length() < 0.95 and absf(move.angle() - Vector2(0.6, -0.3).angle()) < 0.05,
		"left stick moves in analog (%s)" % move)
	_axis(JOY_AXIS_LEFT_X, 0.1)
	_axis(JOY_AXIS_LEFT_Y, 0.1)
	await _frames(2)
	_expect(Input.get_vector("move_left", "move_right", "move_up", "move_down") == Vector2.ZERO, "a drifting stick (0.1) doesn't move")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_axis(JOY_AXIS_RIGHT_X, 1.0)
	await _frames(2)
	_expect(Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down").x > 0.9, "right stick aims")
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	await _frames(2)


func _prompts() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await _frames(2)
	_expect(not settings.using_pad and settings.key_text("attack") == "Left mouse" and settings.key_text("shove") == "F",
		"after the keyboard, prompts name keys (%s, %s)" % [settings.key_text("attack"), settings.key_text("shove")])
	_button(JOY_BUTTON_X, true)
	_button(JOY_BUTTON_X, false)
	await _frames(2)
	_expect(settings.using_pad, "a pad button marks the pad as in use")
	var named := [settings.key_text("attack"), settings.key_text("shove"), settings.key_text("dodge"), settings.key_text("lock_on"), settings.key_text("throw")]
	_expect(named == ["RT", "RB", "A", "R3", "D-pad right"], "after the pad, prompts name pad buttons (%s)" % [named])
	_expect(settings.key_text("shove", true) == "F", "the settings list still names keys (%s)" % settings.key_text("shove", true))
	var words: String = load("res://scripts/ui/move_words.gd").keys_text(["Lock on with", "lock_on", "then", "shove"])
	_expect(words == "Lock on with R3 then RB", "move cards name pad buttons (%s)" % words)
	Input.parse_input_event(key)
	await _frames(2)
	_expect(not settings.using_pad and settings.key_text("attack") == "Left mouse", "back on the keyboard, prompts name keys again")


func _rebind_keeps_pad() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_H
	settings.rebind("shove", key)
	var events := InputMap.action_get_events("shove")
	_expect(events.size() == 2 and events.any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_RIGHT_SHOULDER),
		"rebinding a key keeps the pad button (%d events)" % events.size())
	_expect(settings.key_text("shove") == "H", "the new key shows (%s)" % settings.key_text("shove"))
