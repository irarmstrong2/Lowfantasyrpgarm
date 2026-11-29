extends UiScreen
## The crew dossier (frames 16 and 8), opened from the crew board: portrait, stats and worn
## gear; the skill tree (three branches of five, each node needing the one before, points from
## levels and flashbacks, reset free in the Old Baths); and what the crew member says happened
## that night against what the record says. Cycle 4 frame 2 adds the Crew board bar with a tab
## per crew member, and Nell's page. Cycle 9: move nodes (a second ring, crossed blades, rust),
## a move's card (how to throw it, what it does, its stamina, what it's for, what it replaced) and
## the Moves line under the tree.

const NUMERALS := ["I", "II", "III", "IV", "V"]
const ORDINALS := ["first", "second", "third", "fourth", "fifth", "sixth"]
const MOVES := preload("res://scripts/ui/move_words.gd")

var member_id := "brenner"
var _selected: StringName = &""
var _frame: PanelContainer


func open(id := "brenner") -> void:
	member_id = id
	var root := make_root()
	_frame = UiTheme.panel(0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.063, 0.055, 0.047, 0.96)
	style.border_color = UiTheme.IRON
	style.set_border_width_all(1)
	style.set_content_margin_all(0)
	_frame.add_theme_stylebox_override("panel", style)
	place(_frame, Vector2(40, 16), Vector2(1520, 868))
	root.add_child(_frame)
	_rebuild()


func _learned() -> Array:
	var member: Dictionary = Campaign.crew[member_id]
	if not member.has("skills"):
		member.skills = []
	return member.skills


func _points() -> int:
	var member: Dictionary = Campaign.crew[member_id]
	return SkillData.points(member.level, member.get("flashbacks", 0), _learned(), CrewData.get_crew(member_id).get("start_points", 0), member_id)


func _level() -> int:
	return int(Campaign.crew[member_id].level)


func _rebuild() -> void:
	for child in _frame.get_children():
		child.queue_free()
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	_frame.add_child(page)
	page.add_child(_tab_bar())
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_left", 34)
	room.add_theme_constant_override("margin_right", 34)
	room.add_theme_constant_override("margin_top", 20)
	room.add_theme_constant_override("margin_bottom", 20)
	page.add_child(room)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 36)
	room.add_child(columns)
	columns.add_child(_left())
	columns.add_child(_skills())
	columns.add_child(_right())


## The Crew board bar along the top: a tab per crew member (face and name; the open one in
## parchment over an ochre line), and how to close.
func _tab_bar() -> Control:
	var bar := VBoxContainer.new()
	bar.add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 60
	row.add_theme_constant_override("separation", 30)
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_left", 34)
	room.add_theme_constant_override("margin_right", 34)
	room.add_child(row)
	bar.add_child(room)
	var title := UiTheme.text("Crew board", 36, UiTheme.PARCHMENT, "sc", false)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	for id: String in Campaign.crew:
		row.add_child(_tab(id))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var close_hint := HBoxContainer.new()
	close_hint.add_theme_constant_override("separation", 8)
	close_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_hint.add_child(UiTheme.key("Esc"))
	close_hint.add_child(UiTheme.text("close", 18, UiTheme.DIM, "sc", false))
	row.add_child(close_hint)
	var line := ColorRect.new()
	line.color = Color("4d3f33")
	line.custom_minimum_size.y = 1
	bar.add_child(line)
	return bar


func _tab(id: String) -> Control:
	var on := id == member_id
	var tab := VBoxContainer.new()
	tab.add_theme_constant_override("separation", 8)
	tab.size_flags_vertical = Control.SIZE_SHRINK_END
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := UiTheme.portrait(CrewData.get_crew(id).get("portrait", ""), 32, true)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(face)
	row.add_child(UiTheme.text(CrewData.short_name(id), 24, UiTheme.PARCHMENT if on else UiTheme.DIM, "sc", false))
	tab.add_child(row)
	var under := ColorRect.new()
	under.color = UiTheme.OCHRE if on else Color(0, 0, 0, 0)
	under.custom_minimum_size.y = 2
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.add_child(under)
	if not on:
		tab.mouse_filter = Control.MOUSE_FILTER_STOP
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				show_member(id))
	return tab


## Turns to another crew member's page.
func show_member(id: String) -> void:
	if not Campaign.crew.has(id):
		return
	member_id = id
	_selected = &""
	_rebuild()


# --- Left: who, stats, gear ------------------------------------------------------------

func _left() -> Control:
	var member: Dictionary = Campaign.crew[member_id]
	var who := CrewData.get_crew(member_id)
	var bonus := Campaign.crew_bonus(member_id)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.custom_minimum_size.x = 250
	var face := UiTheme.portrait(who.get("portrait", ""), 250)
	face.custom_minimum_size = Vector2(250, 190)
	left.add_child(face)
	left.add_child(UiTheme.text(member.name, 34, UiTheme.PARCHMENT, "sc", false))
	left.add_child(UiTheme.text(who.get("role", ""), 19, UiTheme.DIM, "italic"))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	var ready: bool = member.wounded <= 0
	chips.add_child(_chip("Ready" if ready else "Wounded", UiTheme.TEAL if ready else Color(0.79, 0.25, 0.16)))
	for words: String in who.get("chips", []):
		chips.add_child(_chip(words, UiTheme.PARCHMENT))
	# Scars he's kept (Campaign.SCARS), in red, with what each does on hover.
	for scar in member.get("scars", []):
		var data: Dictionary = Campaign.SCARS.get(StringName(scar), {})
		if not data.is_empty():
			var chip := _chip(data.name, Color(0.79, 0.25, 0.16))
			chip.tooltip_text = data.says
			chips.add_child(chip)
	left.add_child(chips)
	left.add_child(UiTheme.rule())
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 20)
	stats.add_theme_constant_override("v_separation", 4)
	left.add_child(stats)
	_stat(stats, "Level", "%d  (%d / %d)" % [member.level, member.xp, Campaign.xp_needed(member.level)])
	_stat(stats, "Health", str(roundi(bonus.get("max_health", 100.0))))
	_stat(stats, "Damage", "+%d%%" % roundi((bonus.get("damage_mult", 1.0) - 1.0) * 100.0))
	_stat(stats, "Stamina", str(roundi(bonus.get("max_stamina", 100.0))))
	if int(bonus.get("dodge_charges", 1)) > 1:
		_stat(stats, "Rolls in a row", str(bonus.dodge_charges))
	_stat(stats, "Dressings", str(Campaign.dressings_for_raid(member_id)))
	left.add_child(UiTheme.text("Gear", 17, UiTheme.DIM, "sc", false))
	var gear := Items.wearing(member_id)
	var gear_lines := VBoxContainer.new()
	gear_lines.add_theme_constant_override("separation", 2)
	left.add_child(gear_lines)
	for slot: String in ItemData.SLOTS:
		var piece: Dictionary = gear.get(slot, {})
		if piece.is_empty():
			gear_lines.add_child(UiTheme.text("No %s yet" % slot, 19, UiTheme.DIM, "italic", false))
		else:
			gear_lines.add_child(UiTheme.text(ItemData.display_name(piece), 19, ItemData.tier_color(piece), "body", false))
	return left


# --- Middle: the skill tree ------------------------------------------------------------

func _skills() -> Control:
	var learned := _learned()
	var points := _points()
	var middle := VBoxContainer.new()
	middle.add_theme_constant_override("separation", 8)
	middle.custom_minimum_size.x = 690
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(UiTheme.text("Skills", 32, UiTheme.PARCHMENT, "sc", false))
	head.add_child(UiTheme.pips(points, maxi(points, 1)) if points > 0 else Control.new())
	head.add_child(UiTheme.text("%d point%s to spend" % [points, "" if points == 1 else "s"] if points > 0 else "no points to spend", 20, UiTheme.OCHRE if points > 0 else UiTheme.DIM, "sc", false))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	# A quiet button, smaller than the screen's main ones (frame 2).
	var reset := Button.new()
	reset.text = "Reset, free here"
	reset.add_theme_font_override("font", UiTheme.FONT)
	reset.add_theme_font_size_override("font_size", 18)
	reset.add_theme_color_override("font_color", UiTheme.DIM)
	for name in ["normal", "hover", "pressed", "disabled"]:
		var box := UiTheme._box(Color("1c1814") if name != "hover" else Color("241d16"), UiTheme.IRON, 1, 0)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 5
		box.content_margin_bottom = 6
		reset.add_theme_stylebox_override(name, box)
	reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(_reset)
	reset.disabled = learned.is_empty()
	head.add_child(reset)
	middle.add_child(head)
	var member: Dictionary = Campaign.crew[member_id]
	var flashbacks: int = member.get("flashbacks", 0)
	# Where the points came from: "2 from levels, 1 from a flashback, 1 spent"; Nell's start
	# with the three she joined with ("3 she came with, 2 spent").
	var start: int = CrewData.get_crew(member_id).get("start_points", 0)
	var sources: Array[String] = []
	if start > 0:
		sources.append("%d %s came with" % [start, CrewData.get_crew(member_id).get("pronoun", "they")])
	if start == 0 or member.level > 1:
		sources.append("%d from levels" % (member.level - 1))
	if start == 0 or flashbacks > 0:
		sources.append("%d from %s" % [flashbacks, "a flashback" if flashbacks == 1 else "flashbacks"])
	var spent := 0
	for id in learned:
		spent += int(SkillData.find(member_id, id).get("cost", 1))
	sources.append("%d spent" % spent)
	middle.add_child(UiTheme.text(", ".join(sources), 17, UiTheme.DIM, "body", false))
	for branch: Dictionary in SkillData.branches(member_id):
		middle.add_child(_branch_row(branch, learned, points))
	middle.add_child(_moves_strip(learned))
	if _selected == &"":
		_selected = _next_open(learned)
	if _selected != &"":
		middle.add_child(_detail(_selected, learned, points))
	return middle


func _branch_row(branch: Dictionary, learned: Array, points: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var label := VBoxContainer.new()
	label.custom_minimum_size.x = 150
	label.add_theme_constant_override("separation", 0)
	label.add_child(UiTheme.text(branch.name, 23, UiTheme.PARCHMENT, "sc", false))
	label.add_child(UiTheme.text(branch.line, 15, UiTheme.DIM, "italic", false))
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	for i in branch.nodes.size():
		var node: Dictionary = branch.nodes[i]
		var state := "learned" if learned.has(node.id) else ("open" if SkillData.can_learn(member_id, learned, node.id, points, _level()) else "locked")
		if i == 5 and state == "open":
			Story.show_tip(&"capstone")
		row.add_child(_node(node, i, state))
		if i < branch.nodes.size() - 1:
			var link := ColorRect.new()
			link.color = UiTheme.OCHRE if learned.has(node.id) else Color(0.29, 0.24, 0.19)
			link.custom_minimum_size = Vector2(18, 2)
			link.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var holder := MarginContainer.new()
			holder.add_theme_constant_override("margin_top", 24)
			holder.add_child(link)
			row.add_child(holder)
	return row


## One node: a numbered circle (the last a diamond) with its name under it.
func _node(node: Dictionary, index: int, state: String) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.custom_minimum_size.x = 92
	var is_move: bool = node.get("kind", "") == "move"
	var button := Button.new()
	button.custom_minimum_size = Vector2(50, 50)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(25 if index < 4 else 3)
	style.set_border_width_all(2)
	match state:
		"learned":
			style.bg_color = UiTheme.OCHRE
			style.border_color = Color(0.95, 0.78, 0.45)
		"open":
			style.bg_color = Color(0.17, 0.13, 0.09)
			style.border_color = UiTheme.OCHRE
			style.shadow_color = Color(0.81, 0.62, 0.31, 0.45)
			style.shadow_size = 8
		_:
			style.bg_color = Color(0.08, 0.07, 0.06)
			style.border_color = Color(0.29, 0.24, 0.19)
	if is_move and state == "learned":
		style.bg_color = UiTheme.RUST_FILL
		style.border_color = UiTheme.RUST_EDGE
	elif is_move and state == "open":
		style.bg_color = Color("2a1711")
		style.border_color = UiTheme.RUST
		style.shadow_color = Color(0.81, 0.42, 0.27, 0.45)
		style.shadow_size = 12
	if node.id == _selected:
		style.border_color = Color(1, 0.9, 0.65)
		style.set_border_width_all(3)
	for name in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(name, style)
	if index >= 4:
		# The fifth node of a branch is a diamond, the sixth a bigger one: a square turned in a
		# plain holder, since a container would undo the turn.
		var side := 42.0 if index == 5 else 36.0
		button.custom_minimum_size = Vector2(side, side)
		button.size = Vector2(side, side)
		button.pivot_offset = Vector2(side, side) * 0.5
		button.rotation = PI / 4
		button.position = Vector2(25.0 - side * 0.5, 25.0 - side * 0.5)
	else:
		button.text = "" if is_move else NUMERALS[index]
		button.add_theme_font_override("font", UiTheme.FONT)
		button.add_theme_font_size_override("font_size", 19)
		var ink := Color(0.12, 0.09, 0.06) if state == "learned" else (UiTheme.PARCHMENT if state == "open" else UiTheme.DIM)
		for colour in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(colour, ink)
	if is_move:
		_move_marks(button, index, state)
	button.pressed.connect(func() -> void:
		_selected = node.id
		_rebuild())
	if index >= 4:
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(50, 50)
		holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		holder.add_child(button)
		column.add_child(holder)
	else:
		column.add_child(button)
	var name_label := UiTheme.text(node.name, 15, UiTheme.PARCHMENT if state != "locked" else UiTheme.DIM, "sc", false)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.custom_minimum_size.x = 92
	if is_move:
		# "move" tucked close under the name, as the mockup sets it.
		var names := VBoxContainer.new()
		names.add_theme_constant_override("separation", -4)
		names.add_child(name_label)
		var under := UiTheme.text("move", 13, UiTheme.RUST, "italic", false)
		under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		names.add_child(under)
		column.add_child(names)
	else:
		column.add_child(name_label)
	return column


## A move's node (cycle 9): a second ring outside the first, and crossed blades where the numeral
## goes. Both sit on the button, so a diamond's turn takes them with it.
func _move_marks(button: Button, index: int, state: String) -> void:
	button.set_meta("move", true)
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.show_behind_parent = true
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0, 0, 0, 0)
	ring_style.border_color = Color("5a3a2c") if state == "locked" else UiTheme.RUST
	ring_style.set_border_width_all(2)
	ring_style.set_corner_radius_all(30 if index < 4 else 6)
	ring.add_theme_stylebox_override("panel", ring_style)
	ring.position = Vector2(-5, -5)
	ring.size = button.custom_minimum_size + Vector2(10, 10)
	button.add_child(ring)
	var side := 26.0 if index < 4 else 22.0
	var mark: Control = MOVES.MARK.new(side, Color("8a6a5a") if state == "locked" else UiTheme.PARCHMENT)
	mark.position = (button.custom_minimum_size - mark.custom_minimum_size) * 0.5
	if index >= 4:
		mark.rotation = -PI / 4
	button.add_child(mark)


## The Moves line under the tree (cycle 9): every move on the tree, learned ones with their keys,
## the rest dashed; clicking one opens its card.
func _moves_strip(learned: Array) -> Control:
	var strip := VBoxContainer.new()
	strip.name = "MovesStrip"
	strip.add_theme_constant_override("separation", 0)
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_top", 5)
	room.add_theme_constant_override("margin_bottom", 5)
	strip.add_child(_strip_line())
	strip.add_child(room)
	strip.add_child(_strip_line())
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 6)
	room.add_child(flow)
	var title := UiTheme.text("Moves", 20, UiTheme.PARCHMENT, "sc", false)
	title.custom_minimum_size.x = 66
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flow.add_child(title)
	if MOVES.learned_nodes(member_id, learned).is_empty():
		var none := UiTheme.text("None yet. A skill with crossed blades teaches one.", 17, UiTheme.DIM, "italic", false)
		none.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		flow.add_child(none)
	for node: Dictionary in MOVES.move_nodes(member_id):
		flow.add_child(_move_chip(node, learned.has(node.id)))
	return strip


func _strip_line() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color("2e261e")
	line.custom_minimum_size.y = 1
	return line


## One move on the Moves line: its mark, name and keys; a dashed "not learned" one before then.
func _move_chip(node: Dictionary, got: bool) -> Control:
	var chip: PanelContainer
	var box: StyleBoxFlat
	if got:
		chip = PanelContainer.new()
		box = UiTheme._box(Color("1d1511"), Color("6a3a2a"), 1, 0)
	else:
		chip = load("res://scripts/ui/dashed_panel.gd").new()
		chip.dash = Color("3a302a")
		box = UiTheme._box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	chip.add_theme_stylebox_override("panel", box)
	chip.set_meta("move", node.id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	row.add_child(MOVES.MARK.new(18.0, UiTheme.RUST if got else Color("5a4a40")))
	var name_label := UiTheme.text(node.name, 18, UiTheme.PARCHMENT if got else UiTheme.DIM, "sc", false)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_label)
	if got:
		row.add_child(MOVES.key_row(MOVES.keys(member_id, node.move, true), 17))
	else:
		var not_yet := UiTheme.text("not learned", 17, UiTheme.DIM, "italic", false)
		not_yet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(not_yet)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chip.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selected = node.id
			_rebuild())
	return chip


func _detail(id: StringName, learned: Array, points: int) -> Control:
	var node := SkillData.find(member_id, id)
	var where := SkillData.position_of(member_id, id)
	var branch: Dictionary = SkillData.branches(member_id)[where.x]
	var is_move: bool = node.get("kind", "") == "move"
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.075, 0.06, 0.96)
	style.border_color = UiTheme.RUST if is_move else UiTheme.OCHRE
	style.border_width_left = 3
	style.set_content_margin_all(18)
	style.content_margin_left = 22
	if is_move:
		# Its facts take room: the mockup's tighter edge.
		style.content_margin_top = 12
		style.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6 if is_move else 8)
	card.add_child(column)
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 12)
	title.add_child(UiTheme.text(node.name, 28, UiTheme.PARCHMENT, "sc", false))
	if is_move:
		card.name = "MoveCard"
		title.add_child(_move_tag())
	title.add_child(UiTheme.text("%s, %s of %d" % [branch.name, ORDINALS[where.y], branch.nodes.size()], 18, UiTheme.DIM, "italic", false))
	column.add_child(title)
	var text := UiTheme.text(node.text, 19 if is_move else 22)
	text.custom_minimum_size.x = 600
	column.add_child(text)
	if is_move:
		column.add_child(_move_facts(node))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	var need := SkillData.requires(member_id, id)
	var needs := "The first of its branch" if need == &"" else "Needs %s %s" % [SkillData.find(member_id, need).name, "✓" if learned.has(need) else "first"]
	var cost := int(node.get("cost", 1))
	var level_need := int(node.get("level", 1))
	if level_need > 1:
		needs += "  ·  level %d %s" % [level_need, "✓" if _level() >= level_need else "first"]
	var needs_line := UiTheme.text(needs + "  ·  costs %d point%s" % [cost, "" if cost == 1 else "s"], 19, UiTheme.DIM, "body", false)
	needs_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(needs_line)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	if learned.has(id):
		foot.add_child(UiTheme.text("Learned", 19, UiTheme.OCHRE, "sc", false))
	else:
		var learn := UiTheme.key_button("Enter", "Learn it", _learn.bind(id), true)
		learn.disabled = not SkillData.can_learn(member_id, learned, id, points, _level())
		foot.add_child(learn)
	column.add_child(foot)
	return card


## The rust "A move" tag beside a move card's name.
func _move_tag() -> Control:
	var tag := PanelContainer.new()
	var box := UiTheme._box(Color(0, 0, 0, 0), UiTheme.RUST, 1, 0)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 1
	box.content_margin_bottom = 2
	tag.add_theme_stylebox_override("panel", box)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.add_child(MOVES.MARK.new(14.0, UiTheme.RUST))
	row.add_child(UiTheme.text("A move", 14, UiTheme.RUST, "sc", false))
	tag.add_child(row)
	return tag


## A move card's facts: how to throw it, what it does, its stamina, who it's for, what it replaced.
func _move_facts(node: Dictionary) -> Control:
	var facts := GridContainer.new()
	facts.columns = 2
	facts.add_theme_constant_override("h_separation", 14)
	facts.add_theme_constant_override("v_separation", 0)
	var how := HFlowContainer.new()
	how.add_theme_constant_override("h_separation", 8)
	how.custom_minimum_size.x = 446
	how.add_child(UiTheme.text(MOVES.how(member_id, node.move) + ".", 18, UiTheme.PARCHMENT, "sc", false))
	how.add_child(MOVES.key_row(MOVES.keys(member_id, node.move), 18))
	_fact(facts, "How", how)
	_fact(facts, "What it does", _fact_words(MOVES.does(member_id, node.move)))
	_fact(facts, "Stamina", _fact_words(MOVES.stamina(member_id, node.move)))
	_fact(facts, "Good against", _fact_words(node.get("against", "")))
	var was := HBoxContainer.new()
	was.add_theme_constant_override("separation", 6)
	was.custom_minimum_size.x = 446
	was.add_child(UiTheme.text(node.get("replaces", ""), 18, UiTheme.PARCHMENT, "body", false))
	var then := UiTheme.text("(%s)" % node.get("was", ""), 18, UiTheme.DIM)
	then.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	was.add_child(then)
	_fact(facts, "In place of", was)
	return facts


func _fact(grid: GridContainer, name: String, value: Control) -> void:
	var label := UiTheme.text(name, 16, UiTheme.DIM, "sc", false)
	label.custom_minimum_size.x = 140
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	grid.add_child(label)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(value)


func _fact_words(words: String) -> Label:
	var label := UiTheme.text(words, 18)
	label.custom_minimum_size.x = 446
	return label


func _next_open(learned: Array) -> StringName:
	for branch: Dictionary in SkillData.branches(member_id):
		for node: Dictionary in branch.nodes:
			if not learned.has(node.id):
				return node.id
	return &""


func _learn(id: StringName) -> void:
	if not SkillData.can_learn(member_id, _learned(), id, _points(), _level()):
		return
	_learned().append(id)
	Campaign.save_game()
	Campaign.changed.emit()
	_selected = _next_open(_learned())
	_rebuild()


func _reset() -> void:
	_learned().clear()
	Campaign.save_game()
	Campaign.changed.emit()
	_selected = &""
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and _selected != &"":
		get_viewport().set_input_as_handled()
		_learn(_selected)
		return
	super(event)


# --- Right: the night of the gate ------------------------------------------------------

func _right() -> Control:
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	right.custom_minimum_size.x = 290
	right.add_child(UiTheme.text("The night of the gate", 18, UiTheme.DIM, "sc", false))
	if member_id == "nell":
		return _nell_night(right)
	if member_id == "ravel":
		right.add_child(_quote_box("What he says", "\"I tended the wounded.\"", UiTheme.OCHRE, false))
		right.add_child(_quote_box("What the record says", "Physician to the palace. Presumed dead. Not dead.", UiTheme.DIM, true))
		return right
	if member_id == "oddo":
		right.add_child(_quote_box("What he says", "\"I fought on the wall till it fell.\"", UiTheme.OCHRE, false))
		right.add_child(_quote_box("What the record says", "Third company, the sea wall. Nothing else, yet.", UiTheme.DIM, true))
		return right
	var says :="\"I held the stair as long as a man could.\"" if Story.has_evidence("brenner_account") else "He hasn't said, yet."
	right.add_child(_quote_box("What he says", says, UiTheme.OCHRE, false))
	var record := "Sealed. The rest of his file is still in the customs house."
	if Story.has_evidence("keep_stair"):
		record = "The duke was cut down on the keep stair while fleeing. The stair was unguarded."
	right.add_child(_quote_box("What the record says", record, UiTheme.DIM, not Story.has_evidence("keep_stair")))
	if Campaign.flags.has("flashback_keep_stair"):
		right.add_child(_quote_box("Remembered", "The keep stair, as he tells it.  +1 point", UiTheme.PARCHMENT, false))
	return right


## Nell's side of the night (frame 2): what she says, what the record says (nothing), and a
## memory still to come.
func _nell_night(right: VBoxContainer) -> Control:
	var says := "\"I was nowhere near the sea wall that night.\"" if Story.has_evidence("nell_account") else "She hasn't said, yet."
	right.add_child(_quote_box("What she says", says, UiTheme.OCHRE, false, 18, 23))
	var record := PanelContainer.new()
	record.add_theme_stylebox_override("panel", _night_box(Color("17130f"), Color("4a3e31")))
	var record_lines := VBoxContainer.new()
	record_lines.add_theme_constant_override("separation", 6)
	record_lines.add_child(UiTheme.text("What the record says", 18, UiTheme.DIM, "sc", false))
	var nothing := UiTheme.text("Nothing yet. Nobody writes down a dock thief.", 21, UiTheme.PARCHMENT, "italic")
	nothing.custom_minimum_size.x = 250
	record_lines.add_child(nothing)
	record.add_child(record_lines)
	right.add_child(record)
	var memory: PanelContainer = load("res://scripts/ui/dashed_panel.gd").new()
	memory.dash = Color("4a3e31")
	memory.add_theme_stylebox_override("panel", _night_box(Color("141110"), Color(0, 0, 0, 0)))
	var memory_lines := VBoxContainer.new()
	memory_lines.add_theme_constant_override("separation", 6)
	memory_lines.add_child(UiTheme.text("Remembered", 18, UiTheme.DIM, "sc", false))
	var not_yet := UiTheme.text("Not yet. Her side of the night opens once the case board has something to put to her.", 20, UiTheme.DIM)
	not_yet.custom_minimum_size.x = 250
	memory_lines.add_child(not_yet)
	memory.add_child(memory_lines)
	right.add_child(memory)
	return right


func _night_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := UiTheme._box(fill, edge, 1 if edge.a > 0.0 else 0, 14)
	style.content_margin_left = 18
	style.content_margin_right = 18
	return style


func _chip(words: String, colour: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UiTheme._box(Color(0.09, 0.075, 0.06), UiTheme.IRON, 1, 6))
	chip.add_child(UiTheme.text(words, 16, colour, "sc", false))
	return chip


func _stat(grid: GridContainer, name: String, value: String) -> void:
	grid.add_child(UiTheme.text(name, 20, UiTheme.PARCHMENT, "body", false))
	grid.add_child(UiTheme.text(value, 20, UiTheme.PARCHMENT, "body", false))


func _quote_box(title: String, words: String, colour: Color, sealed: bool, title_size := 17, words_size := 21) -> PanelContainer:
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0) if sealed else Color(0.11, 0.094, 0.07)
	style.border_color = Color(0.35, 0.29, 0.22) if sealed else colour
	style.border_width_left = 3 if not sealed else 1
	if sealed:
		style.set_border_width_all(1)
	style.set_content_margin_all(14)
	style.content_margin_left = 18
	box.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	box.add_child(column)
	column.add_child(UiTheme.text(title, title_size, colour if not sealed else UiTheme.DIM, "sc", false))
	var text := UiTheme.text(words, words_size if not sealed else 19, UiTheme.PARCHMENT if not sealed else UiTheme.DIM, "italic" if not sealed else "body")
	text.custom_minimum_size.x = 250
	column.add_child(text)
	return box
