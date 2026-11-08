extends Node
## The look and words of a memory (frame 10a): the warm wash over the world, the title in the
## top left, the tracker in the top right, and the teller's narration along the bottom.
## The HUD (vitals, key hints) stays above the wash and keeps its own colours.
## open()'s `look` is "warm" (as the teller tells it) or "cold" (as it was: grey-blue, washed
## out and harder, with no warm lift). The honest telling can also keep a tally under the
## tracker (show_tally).

const SHADER := preload("res://shaders/memory.gdshader")
const WARM := Color(0.96, 0.92, 0.82)
const GOLD := Color(0.79, 0.71, 0.54)
const PALE := Color(0.95, 0.89, 0.74)
## Per look: the words' colours, the fade's black, and the wash's shader settings (none for
## warm, which is the shader's defaults).
const LOOKS := {
	"warm": {"title": PALE, "telling": GOLD, "step": Color(0.85, 0.77, 0.6), "line": WARM,
		"dark": Color(0.03, 0.022, 0.015), "wash": {}},
	"cold": {"title": Color(0.86, 0.89, 0.92), "telling": Color(0.6, 0.67, 0.74), "step": Color(0.74, 0.78, 0.83),
		"line": Color(0.89, 0.92, 0.95), "dark": Color(0.012, 0.017, 0.024),
		"wash": {"warmth": 0.0, "lift": 0.26, "saturation": 0.28, "tint": Vector3(0.83, 0.93, 1.11),
			"contrast": 1.25, "roll_off": 0.65, "edge_blur": 1.4, "vignette": 0.66, "grain": 0.06}},
}

var look := "warm"

var _wash: ColorRect
var _words: CanvasLayer
var _head: Control
var _tracker: Control
var _tracker_title: Label
var _tracker_step: Label
var _tracker_count: Label
var _tally: Label
var _line: Label
var _fade: ColorRect
var _line_tween: Tween


func open(title: String, telling: String, new_look := "warm") -> void:
	look = new_look if LOOKS.has(new_look) else "warm"
	var colours: Dictionary = LOOKS[look]
	var under := CanvasLayer.new()
	under.layer = -1
	add_child(under)
	_wash = ColorRect.new()
	_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = SHADER
	for setting: String in colours.wash:
		material.set_shader_parameter(setting, colours.wash[setting])
	_wash.material = material
	under.add_child(_wash)

	_words = CanvasLayer.new()
	_words.layer = 6
	add_child(_words)
	var head := VBoxContainer.new()
	head.position = Vector2(40, 32)
	head.add_theme_constant_override("separation", 4)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_shadowed(UiTheme.text(title, 30, colours.title, "sc", false)))
	head.add_child(_shadowed(UiTheme.text(telling, 21, colours.telling, "italic", false)))
	_words.add_child(head)
	_head = head

	var tracker := VBoxContainer.new()
	tracker.add_theme_constant_override("separation", 6)
	tracker.position = Vector2(1600 - 40 - 520, 36)
	tracker.custom_minimum_size.x = 520
	tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker_title = _shadowed(UiTheme.text("", 23, PALE, "sc", false))
	_tracker_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tracker.add_child(_tracker_title)
	var step := HBoxContainer.new()
	step.alignment = BoxContainer.ALIGNMENT_END
	step.add_theme_constant_override("separation", 10)
	_tracker_step = _shadowed(UiTheme.text("", 21, colours.step, "body", false))
	step.add_child(_tracker_step)
	_tracker_count = _shadowed(UiTheme.text("", 21, UiTheme.OCHRE, "body", false))
	step.add_child(_tracker_count)
	tracker.add_child(step)
	_words.add_child(tracker)
	_tracker = tracker

	_line = UiTheme.text("", 32, colours.line, "italic")
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.position = Vector2(300, 660)
	_line.custom_minimum_size = Vector2(1000, 0)
	_line.size = Vector2(1000, 120)
	_line.add_theme_constant_override("outline_size", 8)
	_line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_line.add_theme_constant_override("shadow_offset_y", 2)
	_line.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_line.modulate.a = 0.0
	_words.add_child(_line)

	_fade = ColorRect.new()
	_fade.color = Color(colours.dark, 0.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_child(_fade)


func set_tracker(title: String, step: String, count := "") -> void:
	_tracker_title.text = title
	_tracker_step.text = step
	_tracker_count.text = count


## A running count under the tracker ("In his coat: 95 crowns"), with what was just added
## ("+40 crowns") rising beneath it and fading. An empty `total` takes the count away.
func show_tally(total: String, added := "") -> void:
	if _tally == null:
		_tally = _shadowed(UiTheme.text("", 21, UiTheme.OCHRE, "body", false))
		_tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_tracker.add_child(_tally)
	_tally.text = total
	_tally.visible = total != ""
	if added == "":
		return
	var pop := _shadowed(UiTheme.text(added, 28, UiTheme.OCHRE, "sc", false))
	pop.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pop.custom_minimum_size.x = 520
	pop.position = Vector2(1600 - 40 - 520, 168)
	pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_child(pop)
	var tween := pop.create_tween()
	tween.tween_property(pop, "position:y", 146.0, 1.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(pop, "modulate:a", 0.0, 0.7).set_delay(1.3)
	tween.tween_callback(pop.queue_free)


## What the tally says now ("" if there is none), for tests.
func tally_text() -> String:
	return _tally.text if _tally else ""


## Shows a line of narration long enough to read, then fades it. Await it to wait for the end.
func say(line: String, seconds := -1.0) -> void:
	if seconds <= 0.0:
		seconds = 2.2 + line.length() * 0.05
	if _line_tween:
		_line_tween.kill()
	_line.text = "\"%s\"" % line
	_line_tween = create_tween()
	_line_tween.tween_property(_line, "modulate:a", 1.0, 0.35)
	_line_tween.tween_interval(seconds)
	_line_tween.tween_property(_line, "modulate:a", 0.0, 0.5)
	await _line_tween.finished


## Hides the title, tracker and narration (before a snapshot of the scene).
func hide_text() -> void:
	_head.visible = false
	_tracker.visible = false
	_line.visible = false


## The screen goes to black (the look's: warm or cold) over `seconds`. Await it.
func fade_out(seconds := 1.6) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, seconds)
	await tween.finished


func _shadowed(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return label
