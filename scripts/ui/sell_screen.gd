extends UiScreen
## Pell's man at the Old Baths, the quartermaster (docs/mockups/cycle5.html frame 1). He sells six
## pieces of gear a week (Items.quartermaster_stock: the fence's piece among them once Saltmarket
## is free), with a comparison against what that crew member wears now; the apothecary's kit, once
## Tanners' Row is free; and he buys valuables and spare gear at half their worth. Once Saltmarket
## is free (open(true)), the fence buys them at full worth instead.

## What a second weapon line is like: the stock card's line, and the comparison's swing.
const LINE_FEEL := {
	&"axe": ["heavy blows that break a guard", "breaks a guard"],
	&"hooks": ["cuts that drag a guard down", "drags a guard down"],
	&"maul": ["slow blows that knock men down", "knocks men down"],
	&"cane": ["quick thrusts that hardly tire him", "hardly tires him"],
}
const PANEL_AT := Vector2(70, 60)
const PANEL_SIZE := Vector2(1460, 780)
const CARD_WIDTH := 232.0
const UP := Color(0.45, 0.6, 0.58)
const DOWN := Color(0.82, 0.38, 0.24)

var at_fence := false
## The stock piece shown in the detail panel (-1 when everything is sold).
var selected := -1
var _frame: PanelContainer
var _cards: Array[PanelContainer] = []
var _buy_buttons := {}  # stock index -> its Buy button
var _detail: VBoxContainer
var _queued := false


func open(fence := false) -> void:
	at_fence = fence
	var root := make_root()
	_frame = UiTheme.panel(30)
	var box: StyleBoxFlat = _frame.get_theme_stylebox("panel")
	box.content_margin_left = 34
	box.content_margin_right = 34
	place(_frame, PANEL_AT, PANEL_SIZE)
	root.add_child(_frame)
	Items.changed.connect(_queue_rebuild)
	Campaign.changed.connect(_queue_rebuild)
	_rebuild()
	Story.show_tip(&"quartermaster")


func _queue_rebuild() -> void:
	if not _queued:
		_queued = true
		_rebuild.call_deferred()


func _rebuild() -> void:
	_queued = false
	for child in _frame.get_children():
		_frame.remove_child(child)
		child.queue_free()
	var stock := Items.quartermaster_stock(Campaign.week)
	if not Items.stock_open(selected):
		selected = _first_open(stock)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	_frame.add_child(row)
	row.add_child(_face())
	row.add_child(_stock(stock))
	row.add_child(_buys())
	_select(selected)
	_fit_later()


## Wrapped labels measure huge on their first layout pass and the panel grows to fit; put it
## back to its size once they know their width.
func _fit_later() -> void:
	await get_tree().process_frame
	if is_instance_valid(_frame):
		_frame.size = PANEL_SIZE
		_frame.position = PANEL_AT


func _first_open(stock: Array) -> int:
	for i in stock.size():
		if Items.stock_open(i):
			return i
	return -1


# --- Left: Pell's man and your coin ----------------------------------------------------

func _face() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 270
	var face := UiTheme.portrait("pells_man", 200)
	face.custom_minimum_size = Vector2(260, 200)
	face.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(face)
	column.add_child(UiTheme.text("Pell's stall", 34, UiTheme.PARCHMENT, "sc", false))
	var line := UiTheme.text("Carries for the bread line. Buys at half, sells at a bit over the odds, and doesn't ask where either came from.", 18, UiTheme.DIM, "italic")
	line.custom_minimum_size.x = 260
	column.add_child(line)
	column.add_child(UiTheme.rule())
	column.add_child(UiTheme.text("Coin", 18, UiTheme.DIM, "sc", false))
	column.add_child(UiTheme.text(str(Campaign.coin), 34, UiTheme.OCHRE, "sc", false))
	column.add_child(UiTheme.text("New stock after your next raid.", 16, UiTheme.DIM, "italic"))
	if at_fence:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UiTheme._box(Color(0, 0, 0, 0), UiTheme.TEAL, 1, 6))
		chip.add_child(UiTheme.text("The fence deals through him", 15, UiTheme.TEAL, "sc", false))
		chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		column.add_child(chip)
	return column


# --- Middle: this week's stock, and the selected piece against what's worn ---------------

func _stock(stock: Array) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.add_child(UiTheme.text("This week's stock", 30, UiTheme.PARCHMENT, "sc", false))
	var note := UiTheme.text(_tier_note(), 17, UiTheme.DIM, "italic")
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(note)
	column.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	column.add_child(grid)
	_cards.clear()
	_buy_buttons.clear()
	for i in stock.size():
		var card := _card(i, stock[i])
		grid.add_child(card)
		_cards.append(card)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.113, 0.094, 0.07)
	style.border_color = UiTheme.OCHRE
	style.border_width_left = 3
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", style)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 6)
	panel.add_child(_detail)
	column.add_child(panel)
	return column


func _tier_note() -> String:
	match Items.stock_best_tier():
		3:
			return "Masterwork is in: the Terraces are free"
		2:
			return "Forged is in: Low Town's free"
	return "Forged comes in once a Low Town district is free"


func _card(index: int, piece: Dictionary) -> PanelContainer:
	var for_sale := Items.stock_open(index)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = CARD_WIDTH
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var fence := Items.stock_fence and index == Items.stock.size() - 1
	column.add_child(_icon_box(piece, for_sale, fence))
	if not for_sale:
		column.add_child(UiTheme.text("Sold", 22, UiTheme.DIM, "sc", false))
		var gone := "The fence's piece went earlier in the week." if piece.is_empty() else "In your stores now: %s." % ItemData.display_name(piece)
		column.add_child(UiTheme.text(gone, 16, UiTheme.DIM, "italic"))
		return card
	column.add_child(UiTheme.text(ItemData.display_name(piece), 22, ItemData.tier_color(piece), "sc"))
	var line := UiTheme.text("%s · %s" % [_whose(piece), _does(piece)], 16, UiTheme.DIM)
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(line)
	var price := Items.stock_price(index)
	var buy := _button("Buy for %d" % price, 19, _buy.bind(index), index == selected)
	buy.disabled = Campaign.coin < price
	buy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	buy.focus_entered.connect(_select.bind(index))
	column.add_child(buy)
	_buy_buttons[index] = buy
	card.mouse_entered.connect(_select.bind(index))
	return card


func _icon_box(piece: Dictionary, for_sale: bool, fence: bool) -> Control:
	var box := Panel.new()
	box.custom_minimum_size.y = 72
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", UiTheme._box(Color(0.082, 0.07, 0.059), Color(0.227, 0.188, 0.153), 1, 0))
	if for_sale:
		var icon := TextureRect.new()
		icon.texture = ItemView.icon(piece, 128)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
	if fence:
		var tag := PanelContainer.new()
		var edge := UiTheme._box(Color(0.063, 0.055, 0.047, 0.92), UiTheme.TEAL, 1, 2)
		edge.content_margin_left = 6
		edge.content_margin_right = 6
		tag.add_theme_stylebox_override("panel", edge)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_child(UiTheme.text("The fence's piece", 14, UiTheme.TEAL, "sc", false))
		tag.position = Vector2(6, 6)
		box.add_child(tag)
	return box


func _card_box(chosen: bool, for_sale: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	if not for_sale:
		box.bg_color = Color(0.078, 0.067, 0.063)
		box.border_color = Color(0.227, 0.188, 0.153)
	elif chosen:
		box.bg_color = Color(0.129, 0.102, 0.07)
		box.border_color = UiTheme.OCHRE
	else:
		box.bg_color = Color(0.09, 0.075, 0.059)
		box.border_color = Color(0.29, 0.243, 0.192)
	box.set_border_width_all(2 if chosen and for_sale else 1)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	return box


## Whose a piece is: the crew members who fight with its line (a second line says so), or anyone,
## for armour and charms.
func _whose(piece: Dictionary) -> String:
	if ItemData.get_item(piece.id).slot != "weapon":
		return "Anyone" if Campaign.crew.size() > 1 else CrewData.short_name(Campaign.crew.keys()[0])
	var names: Array[String] = []
	var second := false
	for id: String in Campaign.crew:
		if piece.id in CrewData.weapon_lines(id):
			names.append(CrewData.short_name(id))
			second = CrewData.weapon_line(id) != piece.id
	if names.size() == 1 and second:
		return "%s's second weapon" % names[0]
	return " or ".join(names) if not names.is_empty() else "Nobody yet"


## What a piece does, in a few words: "+40% damage", "+7 health · a second roll · no weight".
func _does(piece: Dictionary) -> String:
	var stats := ItemData.stats(piece)
	var parts: Array[String] = []
	if LINE_FEEL.has(piece.id):
		parts.append(LINE_FEEL[piece.id][0])
	elif stats.get("damage", 0.0) > 0.0:
		parts.append("+%d%% damage" % roundi(stats.damage * 100.0))
	if stats.get("health", 0) > 0:
		parts.append("+%d health" % stats.health)
	if stats.get("stamina", 0) > 0:
		parts.append("+%d stamina" % stats.stamina)
	if stats.has("dodge_charges"):
		parts.append_array(["a second roll", "no weight"])
	elif stats.has("weight"):
		parts.append("heavy" if int(stats.weight) == 1 else "very heavy")
	if parts.is_empty():
		parts.append("adds nothing as it is")
	return " · ".join(parts)


## Shows piece `index` in the detail panel and marks its card.
func _select(index: int) -> void:
	if not Items.stock_open(index):
		index = selected if Items.stock_open(selected) else -1
	selected = index
	for i in _cards.size():
		_cards[i].add_theme_stylebox_override("panel", _card_box(i == selected, Items.stock_open(i)))
	for i: int in _buy_buttons:
		_style_button(_buy_buttons[i], i == selected, Vector2(12, 5))
	_fill_detail()


func _fill_detail() -> void:
	if not is_instance_valid(_detail):
		return
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	if selected < 0:
		_detail.add_child(UiTheme.text("He's sold out. New stock after your next raid.", 19, UiTheme.DIM, "italic"))
		return
	var piece: Dictionary = Items.stock[selected]
	var slot: String = ItemData.get_item(piece.id).slot
	var who := _for_whom(piece)
	var worn: Dictionary = Items.wearing(who).get(slot, {})
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(UiTheme.text(ItemData.display_name(piece), 26, ItemData.tier_color(piece), "sc", false))
	var whom := UiTheme.text(_in_place_of(who, worn), 17, UiTheme.DIM, "italic")
	whom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	whom.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(whom)
	_detail.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 2)
	_detail.add_child(grid)
	grid.add_child(Control.new())
	grid.add_child(_cell("Worn now: %s" % (ItemData.display_name(worn) if not worn.is_empty() else "nothing"), 15, UiTheme.DIM, "sc"))
	grid.add_child(_cell("This", 15, UiTheme.DIM, "sc"))
	for row: Array in _compare(who, piece, worn):
		grid.add_child(UiTheme.text(row[0], 19, UiTheme.PARCHMENT, "body", false))
		grid.add_child(_cell(row[1], 19, UiTheme.PARCHMENT))
		grid.add_child(_cell(row[2], 19, row[3]))


func _cell(content: String, size: int, color: Color, face := "body") -> Label:
	var label := UiTheme.text(content, size, color, face)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## Who'd wear it: of those who can, whoever wears the worst in that slot now.
func _for_whom(piece: Dictionary) -> String:
	var slot: String = ItemData.get_item(piece.id).slot
	var best := ""
	var lowest := 99
	for id: String in Campaign.crew:
		if slot == "weapon" and piece.id not in CrewData.weapon_lines(id):
			continue
		var worn: Dictionary = Items.wearing(id).get(slot, {})
		var tier := -1 if worn.is_empty() else ItemData.tier_of(worn)
		if tier < lowest:
			best = id
			lowest = tier
	return best if best != "" else String(Campaign.crew.keys()[0])


## "for Brenner, in place of his sword"
func _in_place_of(who: String, worn: Dictionary) -> String:
	var who_name := CrewData.short_name(who)
	var pronoun := String(CrewData.get_crew(who).get("pronoun", "they"))
	if worn.is_empty():
		return "for %s, who wears nothing there" % who_name
	if ItemData.is_named(worn.id):
		return "for %s, in place of %s" % [who_name, ItemData.display_name(worn)]
	var possessive: String = {"he": "his", "she": "her"}.get(pronoun, "their")
	var noun: String = ItemData.display_name(worn).split(" ")[-1].to_lower()
	return "for %s, in place of %s %s" % [who_name, possessive, noun]


## The comparison's rows: [what, worn now, this, this one's colour].
func _compare(who: String, piece: Dictionary, worn: Dictionary) -> Array:
	var have := ItemData.stats(worn)
	var offer := ItemData.stats(piece)
	var rows := []
	match ItemData.get_item(piece.id).slot:
		"weapon":
			rows.append(_number_row("Damage", have, offer, "damage", "+%d%%", 100.0, worn.is_empty()))
			# A different line swings differently: "quick, 14 stamina" against "slow, 18 stamina".
			if worn.is_empty():
				rows.append(["Swing", "-", _swing(who, piece.id, -1.0), UiTheme.OCHRE])
			elif worn.id != piece.id:
				var mine := _swing_cost(who, worn.id)
				var theirs := _swing_cost(who, piece.id)
				rows.append(["Swing", _swing(who, worn.id, theirs), _swing(who, piece.id, mine), UiTheme.OCHRE])
		"armour":
			rows.append(_number_row("Health", have, offer, "health", "+%d", 1.0, worn.is_empty()))
			var was := _moving(have)
			var now := _moving(offer)
			if was != now:
				rows.append(["Moving", "-" if worn.is_empty() else was, now, UiTheme.OCHRE])
		"trinket":
			rows.append(_number_row("Stamina", have, offer, "stamina", "+%d", 1.0, worn.is_empty()))
	if not worn.is_empty() and ItemData.get_item(worn.id).has("trait"):
		rows.append(["Its trait", ItemData.get_item(worn.id).trait, "none", DOWN])
	return rows


func _number_row(what: String, have: Dictionary, offer: Dictionary, key: String, form: String, factor: float, empty: bool) -> Array:
	var before := float(have.get(key, 0.0))
	var after := float(offer.get(key, 0.0))
	var colour := UP if after > before else (DOWN if after < before else UiTheme.PARCHMENT)
	return [what, "-" if empty else form % roundi(before * factor), form % roundi(after * factor), colour]


## "slow, 18 stamina · breaks a guard": quick or slow beside `other` (a swing's cost; < 0 for none).
func _swing(who: String, line: StringName, other: float) -> String:
	var cost := _swing_cost(who, line)
	var pace := "" if other < 0.0 or is_equal_approx(cost, other) else ("quick, " if cost < other else "slow, ")
	var knack: String = (" · " + LINE_FEEL[line][1]) if LINE_FEEL.has(line) else ""
	return "%s%d stamina%s" % [pace, roundi(cost), knack]


## What a swing of this line costs them in stamina.
func _swing_cost(who: String, line: StringName) -> float:
	var crew := CrewData.get_crew(who)
	if line == CrewData.weapon_line(who) or not crew.get("lines", {}).has(line):
		return float(crew.get("attack_cost", 0.0))
	return float(crew.lines[line].get("attack_cost", crew.get("attack_cost", 0.0)))


## Rolls and weight: "one roll, heavy", "two rolls, no weight".
func _moving(stats: Dictionary) -> String:
	var rolls := "two rolls" if stats.has("dodge_charges") else "one roll"
	var weight := int(stats.get("weight", 0))
	return "%s, %s" % [rolls, ["no weight", "heavy", "very heavy"][clampi(weight, 0, 2)]]


func _buy(index: int) -> void:
	if Campaign.buy_gear(index):
		Sfx.play("coins", Vector3.ZERO)


# --- Right: what he'll buy, and the apothecary's shelf ----------------------------------

func _buys() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 330
	column.add_child(UiTheme.text("The fence buys" if at_fence else "He'll buy", 26, UiTheme.PARCHMENT, "sc", false))
	column.add_child(UiTheme.text("Full worth, valuables and spare gear alike. Pell's stall sends them to Saltmarket." if at_fence
		else "At half their worth (the fence pays full, once Saltmarket's free).", 16, UiTheme.DIM, "italic"))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var bonus := Campaign.valuable_price_bonus()
	for id: StringName in Items.valuables.keys():
		var count: int = Items.valuables[id]
		var called := ItemData.display_name(id) + (" ×%d" % count if count > 1 else "")
		grid.add_child(_cell(called, 19, UiTheme.PARCHMENT))
		grid.add_child(_sell_button(Items.price(id, at_fence, bonus) * count, _sell_all_of.bind(id)))
	for i in Items.spare.size():
		var piece: Dictionary = Items.spare[i]
		grid.add_child(_cell("%s (spare)" % ItemData.display_name(piece), 19, ItemData.tier_color(piece)))
		grid.add_child(_sell_button(_gear_price(piece), _sell_gear.bind(i)))
	if Items.valuables.is_empty() and Items.spare.is_empty():
		var none := UiTheme.text("Nothing to sell. Strongboxes and officers carry valuables.", 17, UiTheme.DIM, "italic")
		none.custom_minimum_size.x = 320
		grid.add_child(none)
	if Campaign.has_service(&"apothecary"):
		column.add_child(UiTheme.rule())
		column.add_child(_shelf())
	column.add_child(UiTheme.rule())
	var foot := UiTheme.key_button("Esc", "Close", close)
	foot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(foot)
	return column


## The apothecary's kit, sold here once Tanners' Row is free (Campaign.buy_kit_apothecary).
func _shelf() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.add_child(UiTheme.text("The apothecary's shelf", 22, UiTheme.PARCHMENT, "sc", false))
	column.add_child(UiTheme.text("Tanners' Row's, %d a piece. No fire pots." % Campaign.APOTHECARY_PRICE, 16, UiTheme.DIM, "italic"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	for id: StringName in Campaign.APOTHECARY_SELLS:
		var icon := TextureRect.new()
		icon.texture = ItemView.icon(id, 64)
		icon.custom_minimum_size = Vector2(30, 30)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		grid.add_child(icon)
		var called := _cell("%s (%d)" % [ItemData.display_name(id), int(Items.kit.get(id, 0))], 18, UiTheme.PARCHMENT)
		called.autowrap_mode = TextServer.AUTOWRAP_OFF
		grid.add_child(called)
		var buy := _button("Buy for %d" % Campaign.APOTHECARY_PRICE, 16, _buy_kit.bind(id), false, Vector2(10, 3))
		buy.disabled = Campaign.coin < Campaign.APOTHECARY_PRICE
		grid.add_child(buy)
	return column


func _buy_kit(id: StringName) -> void:
	if Campaign.buy_kit_apothecary(id):
		Sfx.play("coins", Vector3.ZERO)


## What a spare piece fetches: half its worth here, full at the fence.
func _gear_price(piece: Dictionary) -> int:
	return roundi(ItemData.worth(piece) * (1.0 if at_fence else 0.5))


func _sell_button(pays: int, on_press: Callable) -> Button:
	var button := _button("Sell for %d" % pays, 16, on_press, false, Vector2(10, 3))
	button.add_theme_color_override("font_color", UiTheme.DIM)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


## A button in the screen's smaller sizes (key_button's are 24).
func _button(label: String, size: int, on_press: Callable, primary := false, pad := Vector2(12, 5)) -> Button:
	var button := Button.new()
	button.text = label
	button.add_theme_font_size_override("font_size", size)
	_style_button(button, primary, pad)
	button.pressed.connect(on_press)
	return button


func _style_button(button: Button, primary: bool, pad: Vector2) -> void:
	var looks := {
		"normal": [Color(0.17, 0.13, 0.09), UiTheme.OCHRE] if primary else [Color(0.11, 0.094, 0.078), UiTheme.IRON],
		"hover": [Color(0.2, 0.15, 0.12), Color(0.62, 0.45, 0.28)],
		"pressed": [Color(0.26, 0.1, 0.07), Color(0.7, 0.3, 0.2)],
		"disabled": [Color(0.08, 0.075, 0.07), Color(0.2, 0.18, 0.16)],
		"focus": [Color(0, 0, 0, 0), Color(0.75, 0.6, 0.35)],
	}
	for state: String in looks:
		var box := UiTheme._box(looks[state][0], looks[state][1], 1, 0)
		box.content_margin_left = pad.x
		box.content_margin_right = pad.x
		box.content_margin_top = pad.y
		box.content_margin_bottom = pad.y
		button.add_theme_stylebox_override(state, box)


func _sell_all_of(id: StringName) -> void:
	var coin := 0
	while Items.valuables.get(id, 0) > 0:
		coin += Items.sell(id, at_fence, Campaign.valuable_price_bonus())
	_earn(coin)


func _sell_gear(index: int) -> void:
	if index < 0 or index >= Items.spare.size():
		return
	var coin := _gear_price(Items.spare[index])
	Items.spare.remove_at(index)
	Items.changed.emit()
	_earn(coin)


func _earn(coin: int) -> void:
	if coin <= 0:
		return
	Campaign.coin += coin
	Sfx.play("coins", Vector3.ZERO)
	Campaign.save_game()
	Campaign.changed.emit()
