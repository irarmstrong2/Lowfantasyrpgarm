extends CanvasLayer
## The Old Baths' menus: status line, the after-raid report, the city map, the crew board and
## the smith. Opening a panel pauses the world; closing it resumes.

var player: Node

var _status: Label
var _panel: PanelContainer
var _selected: StringName = &""


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5


func _ready() -> void:
	var theme := UiTheme.make()
	_status = UiTheme.label("", 22, UiTheme.DIM)
	_status.theme = theme
	_status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	_status.position = Vector2(-24, 20)
	_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_status)
	Campaign.changed.connect(_refresh_status)
	_refresh_status()


func is_open() -> bool:
	return _panel != null


func close() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null
	get_tree().paused = false


# --- Panels ---------------------------------------------------------------------

func show_report(report: Dictionary) -> void:
	var box := _open(report.get("title", "News"))
	for line: String in report.get("lines", []):
		box.add_child(UiTheme.label(line, 24))
	_add_close(box, "Continue")


func show_city_map() -> void:
	var box := _open("Corvasse")
	box.add_child(UiTheme.label("Take the city back uphill, one district at a time. Free two in a tier to open the next.", 20, UiTheme.DIM))
	for tier in [4, 3, 2, 1]:
		var open := Campaign.tier_open(tier)
		var tier_label := UiTheme.label(DistrictData.TIER_NAMES[tier] + ("" if open else "   (closed)"), 26, UiTheme.PARCHMENT if open else UiTheme.DIM)
		box.add_child(tier_label)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		for id in DistrictData.in_tier(tier):
			row.add_child(_district_button(id))

	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 8)
	box.add_child(details)
	_fill_details(details)
	_add_close(box, "Close")


func show_crew() -> void:
	var box := _open("The crew")
	for id: String in Campaign.crew:
		var member: Dictionary = Campaign.crew[id]
		var status := "Ready" if member.wounded <= 0 else "Wounded: out for %d more raid%s" % [member.wounded, "" if member.wounded == 1 else "s"]
		box.add_child(UiTheme.label(member.name, 30))
		box.add_child(UiTheme.label("Level %d   ·   %d / %d experience" % [member.level, member.xp, Campaign.xp_needed(member.level)], 22))
		box.add_child(UiTheme.label("Weapon: %s sword   ·   %s" % [Campaign.WEAPON_TIERS[member.weapon_tier], status], 22, UiTheme.DIM))
	box.add_child(UiTheme.label("Others will join as the city remembers who they are.", 20, UiTheme.DIM))
	_add_close(box, "Close")


func show_smith() -> void:
	var box := _open("The smith")
	box.add_child(UiTheme.label("\"Bring me coin and I'll bring you an edge. The Varn left good steel lying about.\"", 22, UiTheme.DIM))
	for id: String in Campaign.crew:
		var member: Dictionary = Campaign.crew[id]
		var tier: int = member.weapon_tier
		box.add_child(UiTheme.label("%s: %s sword (+%d%% damage)" % [member.name, Campaign.WEAPON_TIERS[tier], 12 * tier], 24))
		var cost := Campaign.smith_cost(id)
		if cost < 0:
			box.add_child(UiTheme.label("Nothing left to improve.", 22, UiTheme.DIM))
			continue
		var upgrade := UiTheme.button("Reforge to %s  —  %d coin" % [Campaign.WEAPON_TIERS[tier + 1], cost], func() -> void:
			Campaign.smith_upgrade(id)
			close()
			show_smith())
		upgrade.disabled = Campaign.coin < cost
		box.add_child(upgrade)
	_add_close(box, "Close")


# --- City map helpers -------------------------------------------------------------

func _district_button(id: StringName) -> Button:
	var data := DistrictData.get_district(id)
	var state := Campaign.district_state(id)
	var pips := "■".repeat(Campaign.hold[id]) + "□".repeat(Campaign.START_HOLD - Campaign.hold[id])
	var text := "%s\n%s" % [data.name, {"free": "Free", "held": "Varn hold " + pips, "locked": "—"}[state]]
	var button := UiTheme.button(text, func() -> void:
		_selected = id
		close()
		show_city_map())
	button.custom_minimum_size = Vector2(250, 78)
	button.disabled = state == "locked"
	if state == "free":
		button.add_theme_color_override("font_color", UiTheme.TEAL)
	if id == _selected:
		button.add_theme_color_override("font_color", UiTheme.OCHRE)
	return button


func _fill_details(details: VBoxContainer) -> void:
	var ready := Campaign.available_crew()
	if _selected == &"" or Campaign.district_state(_selected) != "held":
		details.add_child(UiTheme.label("Choose a district the Varn still hold.", 22, UiTheme.DIM))
	else:
		var data := DistrictData.get_district(_selected)
		details.add_child(UiTheme.label("%s  ·  Garrison under %s  ·  Freeing it brings the %s" % [data.name, data.officer, data.service], 22))
		if ready.is_empty():
			details.add_child(UiTheme.label("Nobody is fit to go.", 22, UiTheme.BLOOD))
		for id in ready:
			details.add_child(UiTheme.button("Send %s" % Campaign.crew[id].name, func() -> void:
				close()
				Campaign.start_raid(_selected, id)))
	if ready.is_empty():
		details.add_child(UiTheme.button("Lie low for a week", func() -> void:
			close()
			show_report(Campaign.lie_low())))


# --- Plumbing ----------------------------------------------------------------------

func _open(title: String) -> VBoxContainer:
	if _panel:
		_panel.queue_free()
	_panel = PanelContainer.new()
	_panel.theme = UiTheme.make()
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(820, 0)
	_panel.add_child(box)
	box.add_child(UiTheme.label(title, 40))
	UiTheme.center_later(_panel)
	get_tree().paused = true
	return box


func _add_close(box: VBoxContainer, text: String) -> void:
	var button := UiTheme.button(text, close)
	box.add_child(button)
	button.grab_focus.call_deferred()


func _refresh_status() -> void:
	var free := DistrictData.DISTRICTS.keys().filter(Campaign.is_free).size()
	_status.text = "Week %d   ·   Coin %d   ·   Varn Notice %d   ·   Districts free %d / 12" % [Campaign.week, Campaign.coin, Campaign.notice, free]
