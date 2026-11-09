extends UiScreen
## Wick's barrow at the Old Baths, once Mother Grist has her deal (docs/design.md "Factions"):
## the Tallow Men's fire pots and flasks, into the stores. Cheaper once they think well of you.
## Laid out like the selling screen (frame 4 of docs/mockups/cycle3.html).

var _frame: Control


func open() -> void:
	var root := make_root()
	_frame = UiTheme.panel(30)
	root.add_child(_frame)
	Items.changed.connect(_rebuild)
	Campaign.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for child in _frame.get_children():
		child.queue_free()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	_frame.add_child(row)
	row.add_child(_face())
	row.add_child(_goods())
	UiTheme.center_later(_frame)


func _face() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 270
	column.add_child(UiTheme.portrait("", 260))
	column.add_child(UiTheme.text("Wick", 34, UiTheme.PARCHMENT, "sc", false))
	var line := UiTheme.text("Mother Grist's runner. Everything on the barrow is paid for, mostly.", 18, UiTheme.DIM, "italic")
	line.custom_minimum_size.x = 260
	column.add_child(line)
	if Campaign.influence_of(&"tallow") >= FactionData.OFFER_AT:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UiTheme._box(Color(0, 0, 0, 0), UiTheme.TEAL, 1, 6))
		chip.add_child(UiTheme.text("A friend's price", 15, UiTheme.TEAL, "sc", false))
		chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		column.add_child(chip)
	return column


func _goods() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 520
	column.add_child(UiTheme.text("\"Pots and flasks, sergeant. Light the one, drink the other. Not the other way round.\"", 21, UiTheme.PARCHMENT, "italic"))
	column.add_child(UiTheme.rule())
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for cell in ["", "Kit", "In the stores", ""]:
		grid.add_child(UiTheme.text(cell, 15, UiTheme.DIM, "sc", false))
	var price := Campaign.kit_price()
	for id: StringName in ItemData.KIT:
		var icon := TextureRect.new()
		icon.texture = ItemView.icon(id, 64)
		icon.custom_minimum_size = Vector2(44, 44)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		grid.add_child(icon)
		grid.add_child(UiTheme.text(ItemData.display_name(id), 20, UiTheme.PARCHMENT, "body", false))
		grid.add_child(UiTheme.text(str(Items.kit.get(id, 0)), 20, UiTheme.DIM, "body", false))
		var buy := UiTheme.key_button("", "Buy one for %d" % price, _buy.bind(id))
		buy.disabled = Campaign.coin < price
		grid.add_child(buy)
	column.add_child(UiTheme.rule())
	column.add_child(UiTheme.text("Mother Grist takes a tenth of every raid's coin as well. Wick calls it the friendly part.", 18, UiTheme.DIM, "italic"))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	foot.add_child(UiTheme.text("Coin %d" % Campaign.coin, 20, UiTheme.DIM, "sc", false))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	foot.add_child(UiTheme.key_button("Esc", "Done", close))
	column.add_child(foot)
	return column


func _buy(id: StringName) -> void:
	if Campaign.buy_kit(id):
		Sfx.play("coins", Vector3.ZERO)
