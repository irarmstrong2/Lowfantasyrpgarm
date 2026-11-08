extends Control
## The in-play HUD frame (frame 3): the crew member's medallion with health, stamina and dressings in
## the bottom left, the district and its Hold in the top left during raids, and a few
## context keys in the bottom right instead of a line of every control. In the Old Baths
## the vitals give way to the week, coin and Varn Notice.

## Key hints per context: [action, words]. Actions follow the player's bindings.
const HINTS := {
	"raid": [["dodge", "roll"], ["lock_on", "lock on"], ["stores", "pack"], ["raid_map", "map"], ["journal", "journal"]],
	"prologue": [["dodge", "roll"], ["lock_on", "lock on"], ["journal", "journal"]],
	"hub": [["interact", "use"], ["journal", "journal"], ["", "pause"]],
	"memory": [["dodge", "roll"], ["lock_on", "lock on"], ["", "pause"]],
}

## "raid", "hub", "prologue" or "memory" (a flashback): which keys to hint at.
var context := "raid"
var district: StringName = &""

var _player: Node
var _health_bar: Control
var _stamina_bar: Control
var _numbers: Label
var _dressings: HBoxContainer
var _dressing_count := 0
var _status: Label
## The crew member's medallion and name (CrewData), swapped if the player becomes someone else.
var _medal: Control
var _name: Label
## Roll pips under the stamina bar, for a crew member who rolls more than once (Nell).
var _rolls: HBoxContainer
## The vitals sit on the bottom edge, 22 px up (cycle 4 frame 3), and grow upward, so the pips
## (or anything else added) never push the belt off the screen.
const VITALS_BOTTOM := 22.0


class Dressing extends Control:
	func _draw() -> void:
		draw_rect(Rect2(3, 6, 16, 10), Color(0.85, 0.8, 0.69))
		draw_rect(Rect2(9, 6, 4, 10), Color(0.64, 0.13, 0.06))


## One roll in hand (cycle 4 frame 3): pale and lit when ready; dark and filling back up when spent.
class RollPip extends Control:
	var lit := true
	var fill := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(28, 7)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if lit:
			draw_rect(r.grow(3.0), Color(0.92, 0.88, 0.76, 0.14))
			draw_rect(r.grow(1.5), Color(0.92, 0.88, 0.76, 0.2))
			draw_rect(r, Color("ddd3b4"))
			draw_rect(r, Color("efe6c8"), false, 1.0)
		else:
			draw_rect(r, Color("0b0908"))
			if fill > 0.0:
				draw_rect(Rect2(r.position, Vector2(r.size.x * fill, r.size.y)), Color("6f6850"))
			draw_rect(r, Color("6d6553"), false, 1.0)


func bind(player: Node) -> void:
	_player = player
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_hints()
	if context == "hub":
		_add_status()
		return

	var vitals := HBoxContainer.new()
	vitals.add_theme_constant_override("separation", 16)
	vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vitals)
	vitals.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	vitals.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vitals.offset_left = 36.0
	vitals.offset_top = -VITALS_BOTTOM
	vitals.offset_bottom = -VITALS_BOTTOM
	var crew := CrewData.get_crew(str(player.get("crew_id")) if player.get("crew_id") else "brenner")
	var medal := UiTheme.portrait(crew.get("portrait", "brenner"), 96, true)
	# A round medal of its own size at the foot of the block, not stretched to the bars' height.
	medal.size_flags_vertical = Control.SIZE_SHRINK_END
	vitals.add_child(medal)
	_medal = medal
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override("separation", 7)
	bars.size_flags_vertical = Control.SIZE_SHRINK_END
	vitals.add_child(bars)
	var name_row := HBoxContainer.new()
	name_row.custom_minimum_size.x = 380
	_name = _outlined(UiTheme.text(crew.get("name", "Hask Brenner"), 20, UiTheme.PARCHMENT, "sc", false))
	name_row.add_child(_name)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(spacer)
	_numbers = _outlined(UiTheme.text("", 19, UiTheme.DIM, "body", false))
	name_row.add_child(_numbers)
	bars.add_child(name_row)
	_health_bar = UiTheme.bar(1.0, Color(0.6, 0.12, 0.06), 380, 18)
	bars.add_child(_health_bar)
	_stamina_bar = UiTheme.bar(1.0, Color(0.6, 0.57, 0.43), 300, 9)
	bars.add_child(_stamina_bar)
	_rolls = HBoxContainer.new()
	_rolls.add_theme_constant_override("separation", 6)
	_rolls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.add_child(_rolls)
	_refresh_rolls()
	# The faint "From behind" over an enemy whose back is to her (frame 3); it minds itself.
	var behind: CanvasLayer = load("res://scripts/ui/behind_label.gd").new()
	behind.player = player
	add_child(behind)
	_dressings = HBoxContainer.new()
	_dressings.add_theme_constant_override("separation", 8)
	bars.add_child(_dressings)

	if district != &"":
		var banner := VBoxContainer.new()
		banner.position = Vector2(36, 30)
		banner.add_theme_constant_override("separation", 6)
		banner.add_child(_outlined(UiTheme.text(DistrictData.get_district(district).name, 30, UiTheme.PARCHMENT, "sc", false)))
		var hold := HBoxContainer.new()
		hold.add_theme_constant_override("separation", 10)
		hold.add_child(_outlined(UiTheme.text("Varn hold", 19, UiTheme.DIM, "sc", false)))
		hold.add_child(UiTheme.pips(Campaign.hold.get(district, 3)))
		banner.add_child(hold)
		add_child(banner)

	player.health_changed.connect(_on_health)
	if player.has_signal("crew_changed"):
		player.crew_changed.connect(_on_crew_changed)
	player.stamina_changed.connect(func(current: float, maximum: float) -> void: UiTheme.set_bar(_stamina_bar, current / maximum))
	player.dressings_changed.connect(_on_dressings)
	Items.changed.connect(_refresh_belt)
	if player.has_signal("flask_changed"):
		# The stamina bar takes a pale teal while a flask works (frame 5).
		player.flask_changed.connect(func(active: bool) -> void:
			(_stamina_bar.get_node("Fill") as ColorRect).color = Color(0.47, 0.68, 0.63) if active else Color(0.6, 0.57, 0.43))
	_on_health(player.health, player.max_health)
	_on_dressings(player.dressings)


func _add_hints() -> void:
	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 18)
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair: Array in HINTS.get(context, HINTS.raid):
		if pair[0] != "" and not InputMap.has_action(pair[0]):
			continue
		hints.add_child(UiTheme.key_hint(Settings.key_text(pair[0]) if pair[0] != "" else "Esc", pair[1], 18))
	add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 36)
	hints.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hints.grow_vertical = Control.GROW_DIRECTION_BEGIN


## The Old Baths: where the campaign stands, bottom left (there are no vitals to show here).
func _add_status() -> void:
	var block := VBoxContainer.new()
	block.position = Vector2(36, 900 - 36 - 76)
	block.add_theme_constant_override("separation", 4)
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(_outlined(UiTheme.text("The Old Baths", 30, UiTheme.PARCHMENT, "sc", false)))
	_status = _outlined(UiTheme.text("", 20, UiTheme.DIM, "body", false))
	block.add_child(_status)
	add_child(block)
	Campaign.changed.connect(_refresh_status)
	_refresh_status()


func _refresh_status() -> void:
	var free := DistrictData.DISTRICTS.keys().filter(Campaign.is_free).size()
	_status.text = "Week %d   ·   Coin %d   ·   Varn notice %d   ·   Districts free %d of 12" % [Campaign.week, Campaign.coin, Campaign.notice, free]


func _on_health(current: float, maximum: float) -> void:
	UiTheme.set_bar(_health_bar, current / maximum)
	_numbers.text = "%d / %d" % [ceili(current), roundi(maximum)]


func _on_crew_changed(id: String) -> void:
	var crew := CrewData.get_crew(id)
	var medal := UiTheme.portrait(crew.get("portrait", ""), 96, true)
	medal.size_flags_vertical = Control.SIZE_SHRINK_END
	_medal.replace_by(medal)
	_medal.queue_free()
	_medal = medal
	_name.text = crew.get("name", id)
	_refresh_rolls()


## A pip per roll in hand, when there's more than one to have (Brenner's HUD stays as it was).
func _refresh_rolls() -> void:
	for child in _rolls.get_children():
		_rolls.remove_child(child)
		child.queue_free()
	var charges: int = _player.get("dodge_charges") if _player.get("dodge_charges") != null else 1
	_rolls.visible = charges > 1
	if charges > 1:
		for i in charges:
			_rolls.add_child(RollPip.new())


func _process(_delta: float) -> void:
	if _rolls == null or not _rolls.visible or not is_instance_valid(_player):
		return
	var pips := _rolls.get_children()
	if pips.size() != int(_player.dodge_charges):
		_refresh_rolls()
		return
	var in_hand: int = _player.rolls_ready()
	var fill: float = _player.roll_refill_progress()
	for i in pips.size():
		var pip: RollPip = pips[i]
		var now_ready := i < in_hand
		var now_fill := 0.0 if now_ready else fill
		if pip.lit != now_ready or not is_equal_approx(pip.fill, now_fill):
			pip.lit = now_ready
			pip.fill = now_fill
			pip.queue_redraw()


func _on_dressings(count: int) -> void:
	_dressing_count = count
	_refresh_belt()


## The kit belt (frame 5): dressings, fire pots and flasks, each with its count and key. An
## empty kind greys out. The breakout has only dressings.
func _refresh_belt() -> void:
	if _dressings == null:
		return
	for child in _dressings.get_children():
		child.queue_free()
	# A memory keeps only the vitals (frame 10a).
	if context == "memory":
		return
	_dressings.add_child(_belt_tile(&"dressing", _dressing_count, "bind"))
	if context == "prologue":
		return
	for id: StringName in ItemData.KIT:
		_dressings.add_child(_belt_tile(id, Items.belt_count(id), ItemData.ITEMS[id].key))


func _belt_tile(id: StringName, count: int, action: String) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tile := Panel.new()
	tile.custom_minimum_size = Vector2(44, 44)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", UiTheme._box(Color(0.06, 0.05, 0.045, 0.85), UiTheme.OCHRE if count > 0 else Color(0.29, 0.24, 0.19), 1, 0))
	var picture := TextureRect.new()
	picture.texture = ItemView.icon(id, 64)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.offset_left = 4
	picture.offset_top = 4
	picture.offset_right = -4
	picture.offset_bottom = -4
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if count == 0:
		picture.modulate = Color(0.35, 0.33, 0.3, 0.7)
	tile.add_child(picture)
	var number := _outlined(UiTheme.text(str(count), 15, UiTheme.PARCHMENT if count > 0 else UiTheme.DIM, "body", false))
	number.position = Vector2(30, -4)
	tile.add_child(number)
	column.add_child(tile)
	var key := UiTheme.key(Settings.key_text(action) if InputMap.has_action(action) else "?", 14)
	key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(key)
	return column


func _outlined(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return label
