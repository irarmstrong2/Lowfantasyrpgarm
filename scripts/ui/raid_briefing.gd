extends UiScreen
## Raid briefing (frame 9): the district, its officer, what to expect, the job, a rumour from
## the bread line, which quests the raid moves on, and who goes.

const ENEMY_NAMES := {&"footman": "Footmen", &"crossbowman": "Crossbowmen", &"gang_tough": "Gang toughs", &"shock_trooper": "Shock troopers"}
const CREW_PORTRAITS := {"brenner": "brenner"}

var district: StringName
var _crew_id := ""
var _crew_row: HBoxContainer
var _send: Button
var _kit_row: HBoxContainer
## What goes on the belt: one kit id per slot, &"" for an empty slot (frame 6).
var _belt: Array[StringName] = []


func open(id: StringName) -> void:
	district = id
	var ready := Campaign.available_crew()
	_crew_id = ready[0] if not ready.is_empty() else ""
	var data := DistrictData.get_district(id)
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
	place(frame, Vector2(150, 70), Vector2(1300, 760))
	root.add_child(frame)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 40)
	frame.add_child(columns)

	# Left: the district card, garrison and enemies.
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 500
	left.add_theme_constant_override("separation", 16)
	columns.add_child(left)
	var card := Control.new()
	card.custom_minimum_size = Vector2(500, 300)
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
	name_box.position = Vector2(22, 196)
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
	left.add_child(UiTheme.text("Expect", 19, UiTheme.DIM, "sc", false))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	var pool: Dictionary = data.pool
	for enemy: StringName in pool:
		var label: String = ENEMY_NAMES[enemy]
		if pool[enemy] <= 1:
			label = "A " + label.trim_suffix("s").to_lower()
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UiTheme._box(Color(0.09, 0.075, 0.06), UiTheme.IRON, 1, 6))
		chip.add_child(UiTheme.text(label, 18, UiTheme.PARCHMENT, "sc", false))
		chips.add_child(chip)
	left.add_child(chips)
	_contested_note(left, id)
	# A quest's job here instead of the stores (frame 6: the pens).
	var pens: bool = Story.job_in(id).get("objective", "") == "pens"
	if pens:
		left.add_child(UiTheme.text("The pens", 19, UiTheme.DIM, "sc", false))
		left.add_child(UiTheme.text("Three cages in the salt sheds. The Varn marched the Quays' prisoners up here when the Quays fell.", 21))

	# Right: the job, the rumour, quests, crew, and the decision.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 18)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(UiTheme.text("The job", 38, UiTheme.PARCHMENT, "sc", false))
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
		job.text = "[color=#%s]Free the prisoners.[/color] Break the three locks on the pens, then hold the sheds for twenty seconds while they run for the far gate. %s's yard opens after, and the cellar exit once %s is down." % [UiTheme.OCHRE.to_html(false), officer, officer]
	else:
		job.text = "Fire the Varn stores: three stacks in the warehouse section. Then find %s in the officer's yard. The cellar exit opens when the officer falls." % officer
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
		words = "One of them keeps asking after a brother called Tam. Bring her out."
		source = "The smith"
	var said := UiTheme.text("\"%s\"" % words, 22, UiTheme.PARCHMENT, "italic")
	said.custom_minimum_size.x = 600
	rumour_row.add_child(said)
	rumour_row.add_child(UiTheme.text(source, 19, UiTheme.DIM, "body", false))
	right.add_child(rumour)
	for line in _advances(id, pool):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(UiTheme.diamond(line[0]))
		row.add_child(UiTheme.text("Advances", 21, UiTheme.DIM, "body", false))
		row.add_child(UiTheme.text(line[1] + ":", 21, UiTheme.TEAL if line[0] == "side" else UiTheme.OCHRE, "body", false))
		row.add_child(UiTheme.text(line[2], 21, UiTheme.PARCHMENT, "body", false))
		right.add_child(row)
	right.add_child(UiTheme.rule())
	right.add_child(UiTheme.text("Who goes", 19, UiTheme.DIM, "sc", false))
	_crew_row = HBoxContainer.new()
	_crew_row.add_theme_constant_override("separation", 14)
	right.add_child(_crew_row)
	_fill_crew()
	right.add_child(UiTheme.text("What to carry", 19, UiTheme.DIM, "sc", false))
	_kit_row = HBoxContainer.new()
	_kit_row.add_theme_constant_override("separation", 12)
	right.add_child(_kit_row)
	_start_belt()
	_fill_kit()
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 16)
	right.add_child(buttons)
	buttons.add_child(UiTheme.key_button("Esc", "Not yet", close))
	if _crew_id == "":
		buttons.add_child(UiTheme.key_button("", "Lie low for a week", _lie_low))
	var who: String = Campaign.crew[_crew_id].name.get_slice(" ", 1) if _crew_id != "" else "nobody"
	_send = UiTheme.key_button("Enter", "Send %s" % who, _go, true)
	_send.disabled = _crew_id == ""
	buttons.add_child(_send)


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
	for id: String in Campaign.crew:
		var member: Dictionary = Campaign.crew[id]
		var ready: bool = member.wounded <= 0
		var card := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.14, 0.11, 0.086) if id == _crew_id else Color(0.08, 0.07, 0.06)
		style.border_color = UiTheme.OCHRE if id == _crew_id else UiTheme.IRON
		style.set_border_width_all(1)
		style.set_content_margin_all(10)
		style.content_margin_right = 16
		card.add_theme_stylebox_override("panel", style)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		row.add_child(UiTheme.portrait(CREW_PORTRAITS.get(id, ""), 70, true))
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 2)
		info.add_child(UiTheme.text(member.name, 24, UiTheme.PARCHMENT, "sc", false))
		info.add_child(UiTheme.text("Level %d  ·  %s  ·  %s" % [member.level, ItemData.display_name(Items.wearing(id).weapon), ItemData.display_name(Items.wearing(id).armour)], 20, UiTheme.DIM, "body", false))
		info.add_child(UiTheme.text("Ready" if ready else "Wounded: out for %d more raid%s" % [member.wounded, "" if member.wounded == 1 else "s"], 20, UiTheme.TEAL if ready else Color(0.79, 0.25, 0.16), "body", false))
		row.add_child(info)
		_crew_row.add_child(card)
	var empty := PanelContainer.new()
	var dashed := StyleBoxFlat.new()
	dashed.bg_color = Color(0, 0, 0, 0)
	dashed.border_color = Color(0.29, 0.24, 0.19)
	dashed.set_border_width_all(1)
	empty.add_theme_stylebox_override("panel", dashed)
	empty.custom_minimum_size = Vector2(220, 92)
	var nobody := UiTheme.text("Nobody else, yet", 18, UiTheme.DIM, "sc", false)
	nobody.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nobody.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty.add_child(nobody)
	_crew_row.add_child(empty)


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
	Campaign.start_raid(id, crew_id)


# --- The belt ---------------------------------------------------------------------------

func _belt_slots() -> int:
	var skills: Array = Campaign.crew.get(_crew_id if _crew_id != "" else "brenner", {}).get("skills", [])
	return ItemData.BELT_SLOTS + int(SkillData.effects("brenner", skills).get("belt_slots", 0))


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
	_kit_row.add_child(_kit_tile(&"dressing", "always", Campaign.dressings_for_raid(), null))
	for i in _belt.size():
		var id := _belt[i]
		_kit_row.add_child(_kit_tile(id, ItemData.get_item(id).get("name", "Empty").trim_suffix("s") if id != &"" else "Empty", 0, _cycle.bind(i)))
	if _belt.size() < ItemData.BELT_SLOTS + 1:
		var locked := _kit_tile(&"", "4th slot", 0, null)
		locked.modulate = Color(1, 1, 1, 0.5)
		_kit_row.add_child(locked)
	var stores := UiTheme.text("In the stores:
%d fire pot%s, %d flask%s" % [_left(&"fire_pot"), "" if _left(&"fire_pot") == 1 else "s", _left(&"flask"), "" if _left(&"flask") == 1 else "s"], 17, UiTheme.DIM, "body", false)
	stores.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kit_row.add_child(stores)


func _kit_tile(id: StringName, label: String, count: int, on_press) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(64, 64)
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
		picture.offset_left = 6
		picture.offset_top = 6
		picture.offset_right = -6
		picture.offset_bottom = -6
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(picture)
	if count > 0:
		var number := UiTheme.text(str(count), 15, UiTheme.PARCHMENT, "body", false)
		number.position = Vector2(48, 42)
		tile.add_child(number)
	if on_press is Callable:
		tile.pressed.connect(on_press)
	else:
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(tile)
	var name := UiTheme.text(label, 15, UiTheme.PARCHMENT if id != &"" else UiTheme.DIM, "body", false)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.custom_minimum_size.x = 64
	column.add_child(name)
	return column


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not _send.disabled:
		get_viewport().set_input_as_handled()
		_go()
		return
	super(event)
