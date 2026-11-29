extends CanvasLayer
## First-time tips (frame 3): a card above the bottom of the screen, shown once per tip and
## kept in the journal's Lessons afterwards. Tips queue if several come at once. During a fight
## (Music's drums) a new tip waits, shown only as "1 tip waiting" under the tracker, and once the
## fight is clear the held tips slide in at the side one at a time (cycle 13). The first few, the
## ones needed to survive a fight, still show at once.

const HOLD := 9.0
## Shown at once even mid-fight: moving, striking, reading a blow.
const SURVIVAL: Array[StringName] = [&"move", &"attack", &"telegraph"]
const BOTTOM := Vector2(560, 640)
## The side card, clear of where you're looking (cycle 13): left, a quarter of the way down.
const SIDE := Vector2(35, 234)
const SIDE_WIDTH := 384.0

## Where the card sits. A memory moves it to the top, clear of the narration.
var at := BOTTOM
var _queue: Array[StringName] = []
## "N tips waiting" under the quest tracker while tips are held.
var waiting: PanelContainer
var _waiting_words: Label
var _card: Control
var _tween: Tween


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	Story.tip_shown.connect(_on_tip)
	waiting = load("res://scripts/ui/dashed_panel.gd").new()
	waiting.dash = Color("6a5a44")
	var box := UiTheme._box(Color(0.047, 0.043, 0.039, 0.6), Color(0, 0, 0, 0), 0, 4)
	box.content_margin_left = 10
	box.content_margin_right = 10
	waiting.add_theme_stylebox_override("panel", box)
	waiting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_waiting_words = UiTheme.text("", 15, UiTheme.DIM, "sc", false)
	waiting.add_child(_waiting_words)
	waiting.visible = false
	add_child(waiting)
	waiting.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	waiting.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	waiting.offset_right = -38.0
	waiting.offset_left = -38.0
	waiting.offset_top = 171.0


## True while a fight is on around the player: Music's drums, which linger a moment past the clear.
static func fighting() -> bool:
	return Music.in_combat


func _on_tip(id: StringName) -> void:
	_queue.append(id)
	if _card == null:
		_next()


## The next tip that may show now: any, out of a fight; in one, only the survival tips.
func _take() -> StringName:
	for i in _queue.size():
		if _queue[i] in SURVIVAL or not fighting():
			return _queue.pop_at(i)
	return &""


func _next() -> void:
	var id := _take()
	if id == &"":
		return
	var tip: Dictionary = StoryData.TIPS[id]
	# Held and later tips go to the side; the survival ones (and a memory's) where they always were.
	var side := at == BOTTOM and id not in SURVIVAL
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
	if side:
		edge.content_margin_left = 19
		edge.content_margin_right = 19
	card.position = SIDE - Vector2(115, 0) if side else at
	card.custom_minimum_size.x = SIDE_WIDTH if side else 570.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	column.add_child(UiTheme.text(tip.title, 19 if side else 22, UiTheme.OCHRE, "sc", false))
	var words := UiTheme.text(Story.tip_text(id), 18 if side else 23)
	words.custom_minimum_size.x = SIDE_WIDTH - 46.0 if side else 520.0
	column.add_child(words)
	column.add_child(UiTheme.text("Tips show once. Read them again in the journal.", 15 if side else 17, UiTheme.DIM, "italic", false))
	add_child(card)
	_card = card
	card.modulate.a = 0.0
	var tween := card.create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.35)
	if side:
		# It slides in from the edge.
		tween.parallel().tween_property(card, "position:x", SIDE.x, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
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
	var hidden := UiScreen.any_open() or get_tree().paused
	# A held tip shows once the fight is clear.
	if _card == null and not _queue.is_empty():
		_next()
	var held := _queue.size() if fighting() else 0
	waiting.visible = held > 0 and not hidden
	if waiting.visible:
		_waiting_words.text = "1 tip waiting" if held == 1 else "%d tips waiting" % held
	if _card == null or _tween == null:
		return
	_card.visible = not hidden
	if hidden and _tween.is_running():
		_tween.pause()
	elif not hidden and not _tween.is_running():
		_tween.play()
