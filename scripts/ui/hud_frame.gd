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
## The key hints (cycle 13): faded to this after this many raids, unless held up by Tab or Settings.
const HINTS_FADED := 0.25
const HINTS_FADE_AFTER := 3
var _hints: HBoxContainer
## The move-ready chip (cycle 13): a learned move's key and name, and a bar for its window.
const READY_EDGE := Color("b0593a")
var ready_chip: PanelContainer
var _ready_key: PanelContainer
var _ready_name: Label
var _ready_clock: Control
## Danger off screen (cycle 13), over the frame.
var edge_markers: EdgeMarkers


## Danger off screen (cycle 13): a crossbowman aiming, a grenadier's pot coming, a shock
## trooper's charge lane, when the man is outside the view. A pulsing marker on the edge nearest
## him until the shot, throw or charge goes; three at most, nearest first.
class EdgeMarkers extends Control:
	const GRENADIER := preload("res://scripts/enemies/grenadier.gd")
	const MOST := 3
	const INSET := 34.0
	const AMBER := Color("f2b25a")
	const RED := Color("c0412b")
	var player: Node3D
	## The markers up now: [where, angle, colour, words, distance squared], nearest first.
	var shown: Array = []
	var _time := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _process(delta: float) -> void:
		_time += delta
		var had := not shown.is_empty()
		shown = _find()
		if had or not shown.is_empty():
			queue_redraw()

	## What `enemy` is about to loose at you, as [words, colour], or [] for nothing (an ordinary
	## attack counts for nothing: only shots and charges).
	func _danger(enemy: Node) -> Array:
		var aim = enemy.get("aim_line")
		if aim and aim.visible:
			return ["Aiming", AMBER]
		if enemy is GRENADIER and (enemy.winding_up() or (is_instance_valid(enemy.pot) and enemy.pot.flying)):
			return ["Pot", AMBER]
		var lane = enemy.get("lane")
		if lane and lane.visible:
			return ["Charge", RED]
		return []

	func _find() -> Array:
		var camera := get_viewport().get_camera_3d()
		if camera == null or not is_instance_valid(player):
			return []
		var view := get_viewport().get_visible_rect().size
		var centre := view * 0.5
		var half := centre - Vector2(INSET, INSET)
		var found := []
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not enemy.is_alive():
				continue
			var danger := _danger(enemy)
			if danger.is_empty():
				continue
			var at: Vector3 = enemy.global_position + Vector3.UP * 1.2
			var screen := camera.unproject_position(at)
			var behind := camera.is_position_behind(at)
			# On screen his own telegraph does the job.
			if not behind and Rect2(Vector2.ZERO, view).has_point(screen):
				continue
			var away := (centre - screen) if behind else (screen - centre)
			if away.length() < 1.0:
				away = Vector2.RIGHT
			var reach := minf(half.x / maxf(absf(away.x), 0.001), half.y / maxf(absf(away.y), 0.001))
			found.append([centre + away * reach, away.angle(), danger[1], danger[0],
				enemy.global_position.distance_squared_to(player.global_position)])
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[4] < b[4])
		return found.slice(0, MOST)

	func _draw() -> void:
		var glow := lerpf(0.55, 1.0, 0.5 + 0.5 * sin(_time * PI / 0.7))
		var arrow := PackedVector2Array([Vector2(8, 0), Vector2(-10, -14), Vector2(-6, 0), Vector2(-10, 14)])
		for mark: Array in shown:
			var colour: Color = mark[2]
			colour.a = glow
			draw_set_transform(mark[0], mark[1], Vector2.ONE * 1.35)
			draw_colored_polygon(arrow, colour)
			draw_polyline(arrow + PackedVector2Array([arrow[0]]), Color(0, 0, 0, glow), 1.5)
			if mark[3] == "Aiming":
				var cross := Color(0.23, 0.1, 0.06, glow)
				draw_line(Vector2(-6, -5), Vector2(0, 5), cross, 1.8)
				draw_line(Vector2(0, -5), Vector2(-6, 5), cross, 1.8)
			# Its word just inside the edge, under the arrow's point.
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var words: String = mark[3]
			var width := UiTheme.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var spot: Vector2 = mark[0] - Vector2.from_angle(mark[1]) * 40.0 + Vector2(-width * 0.5, 5)
			var tint := Color(AMBER, glow)
			draw_string_outline(UiTheme.FONT, spot, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.85 * glow))
			draw_string(UiTheme.FONT, spot, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tint)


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
	_add_ready_chip(bars)
	edge_markers = EdgeMarkers.new()
	edge_markers.player = player
	add_child(edge_markers)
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
	hints.alignment = BoxContainer.ALIGNMENT_END
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints = hints
	_fill_hints()
	add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 36)
	hints.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hints.modulate.a = 1.0 if hints_full() else HINTS_FADED
	# Pad buttons once the last input came from a pad (Settings.key_text follows it).
	Settings.changed.connect(_fill_hints)


func _fill_hints() -> void:
	for child in _hints.get_children():
		_hints.remove_child(child)
		child.queue_free()
	for pair: Array in HINTS.get(context, HINTS.raid):
		if pair[0] != "" and not InputMap.has_action(pair[0]):
			continue
		_hints.add_child(UiTheme.key_hint(Settings.key_text(pair[0]) if pair[0] != "" else "Esc", pair[1], 18))


## True while the key hints should be at full strength: the first three raids, Tab held (or the
## map open, which hides the frame, so they come back lit), or Settings "Always show key hints".
func hints_full() -> bool:
	var raids := int(Campaign.flags.get("raids_won", 0)) + int(Campaign.flags.get("raids_lost", 0))
	var tab := InputMap.has_action("raid_map") and Input.is_action_pressed("raid_map")
	return Settings.always_hints or raids < HINTS_FADE_AFTER or tab or not is_visible_in_tree()


func _add_ready_chip(parent: Container) -> void:
	var chip := PanelContainer.new()
	var box := UiTheme._box(Color(0.16, 0.07, 0.04, 0.9), READY_EDGE, 1, 5)
	box.content_margin_left = 6
	box.content_margin_right = 13
	box.shadow_color = Color(READY_EDGE, 0.55)
	box.shadow_size = 10
	chip.add_theme_stylebox_override("panel", box)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	_ready_key = UiTheme.key("", 16)
	(_ready_key.get_theme_stylebox("panel") as StyleBoxFlat).border_color = READY_EDGE
	row.add_child(_ready_key)
	_ready_name = _outlined(UiTheme.text("", 18, Color("f0c9a8"), "sc", false))
	row.add_child(_ready_name)
	_ready_clock = UiTheme.bar(1.0, READY_EDGE, 96, 6)
	_ready_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(_ready_clock.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color("3a1a10")
	row.add_child(_ready_clock)
	parent.add_child(chip)
	parent.move_child(chip, 0)
	ready_chip = chip


## The chip names the move the game would pick now (Player.ready_move), its bar the window left.
func _refresh_ready() -> void:
	if ready_chip == null or not is_instance_valid(_player) or not _player.has_method("ready_move"):
		return
	var move: Dictionary = _player.ready_move()
	ready_chip.visible = not move.is_empty()
	if move.is_empty():
		return
	(_ready_key.get_child(0) as Label).text = Settings.key_text(move.action)
	_ready_name.text = move.name
	UiTheme.set_bar(_ready_clock, move.seconds_left / move.window)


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


func _process(delta: float) -> void:
	if _hints:
		# Back up quickly, down slowly, so they read as the map closes.
		var full := hints_full()
		_hints.modulate.a = move_toward(_hints.modulate.a, 1.0 if full else HINTS_FADED, delta * (4.0 if full else 0.75))
	_refresh_ready()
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
