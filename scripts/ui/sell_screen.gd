extends UiScreen
## Selling valuables (frame 4). Before Saltmarket is free, Pell's man buys at half their
## worth (4a). Once it's free, the fence pays full worth for valuables and spare gear, and
## sells one piece of gear a week (4b).

const BUY_MARKUP := 3

var at_fence := false
var crew_id := "brenner"
var _frame: Control


func open(fence := false) -> void:
	at_fence = fence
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
	if at_fence:
		row.add_child(_offer())
		row.add_child(_vline())
	row.add_child(_buys())
	UiTheme.center_later(_frame)


func _face() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 270
	column.add_child(UiTheme.portrait("", 260))
	column.add_child(UiTheme.text("The fence" if at_fence else "Pell's man", 34, UiTheme.PARCHMENT, "sc", false))
	var line := UiTheme.text("Saltmarket's. Full weight, full price." if at_fence else "Carries for the bread line. Pays half, and doesn't ask.", 18, UiTheme.DIM, "italic")
	line.custom_minimum_size.x = 260
	column.add_child(line)
	if at_fence:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UiTheme._box(Color(0, 0, 0, 0), UiTheme.TEAL, 1, 6))
		chip.add_child(UiTheme.text("Since Saltmarket was freed", 15, UiTheme.TEAL, "sc", false))
		chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		column.add_child(chip)
	return column


func _vline() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.23, 0.19, 0.15)
	line.custom_minimum_size.x = 1
	return line


## The fence's piece of the week, compared with what's worn in its slot.
func _offer() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 420
	column.add_child(UiTheme.text("This week's piece", 26, UiTheme.PARCHMENT, "sc", false))
	var piece := Items.fence_piece(Campaign.week)
	if piece.is_empty():
		column.add_child(UiTheme.text("Sold. He'll have another after your next raid.", 19, UiTheme.DIM, "italic"))
		return column
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var icon := TextureRect.new()
	icon.texture = ItemView.icon(piece, 128)
	icon.custom_minimum_size = Vector2(96, 96)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(icon)
	var words := VBoxContainer.new()
	words.add_child(UiTheme.text(ItemData.display_name(piece), 26, ItemData.tier_color(piece), "body", false))
	words.add_child(UiTheme.text(ItemData.TIERS[ItemData.tier_of(piece)], 15, ItemData.tier_color(piece), "sc", false))
	words.add_child(UiTheme.text(ItemData.SLOT_NAMES[ItemData.get_item(piece.id).slot], 15, UiTheme.DIM, "sc", false))
	head.add_child(words)
	column.add_child(head)
	var worn: Dictionary = Items.wearing(crew_id).get(ItemData.get_item(piece.id).slot, {})
	var verdict := "Better than the %s he wears." % ItemData.display_name(worn)
	if worn.is_empty():
		verdict = "He wears nothing there."
	elif ItemData.tier_of(piece) == ItemData.tier_of(worn):
		verdict = "The same as the %s he wears." % ItemData.display_name(worn)
	elif ItemData.tier_of(piece) < ItemData.tier_of(worn):
		verdict = "Worse than the %s he wears." % ItemData.display_name(worn)
	column.add_child(UiTheme.text(ItemData.summary(piece) + ".", 21, ItemData.tier_color(piece), "body", false))
	column.add_child(UiTheme.text(verdict, 19, UiTheme.PARCHMENT))
	column.add_child(UiTheme.text("A new piece every week. This one is gone after your next raid.", 16, UiTheme.DIM, "italic"))
	var cost := ItemData.worth(piece) * BUY_MARKUP
	var buy := UiTheme.key_button("", "Buy for %d" % cost, _buy.bind(cost), true)
	buy.disabled = Campaign.coin < cost
	buy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(buy)
	return column


## What he'll take: valuables (and, at the fence, spare gear), with sell buttons.
func _buys() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 480 if at_fence else 520
	var bonus := _bonus()
	if at_fence:
		column.add_child(UiTheme.text("He buys", 26, UiTheme.PARCHMENT, "sc", false))
	else:
		column.add_child(UiTheme.text("\"Half's what it's worth to me, sergeant. I'm the one walking it past the Varn.\"", 21, UiTheme.PARCHMENT, "italic"))
		column.add_child(UiTheme.rule())
	var grid := GridContainer.new()
	grid.columns = 4 if not at_fence else 3
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	if not at_fence:
		for cell in ["", "Valuables", "Worth", "He pays"]:
			grid.add_child(UiTheme.text(cell, 15, UiTheme.DIM, "sc", false))
	var total := 0
	for id: StringName in Items.valuables.keys():
		var count: int = Items.valuables[id]
		var pays := Items.price(id, at_fence, bonus)
		total += pays * count
		grid.add_child(_icon(id))
		if at_fence:
			grid.add_child(UiTheme.text(ItemData.display_name(id), 20, UiTheme.PARCHMENT, "body", false))
			grid.add_child(_sell_button(id, pays, count))
		else:
			grid.add_child(UiTheme.text(ItemData.display_name(id), 20, UiTheme.PARCHMENT, "body", false))
			grid.add_child(UiTheme.text(("%d each" % ItemData.worth(id)) if count > 1 else str(ItemData.worth(id)), 19, UiTheme.DIM, "body", false))
			grid.add_child(_sell_button(id, pays, count))
	if at_fence:
		for i in Items.spare.size():
			var piece: Dictionary = Items.spare[i]
			grid.add_child(_icon(piece))
			grid.add_child(UiTheme.text(ItemData.display_name(piece), 20, ItemData.tier_color(piece), "body", false))
			var sell := UiTheme.key_button("", "Sell for %d" % ItemData.worth(piece), _sell_gear.bind(i))
			grid.add_child(sell)
	if Items.valuables.is_empty() and (not at_fence or Items.spare.is_empty()):
		column.add_child(UiTheme.text("Nothing to sell. Strongboxes and officers carry valuables.", 18, UiTheme.DIM, "italic"))
	column.add_child(UiTheme.rule())
	if not at_fence:
		var fence := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.06, 0.09, 0.09, 0.8)
		style.border_color = UiTheme.TEAL
		style.border_width_left = 3
		style.set_content_margin_all(12)
		fence.add_theme_stylebox_override("panel", style)
		var fence_from := DistrictData.with_service(&"fence")
		var hold: int = Campaign.hold.get(fence_from, 3)
		fence.add_child(UiTheme.text("%s's fence would pay the full %d.  Varn hold %d: %s." % [DistrictData.get_district(fence_from).name, Items.valuables_worth(true), hold, "one more raid" if hold == 1 else "%d more raids" % hold], 18, UiTheme.PARCHMENT))
		column.add_child(fence)
	else:
		column.add_child(UiTheme.text("Full worth, no haggling.", 20, UiTheme.PARCHMENT, "body", false))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	foot.add_child(UiTheme.text("Coin %d" % Campaign.coin, 20, UiTheme.DIM, "sc", false))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	foot.add_child(UiTheme.key_button("Esc", "Done", close))
	if total > 0:
		foot.add_child(UiTheme.key_button("", ("Sell the valuables for %d" if at_fence else "Sell everything for %d") % total, _sell_all, true))
	column.add_child(foot)
	return column


func _icon(entry) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = ItemView.icon(entry, 64)
	icon.custom_minimum_size = Vector2(44, 44)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return icon


func _sell_button(id: StringName, pays: int, count: int) -> Button:
	var label := ("Sell one for %d" % pays) if count > 1 else ("Sell for %d" % pays)
	return UiTheme.key_button("", label, _sell.bind(id))


func _bonus() -> float:
	var skills: Array = Campaign.crew.get(crew_id, {}).get("skills", [])
	return SkillData.effects(crew_id, skills).get("valuable_price", 0.0)


func _sell(id: StringName) -> void:
	var coin := Items.sell(id, at_fence, _bonus())
	_earn(coin)


func _sell_all() -> void:
	var coin := 0
	for id: StringName in Items.valuables.keys():
		while Items.valuables.get(id, 0) > 0:
			coin += Items.sell(id, at_fence, _bonus())
	_earn(coin)


func _sell_gear(index: int) -> void:
	if index < 0 or index >= Items.spare.size():
		return
	var coin := ItemData.worth(Items.spare[index])
	Items.spare.remove_at(index)
	Items.changed.emit()
	_earn(coin)


func _buy(cost: int) -> void:
	if Campaign.coin < cost:
		return
	Campaign.coin -= cost
	Items.buy_fence_piece()
	Campaign.save_game()
	Campaign.changed.emit()


func _earn(coin: int) -> void:
	if coin <= 0:
		return
	Campaign.coin += coin
	Sfx.play("coins", Vector3.ZERO)
	Campaign.save_game()
	Campaign.changed.emit()
