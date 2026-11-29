class_name UiTheme
extends RefCounted
## Shared look for menus: soot-dark panels, iron borders, parchment text in IM Fell.

const FONT := preload("res://assets/fonts/IMFellEnglishSC-Regular.ttf")
const BODY := preload("res://assets/fonts/IMFellEnglish-Regular.ttf")
const ITALIC := preload("res://assets/fonts/IMFellEnglish-Italic.ttf")
const ROUND := preload("res://shaders/round_portrait.gdshader")
const BLUR := preload("res://shaders/menu_blur.gdshader")
const PARCHMENT := Color(0.88, 0.83, 0.7)
const DIM := Color(0.55, 0.52, 0.46)
const BLOOD := Color(0.62, 0.1, 0.06)
const TEAL := Color(0.45, 0.6, 0.58)
const OCHRE := Color(0.78, 0.6, 0.3)
const IRON := Color(0.36, 0.3, 0.24)
const INK := Color(0.16, 0.13, 0.09)
const PAPER := Color(0.85, 0.79, 0.63)
## A move on the crew board (cycle 9): rust, so a move never reads as a stat skill.
const RUST := Color("cf6a45")
const RUST_FILL := Color("6e2a1c")
const RUST_EDGE := Color("e08a62")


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


# --- The story/quest screens' kit (see docs/mockups) -------------------------------

## Text in one of the three faces: "sc" (small caps, labels and titles), "body", "italic".
static func text(content: String, size := 24, color := PARCHMENT, face := "body", wrap := true) -> Label:
	var node := Label.new()
	node.text = content
	node.add_theme_font_override("font", {"sc": FONT, "italic": ITALIC}.get(face, BODY))
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node


## A keycap, e.g. key("Space").
static func key(content: String, size := 17) -> PanelContainer:
	var cap := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.11, 0.1, 0.08)
	box.border_color = Color(0.43, 0.36, 0.28)
	box.set_border_width_all(1)
	box.border_width_bottom = 3
	box.set_corner_radius_all(4)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 1
	box.content_margin_bottom = 2
	cap.add_theme_stylebox_override("panel", box)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := text(content, size, PARCHMENT, "sc", false)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(label)
	return cap


## A keycap followed by what it does, e.g. key_hint("Space", "roll").
static func key_hint(key_text: String, action_text: String, size := 18, color := DIM) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(key(key_text, size - 1))
	row.add_child(text(action_text, size, color, "sc", false))
	return row


## Hold pips: `filled` of `total` squares, teal outlines once a district is free.
static func pips(filled: int, total := 3, free := false, size := 14) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in total:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(size, size)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var box := StyleBoxFlat.new()
		box.bg_color = OCHRE if i < filled else Color(0, 0, 0, 0)
		box.border_color = TEAL if free else OCHRE
		box.set_border_width_all(1)
		pip.add_theme_stylebox_override("panel", box)
		row.add_child(pip)
	return row


## The diamond that marks a quest: "main" (filled gold), "side" (teal outline), "done" (grey).
static func diamond(kind := "main", size := 14.0) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(size * 1.5, size * 1.5)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gem := Panel.new()
	gem.size = Vector2(size, size)
	gem.position = Vector2(size * 0.25, size * 0.25)
	gem.pivot_offset = Vector2(size, size) * 0.5
	gem.rotation = PI / 4.0
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	var colour: Color = {"main": OCHRE, "side": TEAL}.get(kind, Color(0.35, 0.32, 0.27))
	box.bg_color = colour if kind != "side" else Color(0, 0, 0, 0)
	box.border_color = colour
	box.set_border_width_all(2)
	gem.add_theme_stylebox_override("panel", box)
	holder.add_child(gem)
	return holder


## A bar for health, stamina, experience or standing. Update it with set_bar().
static func bar(fraction: float, fill: Color, width: float, height: float) -> Control:
	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(width, height)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.04, 0.035, 0.03)
	back.border_color = Color(0.24, 0.2, 0.16)
	back.set_border_width_all(1)
	frame.add_theme_stylebox_override("panel", back)
	var bar_fill := ColorRect.new()
	bar_fill.name = "Fill"
	bar_fill.color = fill
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_fill.position = Vector2(1, 1)
	frame.add_child(bar_fill)
	set_bar(frame, fraction)
	return frame


static func set_bar(frame: Control, fraction: float) -> void:
	var bar_fill: ColorRect = frame.get_node("Fill")
	var inner := frame.custom_minimum_size - Vector2(2, 2)
	bar_fill.size = Vector2(inner.x * clampf(fraction, 0.0, 1.0), inner.y)


## A thin iron rule across a column.
static func rule(width := 0.0) -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.36, 0.3, 0.24, 0.8)
	line.custom_minimum_size = Vector2(width, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## A soot panel with an iron edge, as in every mockup frame.
static func panel(margin := 24) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", _box(Color(0.063, 0.055, 0.047, 0.95), Color(0.36, 0.3, 0.24), 1, margin))
	return node


## A button with a keycap inside it, e.g. key_button("Enter", "Send Brenner", ...).
static func key_button(key_text: String, label_text: String, on_press: Callable, primary := false) -> Button:
	var node := Button.new()
	node.pressed.connect(on_press)
	if primary:
		node.add_theme_stylebox_override("normal", _box(Color(0.17, 0.13, 0.09), OCHRE, 1, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if key_text != "":
		row.add_child(key(key_text))
	row.add_child(text(label_text, 24, PARCHMENT, "sc", false))
	node.add_child(row)
	row.position = Vector2(18, 9)
	# Labels only measure with their own font once they're in the tree, so fit again then.
	var fit := func() -> void: node.custom_minimum_size = row.get_combined_minimum_size() + Vector2(36, 18)
	fit.call()
	row.minimum_size_changed.connect(fit)
	return node


## A portrait from assets/ui/portraits, square or round; a silhouette when there's none.
static func portrait(id: String, size: float, round := false) -> Control:
	var path := "res://assets/ui/portraits/%s.jpg" % id
	if id == "" or not ResourceLoader.exists(path):
		var shade := Panel.new()
		shade.custom_minimum_size = Vector2(size, size)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.08, 0.07, 0.055)
		box.border_color = Color(0.36, 0.3, 0.24)
		box.set_border_width_all(2)
		if round:
			box.set_corner_radius_all(int(size))
		shade.add_theme_stylebox_override("panel", box)
		var mark := text("?", int(size * 0.45), Color(0.3, 0.27, 0.23), "sc", false)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		shade.add_child(mark)
		return shade
	var image := TextureRect.new()
	image.texture = load(path)
	image.custom_minimum_size = Vector2(size, size)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if round:
		var mat := ShaderMaterial.new()
		mat.shader = ROUND
		image.material = mat
	else:
		var frame := Panel.new()
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var edge := StyleBoxFlat.new()
		edge.bg_color = Color(0, 0, 0, 0)
		edge.border_color = Color(0.36, 0.3, 0.24)
		edge.set_border_width_all(2)
		frame.add_theme_stylebox_override("panel", edge)
		image.add_child(frame)
	return image


## Full-screen image behind a menu: a game render, darkened and optionally blurred.
static func backdrop(path: String, dim := 0.45, blur := true) -> TextureRect:
	var image := TextureRect.new()
	image.texture = load(path)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.modulate = Color(dim, dim, dim)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if blur:
		var mat := ShaderMaterial.new()
		mat.shader = BLUR
		image.material = mat
	return image


static func _box(fill: Color, border: Color, width: int, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_content_margin_all(margin)
	return box
