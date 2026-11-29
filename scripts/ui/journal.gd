extends UiScreen
## The journal (J): frames 5-8 of docs/mockups. Quests, Case board, People, City.
## Opened from the map table with picking = true, the City tab plans raids instead.

signal district_picked(id: StringName)

const TABS := ["Quests", "Case board", "People", "City"]
const PANEL_AT := Vector2(100, 64)
const PANEL_SIZE := Vector2(1400, 772)
const BODY_SIZE := Vector2(1400, 701)
const LINE_NAMES := {"main": "The uprising", "side": "Errands"}
## The briefing's names, so the two always agree.
const ENEMY_NAMES := preload("res://scripts/ui/raid_briefing.gd").ENEMY_NAMES

var tab := "Quests"
var picking := false

var _selected := {}  # tab -> selected id
var _body: Control
var _tab_row: HBoxContainer


func open(start_tab := "Quests", pick := false) -> void:
	tab = start_tab
	picking = pick
	toggle_action = &"journal"
	var root := make_root()
	var frame := UiTheme.panel(0)
	place(frame, PANEL_AT, PANEL_SIZE)
	root.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	frame.add_child(column)

	var head := MarginContainer.new()
	head.add_theme_constant_override("margin_left", 34)
	head.add_theme_constant_override("margin_right", 34)
	head.custom_minimum_size.y = 70
	column.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	head.add_child(row)
	var title := UiTheme.text("Journal", 36, UiTheme.PARCHMENT, "sc", false)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 26)
	row.add_child(_tab_row)
	for name: String in TABS:
		var button := Button.new()
		button.flat = true
		button.text = name
		button.add_theme_font_override("font", UiTheme.FONT)
		button.add_theme_font_size_override("font_size", 25)
		button.pressed.connect(_show_tab.bind(name))
		_tab_row.add_child(button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var hint := UiTheme.key_hint("J" if InputMap.has_action("journal") else "Esc", "close", 19)
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hint)
	column.add_child(UiTheme.rule())

	_body = Control.new()
	_body.custom_minimum_size = BODY_SIZE
	_body.clip_contents = true
	column.add_child(_body)
	_show_tab(tab)


func _show_tab(name: String) -> void:
	tab = name
	for button: Button in _tab_row.get_children():
		var on := button.text == name
		button.add_theme_color_override("font_color", UiTheme.PARCHMENT if on else UiTheme.DIM)
		var line := StyleBoxFlat.new()
		line.bg_color = Color(0, 0, 0, 0)
		line.border_color = UiTheme.OCHRE
		line.border_width_bottom = 2 if on else 0
		line.content_margin_bottom = 4
		button.add_theme_stylebox_override("normal", line)
		button.add_theme_stylebox_override("hover", line)
		button.add_theme_stylebox_override("pressed", line)
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for child in _body.get_children():
		child.queue_free()
	match name:
		"Quests":
			_build_quests()
		"Case board":
			_build_board()
		"People":
			_build_people()
		"City":
			_build_city()


# --- Shared layout --------------------------------------------------------------

## A left list and a right page, as in frames 5 and 7.
func _split(list_width: float) -> Array[Container]:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 0)
	split.size = BODY_SIZE
	_body.add_child(split)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(list_width, BODY_SIZE.y)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(scroll)
	var list_margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		list_margin.add_theme_constant_override("margin_" + side, 26 if side != "right" else 18)
	list_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list_margin)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list_margin.add_child(list)
	var divider := ColorRect.new()
	divider.color = Color(0.23, 0.19, 0.15)
	divider.custom_minimum_size = Vector2(1, BODY_SIZE.y)
	split.add_child(divider)
	var page_margin := MarginContainer.new()
	page_margin.add_theme_constant_override("margin_left", 44)
	page_margin.add_theme_constant_override("margin_right", 40)
	page_margin.add_theme_constant_override("margin_top", 30)
	page_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(page_margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 18)
	page_margin.add_child(page)
	return [list, page]


func _heading(list: Container, words: String) -> void:
	var label := UiTheme.text(words, 19, UiTheme.DIM, "sc", false)
	list.add_child(label)


## A selectable row in a list, highlighted with a gold edge when selected.
func _row(list: Container, items: Array[Control], selected: bool, on_press: Callable) -> void:
	var button := Button.new()
	button.flat = true
	button.custom_minimum_size.y = 46
	button.pressed.connect(on_press)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.11, 0.086) if selected else Color(0, 0, 0, 0)
	style.border_color = UiTheme.OCHRE
	style.border_width_left = 3 if selected else 0
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	for item in items:
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(item)
	button.add_child(row)
	list.add_child(button)


func _select(which: String, id) -> void:
	_selected[which] = id
	_show_tab(tab)


# --- Quests (frame 5) --------------------------------------------------------------

func _build_quests() -> void:
	var parts := _split(420)
	var list: Container = parts[0]
	var page: Container = parts[1]
	var chosen = _selected.get("Quests", null)
	if chosen == null or (chosen is StringName and not Story.quests.has(chosen) and not chosen in Story.tips_seen):
		chosen = Story.tracked if Story.is_active(Story.tracked) else null
		if chosen == null and not Story.quests.is_empty():
			chosen = Story.quests.keys()[0]

	for line in ["main", "side"]:
		var ids: Array[StringName] = []
		for id: StringName in StoryData.QUESTS:
			if Story.quests.has(id) and StoryData.QUESTS[id].line == line:
				ids.append(id)
		if ids.is_empty():
			continue
		_heading(list, LINE_NAMES[line])
		for id in ids:
			var done := Story.is_done(id)
			var title := UiTheme.text(StoryData.QUESTS[id].title, 23, UiTheme.DIM if done else UiTheme.PARCHMENT, "body", false)
			_row(list, [UiTheme.diamond("done" if done else line), title], id == chosen, _select.bind("Quests", id))
	if not Story.tips_seen.is_empty():
		_heading(list, "Lessons")
		for id in Story.tips_seen:
			var title := UiTheme.text(StoryData.TIPS[id].title, 21, UiTheme.DIM, "body", false)
			_row(list, [title], id == chosen, _select.bind("Quests", id))

	if chosen is StringName and StoryData.TIPS.has(chosen) and not StoryData.QUESTS.has(chosen):
		page.add_child(UiTheme.text(StoryData.TIPS[chosen].title, 40, UiTheme.PARCHMENT, "sc"))
		var tip_text := UiTheme.text(Story.tip_text(chosen), 25)
		tip_text.custom_minimum_size.x = 760
		page.add_child(tip_text)
		return
	if chosen == null:
		page.add_child(UiTheme.text("Nothing written yet.", 24, UiTheme.DIM, "italic"))
		return

	var data: Dictionary = StoryData.QUESTS[chosen]
	var state: Dictionary = Story.quests[chosen]
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.add_child(UiTheme.text(data.title, 44, UiTheme.PARCHMENT, "sc"))
	var giver: String = data.giver
	var from: String = "From " + (StoryData.PEOPLE[StringName(giver)].name if giver != "" else "the bread line")
	head.add_child(UiTheme.text("%s  ·  %s  ·  Week %d" % [from, LINE_NAMES[data.line], state.get("week", 1)], 21, UiTheme.DIM, "italic"))
	page.add_child(head)
	var story_text := UiTheme.text(data.text, 25)
	story_text.custom_minimum_size.x = 780
	page.add_child(story_text)
	page.add_child(UiTheme.rule())

	var steps := VBoxContainer.new()
	steps.add_theme_constant_override("separation", 12)
	page.add_child(steps)
	for i in data.steps.size():
		var step: Dictionary = data.steps[i]
		var status := "done" if (Story.is_done(chosen) or i < state.step) else ("now" if i == state.step else "later")
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.add_child(_step_box(status))
		var words := UiTheme.text(step.text, 24, UiTheme.DIM if status == "done" else UiTheme.PARCHMENT, "body", false)
		row.add_child(words)
		if status == "now":
			var progress: Vector2i = Story.step_progress(chosen)
			if progress.y > 0:
				row.add_child(UiTheme.text("%d / %d" % [progress.x, progress.y], 24, UiTheme.OCHRE, "body", false))
			if step.get("later", false):
				row.add_child(UiTheme.text("continues next cycle", 19, UiTheme.DIM, "italic", false))
		steps.add_child(row)

	page.add_child(UiTheme.rule())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 24)
	page.add_child(foot)
	if data.has("reward_text"):
		foot.add_child(UiTheme.text("Reward", 22, UiTheme.DIM, "sc", false))
		foot.add_child(UiTheme.text(data.reward_text, 22, UiTheme.PARCHMENT, "body", false))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	if Story.is_active(chosen):
		var tracked: bool = Story.tracked == chosen
		var track := Button.new()
		track.custom_minimum_size = Vector2(250, 46)
		track.disabled = tracked
		var inside := HBoxContainer.new()
		inside.add_theme_constant_override("separation", 10)
		inside.position = Vector2(16, 8)
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(UiTheme.diamond(data.line))
		inside.add_child(UiTheme.text("Tracked on screen" if tracked else "Track on screen", 20, UiTheme.PARCHMENT, "sc", false))
		track.add_child(inside)
		track.pressed.connect(func() -> void:
			Story.track(chosen)
			_show_tab("Quests"))
		foot.add_child(track)


func _step_box(status: String) -> Panel:
	var box := Panel.new()
	box.custom_minimum_size = Vector2(18, 18)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	match status:
		"done":
			style.bg_color = Color(0.25, 0.29, 0.25)
			style.border_color = Color(0.42, 0.54, 0.42)
		"now":
			style.bg_color = Color(0.17, 0.13, 0.09)
			style.border_color = UiTheme.OCHRE
			style.set_border_width_all(5)
		_:
			style.bg_color = Color(0, 0, 0, 0)
			style.border_color = Color(0.36, 0.3, 0.24)
	if status != "now":
		style.set_border_width_all(1)
	box.add_theme_stylebox_override("panel", style)
	return box


# --- Case board (frame 6) -------------------------------------------------------------

class Board extends Control:
	var strings: Array = []  # [from, to, dashed]
	var gaps: Array = []  # Rect2 for evidence not yet found

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.08, 0.06))
		var step := 7.0
		var x := -size.y
		while x < size.x:
			draw_line(Vector2(x, size.y), Vector2(x + size.y * 0.7, 0), Color(0.12, 0.093, 0.07), 3.0)
			x += step
		for gap: Rect2 in gaps:
			_dashed_rect(gap, Color(0.35, 0.29, 0.22))
		for s: Array in strings:
			var a: Vector2 = s[0]
			var b: Vector2 = s[1]
			var bend := (a + b) * 0.5 + Vector2(0, 40)
			var points := PackedVector2Array()
			for i in 21:
				var t := i / 20.0
				points.append(a.lerp(bend, t).lerp(bend.lerp(b, t), t))
			if s[2]:
				for i in range(0, 20, 2):
					draw_line(points[i], points[i + 1], Color(0.65, 0.16, 0.09), 2.5, true)
			else:
				draw_polyline(points, Color(0.65, 0.16, 0.09), 2.5, true)

	func _dashed_rect(rect: Rect2, colour: Color) -> void:
		var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		for i in 4:
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			var length := a.distance_to(b)
			var d := 0.0
			while d < length:
				draw_line(a.lerp(b, d / length), a.lerp(b, minf(d + 10.0, length) / length), colour, 2.0)
				d += 18.0


func _build_board() -> void:
	var board := Board.new()
	board.size = BODY_SIZE
	_body.add_child(board)
	var centre_at: Vector2 = StoryData.BOARD_CENTRE.get("at", Vector2(540, 210))
	var centre_pin := centre_at + Vector2(160, -9)
	_card(board, StoryData.BOARD_CENTRE.title, "", StoryData.BOARD_CENTRE.text, centre_at, -1.5, 320, true, Story.what_we_know())
	for id: StringName in StoryData.EVIDENCE:
		var item: Dictionary = StoryData.EVIDENCE[id]
		if item.get("off_board", false):
			continue
		var at: Vector2 = item.at
		if Story.has_evidence(id):
			var width: float = item.get("width", 300)
			_card(board, item.title, item.source, item.text, at, item.tilt, width)
			board.strings.append([centre_pin, at + Vector2(width * 0.5, -8), false])
		elif item.has("hint"):
			var gap := Rect2(at, Vector2(280, 150))
			board.gaps.append(gap)
			board.strings.append([centre_pin, at + Vector2(140, 0), true])
			var words := VBoxContainer.new()
			words.position = at + Vector2(20, 14)
			words.custom_minimum_size.x = 240
			words.add_theme_constant_override("separation", 4)
			var mark := UiTheme.text("?", 40, UiTheme.DIM, "sc", false)
			mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			words.add_child(mark)
			var hint := UiTheme.text(item.hint, 19, UiTheme.DIM)
			hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			words.add_child(hint)
			var where := UiTheme.text(item.where, 16, Color(0.45, 0.42, 0.37), "italic")
			where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			words.add_child(where)
			board.add_child(words)
	# Cards that point at a gap or another card (Nell's account at the postern): a dashed string.
	for id: StringName in StoryData.EVIDENCE:
		var item: Dictionary = StoryData.EVIDENCE[id]
		if Story.has_evidence(id) and item.has("ties"):
			var other: Dictionary = StoryData.EVIDENCE[item.ties]
			var other_at: Vector2 = other.at + (Vector2(other.get("width", 300) * 0.5, -8) if Story.has_evidence(item.ties) else Vector2(140, 0))
			board.strings.append([item.at + Vector2(item.get("width", 300) * 0.5, -8), other_at, true])
	for pair: Array in StoryData.CONTRADICTIONS:
		if Story.has_evidence(pair[0]) and Story.has_evidence(pair[1]):
			var a: Vector2 = StoryData.EVIDENCE[pair[0]].at
			var b: Vector2 = StoryData.EVIDENCE[pair[1]].at
			# Below the middle of the two cards, unless the pair says where (its fifth entry).
			var offset: Vector2 = pair[4] if pair.size() > 4 else Vector2(-20, 150)
			var at := (a + b) * 0.5 + offset
			_stamp(board, pair[2], at)
			if pair.size() > 3 and Story.flashback_ready(pair[3]):
				_remember_button(board, pair[3], at + Vector2(-10, 62))
	if Story.evidence.is_empty():
		var empty := UiTheme.text("Nothing pinned up yet. Evidence turns up in Commission files, in conversation, and later in what people remember.", 22, UiTheme.DIM, "italic")
		empty.position = Vector2(400, 560)
		empty.custom_minimum_size.x = 600
		board.add_child(empty)


## `know` (the centre card's): the "What we know" line under its question (Story.what_we_know).
func _card(board: Control, title: String, source: String, body: String, at: Vector2, tilt: float, width: float, centre := false, know := "") -> void:
	var card := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.89, 0.83, 0.68) if centre else Color(0.85, 0.79, 0.63)
	paper.shadow_color = Color(0, 0, 0, 0.55)
	paper.shadow_size = 12
	paper.shadow_offset = Vector2(0, 8)
	paper.set_content_margin_all(18)
	paper.content_margin_top = 20
	card.add_theme_stylebox_override("panel", paper)
	card.position = at
	card.custom_minimum_size.x = width
	card.rotation = deg_to_rad(tilt)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 6)
	card.add_child(words)
	words.add_child(UiTheme.text(title, 23, Color(0.23, 0.16, 0.1), "sc"))
	if source != "":
		words.add_child(UiTheme.text(source, 15, Color(0.42, 0.35, 0.27), "italic"))
	var text := UiTheme.text(body, 19, UiTheme.INK)
	text.custom_minimum_size.x = width - 36
	words.add_child(text)
	if know != "":
		var heading := UiTheme.text("What we know", 15, Color(0.52, 0.17, 0.1), "sc", false)
		heading.name = "KnowHeading"
		words.add_child(heading)
		var known := UiTheme.text(know, 18, Color(0.3, 0.22, 0.15), "italic")
		known.name = "Know"
		known.custom_minimum_size.x = width - 36
		words.add_child(known)
	board.add_child(card)
	var pin := Panel.new()
	var head := StyleBoxFlat.new()
	head.bg_color = Color(0.72, 0.2, 0.12)
	head.set_corner_radius_all(9)
	head.shadow_color = Color(0, 0, 0, 0.6)
	head.shadow_size = 3
	pin.add_theme_stylebox_override("panel", head)
	pin.size = Vector2(18, 18)
	pin.position = at + Vector2(width * 0.5 - 9, -9)
	board.add_child(pin)


## Under a contradiction's stamp, once the evidence for its memory is in: "Remember the keep
## stair" (frame 2), or "Remember it as it was" under the second. Memories are played from the
## Old Baths, so elsewhere it says so.
func _remember_button(board: Control, id: StringName, at: Vector2) -> void:
	var data: Dictionary = StoryData.FLASHBACKS[id]
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("remember"):
		var note := UiTheme.text("%s, at the Old Baths." % data.button, 18, UiTheme.OCHRE, "italic", false)
		note.position = at + Vector2(0, 8)
		board.add_child(note)
		return
	var again := Story.flashback_done(id)
	var button := UiTheme.key_button("", "Remember it again" if again else data.button, func() -> void:
		close()
		scene.remember(id), not again)
	button.position = at
	board.add_child(button)


func _stamp(board: Control, words: String, at: Vector2) -> void:
	var stamp := PanelContainer.new()
	var ink := StyleBoxFlat.new()
	ink.bg_color = Color(0.08, 0.03, 0.02, 0.55)
	ink.border_color = Color(0.7, 0.19, 0.11)
	ink.set_border_width_all(3)
	ink.set_content_margin_all(8)
	ink.content_margin_left = 14
	ink.content_margin_right = 14
	stamp.add_theme_stylebox_override("panel", ink)
	stamp.add_child(UiTheme.text(words, 26, Color(0.79, 0.25, 0.16), "sc", false))
	stamp.position = at
	stamp.rotation = deg_to_rad(-8)
	board.add_child(stamp)


# --- People (frame 7) ------------------------------------------------------------------

func _build_people() -> void:
	var parts := _split(400)
	var list: Container = parts[0]
	var page: Container = parts[1]
	var known: Array[StringName] = []
	for id: StringName in StoryData.PEOPLE:
		if Story.met.has(id) or id == &"jessen":
			known.append(id)
	var chosen: StringName = _selected.get("People", &"pell" if Story.met.has(&"pell") else &"brenner")
	for id in known:
		var person: Dictionary = StoryData.PEOPLE[id]
		var met: bool = Story.met.has(id)
		var names := VBoxContainer.new()
		names.add_theme_constant_override("separation", 0)
		names.add_child(UiTheme.text(person.name, 22, UiTheme.PARCHMENT if met else UiTheme.DIM, "body", false))
		names.add_child(UiTheme.text(person.role, 17, UiTheme.DIM, "body", false))
		_row(list, [UiTheme.portrait(person.portrait if met else "", 60, true), names], id == chosen, _select.bind("People", id))
		list.get_child(list.get_child_count() - 1).custom_minimum_size.y = 76

	var person: Dictionary = StoryData.PEOPLE[chosen]
	var met_them: bool = Story.met.has(chosen)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 28)
	head.add_child(UiTheme.portrait(person.portrait if met_them else "", 150))
	var names := VBoxContainer.new()
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.add_child(UiTheme.text(person.name, 44, UiTheme.PARCHMENT, "sc", false))
	var about := UiTheme.text(person.about, 22, UiTheme.DIM, "italic")
	about.custom_minimum_size.x = 600
	names.add_child(about)
	head.add_child(names)
	page.add_child(head)

	var notes: Array = Story.notes.get(chosen, [])
	if not notes.is_empty():
		var known_box := VBoxContainer.new()
		known_box.add_theme_constant_override("separation", 8)
		known_box.add_child(UiTheme.text("What you know", 19, UiTheme.DIM, "sc", false))
		for note: Dictionary in notes:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			row.add_child(UiTheme.text(note.text, 23, UiTheme.OCHRE if note.remembered else UiTheme.PARCHMENT, "body", false))
			row.add_child(UiTheme.text("Week %d" % note.week, 19, UiTheme.DIM, "body", false))
			known_box.add_child(row)
		page.add_child(known_box)
	page.add_child(UiTheme.rule())
	page.add_child(UiTheme.text("Standing in the city", 19, UiTheme.DIM, "sc", false))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 12)
	page.add_child(grid)
	_standing(grid, "The people", Campaign.morale, UiTheme.TEAL)
	_standing(grid, "Varn notice", Campaign.notice, Color(0.66, 0.2, 0.12))
	_faction_standings(grid)


func _standing(grid: GridContainer, name: String, value: int, colour: Color) -> void:
	var label := UiTheme.text(name, 22, UiTheme.PARCHMENT, "body", false)
	label.custom_minimum_size.x = 230
	grid.add_child(label)
	var bar := UiTheme.bar(value / 10.0, colour, 420, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(bar)
	grid.add_child(UiTheme.text("%d / 10" % value, 22, UiTheme.DIM, "body", false))


## The Old Council and the Tallow Men (frame 6's inset in docs/mockups/cycle4.html): "Not yet
## met" until you've spoken with their envoy, then a bar from −3 to +3 out from the middle.
func _faction_standings(grid: GridContainer) -> void:
	var any_met := false
	for faction: StringName in FactionData.FACTIONS:
		var data: Dictionary = FactionData.FACTIONS[faction]
		var value := Campaign.influence_of(faction)
		if not Story.met.has(data.envoy) and value == 0:
			grid.add_child(UiTheme.text(data.name, 22, UiTheme.DIM, "body", false))
			grid.add_child(UiTheme.text("Not yet met", 22, UiTheme.DIM, "italic", false))
			grid.add_child(Control.new())
			continue
		any_met = true
		var label := UiTheme.text(data.name, 22, UiTheme.PARCHMENT, "body", false)
		label.custom_minimum_size.x = 230
		grid.add_child(label)
		var bar := FactionMarks.Balance.new(value)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)
		var colour: Color = FactionMarks.UP if value > 0 else (FactionMarks.DOWN if value < 0 else UiTheme.DIM)
		grid.add_child(UiTheme.text(FactionData.signed(value), 22, colour, "body", false))
	if any_met:
		grid.add_child(Control.new())
		grid.add_child(FactionMarks.scale_row(420))
		grid.add_child(Control.new())


# --- City (frame 8) ----------------------------------------------------------------------

class CityMap extends Control:
	signal picked(id: StringName)
	var selected: StringName = &""
	var shapes := {}  # id -> PackedVector2Array

	func _draw() -> void:
		var font: Font = UiTheme.FONT
		draw_rect(Rect2(0, 620, size.x, size.y - 620), Color(0.06, 0.09, 0.1))
		for i in 6:
			var x := 40.0 + i * 160.0
			var y := 650.0 + (i % 2) * 18.0
			draw_arc(Vector2(x + 20, y + 8), 20, PI * 1.15, PI * 1.85, 8, Color(0.17, 0.25, 0.27), 2.0)
			draw_arc(Vector2(x + 60, y + 8), 20, PI * 1.15, PI * 1.85, 8, Color(0.17, 0.25, 0.27), 2.0)
		var tiers := [
			{"tier": 1, "y0": 620.0, "y1": 490.0, "w0": 760.0, "w1": 690.0},
			{"tier": 2, "y0": 490.0, "y1": 370.0, "w0": 690.0, "w1": 590.0},
			{"tier": 3, "y0": 370.0, "y1": 250.0, "w0": 590.0, "w1": 470.0},
			{"tier": 4, "y0": 250.0, "y1": 140.0, "w0": 470.0, "w1": 330.0},
		]
		var cx := 560.0
		shapes.clear()
		for t: Dictionary in tiers:
			var open: bool = Campaign.tier_open(t.tier)
			var ids := DistrictData.in_tier(t.tier)
			for i in ids.size():
				var id := ids[i]
				var xb: float = cx - t.w0 / 2 + (t.w0 / 3) * i
				var xt: float = cx - t.w1 / 2 + (t.w1 / 3) * i
				var quad := PackedVector2Array([
					Vector2(xb + 3, t.y0 - 3), Vector2(xb + t.w0 / 3 - 3, t.y0 - 3),
					Vector2(xt + t.w1 / 3 - 3, t.y1 + 3), Vector2(xt + 3, t.y1 + 3)])
				shapes[id] = quad
				var state: String = Campaign.district_state(id)
				var fill := Color(0.11, 0.094, 0.078) if state == "locked" else (Color(0.12, 0.18, 0.17) if state == "free" else Color(0.165, 0.13, 0.1))
				draw_colored_polygon(quad, fill)
				var edge := UiTheme.OCHRE if id == selected else (Color(0.3, 0.46, 0.44) if state == "free" else Color(0.29, 0.24, 0.19))
				var outline := quad.duplicate()
				outline.append(quad[0])
				draw_polyline(outline, edge, 3.0 if id == selected else 1.5)
				var mid := (quad[0] + quad[1] + quad[2] + quad[3]) / 4.0
				var name: String = DistrictData.get_district(id).name
				var room: float = (t.w0 + t.w1) / 6.0 - 16.0
				var font_size := 22
				while font_size > 13 and font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
					font_size -= 1
				if state == "contested":
					FactionMarks.contested_district(self, quad, name, room, font_size, Campaign.hold[id], id == selected)
					continue
				draw_string(font, Vector2(mid.x - room / 2, mid.y - 4), name, HORIZONTAL_ALIGNMENT_CENTER, room, font_size,
					UiTheme.PARCHMENT if state != "locked" else Color(0.43, 0.4, 0.35))
				if state != "locked":
					var hold: int = Campaign.hold[id]
					for p in 3:
						var r := Rect2(mid.x - 27 + p * 20, mid.y + 12, 13, 13)
						if p < hold:
							draw_rect(r, UiTheme.OCHRE)
						draw_rect(r, UiTheme.TEAL if state == "free" else UiTheme.OCHRE, false, 1.5)
					if state == "free":
						draw_string(font, Vector2(mid.x - 60, mid.y + 46), "Free", HORIZONTAL_ALIGNMENT_CENTER, 120, 17, UiTheme.TEAL)
			draw_string(font, Vector2(34, (t.y0 + t.y1) / 2 + 6), DistrictData.TIER_NAMES[t.tier], HORIZONTAL_ALIGNMENT_LEFT, -1, 17,
				UiTheme.DIM if open else Color(0.35, 0.32, 0.28))
		draw_string(UiTheme.BODY, Vector2(cx - 300, 120), "Closed tiers open as you free the one below", HORIZONTAL_ALIGNMENT_CENTER, 600, 17, Color(0.35, 0.32, 0.28))
		draw_circle(Vector2(cx + 205, 492), 7, UiTheme.OCHRE)
		draw_string(font, Vector2(cx + 220, 482), "The Old Baths", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiTheme.OCHRE)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for id: StringName in shapes:
				if Geometry2D.is_point_in_polygon(event.position, shapes[id]):
					picked.emit(id)
					return


func _build_city() -> void:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 0)
	split.size = BODY_SIZE
	_body.add_child(split)
	var map := CityMap.new()
	map.custom_minimum_size = Vector2(980, BODY_SIZE.y)
	var chosen: StringName = _selected.get("City", _first_held())
	map.selected = chosen
	map.picked.connect(func(id: StringName) -> void: _select("City", id))
	split.add_child(map)
	var divider := ColorRect.new()
	divider.color = Color(0.23, 0.19, 0.15)
	divider.custom_minimum_size = Vector2(1, BODY_SIZE.y)
	split.add_child(divider)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top"]:
		margin.add_theme_constant_override("margin_" + side, 34 if side != "top" else 30)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)
	if chosen == &"":
		page.add_child(UiTheme.text("Choose a district.", 24, UiTheme.DIM, "italic"))
		return

	var data := DistrictData.get_district(chosen)
	var state := Campaign.district_state(chosen)
	page.add_child(UiTheme.text(data.name, 40, UiTheme.PARCHMENT, "sc"))
	page.add_child(UiTheme.text(DistrictData.TIER_NAMES[data.tier], 20, UiTheme.DIM, "italic"))
	if state == "contested":
		page.add_child(FactionMarks.contested_hold(Campaign.hold[chosen]))
	elif state != "locked":
		var hold_row := HBoxContainer.new()
		hold_row.add_theme_constant_override("separation", 12)
		hold_row.add_child(UiTheme.text("Free" if state == "free" else "Varn hold", 22, UiTheme.TEAL if state == "free" else UiTheme.PARCHMENT, "body", false))
		hold_row.add_child(UiTheme.pips(Campaign.hold[chosen], 3, state == "free"))
		page.add_child(hold_row)
	# A quest's job can bring the uprising back to a free district (the pens in Saltmarket).
	var job := Story.job_in(chosen)
	var lines := ""
	match state:
		"free":
			lines = "Free of the Varn. %s" % DistrictData.service_works(data.service)
			if not job.is_empty():
				lines += "\n%s leads back here." % StoryData.QUESTS[job.quest].title
		"held":
			# The officer and his line, as the district card has them (frame 7 of cycle 4).
			var line: String = data.officer_line
			lines = "Garrison under %s, %s" % [data.officer, line[0].to_lower() + line.substr(1)]
		_:
			if Campaign.tier_open(data.tier):
				lines = "Not yet scouted. The uprising hasn't reached this far."
			else:
				lines = "Closed until two districts in %s are free." % DistrictData.TIER_NAMES[data.tier - 1]
	if state == "contested":
		lines = FactionData.contested_text(chosen, Campaign.contested_since(chosen), data.get("service", &""))
	var detail := UiTheme.text(lines, 22)
	detail.custom_minimum_size.x = 340
	page.add_child(detail)
	if state == "held":
		var expect := HFlowContainer.new()
		expect.add_theme_constant_override("h_separation", 8)
		expect.add_theme_constant_override("v_separation", 8)
		for enemy: StringName in data.pool:
			# One of a kind reads "A shock trooper", as in the briefing.
			var label: String = ENEMY_NAMES.get(enemy, String(enemy).capitalize())
			if data.pool[enemy] <= 1:
				label = preload("res://scripts/ui/raid_briefing.gd").ENEMY_ONE.get(enemy, label)
			var chip := PanelContainer.new()
			chip.add_theme_stylebox_override("panel", UiTheme._box(Color(0.09, 0.075, 0.06), UiTheme.IRON, 1, 6))
			chip.add_child(UiTheme.text(label, 17, UiTheme.PARCHMENT, "sc", false))
			expect.add_child(chip)
		page.add_child(expect)
		var brings := UiTheme.text(DistrictData.service_brings(data.service), 21)
		brings.custom_minimum_size.x = 340
		page.add_child(brings)
	if picking and (state == "held" or (state == "free" and not job.is_empty())):
		page.add_child(UiTheme.key_button("", "Plan a raid here", func() -> void:
			district_picked.emit(chosen)
			close(), true))
	_contested_page(page, chosen, state)
	page.add_child(UiTheme.rule())
	var legend := VBoxContainer.new()
	legend.add_theme_constant_override("separation", 10)
	for entry: Array in [[3, false, "Varn hold: raids left to free it"], [0, true, "Free"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(UiTheme.pips(entry[0], 3, entry[1]))
		row.add_child(UiTheme.text(entry[2], 19, UiTheme.TEAL if entry[1] else UiTheme.DIM, "body", false))
		legend.add_child(row)
	page.add_child(legend)
	if not Campaign.contested.is_empty():
		legend.add_child(FactionMarks.legend_row(FactionData.LEGEND))


## A contested district's page (frame 4 of docs/mockups/cycle4.html): "Drive them out", which
## opens the usual briefing, and how to see reprisals coming.
func _contested_page(page: VBoxContainer, chosen: StringName, state: String) -> void:
	if state != "contested":
		return
	if picking:
		var drive := UiTheme.key_button("Enter", "Drive them out", func() -> void:
			district_picked.emit(chosen)
			close(), true)
		drive.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		page.add_child(drive)
		drive.grab_focus.call_deferred()
	var warning := UiTheme.text(FactionData.WARNING, 18, UiTheme.DIM, "italic")
	warning.custom_minimum_size.x = 340
	page.add_child(warning)


## The district the City page opens on: one the Varn came back for, else the first held.
func _first_held() -> StringName:
	for id: StringName in DistrictData.DISTRICTS:
		if Campaign.district_state(id) == "contested":
			return id
	for id: StringName in DistrictData.DISTRICTS:
		if Campaign.district_state(id) == "held":
			return id
	return &""
