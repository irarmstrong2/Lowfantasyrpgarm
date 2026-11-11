extends UiScreen
## The report after a raid (frame 10): Hold on the district, coin and where it came from,
## experience, quest updates and Varn Notice. Quieter weeks get a plain page of news.
## Either way it leads on to the week's Gazette when there is one.

var report: Dictionary


func open(data: Dictionary) -> void:
	report = data
	var root := make_root()
	var frame := UiTheme.panel(0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.063, 0.055, 0.047, 0.96)
	style.border_color = UiTheme.IRON
	style.set_border_width_all(1)
	style.content_margin_left = 46
	style.content_margin_right = 46
	style.content_margin_top = 36
	style.content_margin_bottom = 36
	frame.add_theme_stylebox_override("panel", style)
	frame.position = Vector2(280, 90)
	frame.custom_minimum_size.x = 1040
	root.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	frame.add_child(column)
	if data.has("district"):
		_raid_page(column)
	else:
		_news_page(column)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	if data.has("gazette"):
		buttons.add_child(UiTheme.key_button("", "Read the Gazette", _gazette))
	buttons.add_child(UiTheme.key_button("Enter", "Back to the Old Baths", close, true))
	UiTheme.center_later(frame)


func _raid_page(column: VBoxContainer) -> void:
	var data := DistrictData.get_district(report.district)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	column.add_child(head)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 4)
	titles.add_child(UiTheme.text(data.name, 50, UiTheme.PARCHMENT, "sc", false))
	titles.add_child(UiTheme.text("Week %d   →   Week %d" % [report.week_from, report.week_to], 20, UiTheme.DIM, "sc", false))
	head.add_child(titles)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var stamp := PanelContainer.new()
	var ink := StyleBoxFlat.new()
	var colour := UiTheme.TEAL if report.won else Color(0.79, 0.25, 0.16)
	ink.bg_color = Color(0, 0, 0, 0)
	ink.border_color = colour
	ink.set_border_width_all(3)
	ink.set_content_margin_all(8)
	ink.content_margin_left = 16
	ink.content_margin_right = 16
	stamp.add_theme_stylebox_override("panel", ink)
	stamp.add_child(UiTheme.text("Raid won" if report.won else "Raid failed", 34, colour, "sc", false))
	stamp.rotation = deg_to_rad(-6)
	stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(stamp)
	column.add_child(UiTheme.rule())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 18)
	column.add_child(grid)
	var hold := HBoxContainer.new()
	hold.add_theme_constant_override("separation", 12)
	hold.add_child(UiTheme.pips(report.hold_before))
	if report.hold_after != report.hold_before:
		hold.add_child(UiTheme.text("→", 22, UiTheme.DIM, "body", false))
		hold.add_child(UiTheme.pips(report.hold_after, 3, report.hold_after == 0))
	var hold_note := ""
	if report.hold_after == 0 and report.won:
		hold_note = "%s is free. %s" % [data.name, DistrictData.service_comes(data.service)]
	elif report.won:
		hold_note = "%s to free %s and bring the %s." % ["One more raid" if report.hold_after == 1 else "%d more raids" % report.hold_after, DistrictData.in_text(data.name), DistrictData.service_name(data.service)]
	else:
		hold_note = "The Varn hold is unchanged."
	hold_note = _contested_note(data, hold_note)
	hold.add_child(UiTheme.text(hold_note, 20, UiTheme.DIM, "italic", false))
	_row(grid, "Varn hold", hold)

	var coin := HBoxContainer.new()
	coin.add_theme_constant_override("separation", 14)
	coin.add_child(UiTheme.text(str(report.coin), 30, UiTheme.OCHRE, "body", false))
	coin.add_child(UiTheme.text(report.coin_note, 20, UiTheme.DIM, "body", false))
	_row(grid, "Coin taken", coin)
	_loot(grid)

	var xp := VBoxContainer.new()
	xp.add_theme_constant_override("separation", 6)
	var xp_line := HBoxContainer.new()
	xp_line.add_theme_constant_override("separation", 14)
	xp_line.add_child(UiTheme.text("+%d experience" % report.xp, 22, UiTheme.PARCHMENT, "body", false))
	xp_line.add_child(UiTheme.text("Level %d: %d / %d" % [report.level, report.xp_now, report.xp_need], 20, UiTheme.DIM, "body", false))
	if report.levelled:
		xp_line.add_child(UiTheme.text("Level up", 20, UiTheme.OCHRE, "sc", false))
		xp_line.add_child(UiTheme.text(level_gain(), 20, UiTheme.OCHRE, "body", false))
	xp.add_child(xp_line)
	xp.add_child(UiTheme.bar(float(report.xp_now) / report.xp_need, UiTheme.OCHRE, 520, 10))
	_row(grid, report.member, xp)

	if report.wounded > 0:
		_row(grid, "Wounds", UiTheme.text("Out for %d raid%s. Everything found on the raid is lost." % [report.wounded, "" if report.wounded == 1 else "s"], 22, Color(0.79, 0.25, 0.16), "body", false))
	if report.get("side", "") != "":
		_row(grid, "Side goal", UiTheme.text(report.side, 22, UiTheme.TEAL, "body", false))
	if report.get("prisoner", "") != "":
		_row(grid, "A prisoner", UiTheme.text(report.prisoner, 22, UiTheme.TEAL, "body", false))
	# A rebellion job: who was cut down or hanged, the bread line, the arms, the informer.
	for row: Array in report.get("job", []):
		_job_row(grid, row)
	if report.get("hunter", "") != "":
		_row(grid, "The hunter", UiTheme.text(report.hunter, 22, UiTheme.OCHRE, "body", false))
	if report.get("scar", "") != "":
		_row(grid, "A scar", UiTheme.text("%s. It won't heal." % report.scar, 22, Color(0.79, 0.25, 0.16), "body", false))
	if not report.quests.is_empty():
		var quests := VBoxContainer.new()
		quests.add_theme_constant_override("separation", 6)
		for update: Array in report.quests:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			row.add_child(UiTheme.diamond(update[0]))
			row.add_child(UiTheme.text(update[1], 22, UiTheme.TEAL if update[0] == "side" else UiTheme.OCHRE, "body", false))
			row.add_child(UiTheme.text(": " + update[2], 22, UiTheme.PARCHMENT, "body", false))
			quests.add_child(row)
		_row(grid, "Quests", quests)
	var notice := HBoxContainer.new()
	notice.add_theme_constant_override("separation", 12)
	notice.add_child(UiTheme.text(str(report.notice_before), 22, UiTheme.PARCHMENT, "body", false))
	notice.add_child(UiTheme.text("→", 22, UiTheme.DIM, "body", false))
	notice.add_child(UiTheme.text(str(report.notice_after), 22, Color(0.82, 0.26, 0.18), "body", false))
	var note := _notice_note(report.notice_after, DistrictData.area_of(report.district))
	if report.get("printer", false):
		note += "  The printer took one off."
	notice.add_child(UiTheme.text(note, 20, UiTheme.DIM, "italic", false))
	_row(grid, "Varn notice", notice)
	_news_rows(grid)


## Gear first, then valuables, each with its picture; a Named piece gets a line of its own.
## Everything goes to the stores (frame 3b).
func _loot(grid: GridContainer) -> void:
	var loot: Array = report.get("loot", [])
	if loot.is_empty():
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var named := ""
	for entry: Dictionary in loot:
		var piece: Variant = entry if not entry.has("count") else entry.id
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 2)
		column.custom_minimum_size.x = 84
		var picture := TextureRect.new()
		picture.texture = ItemView.icon(piece, 64)
		picture.custom_minimum_size = Vector2(56, 56)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(picture)
		var tint: Color = ItemData.tier_color(piece) if ItemData.is_gear(entry.id) else UiTheme.PARCHMENT
		var name := UiTheme.text(ItemData.display_name(piece) + ("  ×%d" % entry.count if entry.get("count", 1) > 1 else ""), 15, tint, "body")
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.custom_minimum_size.x = 84
		column.add_child(name)
		var worth := ItemData.worth(piece) * int(entry.get("count", 1))
		if not ItemData.is_gear(entry.id):
			var value := UiTheme.text(str(worth), 14, UiTheme.DIM, "body", false)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			value.custom_minimum_size.x = 84
			column.add_child(value)
		row.add_child(column)
		if ItemData.is_named(entry.id):
			named = "Named: %s. %s." % [ItemData.display_name(piece), ItemData.get_item(entry.id).trait]
	var notes := VBoxContainer.new()
	notes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if named != "":
		var line := UiTheme.text(named, 18, ItemData.TIER_COLORS[ItemData.NAMED])
		line.custom_minimum_size.x = 280
		notes.add_child(line)
	notes.add_child(UiTheme.text("All of it is in the stores.", 16, UiTheme.DIM, "italic", false))
	row.add_child(notes)
	_row(grid, "Loot", row)


func _news_page(column: VBoxContainer) -> void:
	column.add_child(UiTheme.text(report.get("title", "News"), 44, UiTheme.PARCHMENT, "sc"))
	column.add_child(UiTheme.rule())
	for line: String in report.get("lines", []):
		var words := UiTheme.text(line, 24)
		words.custom_minimum_size.x = 940
		column.add_child(words)


func _row(grid: GridContainer, label: String, value: Control) -> void:
	var name := UiTheme.text(label, 22, UiTheme.DIM, "sc", false)
	name.custom_minimum_size.x = 220
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(name)
	grid.add_child(value)


## `area` is where the raid was, for the middle of a sentence: "the Waterside", "Low Town".
func _notice_note(notice: int, area := "the Waterside") -> String:
	if notice >= 8:
		return "The Commission has your name on every wall."
	if notice >= 5:
		return "Patrols are doubled in %s." % area
	if notice >= 3:
		return "The Commission is asking questions about %s." % area
	return "The Varn are looking elsewhere."


## A raid on a contested district (docs/design.md "Reprisals"): won, the Varn are driven out and
## the service is back; lost, they still hold what they came back for.
func _contested_note(data: Dictionary, note: String) -> String:
	if report.get("driven_out", false):
		return FactionData.driven_out_line(report.district, data.get("service", &""))
	if report.get("contested", false):
		return FactionData.still_held_line(report.district)
	return note


## A rebellion job's row (scripts/raid/rebellion.gd): [label, words, note, good], the note in the
## colour of a gain or a loss.
func _job_row(grid: GridContainer, row: Array) -> void:
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2)
	var words := UiTheme.text(row[1], 21, UiTheme.PARCHMENT)
	words.custom_minimum_size.x = 690
	lines.add_child(words)
	if String(row[2]) != "":
		lines.add_child(UiTheme.text(row[2], 17, FactionMarks.UP if row[3] else FactionMarks.DOWN, "sc", false))
	_row(grid, row[0], lines)


## The rest of the week, a row each (Campaign's report.news): reprisals, the Council's coin, the
## Tallow Men. A third entry is a small note under the line, in the colour of a loss.
func _news_rows(grid: GridContainer) -> void:
	for item: Array in report.get("news", []):
		var lines := VBoxContainer.new()
		lines.add_theme_constant_override("separation", 2)
		var words := UiTheme.text(item[1], 21, UiTheme.PARCHMENT)
		words.custom_minimum_size.x = 690
		lines.add_child(words)
		if item.size() > 2:
			lines.add_child(UiTheme.text(item[2], 17, FactionMarks.DOWN, "sc", false))
		_row(grid, item[0], lines)


func _gazette() -> void:
	var gazette: CanvasLayer = load("res://scripts/ui/gazette.gd").new()
	get_parent().add_child(gazette)
	gazette.open(report.gazette)
	close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		close()
		return
	super(event)


## What a level is worth, for the report's level-up line.
static func level_gain() -> String:
	return "+%d%% damage, +%d health, 1 skill point" % [roundi(Campaign.DAMAGE_PER_LEVEL * 100.0), roundi(Campaign.HEALTH_PER_LEVEL)]
