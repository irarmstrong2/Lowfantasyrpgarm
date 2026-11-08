extends UiScreen
## Credits (frame 11), from the title screen: the music first, as the CC-BY licences ask,
## then ambience, art, fonts, and the engine and addons. The list scrolls slowly by itself;
## the wheel scrolls it by hand, and Esc goes back. Keep in step with CREDITS.md.

const SPEED := 28.0
const SECTIONS := [
	["Music", [
		["\"Dark Times\"", "Kevin MacLeod (incompetech.com)  ·  CC BY 4.0"],
		["\"Witch Hunt\"", "Kevin MacLeod (incompetech.com)  ·  CC BY 4.0"],
		["\"Heavy Heart\"", "Kevin MacLeod (incompetech.com)  ·  CC BY 4.0"],
		["\"Oppressive Gloom\"", "Kevin MacLeod (incompetech.com)  ·  CC BY 4.0"],
		["\"Satiate - only percussion\"", "Kevin MacLeod (incompetech.com)  ·  CC BY 4.0"],
		["\"Ringing of steel\"", "Alexandr Zhelanov  ·  CC BY 4.0"],
		["\"Danse Macabre - Low Strings Finale\"", "Kevin MacLeod (incompetech.com)  ·  CC BY 4.0"],
		["\"Game Over\"", "Kistol  ·  CC0"],
	], "Kevin MacLeod's tracks are licensed under Creative Commons: By Attribution 4.0 License, creativecommons.org/licenses/by/4.0"],
	["Ambience", [
		["\"Dripping Water\"", "spookymodem  ·  CC BY 3.0"],
		["Wind, harbour, rain, fire", "Luke.RUSTLTD, RandomMind, rubberduck, PagDev  ·  CC0"],
	], ""],
	["Art and sound effects", [
		["Characters and dungeon", "KayKit, by Kay Lousberg  ·  CC0"],
		["Town", "Fantasy Town Kit, by Kenney  ·  CC0"],
		["Items", "Ultimate RPG Items Pack, by Quaternius  ·  CC0"],
		["Sound effects", "Impact Sounds and RPG Audio, by Kenney  ·  CC0"],
	], ""],
	["Fonts", [
		["IM FELL English", "Igino Marini  ·  SIL Open Font License 1.1"],
	], ""],
	["Engine and addons", [
		["Godot Engine 4.7", "MIT"],
		["Phantom Camera, LimboAI", "MIT"],
		["Godot State Charts, Dialogue Manager, GUT", "MIT"],
	], ""],
]

var _scroll: ScrollContainer
var _auto := true
var _offset := 0.0


func open() -> void:
	var root := make_root("res://assets/ui/intro/fall.jpg", 0.3)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	place(_scroll, Vector2(200, 40), Vector2(1200, 840))
	root.add_child(_scroll)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.custom_minimum_size.x = 1200
	_scroll.add_child(column)
	var gap := Control.new()
	gap.custom_minimum_size.y = 60
	column.add_child(gap)
	column.add_child(_centred(UiTheme.text("Corvasse", 60, UiTheme.PARCHMENT, "sc", false)))
	column.add_child(_centred(UiTheme.text("Credits", 20, UiTheme.DIM, "sc", false)))
	for section: Array in SECTIONS:
		var space := Control.new()
		space.custom_minimum_size.y = 26
		column.add_child(space)
		column.add_child(_centred(UiTheme.text(section[0], 26, UiTheme.OCHRE, "sc", false)))
		for line: Array in section[1]:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 16)
			var what := UiTheme.text(line[0], 21, UiTheme.PARCHMENT, "body", false)
			what.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			what.custom_minimum_size.x = 590
			row.add_child(what)
			row.add_child(UiTheme.text(line[1], 21, UiTheme.DIM, "body", false))
			column.add_child(row)
		if section[2] != "":
			var note := UiTheme.text(section[2], 16, UiTheme.DIM, "italic")
			note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			note.custom_minimum_size.x = 1200
			column.add_child(note)
	var tail := Control.new()
	tail.custom_minimum_size.y = 420
	column.add_child(tail)
	var back := UiTheme.key_hint("Esc", "back", 18)
	place(back, Vector2(40, 840))
	root.add_child(back)


func _centred(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.x = 1200
	return label


func _process(delta: float) -> void:
	if _scroll == null or not _auto:
		return
	_offset += SPEED * delta
	_scroll.scroll_vertical = int(_offset)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_auto = false
