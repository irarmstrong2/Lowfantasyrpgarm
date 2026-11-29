extends UiScreen
## The stores (frame 1): what one of the crew wears on the left (cycle 6: a tab for each, keys
## 1-9 and Tab, when there's more than Brenner), the crew's spare gear in the middle with a
## comparison against what they wear, then kit, valuables and keepsakes. Opened from
## the stores chest in the Old Baths; in a raid, I opens it as the pack (this raid's finds,
## the kit left on the belt), and gear can't be swapped.

const PANEL_AT := Vector2(80, 50)
const PANEL_SIZE := Vector2(1440, 800)
const TILE := 96.0
const SWING_COST := 14

var crew_id := "brenner"
## Whoever the stores showed last: they open on them again (Brenner the first time).
static var last_viewed := "brenner"
var in_raid := false
var _selected := 0
var _body: Control
var _tabs: HBoxContainer


func open(raid := false) -> void:
	in_raid = raid
	toggle_action = &"stores"
	if Campaign.crew.has(last_viewed):
		crew_id = last_viewed
	var root := make_root()
	var frame := UiTheme.panel(0)
	place(frame, PANEL_AT, PANEL_SIZE)
	root.add_child(frame)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	frame.add_child(layout)
	layout.add_child(_header())
	_body = HBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(_body)
	layout.add_child(_footer())
	Items.changed.connect(_rebuild)
	_rebuild()


func _header() -> Control:
	var bar := _band(72, true)
	var row: HBoxContainer = bar.get_meta("row")
	row.add_child(UiTheme.text("Your pack" if in_raid else "The stores", 34, UiTheme.PARCHMENT, "sc", false))
	row.add_child(UiTheme.text("Lost if the raid fails" if in_raid else "What the crew holds in common", 19, UiTheme.DIM, "italic", false))
	var gap := Control.new()
	gap.custom_minimum_size.x = 30
	row.add_child(gap)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 30)
	row.add_child(_tabs)
	_fill_tabs()
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(UiTheme.key_hint(Settings.key_text("stores") if InputMap.has_action("stores") else "Esc", "close", 18))
	return bar


func _footer() -> Control:
	var bar := _band(58, false)
	var row: HBoxContainer = bar.get_meta("row")
	if not in_raid:
		row.add_child(UiTheme.key_hint("E", "wear the selected piece", 17))
	row.add_child(UiTheme.key_hint("Click", "a keepsake to look at it", 17))
	if _has_tabs():
		row.add_child(UiTheme.key_hint("Tab", "next of the crew", 17))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var where := "Valuables are sold at Pell's stall, or to the fence once Saltmarket is free."
	if Campaign.has_service(&"fence"):
		where = "Valuables are sold to the fence in the Old Baths."
	if in_raid:
		where = "Gear can't be changed until you're back at the Old Baths."
	row.add_child(UiTheme.text(where, 17, UiTheme.DIM, "italic", false))
	return bar


# --- Crew tabs (cycle 6 frame 1) -----------------------------------------------------------

func _has_tabs() -> bool:
	return Campaign.crew.size() > 1


## A tab per crew member: portrait, short name and number key, the one shown underlined.
func _fill_tabs() -> void:
	for child in _tabs.get_children():
		child.queue_free()
	if not _has_tabs():
		return
	var ids: Array = Campaign.crew.keys()
	for i in mini(ids.size(), 9):
		var id: String = ids[i]
		var on := id == crew_id
		var tab := PanelContainer.new()
		tab.name = "Tab_" + id
		tab.mouse_filter = Control.MOUSE_FILTER_STOP
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0)
		style.border_color = UiTheme.OCHRE if on else Color(0, 0, 0, 0)
		style.border_width_bottom = 2
		style.content_margin_left = 2
		style.content_margin_right = 2
		style.content_margin_top = 4
		style.content_margin_bottom = 8
		tab.add_theme_stylebox_override("panel", style)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(UiTheme.portrait(id, 34, true))
		row.add_child(UiTheme.text(CrewData.short_name(id), 22, UiTheme.PARCHMENT if on else UiTheme.DIM, "sc", false))
		var cap := UiTheme.key(str(i + 1), 13)
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(cap)
		tab.add_child(row)
		tab.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				show_crew(id))
		_tabs.add_child(tab)


## Shows one crew member's side of the stores.
func show_crew(id: String) -> void:
	if not Campaign.crew.has(id) or id == crew_id:
		return
	crew_id = id
	last_viewed = id
	_fill_tabs()
	_rebuild()


## A header or footer strip, ruled off from the body; its row is in meta "row".
func _band(height: float, top: bool) -> PanelContainer:
	var band := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = Color(0.23, 0.19, 0.15)
	if top:
		style.border_width_bottom = 1
	else:
		style.border_width_top = 1
	band.add_theme_stylebox_override("panel", style)
	band.custom_minimum_size.y = height
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	band.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	margin.add_child(row)
	# Key caps and labels sit in the middle of the strip rather than stretching to its height.
	row.child_entered_tree.connect(func(child: Node) -> void:
		if child is Control:
			child.size_flags_vertical = Control.SIZE_SHRINK_CENTER)
	band.set_meta("row", row)
	return band


func _rebuild() -> void:
	for child in _body.get_children():
		child.queue_free()
	_body.add_child(_column(340, _wearing))
	_body.add_child(_divider())
	_body.add_child(_column(660, _spare))
	_body.add_child(_divider())
	_body.add_child(_column(430, _kit_and_valuables))


func _column(width: float, fill: Callable) -> Control:
	var margin := MarginContainer.new()
	margin.custom_minimum_size.x = width
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26 if side != "top" else 22)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	fill.call(column)
	return margin


func _divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.23, 0.19, 0.15)
	line.custom_minimum_size = Vector2(1, 0)
	return line


# --- Left: what he wears --------------------------------------------------------------

func _wearing(column: VBoxContainer) -> void:
	var member: Dictionary = Campaign.crew[crew_id]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(UiTheme.portrait(crew_id, 64, true))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 2)
	who.add_child(UiTheme.text(member.name, 26, UiTheme.PARCHMENT, "sc", false))
	who.add_child(UiTheme.text("Level %d  ·  %s" % [member.level, CrewData.fighting_words(crew_id)], 18, UiTheme.DIM, "body", false))
	head.add_child(who)
	column.add_child(head)
	column.add_child(UiTheme.text("What he wears", 18, UiTheme.DIM, "sc", false))
	var gear := Items.wearing(crew_id)
	for slot: String in ItemData.SLOTS:
		var piece: Dictionary = gear.get(slot, {})
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.add_child(_tile(piece, false, null, TILE, crew_id))
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 1)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(UiTheme.text(ItemData.SLOT_NAMES[slot], 15, UiTheme.DIM, "sc", false))
		if piece.is_empty():
			words.add_child(UiTheme.text("Nothing", 22, UiTheme.DIM, "body", false))
		else:
			words.add_child(UiTheme.text(ItemData.display_name(piece), 22, ItemData.tier_color(piece), "body", false))
			var look := ItemData.crew_look_words(piece, crew_id)
			var line := UiTheme.text(ItemData.summary(piece) + ("  ·  " + look if look != "" else ""), 17, UiTheme.DIM)
			line.custom_minimum_size.x = 180
			words.add_child(line)
		row.add_child(words)
		column.add_child(row)
	column.add_child(UiTheme.rule())
	column.add_child(UiTheme.text("Named pieces come from officers, the first time each one falls. They trade numbers for one odd habit.", 16, UiTheme.DIM, "italic"))


# --- Middle: spare gear and the comparison --------------------------------------------

func _spare(column: VBoxContainer) -> void:
	var pieces: Array = Items.pack_gear if in_raid else Items.spare
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(UiTheme.text("Found this raid" if in_raid else "Spare gear", 19, UiTheme.DIM, "sc", false))
	head.add_child(UiTheme.text("%d piece%s" % [pieces.size(), "" if pieces.size() == 1 else "s"], 17, UiTheme.DIM, "body", false))
	column.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	_selected = clampi(_selected, 0, maxi(pieces.size() - 1, 0))
	for i in maxi(10, pieces.size()):
		if i < pieces.size():
			var tile := _tile(pieces[i], i == _selected, _select.bind(i))
			var owner := "" if in_raid else owner_of(pieces[i])
			if owner != "":
				tile.add_child(_not_theirs(owner))
			grid.add_child(tile)
		else:
			grid.add_child(_empty_tile())
	if pieces.is_empty():
		column.add_child(UiTheme.text("Nothing spare. Officers drop gear, and the fence sells a piece a week.", 18, UiTheme.DIM, "italic"))
		return
	column.add_child(_details(pieces[_selected]))


## The dark cover on a weapon the member shown doesn't fight with, naming whose it is.
func _not_theirs(owner: String) -> Control:
	var cover := ColorRect.new()
	cover.name = "NotTheirs"
	cover.color = Color(0.03, 0.027, 0.024, 0.72)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiTheme.text("%s's" % CrewData.short_name(owner), 15, UiTheme.DIM, "sc", false)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -26
	label.offset_bottom = -6
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cover.add_child(label)
	return cover


func _select(index: int) -> void:
	_selected = index
	_rebuild()


func _details(piece: Dictionary) -> Control:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.075, 0.06, 0.96)
	style.border_color = UiTheme.OCHRE
	style.border_width_left = 3
	style.set_content_margin_all(18)
	style.content_margin_left = 22
	card.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)
	var slot: String = ItemData.get_item(piece.id).slot
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 14)
	title.add_child(UiTheme.text(ItemData.display_name(piece), 28, ItemData.tier_color(piece), "body", false))
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UiTheme._box(Color(0, 0, 0, 0), ItemData.tier_color(piece), 1, 4))
	chip.add_child(UiTheme.text(ItemData.TIERS[ItemData.tier_of(piece)], 15, ItemData.tier_color(piece), "sc", false))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_child(chip)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(spacer)
	title.add_child(UiTheme.text(ItemData.SLOT_NAMES[slot], 17, UiTheme.DIM, "sc", false))
	column.add_child(title)
	if piece.has("from"):
		column.add_child(UiTheme.text(piece.from, 18, UiTheme.DIM, "italic", false))
	var worn: Dictionary = Items.wearing(crew_id).get(slot, {})
	var table := GridContainer.new()
	table.columns = 4
	table.add_theme_constant_override("h_separation", 34)
	table.add_theme_constant_override("v_separation", 6)
	column.add_child(table)
	for cell in ["", "This", "Worn: " + (ItemData.TIERS[ItemData.tier_of(worn)] if not worn.is_empty() else "nothing"), ""]:
		table.add_child(UiTheme.text(cell, 15, UiTheme.DIM, "sc", false))
	var a := ItemData.stats(piece)
	var b := ItemData.stats(worn)
	match slot:
		"weapon":
			_compare(table, "Damage", a.get("damage", 0.0) * 100.0, b.get("damage", 0.0) * 100.0, "+%d%%")
			_compare(table, "Swing costs", SWING_COST, SWING_COST, "%d")
		"armour":
			_compare(table, "Health", a.get("health", 0.0), b.get("health", 0.0), "+%d")
		"trinket":
			_compare(table, "Stamina", a.get("stamina", 0.0), b.get("stamina", 0.0), "+%d")
	_compare(table, "Worth", ItemData.worth(piece), ItemData.worth(worn) if not worn.is_empty() else 0, "%d")
	var habit: String = ItemData.get_item(piece.id).get("trait", "")
	if habit != "":
		column.add_child(UiTheme.text(habit + ".", 19, ItemData.TIER_COLORS[ItemData.NAMED], "italic"))
	var owner := owner_of(piece)
	if not in_raid and owner != "":
		var whose := UiTheme.text("%s's weapon: %s doesn't fight with it." % [CrewData.short_name(owner), CrewData.short_name(crew_id)], 19, UiTheme.DIM, "italic")
		whose.name = "NotTheirs"
		column.add_child(whose)
	elif not in_raid:
		column.add_child(UiTheme.key_button("E", "Give it to %s" % Campaign.crew[crew_id].name.get_slice(" ", 1), _wear, true))
		if not worn.is_empty():
			column.add_child(UiTheme.text("The %s goes back in the stores." % ItemData.display_name(worn), 16, UiTheme.DIM, "italic", false))
	return card


func _compare(table: GridContainer, label: String, this: float, worn: float, format: String) -> void:
	table.add_child(UiTheme.text(label, 20, UiTheme.PARCHMENT, "body", false))
	table.add_child(UiTheme.text(format % roundi(this), 20, UiTheme.PARCHMENT, "body", false))
	table.add_child(UiTheme.text(format % roundi(worn), 20, UiTheme.DIM, "body", false))
	var delta := roundi(this - worn)
	var text := "same" if delta == 0 else ("▲ %d" % delta if delta > 0 else "▼ %d" % -delta)
	var colour := UiTheme.DIM if delta == 0 else (UiTheme.TEAL if delta > 0 else Color(0.79, 0.25, 0.16))
	if label == "Swing costs" and delta != 0:
		colour = UiTheme.TEAL if delta < 0 else Color(0.79, 0.25, 0.16)
	table.add_child(UiTheme.text(text, 18, colour, "body", false))


## Whose weapon this is when the member shown can't fight with it (a crew id), else "".
func owner_of(piece) -> String:
	if piece == null or (piece is Dictionary and piece.is_empty()):
		return ""
	var id: StringName = piece.id if piece is Dictionary else StringName(piece)
	if ItemData.get_item(id).get("slot", "") != "weapon" or id in CrewData.weapon_lines(crew_id):
		return ""
	var owner := CrewData.line_owner(id, Campaign.crew.keys())
	return owner if owner != "" else "nobody"


func _wear() -> void:
	if in_raid or Items.spare.is_empty() or _selected >= Items.spare.size() or owner_of(Items.spare[_selected]) != "":
		return
	Items.wear(crew_id, _selected)
	Campaign.save_game()


# --- Right: kit, valuables, keepsakes -------------------------------------------------

func _kit_and_valuables(column: VBoxContainer) -> void:
	column.add_child(UiTheme.text("Kit", 19, UiTheme.DIM, "sc", false))
	var dressings := Campaign.dressings_for_raid(crew_id)
	_row(column, &"dressing", ItemData.ITEMS.dressing.name, "%s  ·  given every raid" % Settings.key_text("bind"), str(dressings))
	for id: StringName in ItemData.KIT:
		var count: int = Items.belt_count(id) if in_raid else Items.kit.get(id, 0)
		var key := Settings.key_text(ItemData.ITEMS[id].key) if InputMap.has_action(ItemData.ITEMS[id].key) else ""
		_row(column, id, ItemData.ITEMS[id].name, "%s  ·  %s" % [key, ItemData.ITEMS[id].text], str(count))
	column.add_child(UiTheme.rule())
	var valuables: Dictionary = Items.pack_valuables if in_raid else Items.valuables
	var worth := 0
	for id: StringName in valuables:
		worth += ItemData.worth(id) * valuables[id]
	var head := HBoxContainer.new()
	head.add_child(UiTheme.text("Valuables", 19, UiTheme.DIM, "sc", false))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(UiTheme.text("worth %d in all" % worth, 17, UiTheme.DIM, "body", false))
	column.add_child(head)
	if valuables.is_empty():
		column.add_child(UiTheme.text("None yet. Strongboxes and officers carry them.", 17, UiTheme.DIM, "italic"))
	for id: StringName in valuables:
		var count: int = valuables[id]
		_row(column, id, ItemData.display_name(id), "", ("%d each  ×%d" % [ItemData.worth(id), count]) if count > 1 else str(ItemData.worth(id)))
	column.add_child(UiTheme.rule())
	column.add_child(UiTheme.text("Keepsakes", 19, UiTheme.DIM, "sc", false))
	var shelf := HFlowContainer.new()
	shelf.add_theme_constant_override("h_separation", 14)
	shelf.add_theme_constant_override("v_separation", 10)
	column.add_child(shelf)
	if Items.keepsakes.is_empty():
		column.add_child(UiTheme.text("Nothing kept yet.", 17, UiTheme.DIM, "italic"))
	for id: StringName in Items.keepsakes:
		var keep := VBoxContainer.new()
		keep.add_theme_constant_override("separation", 2)
		keep.custom_minimum_size.x = 78
		keep.add_child(_tile(id, false, _inspect.bind(id), 64.0))
		var name := UiTheme.text(ItemData.display_name(id), 14, UiTheme.PARCHMENT, "body")
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.custom_minimum_size.x = 78
		keep.add_child(name)
		shelf.add_child(keep)


func _row(column: VBoxContainer, id: StringName, name: String, note: String, count: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_tile(id, false, null, 46.0))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(UiTheme.text(name, 20, UiTheme.PARCHMENT, "body", false))
	if note != "":
		words.add_child(UiTheme.text(note, 15, UiTheme.DIM, "body", false))
	row.add_child(words)
	row.add_child(UiTheme.text(count, 19, UiTheme.PARCHMENT, "body", false))
	column.add_child(row)


func _inspect(id: StringName) -> void:
	var view: UiScreen = load("res://scripts/ui/inspect_view.gd").new()
	get_parent().add_child(view)
	view.open(id)


# --- Tiles ----------------------------------------------------------------------------

## A square with the item's icon; gear gets its tier colour along the bottom.
## `crew`: whose it is, for a piece someone wears (his own look can change the picture).
func _tile(entry, selected: bool, on_press, size := TILE, crew := "") -> Control:
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(size, size)
	tile.focus_mode = Control.FOCUS_NONE
	var empty: bool = entry is Dictionary and entry.is_empty()
	var edge: Color = ItemData.tier_color(entry) if not empty and ItemData.is_gear(entry.id if entry is Dictionary else entry) else Color(0.29, 0.24, 0.19)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.085, 0.07)
	style.border_color = UiTheme.OCHRE if selected else Color(0.29, 0.24, 0.19)
	style.set_border_width_all(2 if selected else 1)
	if not empty:
		style.border_width_bottom = 3
		if not selected:
			style.border_color = Color(0.29, 0.24, 0.19)
	for state in ["normal", "hover", "pressed", "focus"]:
		var copy: StyleBoxFlat = style.duplicate()
		if state == "hover":
			copy.bg_color = Color(0.14, 0.115, 0.09)
		tile.add_theme_stylebox_override(state, copy)
	if not empty:
		var picture := TextureRect.new()
		picture.texture = ItemView.icon(entry, 128, crew)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		picture.offset_left = 6
		picture.offset_top = 6
		picture.offset_right = -6
		picture.offset_bottom = -8
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(picture)
		var bar := ColorRect.new()
		bar.color = edge
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = -3
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(bar)
	if on_press is Callable:
		tile.pressed.connect(on_press)
	else:
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tile


func _empty_tile() -> Control:
	var tile := Panel.new()
	tile.custom_minimum_size = Vector2(TILE, TILE)
	tile.add_theme_stylebox_override("panel", UiTheme._box(Color(0.05, 0.045, 0.04, 0.6), Color(0.2, 0.17, 0.14), 1, 0))
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tile


func _unhandled_input(event: InputEvent) -> void:
	if not in_raid and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_wear()
		return
	if _has_tabs() and event is InputEventKey and event.pressed and not event.echo:
		var ids: Array = Campaign.crew.keys()
		if (event as InputEventKey).keycode == KEY_TAB:
			get_viewport().set_input_as_handled()
			show_crew(ids[(ids.find(crew_id) + 1) % ids.size()])
			return
		var index: int = (event as InputEventKey).keycode - KEY_1
		if index >= 0 and index < mini(ids.size(), 9):
			get_viewport().set_input_as_handled()
			show_crew(ids[index])
			return
	super(event)
