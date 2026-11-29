extends Control
## Crossed blades, the mark of a move (docs/mockups/cycle9.html): on a move's node on the crew
## board, on its card's tag and on the Moves line. Drawn in lines, like the mockup's.

const LINES := [
	[Vector2(4, 4), Vector2(15.5, 15.5)], [Vector2(13, 18.5), Vector2(18.5, 13)], [Vector2(16.5, 16.5), Vector2(20, 20)],
	[Vector2(20, 4), Vector2(8.5, 15.5)], [Vector2(11, 18.5), Vector2(5.5, 13)], [Vector2(7.5, 16.5), Vector2(4, 20)],
]

var colour := UiTheme.RUST


func _init(side := 18.0, ink := UiTheme.RUST) -> void:
	colour = ink
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	pivot_offset = custom_minimum_size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	var scale_by := custom_minimum_size.x / 24.0
	for line: Array in LINES:
		var from: Vector2 = line[0] * scale_by
		var to: Vector2 = line[1] * scale_by
		draw_line(from, to, colour, 2.0 * scale_by, true)
		draw_circle(from, scale_by, colour)
		draw_circle(to, scale_by, colour)
