class_name UiTheme
extends RefCounted
## Shared look for menus: soot-dark panels, iron borders, parchment text in IM Fell.

const FONT := preload("res://assets/fonts/IMFellEnglishSC-Regular.ttf")
const PARCHMENT := Color(0.88, 0.83, 0.7)
const DIM := Color(0.55, 0.52, 0.46)
const BLOOD := Color(0.62, 0.1, 0.06)
const TEAL := Color(0.45, 0.6, 0.58)
const OCHRE := Color(0.78, 0.6, 0.3)


static func make() -> Theme:
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 24
	theme.set_color("font_color", "Label", PARCHMENT)
	theme.set_color("font_color", "Button", PARCHMENT)
	theme.set_color("font_hover_color", "Button", Color(1, 0.93, 0.78))
	theme.set_color("font_disabled_color", "Button", Color(0.4, 0.38, 0.34))
	theme.set_stylebox("panel", "PanelContainer", _box(Color(0.06, 0.055, 0.05, 0.95), Color(0.36, 0.3, 0.24), 2, 24))
	theme.set_stylebox("normal", "Button", _box(Color(0.12, 0.1, 0.09), Color(0.32, 0.27, 0.22), 1, 10))
	theme.set_stylebox("hover", "Button", _box(Color(0.2, 0.15, 0.12), Color(0.62, 0.45, 0.28), 1, 10))
	theme.set_stylebox("pressed", "Button", _box(Color(0.26, 0.1, 0.07), Color(0.7, 0.3, 0.2), 1, 10))
	theme.set_stylebox("disabled", "Button", _box(Color(0.08, 0.075, 0.07), Color(0.2, 0.18, 0.16), 1, 10))
	theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), Color(0.75, 0.6, 0.35), 1, 10))
	return theme


static func label(text: String, size := 24, color := PARCHMENT) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node


static func button(text: String, on_press: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.pressed.connect(on_press)
	return node


## Shrinks a control to its content and centres it, once wrapped labels know their width
## (on the first layout pass they report a huge height).
static func center_later(control: Control) -> void:
	await control.get_tree().process_frame
	if not is_instance_valid(control):
		return
	control.size = Vector2.ZERO
	control.position = (control.get_viewport_rect().size - control.size) * 0.5


static func _box(fill: Color, border: Color, width: int, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_content_margin_all(margin)
	return box
