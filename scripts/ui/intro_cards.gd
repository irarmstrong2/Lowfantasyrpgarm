extends Control
## The opening cards (frames 1 and 2): five cards over slowly drifting renders, then the
## word "Thursday" and the breakout. Space or click moves on; Esc skips to the prologue.

const PROLOGUE := "res://scenes/prologue/prologue.tscn"
const CARDS := [
	{"image": "res://assets/ui/intro/fall.jpg", "layout": "left", "eyebrow": "Corvasse, one year ago",
		"main": "In a single night, the harbour city of Corvasse fell to the Varn Confederacy.",
		"second": "Someone opened the Harbour Gate. Nobody has admitted it since."},
	{"image": "res://assets/ui/intro/garrison.jpg", "layout": "left", "eyebrow": "The Commission",
		"main": "The Varn didn't burn the city. They counted it, and set up a Commission of Inquiry in the old customs house to ask who opened the gate.",
		"second": "Commissioner Ilse Dorrow is patient, polite, and never without a handkerchief."},
	{"image": "res://assets/ui/intro/street.jpg", "layout": "left", "eyebrow": "A year on",
		"main": "The Old Council kept its houses. The Low Town gangs kept their cut. Everyone else kept their heads down.",
		"second": "Corvasse has learned to say nothing at all."},
	{"image": "res://assets/ui/intro/cell.jpg", "layout": "bottom", "eyebrow": "",
		"main": "Now the Varn hold the city. Their Commission of Inquiry hangs a traitor every Thursday, to keep the rest of us honest.",
		"second": "This Thursday, it's to be Sergeant Hask Brenner."},
	{"image": "", "layout": "word", "eyebrow": "", "main": "Thursday", "second": ""},
]

var _index := -1
var _card: Control
var _busy := false


func _ready() -> void:
	Music.play(&"title")
	Music.ambience([&"wind"])
	theme = UiTheme.make()
	var black := ColorRect.new()
	black.color = Color(0.02, 0.018, 0.016)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_next()


func _unhandled_input(event: InputEvent) -> void:
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()
	elif event.is_action_pressed("ui_accept") or click:
		get_viewport().set_input_as_handled()
		_next()


func _next() -> void:
	if _busy:
		return
	if _index >= CARDS.size() - 1:
		_leave()
		return
	_busy = true
	_index += 1
	var old := _card
	_card = _build(CARDS[_index])
	_card.modulate.a = 0.0
	add_child(_card)
	var tween := create_tween()
	if old:
		tween.tween_property(old, "modulate:a", 0.0, 0.5)
		tween.tween_callback(old.queue_free)
	tween.tween_property(_card, "modulate:a", 1.0, 0.8)
	tween.tween_callback(func() -> void: _busy = false)
	if CARDS[_index].layout == "word":
		tween.tween_interval(2.2)
		tween.tween_callback(_leave)


func _build(card: Dictionary) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if card.image != "":
		var image := TextureRect.new()
		image.texture = load(card.image)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.pivot_offset = Vector2(800, 450)
		root.add_child(image)
		# A slow drift while the card is read.
		var drift := image.create_tween()
		drift.tween_property(image, "scale", Vector2(1.07, 1.07), 14.0).from(Vector2.ONE)
		var shade := TextureRect.new()
		var gradient := GradientTexture2D.new()
		gradient.gradient = Gradient.new()
		gradient.gradient.set_color(0, Color(0.03, 0.027, 0.024, 0.95))
		gradient.gradient.set_color(1, Color(0.03, 0.027, 0.024, 0.15))
		if card.layout == "left":
			gradient.gradient.add_point(0.45, Color(0.03, 0.027, 0.024, 0.78))
			gradient.fill_to = Vector2(0.85, 0)
		else:
			gradient.gradient.add_point(0.3, Color(0.03, 0.027, 0.024, 0.85))
			gradient.fill_from = Vector2(0, 1)
			gradient.fill_to = Vector2(0, 0.35)
		shade.texture = gradient
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(shade)

	match card.layout:
		"word":
			var word := UiTheme.text(card.main, 96, UiTheme.PARCHMENT, "sc", false)
			word.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			root.add_child(word)
		_:
			var words := VBoxContainer.new()
			words.add_theme_constant_override("separation", 24)
			if card.layout == "left":
				words.position = Vector2(140, 270)
				words.custom_minimum_size.x = 760
			else:
				words.position = Vector2(140, 560)
				words.custom_minimum_size.x = 1080
			root.add_child(words)
			if card.eyebrow != "":
				words.add_child(UiTheme.text(card.eyebrow, 24, UiTheme.DIM, "sc", false))
			words.add_child(UiTheme.text(card.main, 54 if card.layout == "left" else 44))
			words.add_child(UiTheme.text(card.second, 31 if card.layout == "left" else 33, UiTheme.OCHRE if card.layout == "bottom" else UiTheme.DIM, "italic"))
			var foot := HBoxContainer.new()
			foot.add_theme_constant_override("separation", 36)
			foot.position = Vector2(140, 820)
			root.add_child(foot)
			var pips := HBoxContainer.new()
			pips.add_theme_constant_override("separation", 10)
			pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			for i in CARDS.size():
				var pip := ColorRect.new()
				pip.color = UiTheme.OCHRE if i <= _index else Color(0.29, 0.25, 0.2)
				pip.custom_minimum_size = Vector2(34, 3)
				pips.add_child(pip)
			foot.add_child(pips)
			foot.add_child(UiTheme.key_hint("Space", "continue", 19))
			foot.add_child(UiTheme.key_hint("Esc", "skip", 19))
	return root


func _leave() -> void:
	set_process_unhandled_input(false)
	get_tree().change_scene_to_file(PROLOGUE)
