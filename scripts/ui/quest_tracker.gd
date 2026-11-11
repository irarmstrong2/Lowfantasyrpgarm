extends CanvasLayer
## The quest tracker in the top right (frames 3 and 14): the tracked quest and one errand,
## with the current step and live progress such as stores fired. In a raid, the raid's own line
## comes first, with its side goal under it.

const WIDTH := 460.0

var _column: VBoxContainer
## A soft dark shade behind the lines, darkest in the corner, so they read over firelight.
var _backing: TextureRect


func _ready() -> void:
	layer = 5
	_backing = TextureRect.new()
	_backing.texture = _soft_shade()
	_backing.stretch_mode = TextureRect.STRETCH_SCALE
	_backing.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backing)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 14)
	_column.position = Vector2(1600 - 40 - WIDTH, 32)
	_column.custom_minimum_size.x = WIDTH
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	_column.minimum_size_changed.connect(_fit_backing)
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
		if entry.step != "":
			var step := HBoxContainer.new()
			step.alignment = BoxContainer.ALIGNMENT_END
			step.add_theme_constant_override("separation", 10)
			step.add_child(_shadowed(UiTheme.text(entry.step, 21, Color(0.85, 0.81, 0.71) if main else UiTheme.DIM, "body", false)))
			if entry.progress != "":
				step.add_child(_shadowed(UiTheme.text(entry.progress, 21, UiTheme.OCHRE, "body", false)))
			_column.add_child(step)
		# The raid's side goal, smaller, under its job.
		if entry.get("side", "") != "":
			var side := HBoxContainer.new()
			side.alignment = BoxContainer.ALIGNMENT_END
			side.add_child(_shadowed(UiTheme.text(entry.side, 18, UiTheme.DIM, "italic", false)))
			_column.add_child(side)


func _shadowed(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return label


## Sizes the shade to the lines, reaching well past them to the left and a little below.
func _fit_backing() -> void:
	var lines := _column.get_combined_minimum_size()
	_backing.visible = lines.y > 1.0
	_backing.position = Vector2(_column.position.x - 150.0, 0.0)
	_backing.size = Vector2(1600.0 - _backing.position.x, _column.position.y + lines.y + 46.0)


## Dark in the top-right corner, fading to nothing toward the bottom left.
static func _soft_shade() -> GradientTexture2D:
	var shade := GradientTexture2D.new()
	shade.width = 128
	shade.height = 64
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(1.0, 0.0)
	shade.fill_to = Vector2(0.0, 1.05)
	shade.gradient = Gradient.new()
	shade.gradient.set_color(0, Color(0.02, 0.016, 0.02, 0.66))
	shade.gradient.set_color(1, Color(0.02, 0.016, 0.02, 0.0))
	return shade
