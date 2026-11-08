extends Node3D
## The Old Baths: the uprising's hiding place and the hub between raids. A burned-out bathhouse
## built from the dungeon kit, with the city-map table, the crew board, Pell, and the services
## that free districts bring (the smith first).

const TILE := 3.0
const HALF := 9.0  # the room is 6 x 6 tiles
const STATION := preload("res://scripts/hub_station.gd")
const MODEL := preload("res://scripts/character_model.gd")
const PELL_DIALOGUE := "res://dialogue/pell.dialogue"

var ui: CanvasLayer
var stations := {}

@onready var player: CharacterBody3D = $PlayerRig/Player
@onready var hud: CanvasLayer = $PlayerRig/HUD


func _ready() -> void:
	get_tree().paused = false
	hud.reload_on_death = false
	_build_room()
	_build_stations()
	player.global_position = Vector3(2.5, 0.1, 5.0)
	player.reset_physics_interpolation()
	$PlayerRig/PlayerCam.teleport_position.call_deferred()

	ui = load("res://scripts/ui/hub_ui.gd").new()
	ui.player = player
	add_child(ui)
	if not Campaign.last_report.is_empty():
		ui.show_report.call_deferred(Campaign.last_report)
		Campaign.last_report = {}
		Campaign.save_game()


func _build_room() -> void:
	var kit := RaidKit.new()
	var geometry := Node3D.new()
	geometry.name = "Geometry"
	add_child(geometry)
	var solid := StaticBody3D.new()
	add_child(solid)
	_box(solid, Vector3(HALF * 2, 1, HALF * 2), Vector3(0, -0.5, 0))

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 6:
		for j in 6:
			var tile := "dungeon/floor_tile_large_rocks" if rng.randf() < 0.25 else "dungeon/floor_tile_large"
			kit.add(tile, Transform3D(Basis.IDENTITY, Vector3(-HALF + TILE * (i + 0.5), 0, -HALF + TILE * (j + 0.5))))
	# Tall walls on the far (north, west) sides, low walls toward the camera.
	for i in 6:
		var t := -HALF + TILE * (i + 0.5)
		kit.add("dungeon/wall" if i != 2 else "dungeon/wall_window_open", Transform3D(Basis.IDENTITY, Vector3(t, 0, -HALF)))
		kit.add("dungeon/wall", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-HALF, 0, t)))
		kit.add("dungeon/barrier", Transform3D(Basis.IDENTITY, Vector3(t, 0, HALF)))
		kit.add("dungeon/barrier", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(HALF, 0, t)))
	for edge in [Vector3(0, 1.5, -HALF), Vector3(0, 1.5, HALF)]:
		_box(solid, Vector3(HALF * 2, 3, 0.6), edge)
	for edge in [Vector3(-HALF, 1.5, 0), Vector3(HALF, 1.5, 0)]:
		_box(solid, Vector3(0.6, 3, HALF * 2), edge)

	# The dry plunge bath in the middle, ringed by low stone.
	for x in [-1.5, 1.5]:
		kit.add("dungeon/barrier", Transform3D(Basis.IDENTITY, Vector3(x, 0, -4.5)))
		kit.add("dungeon/barrier", Transform3D(Basis.IDENTITY, Vector3(x, 0, -0.5)))
	for z in [-3.5, -1.5]:
		kit.add("dungeon/barrier", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-3.0, 0, z)))
		kit.add("dungeon/barrier", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(3.0, 0, z)))
	kit.add("dungeon/floor_tile_big_grate", Transform3D(Basis.IDENTITY, Vector3(0, 0.02, -2.5)))
	kit.add("dungeon/rubble_half", Transform3D(Basis(Vector3.UP, 0.6), Vector3(1.0, 0, -3.0)))
	_box(solid, Vector3(6.4, 1.1, 4.4), Vector3(0, 0.55, -2.5))

	# Columns, clutter, fire.
	for at in [Vector3(-6, 0, -6), Vector3(6, 0, -6), Vector3(-6, 0, 6)]:
		kit.add("dungeon/pillar", Transform3D(Basis.IDENTITY, at))
		_box(solid, Vector3(1.1, 3, 1.1), at + Vector3(0, 1.5, 0))
	for at in [Vector3(-7.6, 0, -7.4), Vector3(-7.4, 0, -4.8)]:
		kit.add("dungeon/crates_stacked", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at))
		_box(solid, Vector3(1.6, 1.6, 1.6), at + Vector3(0, 0.8, 0))
	for at in [Vector3(7.6, 0, 7.0), Vector3(6.6, 0, 7.8), Vector3(-7.8, 0, 7.6)]:
		kit.add("dungeon/barrel_large", Transform3D(Basis.IDENTITY, at))
		_box(solid, Vector3(1.3, 1.5, 1.3), at + Vector3(0, 0.75, 0))
	kit.add("dungeon/bed_floor", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-7.4, 0, 0.5)))
	kit.add("dungeon/bed_floor", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-7.4, 0, -1.7)))
	kit.add("dungeon/banner_green", Transform3D(Basis.IDENTITY, Vector3(4.5, 0, -HALF + 0.45)))
	kit.finish(geometry)

	for at in [Vector3(-4.5, 0, 1.5), Vector3(4.5, 0, 2.5)]:
		var brazier: Node3D = load("res://scenes/brazier.tscn").instantiate()
		brazier.position = at
		add_child(brazier)


func _build_stations() -> void:
	var table := _station(&"map", "Study the city map", Vector3(-1.5, 0, 4.0))
	_prop(table, "res://assets/dungeon/table_long.gltf.glb", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
	_prop(table, "res://assets/dungeon/candle_triple.gltf.glb", Transform3D(Basis.IDENTITY, Vector3(-0.9, 0.75, 0)))
	_prop(table, "res://assets/dungeon/coin_stack_small.gltf.glb", Transform3D(Basis.IDENTITY, Vector3(0.8, 0.75, 0.1)))
	var table_body := StaticBody3D.new()
	table.add_child(table_body)
	_box(table_body, Vector3(3.0, 0.8, 1.5), Vector3(0, 0.4, 0))
	var candle := OmniLight3D.new()
	candle.light_color = Color(1, 0.75, 0.45)
	candle.light_energy = 1.4
	candle.omni_range = 5.0
	candle.position = Vector3(-0.9, 1.6, 0)
	table.add_child(candle)

	var board := _station(&"crew", "Look over the crew", Vector3(1.5, 0, -7.9))
	_prop(board, "res://assets/dungeon/shelf_small.gltf.glb", Transform3D(Basis.IDENTITY, Vector3.ZERO))

	if Campaign.has_service(&"smith"):
		var smith := _station(&"smith", "Talk to the smith", Vector3(6.8, 0, -1.5))
		_prop(smith, "res://assets/dungeon/keg.gltf.glb", Transform3D(Basis.IDENTITY, Vector3(0.6, 0, 0.8)))
		_prop(smith, "res://assets/dungeon/sword_shield_broken.gltf.glb", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.9, 0.8, -0.6)))
		_prop(smith, "res://assets/dungeon/box_large.gltf.glb", Transform3D(Basis.IDENTITY, Vector3(-0.4, 0, -0.5)))
		_person(smith, "res://assets/characters/Barbarian.glb", ["Barbarian_Hat", "Barbarian_Cape"], Color(0.8, 0.72, 0.62), Vector3(-0.8, 0, 0.9), -PI * 0.5)
		var forge := OmniLight3D.new()
		forge.light_color = Color(1, 0.45, 0.15)
		forge.light_energy = 2.0
		forge.omni_range = 6.0
		forge.position = Vector3(0, 1.5, 0)
		smith.add_child(forge)

	var pell := _station(&"pell", "Talk to Pell", Vector3(-6.2, 0, 3.0))
	_person(pell, "res://assets/characters/Mage.glb", ["Mage_Hat", "Mage_Cape"], Color(0.95, 0.88, 0.78), Vector3.ZERO, PI * 0.5)

	for id: StringName in stations:
		stations[id].used.connect(_on_station_used.bind(id))


func _on_station_used(_station: Node3D, id: StringName) -> void:
	if ui.is_open():
		return
	match id:
		&"map":
			ui.show_city_map()
		&"crew":
			ui.show_crew()
		&"smith":
			ui.show_smith()
		&"pell":
			var balloon: Node = DialogueManager.show_dialogue_balloon(load(PELL_DIALOGUE), "start")
			balloon.process_mode = Node.PROCESS_MODE_ALWAYS
			get_tree().paused = true
			DialogueManager.dialogue_ended.connect(func(_r: Resource) -> void: get_tree().paused = false, CONNECT_ONE_SHOT)


func _station(id: StringName, prompt: String, at: Vector3) -> Node3D:
	var station: Node3D = STATION.new()
	station.prompt = prompt
	station.position = at
	add_child(station)
	stations[id] = station
	return station


func _prop(parent: Node3D, path: String, where: Transform3D) -> void:
	var prop: Node3D = load(path).instantiate()
	prop.transform = where * Transform3D(Basis.from_scale(Vector3.ONE * RaidKit.DUNGEON_SCALE), Vector3.ZERO)
	parent.add_child(prop)


func _person(parent: Node3D, glb: String, hidden: Array, tint: Color, at: Vector3, facing: float) -> void:
	var model: Node3D = MODEL.new()
	model.model = load(glb)
	model.hidden_parts = PackedStringArray(hidden)
	model.tint = tint
	model.transform = Transform3D(Basis(Vector3.UP, facing).scaled(Vector3.ONE * 0.75), at)
	parent.add_child(model)
	var body := StaticBody3D.new()
	parent.add_child(body)
	_box(body, Vector3(0.8, 1.8, 0.8), at + Vector3(0, 0.9, 0))


func _box(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
