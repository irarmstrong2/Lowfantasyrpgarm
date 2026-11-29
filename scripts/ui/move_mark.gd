extends Control
## Crossed blades, the mark of a move (docs/mockups/cycle9.html): on a move's node on the crew
## board, on its card's tag and on the Moves line. The caller supplies the state colour.

# One blade in a 24-unit square; the other is its mirror. Broad shoulders and
# a pointed tip hold their shape at the 14-pixel card size.
const BLADE := [Vector2(3.0, 2.5), Vector2(6.2, 4.3), Vector2(15.6, 13.7),
	Vector2(13.6, 15.7), Vector2(4.2, 6.3)]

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
	for mirrored in [false, true]:
		var blade := PackedVector2Array()
		for point: Vector2 in BLADE:
			blade.append(_point(point, scale_by, mirrored))
		draw_colored_polygon(blade, colour)
		# A short crossguard, grip and pommel make each stroke read as a sword.
		draw_line(_point(Vector2(11.9, 17.0), scale_by, mirrored), _point(Vector2(17.0, 11.9), scale_by, mirrored), colour, 2.2 * scale_by, true)
		draw_line(_point(Vector2(15.0, 15.0), scale_by, mirrored), _point(Vector2(19.4, 19.4), scale_by, mirrored), colour, 2.2 * scale_by, true)
		draw_circle(_point(Vector2(19.7, 19.7), scale_by, mirrored), 1.25 * scale_by, colour)


func _point(point: Vector2, scale_by: float, mirrored: bool) -> Vector2:
	return Vector2(24.0 - point.x if mirrored else point.x, point.y) * scale_by
