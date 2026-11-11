extends UiScreen
## The Corvasse Gazette (frame 12): the week's news as the occupation prints it. The hanging
## leads, proclamations follow Varn Notice, and the bread line's rumours hint at what to do.
## compose() writes an issue from the campaign; open() shows it.

const HEADLINES := [
	"A ferryman hanged for the gate",
	"Two dockers hanged for conspiracy",
	"A schoolmaster hanged at the customs house",
	"A mother hanged for hiding her son",
	"No hanging this week",
	"A Tallow Man hanged",
	"Three deserters hanged",
]


## An issue for `week`, given the week's hanging, Varn Notice, the last raided district, and the
## part of the city its curfews and patrols fall on ("the Waterside", "Low Town").
static func compose(week: int, hanging: int, hanging_line: String, notice: int, district_name: String, quests: Array, pell_known: bool, area := "the Waterside") -> Dictionary:
	var proclamation := ""
	var lines: Array = StoryData.PROCLAMATIONS
	var words := {"place": DistrictData.in_text(district_name) if district_name != "" else area, "area": area}
	if notice <= 1:
		proclamation = lines[0]
	elif notice <= 3:
		proclamation = lines[1].format(words)
	elif notice <= 5:
		proclamation = lines[2].format(words)
	elif notice <= 7:
		proclamation = lines[3]
	else:
		proclamation = lines[4].format(words)
	var rumours: Array[String] = []
	for id in quests:
		if StoryData.RUMOURS.has(id) and rumours.size() < 2:
			rumours.append(StoryData.RUMOURS[id])
	# The bread line's other talk (the "_any" rumours), a different few each week.
	var talk: Array = StoryData.RUMOURS.keys().filter(func(id: StringName) -> bool: return String(id).begins_with("_any"))
	for i in talk.size():
		if rumours.size() < 3:
			rumours.append(StoryData.RUMOURS[talk[(week + i) % talk.size()]])
	return {
		"week": week, "headline": HEADLINES[hanging % HEADLINES.size()], "story": hanging_line,
		"wanted": notice >= 3, "proclamation": proclamation,
		"prices": "Bread: %d pennies the loaf.\nSalt: by permit only." % (3 + notice / 3),
		"rumours": rumours, "note": pell_known,
		# The Commission's notice of what the uprising did (Campaign adds one; the first shows).
		"briefs": [],
	}


func open(issue: Dictionary) -> void:
	var root := make_root("", 0.4)
	var paper := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.85, 0.78, 0.6)
	style.shadow_color = Color(0, 0, 0, 0.7)
	style.shadow_size = 30
	style.shadow_offset = Vector2(0, 14)
	style.content_margin_left = 46
	style.content_margin_right = 46
	style.content_margin_top = 34
	style.content_margin_bottom = 34
	paper.add_theme_stylebox_override("panel", style)
	place(paper, Vector2(300, 40), Vector2(1000, 790))
	paper.pivot_offset = Vector2(500, 395)
	paper.rotation = deg_to_rad(-0.8)
	root.add_child(paper)
	var ink := Color(0.16, 0.11, 0.07)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	paper.add_child(column)
	var mast := UiTheme.text("The Corvasse Gazette", 64, ink, "sc", false)
	mast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(mast)
	var strap := UiTheme.text("Printed by order of the Commission of Inquiry  ·  Week %d  ·  One penny" % issue.week, 19, Color(0.35, 0.27, 0.19), "italic", false)
	strap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(strap)
	column.add_child(_double_rule(ink))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 30)
	column.add_child(columns)
	var lead := VBoxContainer.new()
	lead.add_theme_constant_override("separation", 12)
	lead.custom_minimum_size.x = 500
	columns.add_child(lead)
	lead.add_child(_headline(issue.headline, 34, ink))
	lead.add_child(_column_text(issue.story + " Commissioner Jessen attended, despite a cold, and declared the matter closed.", ink))
	if issue.wanted:
		var wanted := HFlowContainer.new()
		wanted.add_theme_constant_override("h_separation", 6)
		wanted.add_child(UiTheme.text("The escaped prisoner Brenner remains at large.", 20, ink, "body", false))
		for width in [180, 120, 90]:
			var bar := ColorRect.new()
			bar.color = Color(0.09, 0.06, 0.04)
			bar.custom_minimum_size = Vector2(width, 18)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			wanted.add_child(bar)
		wanted.add_child(UiTheme.text("by order.", 20, ink, "body", false))
		lead.add_child(wanted)
	lead.add_child(_thin_rule())
	lead.add_child(_headline("Proclamation", 28, ink))
	lead.add_child(_column_text(issue.proclamation, ink))
	_reprisal_box(lead, issue)

	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 12)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(side)
	side.add_child(_headline("Prices fixed", 26, ink))
	side.add_child(_column_text(issue.prices, ink))
	# The Commission's notice of what the uprising did; it takes the bread line's third rumour's
	# room, so the paper still fits.
	var briefs: Array = issue.get("briefs", [])
	if not briefs.is_empty():
		side.add_child(_thin_rule())
		side.add_child(_headline("Notice", 26, ink))
		var notice := UiTheme.text(briefs[0], 18, ink)
		notice.custom_minimum_size.x = 340
		side.add_child(notice)
	side.add_child(_thin_rule())
	side.add_child(_headline("Overheard on the bread line", 26, ink))
	for rumour: String in issue.rumours.slice(0, 3 if briefs.is_empty() else 2):
		var said := UiTheme.text(rumour, 20, ink, "italic")
		said.custom_minimum_size.x = 340
		side.add_child(said)

	if issue.note:
		# Pell's hand in the margin, over the paper's lower corner.
		var note := UiTheme.text("Read between the lines.   P.", 30, Color(0.55, 0.14, 0.08), "italic", false)
		note.position = Vector2(860, 735)
		note.rotation = deg_to_rad(-7)
		root.add_child(note)
	var fold := UiTheme.key_button("Esc", "Fold it away", close)
	fold.position = Vector2(680, 842)
	root.add_child(fold)


func _headline(words: String, size: int, ink: Color) -> Label:
	return UiTheme.text(words, size, Color(0.17, 0.11, 0.07), "sc")


func _column_text(words: String, ink: Color) -> Label:
	var label := UiTheme.text(words, 20, ink)
	label.custom_minimum_size.x = 340
	return label


func _double_rule(ink: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	for height in [2, 1]:
		var line := ColorRect.new()
		line.color = ink
		line.custom_minimum_size.y = height
		box.add_child(line)
	return box


func _thin_rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.42, 0.34, 0.22)
	line.custom_minimum_size.y = 1
	return line


## The week's reprisal, boxed under the proclamation in the Commission's voice (frame 5 of
## docs/mockups/cycle4.html); the issue carries it when Campaign adds one.
func _reprisal_box(column: VBoxContainer, issue: Dictionary) -> void:
	if not issue.has("reprisal"):
		return
	var ink := Color(0.165, 0.13, 0.094)
	var outer := PanelContainer.new()
	var outer_rule := StyleBoxFlat.new()
	outer_rule.bg_color = Color(0, 0, 0, 0)
	outer_rule.border_color = ink
	outer_rule.set_border_width_all(1)
	outer_rule.set_content_margin_all(3)
	outer.add_theme_stylebox_override("panel", outer_rule)
	var inner := PanelContainer.new()
	var inner_rule := StyleBoxFlat.new()
	inner_rule.bg_color = Color(0, 0, 0, 0)
	inner_rule.border_color = ink
	inner_rule.set_border_width_all(1)
	inner_rule.content_margin_left = 21
	inner_rule.content_margin_right = 21
	inner_rule.content_margin_top = 13
	inner_rule.content_margin_bottom = 15
	inner.add_theme_stylebox_override("panel", inner_rule)
	outer.add_child(inner)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 8)
	inner.add_child(words)
	var title := UiTheme.text(issue.reprisal.title, 27, ink, "sc", false)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(title)
	var rule := MarginContainer.new()
	rule.add_theme_constant_override("margin_left", 70)
	rule.add_theme_constant_override("margin_right", 70)
	var line := ColorRect.new()
	line.color = Color(ink, 0.55)
	line.custom_minimum_size.y = 1
	rule.add_child(line)
	words.add_child(rule)
	var text := UiTheme.text(issue.reprisal.text, 20, ink)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.custom_minimum_size.x = 440
	words.add_child(text)
	column.add_child(outer)
