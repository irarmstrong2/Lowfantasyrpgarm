extends UiScreen
## The dialogue window (frame 4 of docs/mockups): portrait, name plate, typed text and
## numbered choices. start(resource, cue) runs a conversation through Dialogue Manager and
## the window frees itself when it ends. Choices tagged [#remembered] say so.
## Choices tagged [#effect=id] carry a line of what they change under them (frame 6 of
## docs/mockups/cycle4.html: FactionData.CHOICES), and the window grows a little to fit.

signal finished

## A speaker's portrait and role, and the name on the plate when it isn't the speaker's own.
const SPEAKERS := {
	"Pell": {"portrait": "pell", "role": "baker, the Low Town bread line"},
	"Brenner": {"portrait": "brenner", "role": "Sergeant Hask Brenner"},
	"Smith": {"portrait": "smith", "role": "the Quays forge"},
	"Nell": {"portrait": "nell", "role": "dock thief, out of the pens"},
	"Guard": {"portrait": "gaoler", "role": "Varn gaoler"},
	"Arlan": {"portrait": "arlan", "role": "palace guard, taken alive"},
	"Oddo": {"portrait": "oddo", "role": "conscript of the wall"},
	"Ravel": {"portrait": "ravel", "role": "palace physician, in hiding", "name": "Master Ravel"},
	"Coss": {"portrait": "coss", "role": "secretary to Alderwoman Orlo, of the Old Council", "name": "Master Ilian Coss"},
	"Wick": {"portrait": "wick", "role": "runner for Mother Grist, the Tallow Men"},
}
## Where the window sits, and where it grows to when choices carry effect lines.
const FRAME_AT := Vector2(110, 530)
const FRAME_SIZE := Vector2(1380, 320)
const GROWN_AT := Vector2(110, 462)
const GROWN_SIZE := Vector2(1380, 390)
## Letters typed per second.
const TYPE_SPEED := 48.0

var _resource: Resource
var _states: Array = []
var _line: RefCounted
var _typing := false
var _tween: Tween
var _speaker := ""
var _choices: Array = []
## True while the next line is being fetched (mutations can take a moment).
var _waiting := false

var _portrait_slot: Control
var _name: Label
var _role: Label
var _text: RichTextLabel
var _choice_box: VBoxContainer
var _hint: Control
var _frame: Control
var _grown := false


func _init() -> void:
	super()
	closes_on_cancel = false
	layer = 25


func start(resource: Resource, cue := "start", extra_states: Array = []) -> void:
	_resource = resource
	_states = [self] + extra_states
	_build()
	_show(await _resource.get_next_dialogue_line(cue, _states))


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.make()
	add_child(root)
	var fade := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.set_color(0, Color(0.024, 0.02, 0.016, 0.0))
	gradient.gradient.set_color(1, Color(0.024, 0.02, 0.016, 0.92))
	gradient.fill_from = Vector2(0, 0.35)
	gradient.fill_to = Vector2(0, 1)
	fade.texture = gradient
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)

	var frame := UiTheme.panel(28)
	place(frame, Vector2(110, 530), Vector2(1380, 320))
	root.add_child(frame)
	_frame = frame
	frame.resized.connect(_keep_bottom)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	frame.add_child(row)
	_portrait_slot = Control.new()
	_portrait_slot.custom_minimum_size = Vector2(250, 250)
	row.add_child(_portrait_slot)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	var plate := HBoxContainer.new()
	plate.add_theme_constant_override("separation", 16)
	column.add_child(plate)
	_name = UiTheme.text("", 36, UiTheme.PARCHMENT, "sc", false)
	plate.add_child(_name)
	_role = UiTheme.text("", 21, UiTheme.DIM, "italic", false)
	_role.size_flags_vertical = Control.SIZE_SHRINK_END
	plate.add_child(_role)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.add_child(spacer)
	_hint = UiTheme.key_hint("Space", "next", 17)
	plate.add_child(_hint)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(1000, 0)
	_text.add_theme_font_override("normal_font", UiTheme.BODY)
	_text.add_theme_font_override("italics_font", UiTheme.ITALIC)
	_text.add_theme_font_size_override("normal_font_size", 31)
	_text.add_theme_font_size_override("italics_font_size", 31)
	_text.add_theme_color_override("default_color", UiTheme.PARCHMENT)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_text)
	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 6)
	column.add_child(_choice_box)


func _show(line: RefCounted) -> void:
	if line == null:
		finished.emit()
		close()
		return
	_line = line
	var who: String = line.character
	if who != _speaker:
		_speaker = who
		var known: Dictionary = SPEAKERS.get(who, {"portrait": "", "role": ""})
		for child in _portrait_slot.get_children():
			child.queue_free()
		_portrait_slot.add_child(UiTheme.portrait(known.portrait, 250))
		_name.text = known.get("name", who)
		_role.text = known.role
	_grow(_has_effects(line))
	for child in _choice_box.get_children():
		child.queue_free()
	_choices.clear()
	_text.text = line.text
	_text.visible_ratio = 0.0
	_typing = true
	_hint.visible = false
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_text, "visible_ratio", 1.0, maxf(0.15, line.text.length() / TYPE_SPEED))
	_tween.finished.connect(_typed)


func _typed() -> void:
	_typing = false
	_text.visible_ratio = 1.0
	for response in _line.responses:
		if response.is_allowed:
			_choices.append(response)
	_hint.visible = _choices.is_empty()
	for i in _choices.size():
		var response = _choices[i]
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0, 44)
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(0.165, 0.13, 0.094)
		hover.border_color = UiTheme.OCHRE
		hover.border_width_left = 3
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.position = Vector2(12, 5)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(UiTheme.key(str(i + 1)))
		row.add_child(UiTheme.text(response.text, 25, UiTheme.PARCHMENT, "body", false))
		if response.has_tag("remembered"):
			row.add_child(UiTheme.text("%s will remember this" % _speaker, 18, UiTheme.OCHRE, "italic", false))
		button.add_child(row)
		_add_effect(button, row, response)
		button.pressed.connect(_choose.bind(i))
		_choice_box.add_child(button)


func _choose(index: int) -> void:
	if index < _choices.size():
		_next(_choices[index].next_id)


func _next(id: String) -> void:
	if _waiting:
		return
	_waiting = true
	var line: RefCounted = await _resource.get_next_dialogue_line(id, _states)
	_waiting = false
	_show(line)


## What Space does, for tests and the bot: finish typing the line, or move on, taking
## choice `choice` when the line offers choices.
func advance(choice := 0) -> void:
	if _closing or _line == null or _waiting:
		return
	if _typing:
		_tween.kill()
		_typed()
	elif not _choices.is_empty():
		_choose(mini(choice, _choices.size() - 1))
	else:
		_next(_line.next_id)


func _unhandled_input(event: InputEvent) -> void:
	if _closing or _line == null:
		return
	var pressed_key: bool = event is InputEventKey and event.pressed and not event.echo
	if pressed_key and not _typing and event.keycode >= KEY_1 and event.keycode <= KEY_9:
		get_viewport().set_input_as_handled()
		_choose(event.keycode - KEY_1)
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("ui_accept") or (click and _choices.is_empty()):
		get_viewport().set_input_as_handled()
		if _typing:
			_tween.kill()
			_typed()
		elif _choices.is_empty():
			_next(_line.next_id)


# --- Effect lines (frame 6 of docs/mockups/cycle4.html) ----------------------------------------

func _has_effects(line: RefCounted) -> bool:
	return line.responses.any(func(response) -> bool: return response.is_allowed and response.has_tag("effect"))


## Grows the window upward for choices with effect lines, and back for ones without.
func _grow(on: bool) -> void:
	if _grown and not on:
		# Out of a grown line: its choices go now, not at the frame's end, so the window can
		# come back down to its usual size.
		for child in _choice_box.get_children():
			_choice_box.remove_child(child)
			child.queue_free()
	_grown = on
	place(_frame, GROWN_AT if on else FRAME_AT, GROWN_SIZE if on else FRAME_SIZE)


## The window keeps its foot where it was and grows up past its usual top if it must (a long
## line with four choices), so it never runs off the bottom of the screen.
## A choice line can't hold a colon: Dialogue Manager reads what's before it as the speaker's name.
func _keep_bottom() -> void:
	var at: Vector2 = GROWN_AT if _grown else FRAME_AT
	var size: Vector2 = GROWN_SIZE if _grown else FRAME_SIZE
	_frame.position.y = minf(at.y, at.y + size.y - _frame.size.y)


## A choice tagged [#effect=id]: the choice's words over a small line of what it changes,
## "+40 coin a week · The Council: +1 · The people: −1", with the changes coloured.
func _add_effect(button: Button, row: HBoxContainer, response) -> void:
	if not response.has_tag("effect"):
		return
	var parts := FactionData.effect_parts(response.get_tag_value("effect"), Campaign.stipend())
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var first := HBoxContainer.new()
	first.add_theme_constant_override("separation", 14)
	first.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in row.get_children().slice(1):
		row.remove_child(child)
		first.add_child(child)
	words.add_child(first)
	var effect := HBoxContainer.new()
	effect.add_theme_constant_override("separation", 7)
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in parts.size():
		if i > 0:
			effect.add_child(UiTheme.text("·", 17, UiTheme.DIM, "sc", false))
		effect.add_child(UiTheme.text(parts[i].text, 17, UiTheme.DIM, "sc", false))
		if parts[i].has("value"):
			effect.add_child(UiTheme.text(parts[i].value, 17, FactionMarks.UP if parts[i].up else FactionMarks.DOWN, "sc", false))
	words.add_child(effect)
	row.add_child(words)
	row.get_child(0).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	button.custom_minimum_size.y = 60
