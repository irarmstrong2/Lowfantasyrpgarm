extends Node
## The look and words of a memory (frame 10a): the warm wash over the world, the title in the
## top left, the tracker in the top right, and the teller's narration along the bottom.
## The HUD (vitals, key hints) stays above the wash and keeps its own colours.

const SHADER := preload("res://shaders/memory.gdshader")
const WARM := Color(0.96, 0.92, 0.82)
const GOLD := Color(0.79, 0.71, 0.54)
const PALE := Color(0.95, 0.89, 0.74)

var _wash: ColorRect
var _words: CanvasLayer
var _head: Control
var _tracker: Control
var _tracker_title: Label
var _tracker_step: Label
var _tracker_count: Label
var _line: Label
var _fade: ColorRect
var _line_tween: Tween


func open(title: String, telling: String) -> void:
	var under := CanvasLayer.new()
	under.layer = -1
	add_child(under)
	_wash = ColorRect.new()
	_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = SHADER
	_wash.material = material
	under.add_child(_wash)

	_words = CanvasLayer.new()
	_words.layer = 6
	add_child(_words)
	var head := VBoxContainer.new()
	head.position = Vector2(40, 32)
	head.add_theme_constant_override("separation", 4)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_shadowed(UiTheme.text(title, 30, PALE, "sc", false)))
	head.add_child(_shadowed(UiTheme.text(telling, 21, GOLD, "italic", false)))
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
	_tracker_step = _shadowed(UiTheme.text("", 21, Color(0.85, 0.77, 0.6), "body", false))
	step.add_child(_tracker_step)
	_tracker_count = _shadowed(UiTheme.text("", 21, UiTheme.OCHRE, "body", false))
	step.add_child(_tracker_count)
	tracker.add_child(step)
	_words.add_child(tracker)
	_tracker = tracker

	_line = UiTheme.text("", 32, WARM, "italic")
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
	_fade.color = Color(0.03, 0.022, 0.015, 0.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_child(_fade)


func set_tracker(title: String, step: String, count := "") -> void:
	_tracker_title.text = title
	_tracker_step.text = step
	_tracker_count.text = count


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


## The screen goes to warm black over `seconds`. Await it.
func fade_out(seconds := 1.6) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, seconds)
	await tween.finished


func _shadowed(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return label
