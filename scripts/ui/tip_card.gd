extends CanvasLayer
## First-time tips (frame 3): a card above the bottom of the screen, shown once per tip and
## kept in the journal's Lessons afterwards. Tips queue if several come at once.

const HOLD := 9.0

## Where the card sits. A memory moves it to the top, clear of the narration.
var at := Vector2(560, 640)
var _queue: Array[StringName] = []
var _card: Control
var _tween: Tween


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	Story.tip_shown.connect(_on_tip)


func _on_tip(id: StringName) -> void:
	_queue.append(id)
	if _card == null:
		_next()


func _next() -> void:
	if _queue.is_empty():
		return
	var id: StringName = _queue.pop_front()
	var tip: Dictionary = StoryData.TIPS[id]
	var card := UiTheme.panel(0)
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(0.063, 0.055, 0.047, 0.95)
	edge.border_color = UiTheme.OCHRE
	edge.border_width_left = 3
	edge.content_margin_left = 24
	edge.content_margin_right = 24
	edge.content_margin_top = 16
	edge.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", edge)
	card.position = at
	card.custom_minimum_size.x = 570
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	column.add_child(UiTheme.text(tip.title, 22, UiTheme.OCHRE, "sc", false))
	var words := UiTheme.text(Story.tip_text(id), 23)
	words.custom_minimum_size.x = 520
	column.add_child(words)
	column.add_child(UiTheme.text("Tips show once. Read them again in the journal.", 17, UiTheme.DIM, "italic", false))
	add_child(card)
	_card = card
	card.modulate.a = 0.0
	var tween := card.create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.35)
	tween.tween_interval(HOLD)
	tween.tween_property(card, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func() -> void:
		card.queue_free()
		_card = null
		_tween = null
		_next())
	_tween = tween


## A tip waits, hidden, while a menu or conversation is open, or while the game is held (the
## district card over a raid's opening tips, an advantage to choose).
func _process(_delta: float) -> void:
	if _card == null or _tween == null:
		return
	var hidden := UiScreen.any_open() or get_tree().paused
	_card.visible = not hidden
	if hidden and _tween.is_running():
		_tween.pause()
	elif not hidden and not _tween.is_running():
		_tween.play()
