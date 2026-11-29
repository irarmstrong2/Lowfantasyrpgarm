extends Node3D
## The opening's stage (SceneData.OPENING): built from the game's own places, with no enemies
## and no navmesh.
## - The Quays' hand-built map at night (stage 1's rooms, every square built, the city and the
##   sea past its edge), lit as a Quays raid (QuaysLighting, DistrictSky).
## - Away to the east: the hall at the foot of the keep stair (the keep stair memory's room and
##   stair) and Brenner's cell (the prologue's).
## Marks are world positions: "cam_*" are [eye, look, fov]; the rest are points. Stand-ins for
## things the kit has no model for (the Varn ships, the gate, the postern) are plain dark shapes
## in spawn(), for Codex to dress.

const QUAYS_SEED := 1
## Where the keep and the cell are built (well clear of the Quays and its backdrop).
const AWAY := Vector3(400, 0, 0)
const NIGHT_ENVIRONMENT := preload("res://scenes/night_environment.tscn")
const QUAYS_LIGHTING := preload("res://scripts/fx/quays_lighting.gd")
const DISTRICT_SKY := preload("res://scripts/raid/district_sky.gd")
const STREET_LIFE := preload("res://scripts/raid/street_life.gd")
const KEEP_TEMPLATES := preload("res://scripts/flashback/keep_stair_templates.gd")
const CELL_TEMPLATES := preload("res://scripts/prologue/prologue_templates.gd")
const BRAZIER := "res://scenes/brazier.tscn"
## Codex's files: the shots' looks and the finished props (docs/cinematics-handover.md).
const SCENE_LOOKS := preload("res://scripts/fx/scene_looks.gd")
const SCENE_PROPS := preload("res://scripts/fx/scene_props.gd")
const OPENING_PROPS := preload("res://scripts/fx/opening_scene_props.gd")
const OPENING_LOOKS := preload("res://scripts/fx/opening_scene_looks.gd")
const OPENING_POSTERN := preload("res://scripts/fx/opening_postern_set.gd")
const OPENING_HEADLAND := preload("res://scripts/fx/opening_headland_set.gd")
const DARK_WOOD := Color(0.16, 0.12, 0.09)
const HULL := Color(0.05, 0.045, 0.045)

const MARKS := {
	# 2. The headland from the water.
	&"cam_harbour_a": [Vector3(38, 11, 160), Vector3(44, 8, -5), 40.0],
	&"cam_harbour_b": [Vector3(41, 8.5, 138), Vector3(44, 8.5, -5), 37.0],
	# 3. Low over the water; the ships slide north toward the quays.
	&"cam_water_a": [Vector3(60, 1.3, 138), Vector3(38, 0.6, 108), 50.0],
	&"cam_water_b": [Vector3(53, 1.2, 130), Vector3(36, 0.6, 100), 50.0],
	&"ship_1_a": Vector3(30, 0, 118), &"ship_1_b": Vector3(31, 0, 109),
	&"ship_2_a": Vector3(42, 0, 124), &"ship_2_b": Vector3(42.5, 0, 115),
	&"ship_3_a": Vector3(22, 0, 128), &"ship_3_b": Vector3(23, 0, 119),
	# 4. The Harbour Steps: a door in the waterside house, and the quay along the water.
	&"cam_postern_a": [Vector3(207.0, 2.25, 194.2), Vector3(200.5, 1.2, 200.7), 46.0],
	&"cam_postern_b": [Vector3(206.5, 2.1, 195.0), Vector3(201.3, 1.2, 201.4), 44.0],
	&"postern_hinge": Vector3(200, 0, 200),
	&"postern_in": Vector3(200.6, 0, 200.6),
	&"postern_away": Vector3(204.0, 0, 203.0),
	# 5. The warehouse's north-west corner, seen over the roofs.
	&"cam_roof_a": [Vector3(25, 8.5, 54), Vector3(13.5, 3.4, 37.5), 42.0],
	&"cam_roof_b": [Vector3(23.5, 8.0, 52.5), Vector3(13.5, 3.5, 37.5), 40.0],
	&"roof_fire": Vector3(13.5, 3.0, 37.5),
	# 6. The gate between the crane wharf and the long quay; the Varn come through from the wharf.
	&"cam_gate_a": [Vector3(50.5, 1.6, 68.0), Vector3(36, 2.0, 65), 50.0],
	&"cam_gate_b": [Vector3(49.5, 1.5, 67.6), Vector3(36, 2.2, 65), 46.0],
	&"gate_hinge_n": Vector3(36, 0, 61), &"gate_hinge_s": Vector3(36, 0, 69),
	&"varn_1_a": Vector3(31, 0, 63), &"varn_1_b": Vector3(44, 0, 63.6),
	&"varn_2_a": Vector3(30.5, 0, 65), &"varn_2_b": Vector3(45, 0, 66),
	&"varn_3_a": Vector3(31.5, 0, 67), &"varn_3_b": Vector3(43.5, 0, 68),
	&"varn_4_a": Vector3(29.5, 0, 63.8), &"varn_4_b": Vector3(42, 0, 64.5),
	&"varn_5_a": Vector3(29, 0, 66.5), &"varn_5_b": Vector3(41.5, 0, 67),
	&"varn_6_a": Vector3(30, 0, 68), &"varn_6_b": Vector3(40.5, 0, 68.6),
	# 7. The keep stair (AWAY + the memory's room): climbing toward the guard at the top.
	&"cam_stair_a": [Vector3(400.7, 1.6, 3.5), Vector3(400, 3.2, -10), 50.0],
	&"cam_stair_b": [Vector3(400.3, 2.6, -4.6), Vector3(400, 3.9, -10.6), 46.0],
	&"stair_top": Vector3(400, 3.0, -10.4), &"stair_foot": Vector3(400, 0, 0),
	# 9-10. The customs yard by the customs house: Jessen at its door, the crowd, the gibbets.
	&"cam_square_a": [Vector3(78.5, 3.6, 7.5), Vector3(70.2, 1.0, -4.4), 40.0],
	&"cam_square_b": [Vector3(77.0, 3.2, 6.2), Vector3(70.2, 1.1, -4.4), 34.0],
	&"jessen": Vector3(70.2, 0, -4.4), &"crowd_middle": Vector3(72.5, 0, 2.0),
	&"crowd_1": Vector3(69.5, 0, 1.2), &"crowd_2": Vector3(71.6, 0, 1.6), &"crowd_3": Vector3(73.4, 0, 0.9),
	&"crowd_4": Vector3(70.6, 0, 3.0), &"crowd_5": Vector3(72.8, 0, 3.3), &"crowd_6": Vector3(74.8, 0, 2.6),
	&"gibbet_1": Vector3(70.0, 0, -6.8), &"gibbet_2": Vector3(73.6, 0, -6.8), &"gibbet_3": Vector3(77.0, 0, -6.8),
	&"notice": Vector3(71.6, 0, -7.9),
	&"cam_gibbets_a": [Vector3(68.4, 1.7, -2.2), Vector3(70.0, 2.6, -6.8), 44.0],
	&"cam_gibbets_b": [Vector3(78.0, 1.7, -2.2), Vector3(78.0, 2.6, -6.8), 44.0],
	&"clerk": Vector3(74.8, 0, -5.0), &"clerk_looks": Vector3(74.8, 0, 0),
	# 11. The cell (AWAY + 48 m): Brenner against the west wall.
	&"cam_cell_a": [Vector3(446.4, 1.25, 4.6), Vector3(443.2, 0.75, 1.9), 48.0],
	&"cam_cell_b": [Vector3(445.6, 1.1, 3.9), Vector3(443.0, 0.8, 1.9), 44.0],
	&"brenner": Vector3(442.9, 0, 2.0), &"cell_door": Vector3(448.5, 0, -2.5),
}

## Read by QuaysLighting and the district atmosphere, as a raid's are.
var district := &"quays"
var layout := {}
var nav_ready := true
var player: Node3D = null
var sections: Array = []
var away_sections: Array = []

var _night := {}
var _rng := RandomNumberGenerator.new()


## Builds everything. False if a place couldn't be built (the opening then falls back to cards).
func build() -> bool:
	_rng.seed = 14
	var night := NIGHT_ENVIRONMENT.instantiate()
	night.name = "NightEnvironment"
	add_child(night)
	var lighting := QUAYS_LIGHTING.new()
	lighting.name = "QuaysLighting"
	add_child(lighting)

	layout = RaidGenerator.generate(QUAYS_SEED, district, {"map_stage": 1})
	if layout.is_empty() or layout.get("cells", []).is_empty():
		return false
	# Quiet streets everywhere: nobody posted, no stores, no hatch.
	for cell: Dictionary in layout.cells:
		cell.kind = "street"
		cell.enemies = []
		cell.erase("wave")
		cell.erase("encounter")
	sections = RaidGenerator.build(layout, self).sections
	DISTRICT_SKY.apply(night, district)
	OPENING_POSTERN.build(self)
	OPENING_HEADLAND.build(self)

	var away := Node3D.new()
	away.name = "KeepAndCell"
	away.position = AWAY
	add_child(away)
	var templates := {&"foot": KEEP_TEMPLATES.TEMPLATES[&"foot"], &"cell": CELL_TEMPLATES.TEMPLATES[&"cell"]}
	var cells := []
	for pair: Array in [[Vector2i(0, 0), &"foot"], [Vector2i(2, 0), &"cell"]]:
		var links: Array[Vector2i] = []
		cells.append({"pos": pair[0], "kind": "street", "template": pair[1], "links": links, "enemies": []})
	away_sections = RaidGenerator.build({"seed": 3, "district": &"", "cells": cells}, away, templates).sections
	_build_stair(away)
	return not sections.is_empty() and away_sections.size() == 2


func mark(id: StringName) -> Variant:
	if not MARKS.has(id):
		push_warning("Opening stage has no mark %s" % id)
	return MARKS.get(id)


## "night" as built; "day" a flat grey morning for the square (Codex sets the real look).
func light(preset: String) -> void:
	var world := get_node_or_null("NightEnvironment/WorldEnvironment") as WorldEnvironment
	var moon := get_node_or_null("NightEnvironment/Moon") as DirectionalLight3D
	if world == null or world.environment == null or moon == null:
		return
	if preset == "day":
		if _night.is_empty():
			_night = {"environment": world.environment, "color": moon.light_color, "energy": moon.light_energy}
		var day: Environment = world.environment.duplicate()
		day.background_mode = Environment.BG_COLOR
		day.background_color = Color(0.46, 0.47, 0.5)
		day.ambient_light_color = Color(0.62, 0.63, 0.66)
		day.ambient_light_energy = 1.1
		day.fog_light_color = Color(0.42, 0.43, 0.46)
		world.environment = day
		moon.light_color = Color(0.86, 0.87, 0.9)
		moon.light_energy = 1.0
	elif not _night.is_empty():
		world.environment = _night.environment
		moon.light_color = _night.color
		moon.light_energy = _night.energy


## A shot's "look" (Codex's presets in scripts/fx/scene_looks.gd).
func look(preset: String, camera: Camera3D) -> void:
	if not OPENING_LOOKS.apply(preset, camera, self):
		SCENE_LOOKS.apply(preset, camera, self)


## The opening's own things (people come from ScenePlayer.ACTORS).
func spawn(kind: String) -> Node3D:
	# Codex's finished props come first (scripts/fx/scene_props.gd); the rest are stand-ins.
	var prop := OPENING_PROPS.make(kind)
	if prop == null:
		prop = SCENE_PROPS.make(kind)
	if prop:
		return prop
	var thing := Node3D.new()
	match kind:
		"brazier":
			return load(BRAZIER).instantiate()
		"ship":
			# A stand-in hull and mast: long, low and unlit.
			_box(thing, Vector3(2.6, 1.0, 9.0), Vector3(0, 0.15, 0), HULL)
			_box(thing, Vector3(2.0, 0.5, 2.4), Vector3(0, 0.85, 3.2), HULL)
			_box(thing, Vector3(0.22, 7.0, 0.22), Vector3(0, 3.8, -0.5), HULL)
			_box(thing, Vector3(4.2, 0.14, 0.14), Vector3(0, 5.8, -0.5), HULL)
		"postern":
			# A small door, hinged at the node and opening along +z.
			_box(thing, Vector3(0.12, 2.2, 1.2), Vector3(0.06, 1.1, 0.6), DARK_WOOD)
		"gate_leaf":
			# One leaf of the Harbour Gate, hinged at the node.
			_box(thing, Vector3(0.4, 5.0, 4.0), Vector3(0, 2.5, 2.0), DARK_WOOD)
			for y: float in [1.0, 4.0]:
				_box(thing, Vector3(0.46, 0.25, 4.0), Vector3(0, y, 2.0), Color(0.12, 0.12, 0.12))
		"gibbet":
			STREET_LIFE._gibbet([thing, Vector3.ZERO], 1, _rng)
		"notice":
			STREET_LIFE._edict_board([thing, Vector3.ZERO], _rng)
		_:
			push_warning("Opening stage can't make %s" % kind)
			thing.free()
			return null
	return thing


static func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	box.material = material
	mesh.mesh = box
	mesh.position = at
	parent.add_child(mesh)


## The keep stair, as the memory has it (scripts/flashback/keep_stair.gd): the wide stair up to
## the dais, banners, carved pillars and torchlight on the stone. Scenery only.
func _build_stair(away: Node3D) -> void:
	var at: Vector3 = away_sections[0].position
	var kit := RaidKit.new()
	var geometry := Node3D.new()
	geometry.name = "Stair"
	away.add_child(geometry)
	kit.add("dungeon/stairs_wide", Transform3D(Basis.IDENTITY, at + Vector3(0, 0, -9.0)))
	for x: float in [-7.5, 7.5]:
		kit.add("dungeon/banner_patternA_red", Transform3D(Basis.IDENTITY, at + Vector3(x, 0, -11.6)))
	for x: float in [-4.5, 4.5]:
		kit.add("dungeon/pillar_decorated", Transform3D(Basis.IDENTITY, at + Vector3(x, 0, -5.4)))
	kit.finish(geometry)
	for x: float in [-2.6, 2.6]:
		var light := OmniLight3D.new()
		light.light_color = Color(1, 0.62, 0.3)
		light.light_energy = 1.6
		light.omni_range = 7.0
		light.position = at + Vector3(x, 3.4, -8.2)
		away.add_child(light)
