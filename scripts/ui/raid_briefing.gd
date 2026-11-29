extends UiScreen
## Raid briefing (frame 9): the district, its officer, what to expect, the job, a rumour from
## the bread line, which quests the raid moves on, and who goes.

const ENEMY_NAMES := {&"footman": "Footmen", &"crossbowman": "Crossbowmen", &"gang_tough": "Gang toughs", &"shock_trooper": "Shock troopers", &"grenadier": "Grenadiers", &"shieldman": "Shieldmen", &"butcher": "Butchers", &"clerk": "Commission clerks", &"skirmisher": "Skirmishers", &"duellist": "Commission duellists", &"pavisier": "Pavisiers", &"warden": "Harbour wardens", &"tallow_lad": "Tallow lads"}
## One of each, said properly ("A crossbowman", not "A crossbowmen").
const ENEMY_ONE := {&"footman": "A footman", &"crossbowman": "A crossbowman", &"gang_tough": "A gang tough", &"shock_trooper": "A shock trooper", &"grenadier": "A grenadier", &"shieldman": "A shieldman", &"butcher": "A butcher", &"clerk": "A Commission clerk", &"skirmisher": "A skirmisher", &"duellist": "A Commission duellist", &"pavisier": "A pavisier", &"warden": "A harbour warden", &"tallow_lad": "A Tallow lad"}
## The kit row's tiles (cycle 4 frame 1).
const KIT_TILE := 72.0

var district: StringName
## This raid's route, in a hand-built district (null elsewhere).
var route_map: RouteMap
var _crew_id := ""
var _crew_row: GridContainer
## How the picked crew member fights, under the cards.
var _note: Label
## The moves the picked one has learned (cycle 9), under the note, hidden when none.
var _moves_note: PanelContainer
var _moves_line: Label
var _send: Button
## Who answers the call-in for whoever's going (scripts/raid/crew_call.gd).
var _call_line: Label
## Going quiet or loud (Raid.quiet), and its button and line.
var _quiet := false
var _quiet_button: Button
var _quiet_line: Label
const QUIET_SAYS := "Quiet: one fewer man in every ambush, strikes from behind x1.5, no Varn notice. Strongboxes hold a third less."
const LOUD_SAYS := "Loud: the raid as it comes."
## Without the Tallow deal there's no quiet way in (Campaign.can_go_quiet).
const QUIET_NEEDS := "Loud: the raid as it comes. Going quiet needs a deal with Mother Grist."
var _kit_row: HBoxContainer
## What goes on the belt: one kit id per slot, &"" for an empty slot (frame 6).
var _belt: Array[StringName] = []

## The jobs that free prisoners (their words): scripts/raid/pens_job.gd.
const PENS_JOB := "res://scripts/raid/pens_job.gd"


func open(id: StringName) -> void:
	district = id
	var ready := Campaign.available_crew()
	_crew_id = ready[0] if not ready.is_empty() else ""
	var data := Campaign.raid_data(id)
	var root := make_root()
	var frame := UiTheme.panel(0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.063, 0.055, 0.047, 0.96)
	style.border_color = UiTheme.IRON
	style.set_border_width_all(1)
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 34
	style.content_margin_bottom = 34
	frame.add_theme_stylebox_override("panel", style)
	place(frame, Vector2(50, 40), Vector2(1500, 820))
	root.add_child(frame)
	# The columns above, the decision in a footer below: the footer always shows, and the columns
	# scroll in the rare case they run longer than the panel (a full crew and a long job).
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	frame.add_child(layout)
	var scroll := ScrollContainer.new()
	scroll.name = "Columns"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 40)
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(columns)

	# Left: the district card, garrison and enemies.
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 520
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_theme_constant_override("separation", 12)
	columns.add_child(left)
	# A hand-built district shows its route under Expect, so its picture becomes a strip (cycle 12).
	var mapped := DistrictMaps.has_map(id)
	if mapped:
		# The columns fill the panel's height, so the map takes what the left column leaves.
		columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var card := Control.new()
	card.custom_minimum_size = Vector2(520, 120 if mapped else 210)
	card.clip_contents = true
	left.add_child(card)
	var image := TextureRect.new()
	image.texture = load(data.card)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	card.add_child(image)
	var shade := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(0.03, 0.027, 0.024, 0.0))
	fade.gradient.set_color(1, Color(0.03, 0.027, 0.024, 0.9))
	fade.fill_from = Vector2(0, 0.3)
	fade.fill_to = Vector2(0, 1)
	shade.texture = fade
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(shade)
	var name_box := VBoxContainer.new()
	name_box.position = Vector2(22, 26 if mapped else 106)
	name_box.add_theme_constant_override("separation", 2)
	card.add_child(name_box)
	name_box.add_child(UiTheme.text(data.name, 44, UiTheme.PARCHMENT, "sc", false))
	var hold_row := HBoxContainer.new()
	hold_row.add_theme_constant_override("separation", 10)
	hold_row.add_child(UiTheme.text("%s  ·  Varn hold" % DistrictData.TIER_NAMES[data.tier], 19, UiTheme.DIM, "sc", false))
	hold_row.add_child(UiTheme.pips(Campaign.hold[id]))
	name_box.add_child(hold_row)
	left.add_child(UiTheme.text("Garrison", 19, UiTheme.DIM, "sc", false))
	left.add_child(UiTheme.text("%s. %s" % [data.officer, data.officer_line], 23))
	# His habit, when he's the one you'll fight (not behind a rearguard).
	if data.has("officer_signature") and data.get("encounter", "") != "rearguard":
		left.add_child(UiTheme.text(data.officer_signature.brief, 20, UiTheme.OCHRE))
	var condition: StringName = Campaign.week_condition()
	if condition != &"":
		left.add_child(UiTheme.text("This week · " + Campaign.CONDITIONS[condition].brief, 20, UiTheme.OCHRE))
	left.add_child(UiTheme.text("Expect", 19, UiTheme.DIM, "sc", false))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	var pool: Dictionary = RaidGenerator.without_tallow(data.pool, Campaign.has_deal(&"tallow"))
	for enemy: StringName in pool:
		var label: String = ENEMY_NAMES[enemy]
		if pool[enemy] <= 1:
			label = ENEMY_ONE.get(enemy, "A " + label.trim_suffix("s").to_lower())
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UiTheme._box(Color(0.09, 0.075, 0.06), UiTheme.IRON, 1, 6))
		chip.add_child(UiTheme.text(label, 18, UiTheme.PARCHMENT, "sc", false))
		chips.add_child(chip)
	left.add_child(chips)
	# Escalation (Campaign.garrison_extra): say why there are more of them.
	var heavier: String = Campaign.garrison_reason(id)
	if heavier != "":
		left.add_child(UiTheme.text("Heavier garrisons: " + heavier, 20, UiTheme.OCHRE))
	_contested_note(left, id)
	# A quest's job here instead of the stores (frame 6: the pens; the cold cellar in the Shambles).
	var prison: Dictionary = load(PENS_JOB).JOBS.get(StringName(Story.job_in(id).get("objective", "")), {})
	var pens: bool = not prison.is_empty()
	if pens:
		left.add_child(UiTheme.text(prison.brief_title, 19, UiTheme.DIM, "sc", false))
		left.add_child(UiTheme.text(prison.brief, 21))
	if mapped:
		route_map = RouteMap.new()
		route_map.name = "RouteMap"
		# The stage raid.gd will play (held ground plays raid 3's), or a quest job's own route.
		route_map.setup(id, clampi(4 - int(Campaign.hold.get(id, 3)), 1, 3), StringName(Story.job_in(id).get("objective", "")))
		left.add_child(route_map)

	# Right: the job, the rumour, quests, crew, and the decision.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(UiTheme.text("The job", 19, UiTheme.DIM, "sc", false))
	var officer: String = data.officer.get_slice(" ", data.officer.get_slice_count(" ") - 1)
	var job := RichTextLabel.new()
	job.bbcode_enabled = true
	job.fit_content = true
	job.scroll_active = false
	job.mouse_filter = Control.MOUSE_FILTER_IGNORE
	job.add_theme_font_override("normal_font", UiTheme.BODY)
	job.add_theme_font_size_override("normal_font_size", 24)
	job.add_theme_color_override("default_color", UiTheme.PARCHMENT)
	job.custom_minimum_size.x = 640
	if pens:
		job.text = prison.job % UiTheme.OCHRE.to_html(false)
	else:
		job.text = "Fire the Varn stores: three stacks in the warehouse section. Then find %s in the officer's yard. The cellar hatch opens when the officer falls." % officer
	# The district's operation: this raid's stage (DistrictOperation).
	if not pens and data.has("brief"):
		job.text = "[color=#%s]%s[/color]\n%s" % [UiTheme.OCHRE.to_html(false), data.title, data.brief]
	right.add_child(job)
	var rumour := PanelContainer.new()
	var rumour_style := StyleBoxFlat.new()
	rumour_style.bg_color = Color(0.08, 0.105, 0.1)
	rumour_style.border_color = UiTheme.TEAL
	rumour_style.border_width_left = 3
	rumour_style.set_content_margin_all(14)
	rumour_style.content_margin_left = 18
	rumour.add_theme_stylebox_override("panel", rumour_style)
	var rumour_row := VBoxContainer.new()
	rumour.add_child(rumour_row)
	var words: String = data.rumour
	var source := "Pell" if Story.met.has(&"pell") else "The bread line"
	if pens:
		words = prison.rumour
		source = prison.source
	var said := UiTheme.text("\"%s\"" % words, 22, UiTheme.PARCHMENT, "italic")
	said.custom_minimum_size.x = 480
	rumour_row.add_child(said)
	rumour_row.add_child(UiTheme.text(source, 19, UiTheme.DIM, "body", false))
	# Beside the job when the map takes the left column's room.
	if mapped:
		right.add_child(rumour)
	else:
		left.add_child(rumour)
	for line in _advances(id, pool):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(UiTheme.diamond(line[0]))
		row.add_child(UiTheme.text("Advances", 21, UiTheme.DIM, "body", false))
		row.add_child(UiTheme.text(line[1] + ":", 21, UiTheme.TEAL if line[0] == "side" else UiTheme.OCHRE, "body", false))
		row.add_child(UiTheme.text(line[2], 21, UiTheme.PARCHMENT, "body", false))
		right.add_child(row)
	right.add_child(UiTheme.rule())
	# Who goes (cycle 4 frame 1): a card per crew member, picked by click or number key, and a
	# line on how the picked one fights.
	var who_block := VBoxContainer.new()
	who_block.add_theme_constant_override("separation", 12)
	right.add_child(who_block)
	var who_head := HBoxContainer.new()
	who_head.add_child(UiTheme.text("Who goes", 19, UiTheme.DIM, "sc", false))
	var who_gap := Control.new()
	who_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who_head.add_child(who_gap)
	if Campaign.crew.size() > 1:
		var hint := HBoxContainer.new()
		hint.add_theme_constant_override("separation", 5)
		hint.add_child(UiTheme.text("click a card, or press", 17, UiTheme.DIM, "body", false))
		for i in mini(Campaign.crew.size(), 9):
			var cap := UiTheme.key(str(i + 1), 14)
			cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hint.add_child(cap)
		who_head.add_child(hint)
	who_block.add_child(who_head)
	_crew_row = GridContainer.new()
	_crew_row.columns = 2
	_crew_row.add_theme_constant_override("h_separation", 14)
	_crew_row.add_theme_constant_override("v_separation", 14)
	who_block.add_child(_crew_row)
	_note = UiTheme.text("", 20, Color("d9cfb5"), "italic")
	who_block.add_child(_note)
	_moves_note = PanelContainer.new()
	var moves_edge := UiTheme._box(Color(0, 0, 0, 0), UiTheme.RUST, 0, 0)
	moves_edge.border_width_left = 2
	moves_edge.content_margin_left = 10
	_moves_note.add_theme_stylebox_override("panel", moves_edge)
	_moves_line = UiTheme.text("", 18, UiTheme.PARCHMENT)
	_moves_note.add_child(_moves_line)
	who_block.add_child(_moves_note)
	_fill_crew()
	right.add_child(UiTheme.text("What to carry", 19, UiTheme.DIM, "sc", false))
	_kit_row = HBoxContainer.new()
	_kit_row.add_theme_constant_override("separation", 12)
	right.add_child(_kit_row)
	_start_belt()
	_fill_kit()
	layout.add_child(UiTheme.rule())
	var footer := HBoxContainer.new()
	footer.name = "Footer"
	footer.add_theme_constant_override("separation", 24)
	layout.add_child(footer)
	var notes := VBoxContainer.new()
	notes.add_theme_constant_override("separation", 4)
	notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(notes)
	_call_line = UiTheme.text("", 19, UiTheme.OCHRE, "italic")
	notes.add_child(_call_line)
	_refresh_call()
	_quiet_line = UiTheme.text(LOUD_SAYS if Campaign.can_go_quiet() else QUIET_NEEDS, 19, UiTheme.DIM, "italic")
	notes.add_child(_quiet_line)
	# The raid's side goal (Campaign.SIDE_GOALS).
	var side: Dictionary = Campaign.SIDE_GOALS[Campaign.side_goal(id)]
	notes.add_child(UiTheme.text("Side goal: %s, for %s." % [side.says, side.reward], 19, UiTheme.TEAL, "italic"))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 16)
	buttons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(buttons)
	buttons.add_child(UiTheme.key_button("Esc", "Not yet", close))
	_quiet_button = UiTheme.key_button("Q", "Go quiet", toggle_quiet)
	_quiet_button.disabled = not Campaign.can_go_quiet()
	buttons.add_child(_quiet_button)
	if _crew_id == "":
		buttons.add_child(UiTheme.key_button("", "Lie low for a week", _lie_low))
	var who: String = CrewData.short_name(_crew_id) if _crew_id != "" else "nobody"
	_send = UiTheme.key_button("Enter", "Send %s" % who, _go, true)
	_send.disabled = _crew_id == ""
	buttons.add_child(_send)
	_balance(rumour, left, right)


## Pell's word sits under the garrison, or beside the job when the left column is the long one
## (an officer's habit and a heavier garrison), once the columns know their real heights.
func _balance(rumour: Control, left: Control, right: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(rumour) or rumour.get_parent() != left:
		return
	var moved: float = rumour.get_combined_minimum_size().y + right.get_theme_constant("separation")
	if right.get_combined_minimum_size().y + moved < left.get_combined_minimum_size().y:
		left.remove_child(rumour)
		right.add_child(rumour)
		right.move_child(rumour, 2)


## A district the Varn came back for (docs/design.md "Reprisals"): what winning here gets back.
func _contested_note(left: VBoxContainer, id: StringName) -> void:
	if not Campaign.is_contested(id):
		return
	left.add_child(UiTheme.text("Drive them out", 19, UiTheme.OCHRE, "sc", false))
	var service: StringName = DistrictData.get_district(id).get("service", &"")
	left.add_child(UiTheme.text(FactionData.briefing_line(id, Campaign.contested_since(id), service), 21))


## Quests this raid would move on: [line, title, what].
func _advances(id: StringName, pool: Dictionary) -> Array:
	var lines := []
	for quest in Story.active_quests():
		var step := Story.current_step(quest)
		var when: Dictionary = step.get("when", {})
		var relevant: bool = when.get("stores", "") == String(id) or when.get("raid_won", "") == String(id) \
			or (when.has("kill") and pool.has(StringName(when.kill))) \
			or step.get("job", {}).get("district", "") == String(id)
		if relevant:
			# Only the first letter drops: the step names places (Saltmarket, the Varn).
			var what: String = step.text[0].to_lower() + step.text.substr(1)
			lines.append([StoryData.QUESTS[quest].line, StoryData.QUESTS[quest].title, what])
	return lines


func _fill_crew() -> void:
	for child in _crew_row.get_children():
		child.queue_free()
	var ids: Array = Campaign.crew.keys()
	for i in ids.size():
		_crew_row.add_child(_crew_card(ids[i], i))
	if ids.size() == 1:
		var empty := PanelContainer.new()
		var dashed := StyleBoxFlat.new()
		dashed.bg_color = Color(0, 0, 0, 0)
		dashed.border_color = Color(0.29, 0.24, 0.19)
		dashed.set_border_width_all(1)
		empty.add_theme_stylebox_override("panel", dashed)
		empty.custom_minimum_size = Vector2(220, 80)
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nobody := UiTheme.text("Nobody else, yet", 18, UiTheme.DIM, "sc", false)
		nobody.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nobody.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.add_child(nobody)
		_crew_row.add_child(empty)
	_note.text = CrewData.get_crew(_crew_id).get("fights", "") if _crew_id != "" else ""
	_note.visible = _note.text != ""
	var learned: Array = Campaign.crew.get(_crew_id, {}).get("skills", []) if _crew_id != "" else []
	_moves_line.text = load("res://scripts/ui/move_words.gd").briefing_line(_crew_id, learned) if _crew_id != "" else ""
	_moves_note.visible = _moves_line.text != ""


## One crew member's card: face, name, what they carry, level and whether they're fit, with
## their number key. The picked one takes the ochre border; a wounded one is greyed and passed by.
func _crew_card(id: String, index: int) -> Control:
	var member: Dictionary = Campaign.crew[id]
	var ready: bool = member.wounded <= 0
	var picked := id == _crew_id
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.set_border_width_all(1)
	if not ready:
		style.bg_color = Color("121110")
		style.border_color = Color("3a3530")
	elif picked:
		style.bg_color = Color("241d16")
		style.border_color = UiTheme.OCHRE
		style.set_border_width_all(2)
		style.shadow_color = Color(0.78, 0.6, 0.3, 0.22)
		style.shadow_size = 9
	else:
		style.bg_color = Color("17130f")
		style.border_color = UiTheme.IRON
	style.content_margin_left = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.content_margin_right = 8
	card.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var face := UiTheme.portrait(CrewData.get_crew(id).get("portrait", ""), 64, true)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not ready and face.material is ShaderMaterial:
		# Greyed, and darker: a face that isn't going anywhere this week.
		var grey := ShaderMaterial.new()
		grey.shader = _grey_face()
		face.material = grey
	row.add_child(face)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 1)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := Color("cbbf9f") if picked else UiTheme.DIM
	info.add_child(_card_line(member.name, 23, UiTheme.PARCHMENT if ready else Color("8d8576"), "sc"))
	var gear := Items.wearing(id)
	info.add_child(_card_line("%s  ·  %s" % [ItemData.display_name(gear.weapon) if not gear.weapon.is_empty() else "No weapon",
		ItemData.display_name(gear.armour) if not gear.armour.is_empty() else "No armour"], 18, line, "body"))
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 0)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(UiTheme.text("Level %d  ·  " % member.level, 18, line, "body", false))
	if ready:
		status.add_child(_card_line("Ready", 18, UiTheme.TEAL, "body"))
	else:
		status.add_child(_card_line("Wounded: %d more raid%s" % [member.wounded, "" if member.wounded == 1 else "s"], 18, Color("b9826d"), "body"))
	info.add_child(status)
	row.add_child(info)
	if Campaign.crew.size() > 1:
		# Its number key in the top-right corner, over the card rather than in its row.
		var corner := Control.new()
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cap := UiTheme.key(str(index + 1), 14)
		corner.add_child(cap)
		cap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
		cap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		card.add_child(corner)
	if ready:
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_pick(id))
	return card


## A line on a crew card that trims itself rather than widening the briefing.
func _card_line(words: String, size: int, colour: Color, face: String) -> Label:
	var label := UiTheme.text(words, size, colour, face, false)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## Quiet or loud: the button says what you'd switch to, the line what you've chosen.
func toggle_quiet() -> void:
	if not Campaign.can_go_quiet():
		return
	_quiet = not _quiet
	_quiet_line.text = QUIET_SAYS if _quiet else LOUD_SAYS
	_quiet_line.add_theme_color_override("font_color", UiTheme.OCHRE if _quiet else UiTheme.DIM)
	var words := _quiet_button.find_children("*", "Label", true, false)
	if not words.is_empty():
		(words[-1] as Label).text = "Go loud" if _quiet else "Go quiet"


func _refresh_call() -> void:
	if _call_line:
		_call_line.text = load("res://scripts/raid/crew_call.gd").brief(_crew_id, Campaign.crew, int(Campaign.crew_bonus(_crew_id).get("call_ins", 1)),
			Settings.key_text("call_in")) if _crew_id != "" else ""
		_call_line.visible = _call_line.text != ""


## Sends someone else: their card lit, their belt, their name on the button. Wounded crew stay put.
func _pick(id: String) -> void:
	if id == _crew_id or not Campaign.available_crew().has(id):
		return
	_crew_id = id
	_start_belt()
	_fill_crew()
	_fill_kit()
	_refresh_call()
	var buttons := _send.get_parent()
	var at := _send.get_index()
	buttons.remove_child(_send)
	_send.queue_free()
	_send = UiTheme.key_button("Enter", "Send %s" % CrewData.short_name(_crew_id), _go, true)
	buttons.add_child(_send)
	buttons.move_child(_send, at)


static var _grey: Shader

## The round portrait, in grey and a little darker (a wounded crew member).
static func _grey_face() -> Shader:
	if _grey == null:
		_grey = Shader.new()
		_grey.code = """shader_type canvas_item;
uniform float ring = 0.035;
uniform vec4 ring_color : source_color = vec4(0.23, 0.21, 0.19, 1.0);
void fragment() {
	float d = length(UV - 0.5);
	if (d > 0.5) {
		discard;
	}
	vec4 picture = texture(TEXTURE, UV);
	float grey = dot(picture.rgb, vec3(0.3, 0.59, 0.11)) * 0.65;
	COLOR = d > 0.5 - ring ? ring_color : vec4(vec3(grey), picture.a);
}
"""
	return _grey


## Nobody fit to go: a quiet week instead, and its news.
func _lie_low() -> void:
	close()
	var report := Campaign.lie_low()
	var scene := get_tree().current_scene
	if scene.has_method("show_report"):
		scene.show_report(report)


func _go() -> void:
	if _crew_id == "":
		return
	var crew_id := _crew_id
	var id := district
	Items.fill_belt(_belt)
	close()
	Campaign.start_raid(id, crew_id, 0, _quiet)


# --- The belt ---------------------------------------------------------------------------

func _belt_slots() -> int:
	var skills: Array = Campaign.crew.get(_who(), {}).get("skills", [])
	# Gear can add a slot too (Vane's thimble).
	var gear := int(Items.bonus(_who()).get("belt_slots", 0))
	return ItemData.BELT_SLOTS + int(SkillData.effects(_who(), skills).get("belt_slots", 0)) + gear


## Who the belt and the dressings are for: the crew member going, or Brenner when nobody can.
func _who() -> String:
	return _crew_id if _crew_id != "" else "brenner"


## The belt starts full from the stores: two fire pots and a flask, then whatever is left.
func _start_belt() -> void:
	_belt.clear()
	var wanted: Array[StringName] = [&"fire_pot", &"fire_pot", &"flask", &"fire_pot"]
	for i in _belt_slots():
		var pick: StringName = &""
		var order: Array[StringName] = [wanted[i % wanted.size()]]
		order.append_array(ItemData.KIT)
		for id: StringName in order:
			if _left(id) > 0:
				pick = id
				break
		_belt.append(pick)


## How many of `id` are still in the stores after what's on the belt.
func _left(id: StringName) -> int:
	return Items.kit.get(id, 0) - _belt.count(id)


## Click a slot to change what's in it: fire pot, flask, or nothing.
func _cycle(slot: int) -> void:
	var options: Array[StringName] = ItemData.KIT.duplicate()
	options.append(&"")
	var at := options.find(_belt[slot])
	for step in range(1, options.size() + 1):
		var next: StringName = options[(at + step) % options.size()]
		if next == &"" or _left(next) > 0 or next == _belt[slot]:
			_belt[slot] = next
			break
	_fill_kit()


func _fill_kit() -> void:
	for child in _kit_row.get_children():
		child.queue_free()
	_kit_row.add_child(_kit_tile(&"dressing", "always", Campaign.dressings_for_raid(_who()), null))
	var divider := ColorRect.new()
	divider.color = Color("3a3027")
	divider.custom_minimum_size = Vector2(1, KIT_TILE)
	divider.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var divider_room := MarginContainer.new()
	divider_room.add_theme_constant_override("margin_left", 6)
	divider_room.add_theme_constant_override("margin_right", 6)
	divider_room.add_child(divider)
	_kit_row.add_child(divider_room)
	for i in _belt.size():
		var id := _belt[i]
		_kit_row.add_child(_kit_tile(id, ItemData.get_item(id).get("name", "Empty").trim_suffix("s") if id != &"" else "Empty", 0, _cycle.bind(i)))
	if _belt.size() < ItemData.BELT_SLOTS + 1:
		_kit_row.add_child(_locked_slot())
	var stores := UiTheme.text("In the stores:
%d fire pot%s, %d flask%s" % [_left(&"fire_pot"), "" if _left(&"fire_pot") == 1 else "s", _left(&"flask"), "" if _left(&"flask") == 1 else "s"], 18, UiTheme.DIM, "body", false)
	stores.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kit_row.add_child(stores)


## The name of the skill that adds a belt slot in the chosen crew member's tree.
func _slot_skill_name() -> String:
	for branch: Dictionary in SkillData.branches(_crew_id if _crew_id != "" else "brenner"):
		for node: Dictionary in branch.nodes:
			if node.get("effect", {}).has("+belt_slots"):
				return node.name
	return "Deep pockets"


## The belt slot a skill would add (named after the crew member's node for it): dashed and empty.
func _locked_slot() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	var slot: PanelContainer = load("res://scripts/ui/dashed_panel.gd").new()
	slot.dash = Color("3a3027")
	slot.custom_minimum_size = Vector2(KIT_TILE, KIT_TILE)
	slot.add_theme_stylebox_override("panel", UiTheme._box(Color("110f0d"), Color(0, 0, 0, 0), 0, 0))
	var words := UiTheme.text(_slot_skill_name().replace(" ", "\n"), 14, Color("5a5146"), "sc", false)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_constant_override("line_spacing", -3)
	slot.add_child(words)
	column.add_child(slot)
	var name := UiTheme.text("4th slot", 15, UiTheme.DIM, "body", false)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.custom_minimum_size.x = KIT_TILE
	column.add_child(name)
	return column


func _kit_tile(id: StringName, label: String, count: int, on_press) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(KIT_TILE, KIT_TILE)
	tile.focus_mode = Control.FOCUS_NONE
	var style := UiTheme._box(Color(0.1, 0.085, 0.07), UiTheme.OCHRE if id != &"" and on_press != null else Color(0.29, 0.24, 0.19), 1, 0)
	for state in ["normal", "hover", "pressed", "focus"]:
		tile.add_theme_stylebox_override(state, style)
	if id != &"":
		var picture := TextureRect.new()
		picture.texture = ItemView.icon(id, 64)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		picture.offset_left = 8
		picture.offset_top = 8
		picture.offset_right = -8
		picture.offset_bottom = -8
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(picture)
	if count > 0:
		var number := UiTheme.text(str(count), 18, UiTheme.PARCHMENT, "sc", false)
		number.add_theme_constant_override("outline_size", 4)
		number.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		number.position = Vector2(KIT_TILE - 18, KIT_TILE - 28)
		tile.add_child(number)
	if on_press is Callable:
		tile.pressed.connect(on_press)
	else:
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(tile)
	var name := UiTheme.text(label, 15, UiTheme.PARCHMENT if id != &"" else UiTheme.DIM, "body", false)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.custom_minimum_size.x = KIT_TILE
	column.add_child(name)
	return column


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_Q:
		toggle_quiet()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept") and not _send.disabled:
		get_viewport().set_input_as_handled()
		_go()
		return
	# 1, 2, ...: pick that crew card.
	if event is InputEventKey and event.pressed and not event.echo:
		var index: int = event.keycode - KEY_1
		if index >= 0 and index < mini(Campaign.crew.size(), 9):
			get_viewport().set_input_as_handled()
			_pick(Campaign.crew.keys()[index])
			return
	super(event)
