extends Node3D
## The Old Baths: the uprising's hiding place and the hub between raids. A burned-out bathhouse
## built from the dungeon kit, with the city-map table, the crew board, Pell, and the services
## that free districts bring (the smith first).
## The map table opens the journal's City page to pick a district, then the raid briefing.
## People talk through the dialogue window; markers over their heads say who has work.
## Back from a raid, the report (and the Gazette) comes first.

const TILE := 3.0
const HALF := 9.0  # the room is 6 x 6 tiles
const STATION := preload("res://scripts/hub_station.gd")
const MODEL := preload("res://scripts/character_model.gd")
const DIALOGUES := {&"pell": "res://dialogue/pell.dialogue", &"smith": "res://dialogue/smith.dialogue",
	&"nell": "res://dialogue/nell.dialogue", &"remember": "res://dialogue/remember.dialogue",
	&"arlan": "res://dialogue/arlan.dialogue", &"oddo": "res://dialogue/oddo.dialogue", &"ravel": "res://dialogue/ravel.dialogue", &"coss": "res://dialogue/coss.dialogue", &"wick": "res://dialogue/wick.dialogue",
	&"trial": "res://dialogue/trial.dialogue"}
const UI := "res://scripts/ui/"

var stations := {}

@onready var player: CharacterBody3D = $PlayerRig/Player
@onready var hud: CanvasLayer = $PlayerRig/HUD


func _ready() -> void:
	get_tree().paused = false
	hud.reload_on_death = false
	hud.context = "hub"
	Music.play(&"hub")
	Music.ambience([&"drips", &"wind"])
	_build_room()
	_build_stations()
	_build_envoys()
	add_child(load("res://scripts/fx/hub_improvements_art.gd").new())
	# Mid-room, so the far wall's stations and their labels sit well inside the view.
	player.global_position = Vector3(1.0, 0.1, 1.5)
	player.reset_physics_interpolation()
	$PlayerRig/PlayerCam.teleport_position.call_deferred()

	add_child(load(UI + "quest_tracker.gd").new())
	add_child(load(UI + "tip_card.gd").new())
	var markers: CanvasLayer = load(UI + "world_markers.gd").new()
	markers.stations = stations
	add_child(markers)
	_arrive.call_deferred()


## Back from a raid: the report first. Then, the first time here, Pell comes to talk.
func _arrive() -> void:
	var back_from: Dictionary = Campaign.last_report
	if not Campaign.last_report.is_empty():
		show_report(Campaign.last_report)
	while UiScreen.any_open():
		await get_tree().process_frame
	# Saves from before Strand carried his roster: it turns up anyway once the Quays are free.
	if Campaign.is_free(&"quays") and &"duty_roster" not in Items.keepsakes:
		Items.take_keepsake(&"duty_roster")
		var view: UiScreen = load(UI + "inspect_view.gd").new()
		add_child(view)
		view.open(&"duty_roster", Campaign.week)
		await view.closed
		Campaign.save_game()
	# And the treasury clerk's statement, from before Varga carried it, once Tanners' Row is free.
	if Campaign.is_free(&"tanners_row") and &"treasury_statement" not in Items.keepsakes:
		Items.take_keepsake(&"treasury_statement")
		var statement: UiScreen = load(UI + "inspect_view.gd").new()
		add_child(statement)
		statement.open(&"treasury_statement", Campaign.week)
		await statement.closed
		Campaign.save_game()
	# Once Nell has told the postern as it was, a Varn officer from Low Town up was carrying a
	# ship's manifest with her brother on it (Tam's fate; she reads it in dialogue/nell.dialogue).
	if manifest_due(back_from):
		Items.take_keepsake(&"manifest")
		var manifest: UiScreen = load(UI + "inspect_view.gd").new()
		add_child(manifest)
		manifest.open(&"manifest", Campaign.week)
		await manifest.closed
		Campaign.save_game()
	# Brenner has just told the keep stair his way, and the lad he left on it is here.
	if Campaign.flags.has("arlan_stair_due"):
		await get_tree().create_timer(0.6).timeout
		await talk(&"arlan")
		Campaign.flags.erase("arlan_stair_due")
		Campaign.save_game()
	# The Keep is ours: the trial, then the ending. A campaign already over shows its ending.
	if Campaign.is_free(&"keep") or Campaign.flags.has("ending"):
		if not Campaign.flags.has("ending"):
			await talk(&"trial")
		if Campaign.flags.has("ending"):
			show_ending()
			return
	if Story.is_step(&"roof", 0):
		await get_tree().create_timer(0.8).timeout
		talk(&"pell")
	elif Campaign.resumed and Story.is_active(Story.tracked):
		# Back from the title: the journal opens where you left off.
		Campaign.resumed = false
		var journal: UiScreen = load(UI + "journal.gd").new()
		add_child(journal)
		journal.open("Quests")
	else:
		Story.show_tip(&"journal")
	Campaign.resumed = false


## Whether the raid just reported turns up the Varn ship's manifest: won, Low Town or higher,
## after Nell's postern as it was, and only once.
static func manifest_due(report: Dictionary) -> bool:
	var district := StringName(report.get("district", ""))
	return report.get("won", false) and DistrictData.DISTRICTS.has(district) and Story.flashback_done(&"postern_honest") \
		and &"manifest" not in Items.keepsakes and int(DistrictData.get_district(district).get("tier", 1)) >= 2


## The raid report (or a quiet week's news), which leads on to the Gazette.
func show_report(report: Dictionary) -> void:
	var screen: UiScreen = load(UI + "raid_report.gd").new()
	add_child(screen)
	screen.open(report)
	Campaign.last_report = {}
	Campaign.save_game()


func talk(person: StringName) -> void:
	if UiScreen.any_open():
		return
	var window: UiScreen = load(UI + "dialogue_window.gd").new()
	add_child(window)
	window.start(load(DIALOGUES[person]), "start")
	await window.finished
	Campaign.save_game()
	Campaign.changed.emit()


## The campaign's ending card (StoryData.ENDINGS), from the trial or the uprising breaking.
func show_ending() -> UiScreen:
	var card: UiScreen = load(UI + "memory_card.gd").new()
	add_child(card)
	card.open(StringName(Campaign.flags.ending), {})
	return card


## Into a memory (from the case board or the fire): the flashback scene, no week passing.
func remember(id: StringName) -> void:
	Campaign.start_flashback(id)


func open_map() -> UiScreen:
	var journal: UiScreen = load(UI + "journal.gd").new()
	add_child(journal)
	journal.open("City", true)
	journal.district_picked.connect(open_briefing)
	return journal


func open_briefing(district: StringName) -> UiScreen:
	var briefing: UiScreen = load(UI + "raid_briefing.gd").new()
	add_child(briefing)
	briefing.open(district)
	return briefing


func _build_room() -> void:
	var kit := RaidKit.new()
	var geometry := Node3D.new()
	geometry.name = "Geometry"
	add_child(geometry)
	var solid := StaticBody3D.new()
	solid.add_to_group("nav_source")
	add_child(solid)
	_box(solid, Vector3(HALF * 2, 1, HALF * 2), Vector3(0, -0.5, 0))

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 6:
		for j in 6:
			var tile := "dungeon/floor_tile_large_rocks" if rng.randf() < 0.25 else "dungeon/floor_tile_large"
			# Keep this clear in both states: the forge can be built without rebuilding the room.
			if i == 5 and j == 2:
				tile = "dungeon/floor_tile_large"
			kit.add(tile, Transform3D(Basis.IDENTITY, Vector3(-HALF + TILE * (i + 0.5), 0, -HALF + TILE * (j + 0.5))))
	# Tall walls on the far (north, west) sides, low walls toward the camera.
	for i in 6:
		var t := -HALF + TILE * (i + 0.5)
		kit.add("dungeon/wall" if i != 2 else "dungeon/wall_window_open", Transform3D(Basis.IDENTITY, Vector3(t, 0, -HALF)))
		kit.add("dungeon/wall", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-HALF, 0, t)))
		# Two east doors and the south stair entrance replace individual wall segments.
		if i != 3:
			kit.add("dungeon/barrier", Transform3D(Basis.IDENTITY, Vector3(t, 0, HALF)))
		if i not in [1, 4]:
			kit.add("dungeon/barrier", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(HALF, 0, t)))
	_box(solid, Vector3(18, 3, 0.6), Vector3(0, 1.5, -HALF))
	_box(solid, Vector3(0.6, 3, 18), Vector3(-HALF, 1.5, 0))
	for segment in [Vector2(-4.5, 9.0), Vector2(6.0, 6.0)]:
		_box(solid, Vector3(segment.y, 3, 0.6), Vector3(segment.x, 1.5, HALF))
	for segment in [Vector2(-7.5, 3.0), Vector2(0, 6.0), Vector2(7.5, 3.0)]:
		_box(solid, Vector3(0.6, 3, segment.y), Vector3(HALF, 1.5, segment.x))
	_build_wings(kit, solid)

	# The dry plunge bath in the middle, ringed by low stone.
	for x in [-1.5, 1.5]:
		kit.add("dungeon/barrier", Transform3D(Basis.IDENTITY, Vector3(x, 0, -4.5)))
		kit.add("dungeon/barrier", Transform3D(Basis.IDENTITY, Vector3(x, 0, -0.5)))
	for z in [-3.5, -1.5]:
		kit.add("dungeon/barrier", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-3.0, 0, z)))
		kit.add("dungeon/barrier", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(3.0, 0, z)))
	kit.add("dungeon/floor_tile_big_grate", Transform3D(Basis.IDENTITY, Vector3(0, 0.02, -2.5)))
	# (The kit's chunky rubble_half boulder that sat in the bath read as out of place; the user asked for it gone.)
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


# The two ground-floor wings share the hall's floor level. The upper room is outside the
# hall's footprint, so neither its floor nor a roof can conceal people below the camera.
func _build_wings(kit: RaidKit, solid: StaticBody3D) -> void:
	_box(solid, Vector3(12, 1, 18), Vector3(15, -0.5, 0))
	# Long pale flagstones for the infirmary; smaller dark hearthstones in the boiler.
	for ix in 4:
		for iz in 6:
			_surface_box(Vector3(2.94, 0.10, 1.44), Vector3(10.5 + ix * 3.0, 0.03, -8.25 + iz * 1.5), Color("77796d") if (ix + iz) % 3 else Color("676d63"))
	for ix in 6:
		for iz in 5:
			_surface_box(Vector3(1.94, 0.10, 1.74), Vector3(10.0 + ix * 2.0, 0.03, 0.9 + iz * 1.8), Color("514b42") if (ix + iz) % 3 else Color("60564a"))
	# Workplaces against the outside walls, away from the doors and walking lanes.
	kit.add("dungeon/shelf_small", Transform3D(Basis.IDENTITY, Vector3(19.5, 0, -8.2)))
	kit.add("dungeon/barrel_large", Transform3D(Basis.IDENTITY, Vector3(11.0, 0, 7.6)))
	kit.add("dungeon/crates_stacked", Transform3D(Basis.IDENTITY, Vector3(12.5, 0, 7.5)))
	# Infirmary and boiler are separate, with their own hall entrances.
	for x in [10.5, 13.5, 16.5, 19.5]:
		kit.add("dungeon/wall", Transform3D(Basis.IDENTITY, Vector3(x, 0, -9)))
		kit.add("dungeon/barrier", Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))
		kit.add("dungeon/barrier", Transform3D(Basis.IDENTITY, Vector3(x, 0, 9)))
	for z in [-7.5, -4.5, -1.5, 1.5, 4.5, 7.5]:
		kit.add("dungeon/barrier", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(21, 0, z)))
	_box(solid, Vector3(12, 3, 0.6), Vector3(15, 1.5, -9))
	_box(solid, Vector3(12, 2, 0.6), Vector3(15, 1, 0))
	_box(solid, Vector3(12, 2, 0.6), Vector3(15, 1, 9))
	_box(solid, Vector3(0.6, 2, 18), Vector3(21, 1, 0))
	# A shallow enclosed water trough at the end of the boiler room.
	var water := MeshInstance3D.new()
	var water_mesh := BoxMesh.new()
	water_mesh.size = Vector3(2.3, 0.08, 1.2)
	water.mesh = water_mesh
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color("365b60")
	water_material.roughness = 0.2
	water_material.emission_enabled = true
	water_material.emission = Color("294e50")
	water_material.emission_energy_multiplier = 0.45
	water.material_override = water_material
	water.position = Vector3(19, 0.27, 7.7)
	add_child(water)
	# Stone curb contains the water. The one existing collider covers only the basin.
	for x in [17.7, 20.3]:
		_surface_box(Vector3(0.22, 0.38, 1.7), Vector3(x, 0.19, 7.7), Color("77766a"))
	for z in [6.95, 8.45]:
		_surface_box(Vector3(2.7, 0.38, 0.2), Vector3(19, 0.19, z), Color("77766a"))
	_box(solid, Vector3(2.8, 0.45, 1.7), Vector3(19, 0.225, 7.7))
	# A lower stone court extends below and around the stair; it is visual support,
	# never a second walking surface or an invisible obstruction.
	for ix in 3:
		for iz in 6:
			_surface_box(Vector3(2.96, 0.18, 2.96), Vector3(-1.5 + ix * 3.0, -0.18, 10.5 + iz * 3.0), Color("484a42") if (ix + iz) % 2 else Color("535248"))
	# Masonry stringers support the sloping flight, leaving its centre clear.
	for x in [-0.3, 3.3]:
		for i in 8:
			var height := (i + 0.5) * 3.0 / 8.0
			_surface_box(Vector3(0.45, height, 1.02), Vector3(x, height / 2.0 - 0.03, 9.5 + i), Color("5f5c50"))
	# Stair rises three metres over eight: a continuous sloped collider and shallow
	# visual treads. Rails stop the player falling sideways; the landing remains open.
	var slope := -atan(3.0 / 8.0)
	var ramp := CollisionShape3D.new()
	var ramp_box := BoxShape3D.new()
	ramp_box.size = Vector3(3.0, 0.16, sqrt(73.0))
	ramp.shape = ramp_box
	ramp.position = Vector3(1.5, 1.42, 13.0)
	ramp.rotation.x = slope
	solid.add_child(ramp)
	for x in [-0.15, 3.15]:
		var rail := CollisionShape3D.new()
		var rail_box := BoxShape3D.new()
		rail_box.size = Vector3(0.3, 1.2, sqrt(73.0))
		rail.shape = rail_box
		rail.position = Vector3(x, 2.0, 13.0)
		rail.rotation.x = slope
		solid.add_child(rail)
		var rail_visual := MeshInstance3D.new()
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(0.18, 0.22, sqrt(73.0))
		rail_visual.mesh = rail_mesh
		var rail_material := StandardMaterial3D.new()
		rail_material.albedo_color = Color("594a39")
		rail_visual.material_override = rail_material
		rail_visual.position = Vector3(x, 2.32, 13.0)
		rail_visual.rotation.x = slope
		add_child(rail_visual)
	for x in [-0.15, 3.15]:
		for z in [10.0, 12.0, 14.0, 16.0]:
			var foot: float = (z - 9.0) * 3.0 / 8.0
			_surface_box(Vector3(0.18, 0.95, 0.18), Vector3(x, foot + 0.48, z), Color("594a39"))
	for i in 16:
		var tread := MeshInstance3D.new()
		var step := BoxMesh.new()
		step.size = Vector3(3, 0.12, 0.52)
		tread.mesh = step
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color("665c4d")
		tread.material_override = stone
		tread.position = Vector3(1.5, (i + 0.5) * 3.0 / 16.0 - 0.07, 9.25 + i * 0.5)
		add_child(tread)
	# Upper map room, floor at +3. The near-facing sides are cut away.
	_box(solid, Vector3(9, 0.4, 9), Vector3(1.5, 2.8, 21.5))
	# Timber boards distinguish the dry upstairs planning room from the bath floors.
	for i in 15:
		_surface_box(Vector3(0.56, 0.10, 8.94), Vector3(-2.7 + i * 0.6, 3.03, 21.5), Color("665440") if i % 3 else Color("594a3a"))
	kit.add("dungeon/shelf_small", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.4, 3, 24.5)))
	for z in [18.5, 21.5, 24.5]:
		kit.add("dungeon/wall", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-3, 3, z)))
		kit.add("dungeon/barrier", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(6, 3, z)))
	for x in [-1.5, 1.5, 4.5]:
		kit.add("dungeon/barrier", Transform3D(Basis.IDENTITY, Vector3(x, 3, 26)))
	_box(solid, Vector3(0.6, 3, 9), Vector3(-3, 4.5, 21.5))
	_box(solid, Vector3(0.6, 2, 9), Vector3(6, 4, 21.5))
	_box(solid, Vector3(9, 2, 0.6), Vector3(1.5, 4, 26))
	# Landing edges either side of the stair opening.
	for x in [-1.5, 4.5]:
		_box(solid, Vector3(3.0, 1.1, 0.3), Vector3(x, 3.55, 17))


func _surface_box(size: Vector3, at: Vector3, colour: Color) -> void:
	var surface := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	surface.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	surface.material_override = material
	surface.position = at
	add_child(surface)


func _build_stations() -> void:
	var table := _station(&"map", "Study the city map", Vector3(1.5, 3.0, 21.0))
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
		var smith := _station(&"smith", "Talk to the smith", Vector3(16.5, 0, 3.0))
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

	# The crew's stores: a chest by the crates (frame 1).
	var stores := _station(&"stores", "Open the stores", Vector3(-4.6, 0, -7.6))
	_prop(stores, "res://assets/dungeon/chest.glb", Transform3D(Basis.IDENTITY, Vector3.ZERO))
	var stores_body := StaticBody3D.new()
	stores.add_child(stores_body)
	_box(stores_body, Vector3(1.4, 1.0, 1.0), Vector3(0, 0.5, 0))

	# Who buys valuables: Pell's man, or the fence once Saltmarket is free (frame 4).
	var fence := Campaign.has_service(&"fence")
	var seller := _station(&"sell", "Talk to the fence" if fence else "Sell at Pell's stall", Vector3(-6.3, 0, 5.6))
	_person(seller, "res://assets/characters/Rogue_Hooded.glb", [], Color(0.55, 0.5, 0.46) if fence else Color(0.7, 0.64, 0.56), Vector3.ZERO, PI * 0.5)

	# Nell Quarry, out of the salt-shed pens: by the east pillar, watching the door.
	if Campaign.flags.has("pens_freed"):
		var nell := _station(&"nell", "Talk to Nell", Vector3(6.4, 0, -4.4))
		_person(nell, "res://assets/characters/Rogue.glb", ["Rogue_Cape"], Color(0.74, 0.66, 0.58), Vector3.ZERO, -PI * 0.4)

	# Pim Arlan, out of the Shambles' cold cellars: sitting against the west wall by the beds,
	# as near the fire as he can get without anyone having to look at him.
	if Campaign.flags.has("arlan_freed"):
		var arlan := _station(&"arlan", "Talk to Arlan", Vector3(-7.3, 0, -3.2))
		var model: Node3D = MODEL.new()
		model.model = load("res://assets/characters/Knight.glb")
		model.hidden_parts = PackedStringArray(["Knight_Helmet", "Knight_Cape"])
		model.tint = Color(0.72, 0.68, 0.64)
		model.idle_animation = "Sit_Floor_Idle"
		model.transform = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 0.75), Vector3(-0.2, 0, 0))
		arlan.add_child(model)
		# The kit's sitting idle isn't marked to loop.
		var clips: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
		if clips and clips.has_animation("Sit_Floor_Idle"):
			clips.get_animation("Sit_Floor_Idle").loop_mode = Animation.LOOP_LINEAR
		var arlan_body := StaticBody3D.new()
		arlan.add_child(arlan_body)
		_box(arlan_body, Vector3(1.0, 1.0, 0.9), Vector3(0, 0.5, 0))

	if Campaign.flags.has("oddo_freed"):
		var oddo := _station(&"oddo", "Talk to Oddo", Vector3(-6.8, 0, 1.6))
		var odd: Node3D = MODEL.new()
		odd.model = load("res://assets/costumes/oddo/Barbarian.tscn")
		odd.gear = PackedStringArray(["2H_Axe"])
		odd.hidden_parts = PackedStringArray(["Barbarian_Hat"])
		odd.tint = Color(0.7, 0.68, 0.62)
		odd.transform = Transform3D(Basis(Vector3.UP, PI * 0.6).scaled(Vector3.ONE * 0.75), Vector3.ZERO)
		oddo.add_child(odd)
		var oddo_body := StaticBody3D.new()
		oddo.add_child(oddo_body)
		_box(oddo_body, Vector3(0.9, 1.8, 0.9), Vector3(0, 0.9, 0))

	if Campaign.flags.has("ravel_file"):
		var ravel := _station(&"ravel", "Talk to Ravel", Vector3(-4.6, 0, 6.2))
		var doc: Node3D = MODEL.new()
		doc.model = load("res://assets/costumes/ravel/Mage.tscn")
		doc.gear = PackedStringArray(["1H_Wand"])
		doc.hidden_parts = PackedStringArray(["Mage_Hat"])
		doc.tint = Color(0.68, 0.66, 0.6)
		doc.transform = Transform3D(Basis(Vector3.UP, PI * 0.8).scaled(Vector3.ONE * 0.75), Vector3.ZERO)
		ravel.add_child(doc)
		var ravel_body := StaticBody3D.new()
		ravel.add_child(ravel_body)
		_box(ravel_body, Vector3(0.9, 1.8, 0.9), Vector3(0, 0.9, 0))

	# "Sit and remember" at the east fire, once a memory's evidence is pinned up (frame 10).
	var fire := _station(&"remember", "Sit and remember", Vector3(5.6, 0, 3.4))
	_prop(fire, "res://assets/dungeon/stool.gltf.glb", Transform3D(Basis(Vector3.UP, 0.4), Vector3.ZERO))
	_update_fire()
	Story.changed.connect(_update_fire)

	for id: StringName in stations:
		stations[id].used.connect(_on_station_used.bind(id))


func _update_fire() -> void:
	stations[&"remember"].visible = not Story.flashbacks_ready().is_empty()


func _on_station_used(_station: Node3D, id: StringName) -> void:
	if UiScreen.any_open():
		return
	match id:
		&"map":
			open_map()
		&"crew":
			var dossier: UiScreen = load(UI + "crew_dossier.gd").new()
			add_child(dossier)
			dossier.open("brenner")
		&"smith":
			if Story.business_with("smith") != "":
				talk(&"smith")
			else:
				var smith: UiScreen = load(UI + "smith_screen.gd").new()
				add_child(smith)
				smith.open()
		&"pell", &"nell", &"remember", &"arlan", &"oddo", &"ravel":
			talk(id)
		&"stores":
			open_stores()
		&"sell":
			var seller: UiScreen = load(UI + "sell_screen.gd").new()
			add_child(seller)
			seller.open(Campaign.has_service(&"fence"))


func open_stores() -> UiScreen:
	var screen: UiScreen = load(UI + "stores_screen.gd").new()
	add_child(screen)
	screen.open(false)
	return screen


# --- The factions' envoys (docs/design.md "Factions") ------------------------------------------

## Master Coss waits by the low wall past the map table for his answer, well away from the
## bedding; Wick stands along the same wall with his barrow, and stays there once Mother Grist
## has her deal. Built every visit and shown only while each man is here.
func _build_envoys() -> void:
	var coss := _station(&"coss", "Talk to Master Coss", Vector3(-1.6, 0, 7.4))
	_person(coss, "res://assets/characters/Mage.glb", [], Color(0.42, 0.5, 0.45), Vector3.ZERO, 2.95)
	_envoy_light(coss, Color(1, 0.8, 0.55))
	var wick := _station(&"wick", "Talk to Wick", Vector3(3.4, 0, 6.9))
	_person(wick, "res://assets/characters/Rogue.glb", [], Color(0.5, 0.45, 0.4), Vector3.ZERO, PI * 0.9)
	_prop(wick, "res://assets/dungeon/box_small.gltf.glb", Transform3D(Basis(Vector3.UP, 0.3), Vector3(1.0, 0, 0.3)))
	_prop(wick, "res://assets/dungeon/candle_triple.gltf.glb", Transform3D(Basis.IDENTITY, Vector3(1.05, 0.62, 0.25)))
	_prop(wick, "res://assets/dungeon/bottle_A_brown.gltf.glb", Transform3D(Basis.IDENTITY, Vector3(0.8, 0.62, 0.45)))
	_prop(wick, "res://assets/dungeon/barrel_small.gltf.glb", Transform3D(Basis.IDENTITY, Vector3(1.8, 0, 0.1)))
	var barrow := StaticBody3D.new()
	wick.add_child(barrow)
	_box(barrow, Vector3(1.6, 0.8, 0.9), Vector3(1.35, 0.4, 0.2))
	_envoy_light(wick, Color(1, 0.72, 0.4))
	for id: StringName in [&"coss", &"wick"]:
		stations[id].used.connect(_on_envoy_used.bind(id))
	_update_envoys()
	Campaign.changed.connect(_update_envoys)


func _envoy_light(station: Node3D, colour: Color) -> void:
	var light := OmniLight3D.new()
	light.light_color = colour
	light.light_energy = 0.9
	light.omni_range = 3.5
	light.position = Vector3(0.6, 1.7, 0.6)
	station.add_child(light)


## Shows each envoy only while he's here (Wick for good once he has his deal), with his
## collision off while he's away.
func _update_envoys() -> void:
	for id: StringName in [&"coss", &"wick"]:
		var here := Campaign.envoy_here(id) or (id == &"wick" and Campaign.has_deal(&"tallow"))
		var station: Node3D = stations[id]
		station.visible = here
		for shape: CollisionShape3D in station.find_children("*", "CollisionShape3D", true, false):
			shape.set_deferred("disabled", not here)
	stations[&"wick"].prompt = "Buy from Wick" if Campaign.has_deal(&"tallow") and not Campaign.envoy_here(&"wick") else "Talk to Wick"


func _on_envoy_used(_station: Node3D, id: StringName) -> void:
	if UiScreen.any_open():
		return
	if id == &"wick" and Campaign.has_deal(&"tallow") and not Campaign.envoy_here(&"wick"):
		open_barrow()
	else:
		talk(id)


## Wick's barrow: the Tallow Men's pots and flasks.
func open_barrow() -> UiScreen:
	var screen: UiScreen = load(UI + "tallow_barrow.gd").new()
	add_child(screen)
	screen.open()
	return screen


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
