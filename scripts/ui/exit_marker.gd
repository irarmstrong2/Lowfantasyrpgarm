extends CanvasLayer
## Marks where to go next: in a raid the nearest store to fire, the officer's yard, then the
## cellar grate once the officer falls; in the breakout, the yard gate. A teal gem with a label over it, or an arrow at the screen's edge pointing to it
## while it's off screen. Without it the exit was easy to miss and the raid felt stuck.

## The exit node: anything with `active` (scripts/raid/raid_exit.gd).
var target: Node3D
var words := "Cellar hatch"
## Or, in place of a fixed target, where to point now as [node, words], empty for nowhere (the
## raid's current goal: a store to fire, the yard, the way out).
var goal: Callable

var _gem: Gem
var _label: Label


class Gem extends Control:
	var off := false
	var angle := 0.0

	func _draw() -> void:
		var centre := Vector2(size.x * 0.5, 18)
		if off:
			var tip := centre + Vector2.from_angle(angle) * 16
			var back := centre - Vector2.from_angle(angle) * 10
			var side := Vector2.from_angle(angle + PI * 0.5) * 12
			draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color(0.66, 0.83, 0.8))
			return
		draw_circle(centre, 24, Color(0.25, 0.42, 0.4, 0.25))
		var gem := PackedVector2Array([centre + Vector2(0, -17), centre + Vector2(17, 0), centre + Vector2(0, 17), centre + Vector2(-17, 0)])
		draw_colored_polygon(gem, Color(0.25, 0.42, 0.4))
		var edge := gem.duplicate()
		edge.append(gem[0])
		draw_polyline(edge, Color(0.66, 0.83, 0.8), 2.0)
		# Down and out.
		draw_polyline(PackedVector2Array([centre + Vector2(-6, -4), centre + Vector2(0, 4), centre + Vector2(6, -4)]), Color(0.91, 0.96, 0.95), 2.5)


func _ready() -> void:
	layer = 4
	_gem = Gem.new()
	_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gem.size = Vector2(240, 70)
	_gem.visible = false
	add_child(_gem)
	_label = UiTheme.text(words, 18, UiTheme.PARCHMENT, "sc", false)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size.x = 240
	_label.position = Vector2(0, 38)
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_gem.add_child(_label)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var point: Node3D = target
	var shown: bool = is_instance_valid(target) and target.get("active") == true
	if goal.is_valid():
		var now: Array = goal.call()
		shown = not now.is_empty()
		if shown:
			point = now[0]
			_label.text = now[1]
	_gem.visible = camera != null and shown
	if not _gem.visible:
		return
	var at := point.global_position + Vector3.UP * 1.6
	var screen := camera.unproject_position(at)
	# Clear of the banner and tracker above, the vitals and key hints below.
	var view := Rect2(Vector2(60, 150), Vector2(1600 - 120, 520))
	var off := camera.is_position_behind(at) or not view.has_point(screen)
	if off != _gem.off:
		_gem.off = off
		_label.visible = true
	if off:
		_gem.angle = (screen - Vector2(800, 450)).angle()
		screen = Vector2(clampf(screen.x, view.position.x, view.end.x), clampf(screen.y, view.position.y, view.end.y))
	_gem.queue_redraw()
	_gem.position = screen - Vector2(_gem.size.x * 0.5, 18)
