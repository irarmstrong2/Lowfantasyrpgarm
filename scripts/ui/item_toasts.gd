extends CanvasLayer
## Pick-up toasts in a raid (frame 3a): up to three stack in the bottom right and fade after
## four seconds. The left edge takes the tier colour, so a Named piece stands out. While a
## found piece or valuable is showing, a line says the pack is lost if the raid fails.

const MAX := 3
const HOLD := 4.0
const WIDTH := 430.0

var _column: VBoxContainer
var _warning: Label


func _ready() -> void:
	layer = 13
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 8)
	_column.alignment = BoxContainer.ALIGNMENT_END
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.custom_minimum_size.x = WIDTH
	_column.position = Vector2(1600 - 36 - WIDTH, 380)
	_column.size = Vector2(WIDTH, 400)
	add_child(_column)
	_warning = UiTheme.text("The pack is lost if the raid fails.", 16, UiTheme.DIM, "italic", false)
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_warning.custom_minimum_size.x = WIDTH
	_warning.visible = false
	_column.add_child(_warning)
	Items.picked_up.connect(show_item)


## A toast for an item; `note` is its second line (defaults by kind).
func show_item(entry, note := "") -> void:
	var id: StringName = entry.id if entry is Dictionary else StringName(entry)
	var data := ItemData.get_item(id)
	var kind: String = data.get("kind", "")
	if note == "":
		match kind:
			"valuable":
				note = "valuable, worth %d  ·  in your pack" % ItemData.worth(id)
			"gear":
				note = ItemData.summary(entry) + "  ·  in your pack"
			"keepsake":
				note = "a keepsake"
			"kit":
				note = "into the stores"
	var edge: Color = ItemData.tier_color(entry) if kind == "gear" else UiTheme.OCHRE
	_add(ItemView.icon(entry, 64), ItemData.display_name(entry), note, edge, kind in ["gear", "valuable"])


func show_coin(amount: int, note: String) -> void:
	_add(ItemView.icon(&"varn_silver", 64), "%d coin" % amount, note, UiTheme.OCHRE, false)


func _add(icon: Texture2D, title: String, note: String, edge: Color, at_risk: bool) -> void:
	var toast := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.063, 0.055, 0.047, 0.94)
	style.border_color = edge
	style.border_width_left = 3
	style.set_content_margin_all(8)
	style.content_margin_left = 10
	toast.add_theme_stylebox_override("panel", style)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.custom_minimum_size.x = WIDTH
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var picture := TextureRect.new()
	picture.texture = icon
	picture.custom_minimum_size = Vector2(52, 52)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.add_child(UiTheme.text(title, 21, UiTheme.PARCHMENT, "sc", false))
	words.add_child(UiTheme.text(note, 17, UiTheme.DIM, "body", false))
	row.add_child(words)
	toast.add_child(row)
	toast.set_meta("at_risk", at_risk)
	_column.add_child(toast)
	_column.move_child(_warning, -1)
	var toasts := _toasts()
	while toasts.size() > MAX:
		toasts.pop_front().queue_free()
	_refresh_warning()
	var tween := toast.create_tween()
	tween.tween_interval(HOLD)
	tween.tween_property(toast, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func() -> void:
		toast.queue_free()
		_refresh_warning.call_deferred())


func _toasts() -> Array:
	return _column.get_children().filter(func(n: Node) -> bool: return n != _warning and not n.is_queued_for_deletion())


func _refresh_warning() -> void:
	_warning.visible = Raid.active and _toasts().any(func(n: Node) -> bool: return n.get_meta("at_risk", false))
