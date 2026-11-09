class_name FactionMarks
extends RefCounted
## Drawing for reprisals and factions in the journal (frames 4 and 6 of docs/mockups/cycle4.html):
## ochre stripes over teal for a contested district, its label on the city map, the City page's
## hold line, the legend's swatch, and a faction's standing bar from −3 to +3.

const STRIPE_TEAL := Color("23403b")
const STRIPE_OCHRE := Color("8d6a32")
## The stripes repeat every 14 px, 6 of them ochre, measured square to the stripe.
const STRIPE_PERIOD := 14.0
const STRIPE_WIDTH := 6.0
const NAME_LIGHT := Color("f0e6c8")
const CONTESTED_TEXT := Color("e8b866")
const BACKING := Color("0f0d0c")
const UP := Color("73998f")
const DOWN := Color("d0603e")


## Fills a convex polygon with ochre stripes over teal, slanting up to the right.
static func stripes(canvas: CanvasItem, polygon: PackedVector2Array) -> void:
	canvas.draw_colored_polygon(polygon, STRIPE_TEAL)
	var box := Rect2(polygon[0], Vector2.ZERO)
	for point in polygon:
		box = box.expand(point)
	var step := STRIPE_PERIOD * sqrt(2.0)
	var band := STRIPE_WIDTH * sqrt(2.0)
	var top := box.position.y
	var bottom := box.end.y
	# Each stripe is a band of constant x + y, anchored to the canvas so neighbours line up.
	var c := floorf((box.position.x + top) / step) * step
	while c < box.end.x + bottom:
		var strip := PackedVector2Array([Vector2(c - top, top), Vector2(c + band - top, top),
			Vector2(c + band - bottom, bottom), Vector2(c - bottom, bottom)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(polygon, strip):
			canvas.draw_colored_polygon(piece, STRIPE_OCHRE)
		c += step


## A contested district on the city map: stripes and its edge, its name over a dark outline,
## "Contested", and its Hold pips (the one taken back) on dark squares.
static func contested_district(canvas: CanvasItem, quad: PackedVector2Array, name: String, room: float,
		font_size: int, hold: int, selected: bool) -> void:
	stripes(canvas, quad)
	var edge := quad.duplicate()
	edge.append(quad[0])
	canvas.draw_polyline(edge, UiTheme.OCHRE, 3.0 if selected else 1.5)
	var mid := (quad[0] + quad[1] + quad[2] + quad[3]) / 4.0
	var font: Font = UiTheme.FONT
	var name_at := Vector2(mid.x - room / 2, mid.y - 16)
	canvas.draw_string_outline(font, name_at, name, HORIZONTAL_ALIGNMENT_CENTER, room, font_size, 5, BACKING)
	canvas.draw_string(font, name_at, name, HORIZONTAL_ALIGNMENT_CENTER, room, font_size, NAME_LIGHT)
	var tag_at := Vector2(mid.x - room / 2, mid.y + 8)
	canvas.draw_string_outline(font, tag_at, "Contested", HORIZONTAL_ALIGNMENT_CENTER, room, 16, 5, BACKING)
	canvas.draw_string(font, tag_at, "Contested", HORIZONTAL_ALIGNMENT_CENTER, room, 16, CONTESTED_TEXT)
	for p in 3:
		var r := Rect2(mid.x - 27 + p * 20, mid.y + 20, 14, 14)
		canvas.draw_rect(r.grow(2), BACKING)
		if p < hold:
			canvas.draw_rect(r, UiTheme.OCHRE)
		else:
			canvas.draw_rect(r, UiTheme.TEAL, false, 1.5)


## The City page's hold line for a contested district: "Contested", its pips, "Varn hold 1".
static func contested_hold(hold: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(UiTheme.text("Contested", 22, UiTheme.OCHRE, "body", false))
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 5)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in 3:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(14, 14)
		var box := StyleBoxFlat.new()
		box.bg_color = UiTheme.OCHRE if i < hold else Color(0, 0, 0, 0)
		box.border_color = UiTheme.OCHRE if i < hold else UiTheme.TEAL
		box.set_border_width_all(1)
		pip.add_theme_stylebox_override("panel", box)
		pips.add_child(pip)
	row.add_child(pips)
	var note := UiTheme.text("Varn hold %d" % hold, 19, UiTheme.DIM, "body", false)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(note)
	return row


## A legend row: the stripes' swatch, then what they mean.
static func legend_row(words: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var swatch := Swatch.new()
	swatch.custom_minimum_size = Vector2(54, 14)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)
	row.add_child(UiTheme.text(words, 19, UiTheme.OCHRE, "body", false))
	return row


## The −3, 0 and +3 under the faction bars.
static func scale_row(width: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = width
	for i in 3:
		var mark := UiTheme.text(["−3", "0", "+3"][i], 14, Color("7d7464"), "sc", false)
		mark.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][i]
		mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(mark)
	return row


## The legend's swatch of contested stripes.
class Swatch extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		FactionMarks.stripes(self, PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)]))
		draw_rect(r, Color("6d5c48"), false, 1.0)


## A faction's standing: a bar from −3 to +3 with its middle marked, filled out from the middle,
## teal for good terms and rust for bad.
class Balance extends Control:
	var value := 0

	func _init(start := 0, width := 420.0) -> void:
		value = start
		custom_minimum_size = Vector2(width, 12)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("0a0908"))
		for i in range(1, 6):
			var x := roundf(w * i / 6.0)
			draw_line(Vector2(x, 1), Vector2(x, h - 1), Color("2a231c"), 1.0)
		var half := w * 0.5
		var length := w * absf(value) / 6.0
		if value > 0:
			draw_rect(Rect2(half, 1, length, h - 2), FactionMarks.UP)
		elif value < 0:
			draw_rect(Rect2(half - length, 1, length, h - 2), Color("b5462f"))
		draw_rect(Rect2(0, 0, w, h), Color("3c3229"), false, 1.0)
		draw_rect(Rect2(half - 1, -5, 2, h + 10), Color("9a8a70"))
