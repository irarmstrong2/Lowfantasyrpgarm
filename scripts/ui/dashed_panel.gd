extends PanelContainer
## A panel with a dashed edge, for things not there yet (cycle 4 frames 1-2): a belt slot a skill
## would open, a memory still to come. Fill and margins come from its "panel" stylebox; the
## dashes are drawn over it.

var dash := Color(0.29, 0.24, 0.19)


func _draw() -> void:
	var r := Rect2(Vector2(0.5, 0.5), size - Vector2.ONE)
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], dash, 1.0, 5.0)
