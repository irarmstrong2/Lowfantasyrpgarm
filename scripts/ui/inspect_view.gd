extends UiScreen
## The close-up of a keepsake (frame 2): the model turning under a lamp, its words and, for
## evidence, the line saying it's pinned to the case board. Opens the moment one is taken,
## and from the stores later. The game pauses behind it.

var item: StringName


func open(id: StringName, week := 0) -> void:
	item = id
	var data := ItemData.get_item(id)
	var root := make_root()
	var view := ItemView.new(id, Vector2i(640, 640))
	place(view, Vector2(150, 120), Vector2(600, 600))
	root.add_child(view)
	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 26)
	hints.add_child(UiTheme.key_hint("Drag", "turn it", 17))
	hints.add_child(UiTheme.key_hint("Wheel", "closer", 17))
	place(hints, Vector2(300, 790))
	root.add_child(hints)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	column.custom_minimum_size.x = 580
	place(column, Vector2(900, 150))
	root.add_child(column)
	column.add_child(UiTheme.text({"keepsake": "Keepsake", "gear": "Gear", "valuable": "Valuable"}.get(data.get("kind", ""), "Kit"), 18, UiTheme.OCHRE, "sc", false))
	column.add_child(UiTheme.text(ItemData.display_name(id), 40, UiTheme.PARCHMENT, "sc"))
	var source: String = data.get("source", "")
	if week > 0:
		source += ("  ·  " if source != "" else "") + "week %d" % week
	if source != "":
		column.add_child(UiTheme.text(source, 19, UiTheme.DIM, "italic"))
	column.add_child(UiTheme.rule())
	column.add_child(UiTheme.text(data.get("text", ""), 23))
	if data.has("quote"):
		var quote := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.1, 0.07, 0.05, 0.9)
		style.border_color = Color(0.64, 0.13, 0.06)
		style.border_width_left = 3
		style.set_content_margin_all(16)
		style.content_margin_left = 20
		quote.add_theme_stylebox_override("panel", style)
		quote.add_child(UiTheme.text("\"%s\"" % data.quote, 22, UiTheme.PARCHMENT, "italic"))
		column.add_child(quote)
	var evidence: StringName = data.get("evidence", &"")
	if evidence != &"":
		column.add_child(UiTheme.rule())
		var pinned := HBoxContainer.new()
		pinned.add_theme_constant_override("separation", 12)
		var pin := Panel.new()
		pin.custom_minimum_size = Vector2(14, 14)
		pin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var dot := StyleBoxFlat.new()
		dot.bg_color = Color(0.72, 0.16, 0.1)
		dot.set_corner_radius_all(7)
		pin.add_theme_stylebox_override("panel", dot)
		pinned.add_child(pin)
		# Off-board evidence (StoryData "off_board") is a lead you carry, not a card.
		var lead: bool = StoryData.EVIDENCE.get(evidence, {}).get("off_board", false)
		pinned.add_child(UiTheme.text("Kept, not pinned up" if lead else "Pinned to the case board", 21, UiTheme.PARCHMENT, "sc", false))
		column.add_child(pinned)
		var note: String = StoryData.EVIDENCE.get(evidence, {}).get("board_note", "")
		if note != "":
			column.add_child(UiTheme.text(note, 19, UiTheme.DIM))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	buttons.add_child(UiTheme.key_button("Space", "Put it away", close, true))
	if evidence != &"" and InputMap.has_action("journal"):
		buttons.add_child(UiTheme.key_button("J", "Case board", _board))
	column.add_child(buttons)


func _board() -> void:
	var journal: UiScreen = load("res://scripts/ui/journal.gd").new()
	get_parent().add_child(journal)
	journal.open("Case board")
	close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		close()
		return
	if InputMap.has_action("journal") and event.is_action_pressed("journal") and ItemData.get_item(item).has("evidence"):
		get_viewport().set_input_as_handled()
		_board()
		return
	super(event)
