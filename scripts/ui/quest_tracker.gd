extends CanvasLayer
## The quest tracker in the top right (frames 3 and 14): the tracked quest and one errand,
## with the current step and live progress such as stores fired.

const WIDTH := 460.0

var _column: VBoxContainer


func _ready() -> void:
	layer = 5
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 14)
	_column.position = Vector2(1600 - 40 - WIDTH, 32)
	_column.custom_minimum_size.x = WIDTH
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	Story.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for child in _column.get_children():
		child.queue_free()
	for entry: Dictionary in Story.tracker_entries():
		var main: bool = entry.line == "main"
		var head := HBoxContainer.new()
		head.alignment = BoxContainer.ALIGNMENT_END
		head.add_theme_constant_override("separation", 10)
		head.add_child(_shadowed(UiTheme.text(entry.title, 23, UiTheme.PARCHMENT if main else UiTheme.DIM, "sc", false)))
		head.add_child(UiTheme.diamond(entry.line))
		_column.add_child(head)
		var step := HBoxContainer.new()
		step.alignment = BoxContainer.ALIGNMENT_END
		step.add_theme_constant_override("separation", 10)
		step.add_child(_shadowed(UiTheme.text(entry.step, 21, Color(0.85, 0.81, 0.71) if main else UiTheme.DIM, "body", false)))
		if entry.progress != "":
			step.add_child(_shadowed(UiTheme.text(entry.progress, 21, UiTheme.OCHRE, "body", false)))
		_column.add_child(step)


func _shadowed(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return label
