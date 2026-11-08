extends UiScreen
## The crew dossier (frames 16 and 8), opened from the crew board: portrait, stats and worn
## gear; the skill tree (three branches of five, each node needing the one before, points from
## levels and flashbacks, reset free in the Old Baths); and what the crew member says happened
## that night against what the record says.

const NUMERALS := ["I", "II", "III", "IV", "V"]
const ORDINALS := ["first", "second", "third", "fourth", "fifth"]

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
	style.set_content_margin_all(30)
	style.content_margin_left = 34
	style.content_margin_right = 34
	_frame.add_theme_stylebox_override("panel", style)
	place(_frame, Vector2(90, 50), Vector2(1420, 800))
	root.add_child(_frame)
	_rebuild()


func _learned() -> Array:
	var member: Dictionary = Campaign.crew[member_id]
	if not member.has("skills"):
		member.skills = []
	return member.skills


func _points() -> int:
	var member: Dictionary = Campaign.crew[member_id]
	return SkillData.points(member.level, member.get("flashbacks", 0), _learned())


func _rebuild() -> void:
	for child in _frame.get_children():
		child.queue_free()
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 34)
	_frame.add_child(columns)
	columns.add_child(_left())
	columns.add_child(_skills())
	columns.add_child(_right())


# --- Left: who, stats, gear ------------------------------------------------------------

func _left() -> Control:
	var member: Dictionary = Campaign.crew[member_id]
	var person: Dictionary = StoryData.PEOPLE[StringName(member_id)]
	var bonus := Campaign.crew_bonus(member_id)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.custom_minimum_size.x = 260
	left.add_child(UiTheme.portrait(person.portrait, 260))
	left.add_child(UiTheme.text(member.name, 34, UiTheme.PARCHMENT, "sc", false))
	left.add_child(UiTheme.text("Sergeant of the palace guard, disgraced", 18, UiTheme.DIM, "italic"))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	var ready: bool = member.wounded <= 0
	chips.add_child(_chip("Ready" if ready else "Wounded", UiTheme.TEAL if ready else Color(0.79, 0.25, 0.16)))
	chips.add_child(_chip("Sword and shield", UiTheme.PARCHMENT))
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
	_stat(stats, "Dressings", str(Campaign.dressings_for_raid(member_id)))
	left.add_child(UiTheme.text("Gear", 17, UiTheme.DIM, "sc", false))
	var gear := Items.wearing(member_id)
	for slot: String in ItemData.SLOTS:
		var piece: Dictionary = gear.get(slot, {})
		if piece.is_empty():
			left.add_child(UiTheme.text("No %s" % slot, 19, UiTheme.DIM, "body", false))
		else:
			left.add_child(UiTheme.text(ItemData.display_name(piece), 19, ItemData.tier_color(piece), "body", false))
	return left


# --- Middle: the skill tree ------------------------------------------------------------

func _skills() -> Control:
	var learned := _learned()
	var points := _points()
	var middle := VBoxContainer.new()
	middle.add_theme_constant_override("separation", 16)
	middle.custom_minimum_size.x = 690
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(UiTheme.text("Skills", 30, UiTheme.PARCHMENT, "sc", false))
	head.add_child(UiTheme.pips(points, maxi(points, 1)) if points > 0 else Control.new())
	head.add_child(UiTheme.text("%d point%s to spend" % [points, "" if points == 1 else "s"] if points > 0 else "no points to spend", 19, UiTheme.OCHRE if points > 0 else UiTheme.DIM, "sc", false))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var reset := UiTheme.key_button("", "Reset, free here", _reset)
	reset.disabled = learned.is_empty()
	head.add_child(reset)
	middle.add_child(head)
	var member: Dictionary = Campaign.crew[member_id]
	var flashbacks: int = member.get("flashbacks", 0)
	middle.add_child(UiTheme.text("%d from levels, %d from %s, %d spent" % [member.level - 1, flashbacks, "a flashback" if flashbacks == 1 else "flashbacks", learned.size()], 17, UiTheme.DIM, "body", false))
	for branch: Dictionary in SkillData.branches(member_id):
		middle.add_child(_branch_row(branch, learned, points))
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
		var state := "learned" if learned.has(node.id) else ("open" if SkillData.can_learn(member_id, learned, node.id, points) else "locked")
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
	if node.id == _selected:
		style.border_color = Color(1, 0.9, 0.65)
		style.set_border_width_all(3)
	for name in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(name, style)
	if index == 4:
		# The last node of a branch is a diamond: a square turned in a plain holder, since a
		# container would undo the turn.
		button.custom_minimum_size = Vector2(36, 36)
		button.size = Vector2(36, 36)
		button.pivot_offset = Vector2(18, 18)
		button.rotation = PI / 4
		button.position = Vector2(7, 7)
	else:
		button.text = NUMERALS[index]
		button.add_theme_font_override("font", UiTheme.FONT)
		button.add_theme_font_size_override("font_size", 19)
		var ink := Color(0.12, 0.09, 0.06) if state == "learned" else (UiTheme.PARCHMENT if state == "open" else UiTheme.DIM)
		for colour in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(colour, ink)
	button.pressed.connect(func() -> void:
		_selected = node.id
		_rebuild())
	if index == 4:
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
	column.add_child(name_label)
	return column


func _detail(id: StringName, learned: Array, points: int) -> Control:
	var node := SkillData.find(member_id, id)
	var where := SkillData.position_of(member_id, id)
	var branch: Dictionary = SkillData.branches(member_id)[where.x]
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.075, 0.06, 0.96)
	style.border_color = UiTheme.OCHRE
	style.border_width_left = 3
	style.set_content_margin_all(18)
	style.content_margin_left = 22
	card.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 12)
	title.add_child(UiTheme.text(node.name, 26, UiTheme.PARCHMENT, "sc", false))
	title.add_child(UiTheme.text("%s, %s of five" % [branch.name, ORDINALS[where.y]], 17, UiTheme.DIM, "italic", false))
	column.add_child(title)
	var text := UiTheme.text(node.text, 21)
	text.custom_minimum_size.x = 600
	column.add_child(text)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	var need := SkillData.requires(member_id, id)
	var needs := "The first of its branch" if need == &"" else "Needs %s %s" % [SkillData.find(member_id, need).name, "✓" if learned.has(need) else "first"]
	foot.add_child(UiTheme.text(needs + "  ·  costs 1 point", 17, UiTheme.DIM, "body", false))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	if learned.has(id):
		foot.add_child(UiTheme.text("Learned", 19, UiTheme.OCHRE, "sc", false))
	else:
		var learn := UiTheme.key_button("Enter", "Learn it", _learn.bind(id), true)
		learn.disabled = not SkillData.can_learn(member_id, learned, id, points)
		foot.add_child(learn)
	column.add_child(foot)
	return card


func _next_open(learned: Array) -> StringName:
	for branch: Dictionary in SkillData.branches(member_id):
		for node: Dictionary in branch.nodes:
			if not learned.has(node.id):
				return node.id
	return &""


func _learn(id: StringName) -> void:
	if not SkillData.can_learn(member_id, _learned(), id, _points()):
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
	right.custom_minimum_size.x = 300
	right.add_child(UiTheme.text("The night of the gate", 18, UiTheme.DIM, "sc", false))
	var says := "\"I held the stair as long as a man could.\"" if Story.has_evidence("brenner_account") else "He hasn't said, yet."
	right.add_child(_quote_box("What he says", says, UiTheme.OCHRE, false))
	var record := "Sealed. The rest of his file is still in the customs house."
	if Story.has_evidence("keep_stair"):
		record = "The duke was cut down on the keep stair while fleeing. The stair was unguarded."
	right.add_child(_quote_box("What the record says", record, UiTheme.DIM, not Story.has_evidence("keep_stair")))
	if Campaign.flags.has("flashback_keep_stair"):
		right.add_child(_quote_box("Remembered", "The keep stair, as he tells it.  +1 point", UiTheme.PARCHMENT, false))
	return right


func _chip(words: String, colour: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UiTheme._box(Color(0.09, 0.075, 0.06), UiTheme.IRON, 1, 6))
	chip.add_child(UiTheme.text(words, 16, colour, "sc", false))
	return chip


func _stat(grid: GridContainer, name: String, value: String) -> void:
	grid.add_child(UiTheme.text(name, 20, UiTheme.PARCHMENT, "body", false))
	grid.add_child(UiTheme.text(value, 20, UiTheme.PARCHMENT, "body", false))


func _quote_box(title: String, words: String, colour: Color, sealed: bool) -> PanelContainer:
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
	column.add_child(UiTheme.text(title, 17, colour if not sealed else UiTheme.DIM, "sc", false))
	var text := UiTheme.text(words, 21 if not sealed else 19, UiTheme.PARCHMENT if not sealed else UiTheme.DIM, "italic" if not sealed else "body")
	text.custom_minimum_size.x = 264
	column.add_child(text)
	return box
