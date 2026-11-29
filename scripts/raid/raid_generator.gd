class_name RaidGenerator
extends RefCounted
## Builds a raid in two steps:
## 1. generate(seed, district, raid_options): a pure-data layout. Same seed and district, same layout.
##    A main path of sections climbs "uphill" (north, away from the camera) from the start to
##    the officer's yard, with the objective about 60% of the way, plus 1-2 side sections.
##    raid_options (all optional; Campaign.raid_options() gives the difficulty's): extra_per_ambush,
##    more enemies from the district's pool in every fight. The map itself stays the same.
##    objective: the objective section's template, "depot" (fire the stores) unless a quest's
##    job says otherwise ("pens": break three locks, then hold against the cell's "wave";
##    "cold_cellar" the same with one lock).
## 2. build(layout, raid): geometry, colliders, gates and markers under the raid node.
##    Pass other templates to build a hand-made layout (the prologue does).

## Officers who fight with a squad they give orders to: Strand (the Quays' last raid) and
## Marshal Haldt (the Keep's last raid).
const SQUADS := {"strand": [&"officer", &"footman", &"crossbowman"],
	"haldt": [&"officer", &"shock_trooper", &"footman", &"crossbowman"]}
const CELL := 24.0
const TILE := 3.0
const TILES := 8
const NORTH := Vector2i(0, -1)
const EAST := Vector2i(1, 0)
const SOUTH := Vector2i(0, 1)
const WEST := Vector2i(-1, 0)
const DIRECTIONS := [NORTH, EAST, SOUTH, WEST]

# Loaded on use (not preloaded) so layouts can be generated without the game's autoloads.
const SECTION_SCRIPT := "res://scripts/raid/raid_section.gd"
const GATE_SCRIPT := "res://scripts/raid/raid_gate.gd"
const DEPOT_SCENE := "res://scenes/raid/supply_depot.tscn"
const EXIT_SCENE := "res://scenes/raid/raid_exit.tscn"
const BRAZIER_SCENE := "res://scenes/brazier.tscn"
const QUIET_SCENE := "res://scenes/raid/quiet_corner.tscn"
const CACHE_SCENE := "res://scenes/raid/cache_chest.tscn"
const PEN_SCRIPT := "res://scripts/raid/pen.gd"
## Torches, street lamps and floor clutter; its own random numbers, no colliders.
const DECOR_SCRIPT := "res://scripts/raid/raid_decor.gd"
## Hand-built districts (the Quays first): fixed rooms, a route per stage.
const DISTRICT_MAPS := preload("res://scripts/raid/district_maps.gd")
## Water under a hand-built room's '~' tiles: you see it and can't walk into it.
const WATER_DEPTH := 0.35
const WATER_COLOUR := Color(0.2, 0.32, 0.34)
## A faint sheen, so the harbour reads as water at night rather than a hole.
const WATER_SHEEN := Color(0.035, 0.07, 0.08)
## The cellar hatch's front edge, this far in from the yard's back edge (further when the template
## has a building block on that edge's middle tiles).
const EXIT_INSET := 1.6
const EXIT_INSET_WALLED := 4.6
## A "backdrop" map's ring of rooftops, in squares past the built ones, and how far its open water runs (m).
const BACKDROP_RING := 2
const HORIZON := 600.0
## The pens' wave: how many come in from the yard side while the prisoners run.
const PENS_WAVE := 4

## Template char -> [kit piece, collision box size (zero = no collision), random yaw?]
const PROPS := {
	"#": ["town/wall-block", Vector3(3, 3, 3), false],
	"h": ["town/wall-block-half", Vector3(3, 1.5, 3), false],
	"c": ["dungeon/box_large", Vector3(1.1, 1.1, 1.1), true],
	"C": ["dungeon/crates_stacked", Vector3(1.6, 1.6, 1.7), true],
	"b": ["dungeon/barrel_large", Vector3(1.3, 1.5, 1.3), true],
	"k": ["dungeon/keg", Vector3(1.4, 1.5, 1.5), true],
	"p": ["dungeon/pillar", Vector3(1.1, 3.0, 1.1), false],
	"t": ["dungeon/table_long", Vector3(1.5, 0.8, 3.0), false],
	"m": ["town/stall-red", Vector3(2.6, 2.0, 2.6), false],
	"w": ["town/cart", Vector3(2.7, 1.6, 4.0), false],
	# Rubble is cover now: big enough to see is big enough to stop you (and a bolt).
	"r": ["dungeon/rubble_half", Vector3(2.4, 1.2, 2.4), true],
	# The Quays (placeholders for Codex): a crane's foot, a net-drying frame, a bollard.
	"K": ["town/poles", Vector3(1.6, 3.0, 1.6), false],
	"Y": ["town/poles-horizontal", Vector3(2.8, 1.6, 0.6), false],
	"U": ["town/stall-stool", Vector3(0.6, 0.8, 0.6), false],
	# Low Town: workshops, slaughter-yards, the Steps and the chapels.
	"T": ["dungeon/table_medium", Vector3(1.5, 0.8, 1.5), false],
	"B": ["dungeon/barrier", Vector3(3.0, 0.9, 0.4), false],
	"S": ["dungeon/wall_shelves", Vector3(3.0, 3.0, 1.2), false],
	"g": ["town/stall-green", Vector3(2.6, 2.0, 2.6), false],
	"u": ["dungeon/trunk_large_A", Vector3(1.1, 0.8, 1.0), true],
	"X": ["dungeon/box_stacked", Vector3(2.4, 2.4, 2.4), true],
	"n": ["dungeon/barrel_small_stack", Vector3(1.4, 1.3, 0.8), true],
	"j": ["dungeon/table_long_broken", Vector3(1.6, 0.9, 3.0), false],
	"q": ["dungeon/keg_decorated", Vector3(2.6, 1.6, 1.5), false],
	"a": ["dungeon/pillar_decorated", Vector3(1.2, 3.0, 1.2), false],
	"e": ["town/stall-bench", Vector3(0.8, 0.7, 2.8), false],
	"H": ["town/wall-wood-block", Vector3(3, 3, 3), false],
	"W": ["town/cart-high", Vector3(2.7, 2.6, 4.2), false],
	# No box: a ramp you can walk up (_stair_ramp).
	"Z": ["town/stairs-stone", Vector3.ZERO, false],
	# The Terraces and the Citadel: shops, the Bourse, the gardens, the wall, the vaults, the Keep.
	# "A", a gold coffer, is no prop: it opens (_build_cell, scripts/raid/strongbox.gd).
	"D": ["dungeon/table_long_tablecloth", Vector3(1.5, 0.8, 3.0), false],
	"E": ["dungeon/table_medium_tablecloth_decorated_B", Vector3(1.5, 0.8, 1.5), false],
	"F": ["town/fountain-round", Vector3(5.4, 0.9, 5.4), false],
	"L": ["town/tree-high-round", Vector3(0.8, 3.0, 0.8), false],
	"I": ["town/pillar-stone", Vector3(0.6, 3.0, 0.6), false],
	"N": ["dungeon/bed_frame", Vector3(1.1, 0.8, 2.25), false],
	"Q": ["dungeon/coin_stack_large", Vector3(1.1, 0.85, 1.25), true],
	"i": ["town/stall", Vector3(1.95, 1.2, 3.0), false],
	"z": ["dungeon/trunk_large_B", Vector3(1.1, 0.8, 0.95), true],
	"J": ["dungeon/barrier_column", Vector3(3.0, 1.05, 0.5), false],
	"y": ["dungeon/chair", Vector3(0.55, 0.9, 0.55), true],
}


static func generate(seed: int, district: StringName, raid_options := {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var data := DistrictData.get_district(district).duplicate(true)
	if raid_options.has("sections"):
		data.sections = raid_options.sections
	if raid_options.has("pool"):
		data.pool = raid_options.pool
	data.pool = without_tallow(data.pool, raid_options.get("tallow_friends", false))
	var objective := StringName(raid_options.get("objective", "depot"))
	if DISTRICT_MAPS.has_map(district):
		return _from_map(seed, district, data, objective, raid_options, rng)
	for attempt in 50:
		var length := rng.randi_range(5, 7)
		var path: Array[Vector2i] = [Vector2i.ZERO]
		var taken := {Vector2i.ZERO: true}
		while path.size() < length:
			var options: Array[Vector2i] = []
			for dir: Vector2i in [NORTH, NORTH, EAST, WEST]:
				if not taken.has(path[-1] + dir):
					options.append(path[-1] + dir)
			if options.is_empty():
				break
			var next := options[rng.randi() % options.size()]
			path.append(next)
			taken[next] = true
		if path.size() < length:
			continue

		var cells: Array[Dictionary] = []
		var objective_at := clampi(roundi((length - 1) * 0.6), 1, length - 2)
		for i in length:
			var kind := "combat"
			var template: StringName = data.sections[rng.randi() % data.sections.size()]
			if i == 0:
				kind = "start"
				template = &"start"
			elif i == length - 1:
				kind = "officer"
				template = StringName(data.get("yard", &"yard"))
				if raid_options.get("encounter", "") == "strand":
					template = &"quays_customs_yard"
			elif i == objective_at:
				kind = "objective"
				template = objective
			var links: Array[Vector2i] = []
			if i > 0:
				links.append(path[i - 1] - path[i])
			if i < length - 1:
				links.append(path[i + 1] - path[i])
			cells.append({"pos": path[i], "kind": kind, "template": template, "links": links,
				"enemies": _encounter(kind, data, rng)})
			if kind == "officer" and raid_options.has("encounter"):
				cells[-1].encounter = raid_options.encounter
				cells[-1].enemies = SQUADS.get(raid_options.encounter, [&"footman", &"crossbowman", &"footman"]).duplicate() as Array[StringName]

		# Side sections branch off the middle of the path: a quiet room, then a cache.
		var middle := range(1, length - 1)
		_shuffle(middle, rng)
		for side_kind in ["quiet", "cache"].slice(0, rng.randi_range(1, 2)):
			for i: int in middle:
				var dirs := DIRECTIONS.duplicate()
				_shuffle(dirs, rng)
				var placed := false
				for dir: Vector2i in dirs:
					var pos: Vector2i = path[i] + dir
					if taken.has(pos):
						continue
					taken[pos] = true
					cells[i].links.append(dir)
					cells.append({"pos": pos, "kind": side_kind, "template": StringName(side_kind),
						"links": [-dir] as Array[Vector2i], "enemies": []})
					placed = true
					break
				if placed:
					middle.erase(i)
					break
		return _finish(cells, objective_at, objective, data, raid_options, rng, seed, district)
	push_error("Could not lay out a raid for seed %d" % seed)
	return {}


## A hand-built district's rooms for the operation's stage (DistrictMaps), with this raid's enemies.
static func _from_map(seed: int, district: StringName, data: Dictionary, objective: StringName, raid_options: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var stage := int(raid_options.get("map_stage", 1))
	# A quest job with its own route on the map (the Saltmarket pens) takes it instead of the stage's.
	var job: StringName = objective if DISTRICT_MAPS.has_job(district, objective) else &""
	var cells: Array[Dictionary] = DISTRICT_MAPS.cells(district, stage, job)
	for cell: Dictionary in cells:
		if cell.kind in ["start", "combat", "objective", "officer"]:
			cell.enemies = _encounter(cell.kind, data, rng)
		if cell.kind == "officer" and raid_options.has("encounter"):
			cell.encounter = raid_options.encounter
			cell.enemies = SQUADS.get(raid_options.encounter, [&"footman", &"crossbowman", &"footman"]).duplicate() as Array[StringName]
	var layout := _finish(cells, DISTRICT_MAPS.objective_index(district, stage, job), objective, data, raid_options, rng, seed, district)
	# Opt-in map flags (DistrictMaps): every square built, and the city past the edge.
	for flag: String in ["whole", "backdrop"]:
		if DISTRICT_MAPS.flag(district, flag):
			layout[flag] = true
	return layout


## What every layout gets once its rooms are laid: going quiet, the Tallow lads, the hunter, extra
## men, the lieutenant and the prisoners' wave.
static func _finish(cells: Array[Dictionary], objective_at: int, objective: StringName, data: Dictionary, raid_options: Dictionary, rng: RandomNumberGenerator, seed: int, district: StringName) -> Dictionary:
	# Going quiet: one fewer in every ambush of two or more (never the officer's yard or a squad).
	if raid_options.get("quiet", false):
		for cell: Dictionary in cells:
			if cell.enemies.size() > 1 and cell.kind != "officer" and not SQUADS.has(cell.get("encounter", "")):
				cell.enemies.pop_back()
	# The Tallow Men's grudge: Mother Grist's Tallow lads join one fight (never the yard or a squad).
	var toughs := int(raid_options.get("tallow_toughs", 0))
	var fights := cells.filter(func(cell: Dictionary) -> bool:
		return not cell.enemies.is_empty() and cell.kind != "officer" and not SQUADS.has(cell.get("encounter", "")))
	if toughs > 0 and not fights.is_empty():
		var fight: Dictionary = fights[rng.randi_range(0, fights.size() - 1)]
		for i in toughs:
			fight.enemies.append(&"tallow_lad")
	# The Commission's hunter (Campaign.HUNTER) joins one fight, likewise.
	if raid_options.get("hunter", false) and not fights.is_empty():
		fights[rng.randi_range(0, fights.size() - 1)].enemies.append(&"hunter")
	# Drawn after everything else, so the extra enemies leave the map as it was.
	for extra in int(raid_options.get("extra_per_ambush", 0)):
		for cell: Dictionary in cells:
			# Veteran's approach is busier; the first commander still has two readable guards.
			if not cell.enemies.is_empty() and not SQUADS.has(cell.get("encounter", "")):
				cell.enemies.append(_weighted(data.pool, rng))
	# A target job: the named lieutenant (an elite) stands with the objective's men.
	if objective == &"target":
		cells[objective_at].enemies[0] = &"lieutenant"
	if frees_prisoners(objective):
		var wave: Array[StringName] = []
		for i in PENS_WAVE + int(raid_options.get("extra_per_ambush", 0)):
			wave.append(_weighted(data.pool, rng))
		cells[objective_at].wave = wave
	return {"seed": seed, "district": district, "cells": cells}


## `pool` without its Tallow lads when `friends` (the Tallow deal stands: Mother Grist doesn't
## send her lads against a crew that pays her). The pool itself is left alone.
static func without_tallow(pool: Dictionary, friends: bool) -> Dictionary:
	if not friends or not pool.has(&"tallow_lad") or pool.size() < 2:
		return pool
	var kept := pool.duplicate()
	kept.erase(&"tallow_lad")
	return kept


## True when the objective's template has cages ('P'): a job that frees prisoners and holds off
## a wave while they go (the pens, the cold cellar).
static func frees_prisoners(objective: StringName) -> bool:
	var rows: Array = SectionTemplates.TEMPLATES.get(objective, {}).get("rows", [])
	return rows.any(func(row: String) -> bool: return "P" in row)


static func _encounter(kind: String, data: Dictionary, rng: RandomNumberGenerator) -> Array[StringName]:
	var enemies: Array[StringName] = []
	match kind:
		"combat":
			for i in rng.randi_range(2, 4):
				enemies.append(_weighted(data.pool, rng))
		"objective":
			for i in 3:
				enemies.append(_weighted(data.pool, rng))
		"officer":
			# One guard: the officer is the fight.
			enemies.assign([&"officer", &"footman"])
	return enemies


static func _weighted(pool: Dictionary, rng: RandomNumberGenerator) -> StringName:
	var total := 0
	for id in pool:
		total += pool[id]
	var roll := rng.randi_range(1, total)
	for id: StringName in pool:
		roll -= pool[id]
		if roll <= 0:
			return id
	return pool.keys()[0]


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = items[i]
		items[i] = items[j]
		items[j] = swap


## Builds the layout under `raid`. Returns {sections, depots, pens, exit, start, quiet, caches}.
## `templates` defaults to SectionTemplates.TEMPLATES.
static func build(layout: Dictionary, raid: Node3D, templates := {}) -> Dictionary:
	if templates.is_empty():
		templates = SectionTemplates.TEMPLATES
	var kit := RaidKit.new()
	var geometry := Node3D.new()
	geometry.name = "Geometry"
	raid.add_child(geometry)
	var by_pos := {}
	for cell: Dictionary in layout.cells:
		by_pos[cell.pos] = cell

	var result := {"sections": [], "depots": [], "pens": [], "exit": null, "start": Vector3.ZERO, "quiet": [], "caches": [], "coffers": []}
	var sections_by_pos := {}
	for cell: Dictionary in layout.cells:
		var section: Node3D = load(SECTION_SCRIPT).new()
		section.name = "Section_%s_%d_%d" % [cell.kind, cell.pos.x, cell.pos.y]
		section.position = cell_center(cell.pos)
		section.kind = cell.kind
		section.enemy_ids.assign(cell.enemies)
		section.links.assign(cell.links)
		section.wave.assign(cell.get("wave", []))
		section.encounter = cell.get("encounter", "")
		section.hand_built = templates[cell.template].get("map", false)
		section.open = templates[cell.template].get("open", false)
		raid.add_child(section)
		if section.open:
			section.add_to_group(&"open_section")
		sections_by_pos[cell.pos] = section
		result.sections.append(section)
		_build_cell(cell, templates[cell.template], section, kit, result, layout.seed)

	# Edges: each shared or outer cell edge once.
	var district := StringName(layout.get("district", ""))
	var whole: bool = layout.get("whole", false)
	var done := {}
	for cell: Dictionary in layout.cells:
		for dir: Vector2i in DIRECTIONS:
			var other: Vector2i = cell.pos + dir
			var key := _edge_key(cell.pos, other)
			if done.has(key):
				continue
			done[key] = true
			var linked: bool = dir in cell.links
			var outer := not by_pos.has(other)
			var tall := outer and (dir == NORTH or dir == WEST)
			var gate: Node3D
			if cell.get("map", false):
				var next: Dictionary = by_pos.get(other, {})
				var mine: Dictionary = templates[cell.template]
				var theirs: Dictionary = templates[next.template] if not next.is_empty() else {}
				var place: bool = DISTRICT_MAPS.same_place(district, cell.pos, other)
				var both_open: bool = mine.get("open", false) and theirs.get("open", false)
				# A whole district: built squares also meet off the route, wherever both sides are walkable
				# (an open street runs on; a building or walled yard opens only at its real doors).
				var meets: bool = linked or (whole and not next.is_empty())
				# No gate inside a place, along an open street, or between two quiet streets.
				var joined: bool = meets and (place or both_open or (cell.kind == "street" and next.get("kind", "") == "street"))
				gate = _build_map_edge(cell.pos, dir, mine, theirs, meets, joined, tall, kit, raid)
			else:
				gate = _build_edge(cell.pos, dir, linked, tall, kit, raid)
			if gate:
				# A quiet street never fights, so it holds no gates.
				for side: Node3D in [sections_by_pos[cell.pos], sections_by_pos[other]]:
					if side.kind != "street":
						side.gates.append(gate)
	if layout.get("backdrop", false):
		_build_backdrop(layout, templates, raid)
	kit.finish(geometry)
	return result


static func cell_center(pos: Vector2i) -> Vector3:
	return Vector3(pos.x * CELL, 0.0, pos.y * CELL)


static func _edge_key(a: Vector2i, b: Vector2i) -> String:
	return "%s|%s" % [a, b] if (a.x < b.x or (a.x == b.x and a.y < b.y)) else "%s|%s" % [b, a]


static func _build_cell(cell: Dictionary, template: Dictionary, section: Node3D, kit: RaidKit, result: Dictionary, seed: int) -> void:
	var center := cell_center(cell.pos)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, cell.pos])
	var turns := _turns(template, rng)

	var solid := StaticBody3D.new()
	solid.add_to_group("nav_source")
	section.add_child(solid)
	_box(solid, Vector3(CELL, 1.0, CELL), Vector3(0, -0.5, 0))

	var water: Array[Vector3] = []
	for row in TILES:
		var line: String = template.rows[row]
		for col in TILES:
			var local := Vector3(-CELL * 0.5 + TILE * (col + 0.5), 0.0, -CELL * 0.5 + TILE * (row + 0.5))
			var char := line[col]
			# The harbour: no floor, water below, and nobody walks out onto it. Planks over it elsewhere.
			if char == "~" or char == "V":
				water.append(local)
				_box(solid, Vector3(TILE, 3.0, TILE), local + Vector3(0, 1.5, 0))
				continue
			kit.add("town/planks" if char == "=" else template.floor, Transform3D(Basis.IDENTITY, center + local))
			if PROPS.has(char):
				var prop: Array = PROPS[char]
				var yaw: float = turns.get(Vector2i(col, row), 0.0)
				# The kit's stone stair rises east; the Steps' stairs climb west to the house doors.
				if char == "Z":
					yaw = PI
					_stair_ramp(solid, local)
				var piece: String = prop[0]
				# Cutaway: in a hand-built room, a building on the camera's side of the street (south or
				# east of floor) shows at half height so it doesn't hide who's in the street. Its
				# collider stays full height.
				if template.get("map", false) and char in ["#", "H"] and _street_beyond(template, row, col):
					piece = "town/wall-block-half" if char == "#" else "town/wall-wood-block-half"
				kit.add(piece, Transform3D(Basis(Vector3.UP, yaw), center + local))
				if prop[1] != Vector3.ZERO:
					var box := prop_box(template, row, col, turns)
					_box(solid, box[0], local + box[1])
			# A quiet street (DistrictMaps "whole") carries no job: no stores, no cages.
			if cell.kind == "street" and char in ["o", "P"]:
				continue
			match char:
				"f":
					var brazier: Node3D = load(BRAZIER_SCENE).instantiate()
					brazier.add_to_group("nav_source")
					brazier.position = local
					section.add_child(brazier)
				"s", "G", "R":
					section.spawns.append(center + local)
					# A hand-built room's guards stand here before you arrive (raid_section.post_guards).
					if template.get("map", false) and char == "G":
						section.posts.append({"at": center + local, "look": center + local + _post_facing(template, row, col, cell)})
					elif template.get("map", false) and char == "R":
						section.patrol_marks.append(center + local)
				"d":
					section.doors.append(center + local)
				"A":
					# A gold coffer that opens, with a few coins in it (no chest is only scenery).
					var coffer: Node3D = load(CACHE_SCENE).instantiate()
					coffer.prompt = "Open the coffer"
					var plain: Node = coffer.get_node("Chest")
					coffer.remove_child(plain)
					plain.free()
					var gold: Node3D = load("res://assets/dungeon/chest_gold.glb").instantiate()
					gold.name = "Chest"
					gold.scale = Vector3.ONE * RaidKit.DUNGEON_SCALE
					coffer.add_child(gold)
					coffer.get_node("Glint").light_energy = 0.4
					coffer.position = local
					coffer.rotation.y = turns[Vector2i(col, row)]
					section.add_child(coffer)
					# Its box run on to a wall or block close behind it (prop_box): the chest's own is smaller.
					var box := prop_box(template, row, col, turns)
					_box(solid, box[0], local + box[1])
					result.coffers.append(coffer)
				"O":
					section.officer_spawn = center + local
				"o":
					var depot: Node3D = load(DEPOT_SCENE).instantiate()
					depot.position = local
					section.add_child(depot)
					result.depots.append(depot)
				"P":
					_build_pen(line, col, local, center, solid, kit)
					var pen: Node3D = load(PEN_SCRIPT).new()
					pen.position = local
					pen.index = result.pens.size()
					section.add_child(pen)
					result.pens.append(pen)
				"x":
					match cell.kind:
						"start":
							result.start = center + local
						"officer":
							# The cellar hatch goes against the yard's back wall, facing the way in.
							var exit: Node3D = load(EXIT_SCENE).instantiate()
							var back: Vector2i = -cell.links[0] if not cell.links.is_empty() else NORTH
							var blocked := _back_blocked(template, back)
							exit.position = Vector3(back.x, 0, back.y) * (CELL * 0.5 - (EXIT_INSET_WALLED if blocked else EXIT_INSET))
							# A hand-built room puts its hatch where the place has it.
							if template.get("map", false):
								exit.position = local
							exit.rotation.y = atan2(-back.x, -back.y)
							section.add_child(exit)
							result.exit = exit
						"quiet", "cache":
							section.special_spot = center + local
							var spot: Node3D = load(QUIET_SCENE if cell.kind == "quiet" else CACHE_SCENE).instantiate()
							spot.position = local
							section.add_child(spot)
							if cell.kind == "quiet":
								result.quiet.append(spot)
							else:
								result.caches.append(spot)
						_:
							section.special_spot = center + local
	if not water.is_empty():
		section.add_child(_water(water))
	load(DECOR_SCRIPT).cell(cell, template, section, kit, seed)


## Which way each turning prop and gold coffer faces (a quarter turn, 0-3, times PI / 2), keyed
## Vector2i(col, row): drawn in tile order before the room is built, so prop_box can see a
## neighbour's turn.
static func _turns(template: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var turns := {}
	for row in TILES:
		for col in TILES:
			var char: String = template.rows[row][col]
			if char == "A" or (PROPS.has(char) and PROPS[char][2]):
				turns[Vector2i(col, row)] = rng.randi_range(0, 3) * PI * 0.5
	return turns


## A gold coffer's footprint: the cache chest's box (scenes/raid/cache_chest.tscn).
const COFFER_BOX := Vector3(1.3, 1.0, 1.1)
## A gap between two colliders narrower than this is closed: wider is a way through.
const SLOT_CLOSED := 1.2


## The collider of the prop (or gold coffer) at (row, col): [size, centre from the tile's middle].
## A prop standing a body's width off the wall, or off whatever stands on the next tile, left a
## slot a man could be shoved into and wedged in for good (Goldsmiths' Walk). So on an edge row it
## runs on to the wall, and toward a neighbour closer than SLOT_CLOSED it runs on to meet it (to
## the tiles' shared edge when the neighbour does the same, else all the way).
static func prop_box(template: Dictionary, row: int, col: int, turns: Dictionary) -> Array:
	var size := _footprint(template, row, col, turns)
	var at := Vector3(0, size.y * 0.5, 0)
	var grows: Array[Vector3] = []
	for side: Vector2i in _wall_sides(row, col):
		grows.append(Vector3(side.x, 0, side.y) * maxf(0.0, TILE * 0.5 - (size.x if side.x != 0 else size.z) * 0.5))
	for side: Vector2i in DIRECTIONS:
		var r := row + side.y
		var c := col + side.x
		if r < 0 or r >= TILES or c < 0 or c >= TILES:
			continue
		var theirs := _footprint(template, r, c, turns)
		# A brazier's drum is round: there's no slot beside it to wedge in.
		if theirs == Vector3.ZERO or template.rows[r][c] == "f":
			continue
		var mine := TILE * 0.5 - (size.x if side.x != 0 else size.z) * 0.5
		var gap := TILE * 0.5 - (theirs.x if side.x != 0 else theirs.z) * 0.5
		if mine + gap < SLOT_CLOSED:
			# A prop or coffer meets us halfway; a depot or the water stays put.
			var meets: bool = template.rows[r][c] == "A" or PROPS.has(template.rows[r][c])
			grows.append(Vector3(side.x, 0, side.y) * maxf(0.0, mine + (0.0 if meets else gap)))
	for grow in grows:
		size += grow.abs()
		at += grow * 0.5
	return [size, at]


## What stands on (row, col), turned as it stands: the size of its collider before prop_box runs it
## on (zero for open floor and anything walked through).
static func _footprint(template: Dictionary, row: int, col: int, turns: Dictionary) -> Vector3:
	var char: String = template.rows[row][col]
	var size := Vector3.ZERO
	match char:
		"~", "V":
			return Vector3(TILE, 3.0, TILE)
		"f":
			return Vector3(0.8, 1.0, 0.8)
		"o":
			return Vector3(2.4, 1.8, 2.2)
		"A":
			size = COFFER_BOX
		_:
			if PROPS.has(char):
				size = PROPS[char][1]
	if is_equal_approx(fmod(turns.get(Vector2i(col, row), 0.0), PI), PI * 0.5):
		size = Vector3(size.z, size.y, size.x)
	return size


## Whether the tile north or west of (row, col) is somewhere you walk: a building there stands
## between the street and the camera (which looks from the south-east).
static func _street_beyond(template: Dictionary, row: int, col: int) -> bool:
	return (row > 0 and _walkable(template.rows[row - 1][col])) or (col > 0 and _walkable(template.rows[row][col - 1]))


## Which way a guard at (row, col) watches: toward a fire beside him (warming his hands), else
## toward the room's way in.
static func _post_facing(template: Dictionary, row: int, col: int, cell: Dictionary) -> Vector3:
	for dr in [-1, 0, 1]:
		for dc in [-1, 0, 1]:
			var r: int = row + dr
			var c: int = col + dc
			if r >= 0 and r < TILES and c >= 0 and c < TILES and template.rows[r][c] == "f":
				return Vector3(dc, 0, dr).normalized()
	var way: Vector2i = cell.links[0] if not cell.links.is_empty() else SOUTH
	return Vector3(way.x, 0, way.y)


## The harbour's surface under a room's water tiles, one batch per room (Codex dresses it).
static func _water(tiles: Array[Vector3], size := Vector2(TILE, TILE)) -> MultiMeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = WATER_COLOUR
	material.roughness = 0.08
	material.metallic = 0.25
	material.emission_enabled = true
	material.emission = WATER_SHEEN
	plane.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = plane
	multimesh.instance_count = tiles.size()
	for i in tiles.size():
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, tiles[i] + Vector3(0, -WATER_DEPTH, 0)))
	var instance := MultiMeshInstance3D.new()
	instance.name = "Water"
	instance.multimesh = multimesh
	return instance


## The city past a "backdrop" map's edge (DistrictMaps): rooftops on each unbuilt square in a ring
## round the built ones (low where the camera looks over them, taller further out), and water past
## a harbour edge out to the horizon. Scenery only: no colliders, so the navmesh is unchanged.
static func _build_backdrop(layout: Dictionary, templates: Dictionary, raid: Node3D) -> void:
	var built := {}
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for cell: Dictionary in layout.cells:
		built[cell.pos] = templates[cell.template]
		lo = Vector2i(mini(lo.x, cell.pos.x), mini(lo.y, cell.pos.y))
		hi = Vector2i(maxi(hi.x, cell.pos.x), maxi(hi.y, cell.pos.y))
	var backdrop := Node3D.new()
	backdrop.name = "Backdrop"
	raid.add_child(backdrop)
	var kit := RaidKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([layout.get("seed", 0), "backdrop"])
	var water: Array[Vector3] = []
	var shores := {}
	for y in range(lo.y - BACKDROP_RING, hi.y + BACKDROP_RING + 1):
		for x in range(lo.x - BACKDROP_RING, hi.x + BACKDROP_RING + 1):
			var g := Vector2i(x, y)
			if built.has(g):
				continue
			var shore := _shore(built, g)
			if shore != Vector2i.ZERO:
				water.append(cell_center(g))
				shores[shore] = true
				continue
			# Next to a built square or a square beyond; behind = on the camera's side of a street.
			var near := false
			var behind := false
			for k in range(1, BACKDROP_RING + 1):
				for step: Vector2i in [NORTH, WEST, NORTH + WEST, SOUTH, EAST, SOUTH + EAST, NORTH + EAST, SOUTH + WEST]:
					if built.has(g + step * k):
						near = near or k == 1
						behind = behind or step in [NORTH, WEST, NORTH + WEST]
			var span := Vector2(2.0, 4.0) if behind and near else Vector2(3.0, 6.0) if behind else Vector2(4.0, 8.0) if near else Vector2(7.0, 14.0)
			# Blocks of two tiles a side, each its own height.
			for i in 4:
				for j in 4:
					var at := cell_center(g) + Vector3(-CELL * 0.5 + TILE * (2 * i + 1), 0.0, -CELL * 0.5 + TILE * (2 * j + 1))
					var piece := "town/wall-block" if rng.randf() < 0.6 else "town/wall-wood-block"
					kit.add(piece, Transform3D(Basis.from_scale(Vector3(2.0, rng.randf_range(span.x, span.y) / TILE, 2.0)), at))
	if not water.is_empty():
		backdrop.add_child(_water(water, Vector2(CELL, CELL)))
	# Open water from the ring's harbour side to the horizon, each side a hair lower than the last.
	var low := cell_center(lo - Vector2i.ONE * BACKDROP_RING) - Vector3(CELL, 0, CELL) * 0.5
	var high := cell_center(hi + Vector2i.ONE * BACKDROP_RING) + Vector3(CELL, 0, CELL) * 0.5
	var middle := (low + high) * 0.5
	var drop := 0.0
	for dir: Vector2i in shores:
		var out := Vector3(dir.x, 0, dir.y)
		var reach := absf((high - low).dot(out)) * 0.5 + HORIZON * 0.5
		var sea := _water([middle + out * reach + Vector3(0, -drop, 0)] as Array[Vector3], Vector2(HORIZON, HORIZON))
		sea.name = "Horizon"
		backdrop.add_child(sea)
		drop += 0.02
	kit.finish(backdrop)


## Which way a harbour edge faces from unbuilt square `g`: a built square one or two squares
## back whose edge toward `g` is mostly water. Zero when there is none.
static func _shore(built: Dictionary, g: Vector2i) -> Vector2i:
	for dir: Vector2i in DIRECTIONS:
		for k in range(1, BACKDROP_RING + 1):
			var back: Vector2i = g - dir * k
			if built.has(back):
				if _water_edge(built[back], dir):
					return dir
				break
	return Vector2i.ZERO


## Whether half or more of a template's `dir` edge is water.
static func _water_edge(template: Dictionary, dir: Vector2i) -> bool:
	var wet := 0
	for i in TILES:
		if _edge_tile(template, dir, i) in ["~", "V"]:
			wet += 1
	return wet * 2 >= TILES


## A cage's fixed walls: the back (just inside the tile's north side) and the sides, shared with
## a neighbouring cage. Its barred gate belongs to the pen node, which opens it.
static func _build_pen(line: String, col: int, local: Vector3, center: Vector3, solid: StaticBody3D, kit: RaidKit) -> void:
	var back := local + Vector3(0, 0, -0.75)
	kit.add("dungeon/wall", Transform3D(Basis.IDENTITY, center + back))
	_box(solid, Vector3(TILE, 3.0, 0.6), back + Vector3(0, 1.5, 0))
	var sides: Array[float] = [1.5]
	if col == 0 or line[col - 1] != "P":
		sides.append(-1.5)
	for side in sides:
		var at := local + Vector3(side, 0, 0)
		kit.add("dungeon/wall", Transform3D(Basis(Vector3.UP, PI * 0.5), center + at))
		_box(solid, Vector3(0.6, 3.0, TILE), at + Vector3(0, 1.5, 0))


static func _build_edge(pos: Vector2i, dir: Vector2i, linked: bool, tall: bool, kit: RaidKit, raid: Node3D) -> Node3D:
	var center := cell_center(pos)
	var along := Vector3(1, 0, 0) if dir.y != 0 else Vector3(0, 0, 1)
	var edge_center := center + Vector3(dir.x, 0, dir.y) * CELL * 0.5
	var yaw := 0.0 if dir.y != 0 else PI * 0.5
	var piece := "dungeon/wall" if tall else "dungeon/barrier"

	var body := StaticBody3D.new()
	body.add_to_group("nav_source")
	raid.add_child(body)
	for i in TILES:
		if linked and (i == 3 or i == 4):
			continue
		var offset := along * (-CELL * 0.5 + TILE * (i + 0.5))
		kit.add(piece, Transform3D(Basis(Vector3.UP, yaw), edge_center + offset))
	load(DECOR_SCRIPT).edge(pos, dir, tall, kit, raid)
	# Collision: full-height walls either side of the opening (or the whole edge).
	var thickness := Vector3(0.6, 3.0, 0.6)
	if linked:
		for side: int in [-1, 1]:
			var length := TILE * 3
			var mid: Vector3 = along * side * (TILE + length * 0.5)
			_box(body, along * length + (Vector3.ONE - along) * thickness, edge_center + mid + Vector3(0, 1.5, 0))
	else:
		_box(body, along * CELL + (Vector3.ONE - along) * thickness, edge_center + Vector3(0, 1.5, 0))
	if not linked:
		return null

	var gate: Node3D = load(GATE_SCRIPT).new()
	gate.position = edge_center
	gate.rotation.y = yaw
	raid.add_child(gate)
	return gate


## A hand-built room's edge (template "map"): open where both rooms are walkable along it (a gate
## across that doorway, none between two squares of one place), nothing where a building or the
## water already closes it, and a wall on whatever floor is left.
static func _build_map_edge(pos: Vector2i, dir: Vector2i, mine: Dictionary, theirs: Dictionary, linked: bool, joined: bool, tall: bool, kit: RaidKit, raid: Node3D) -> Node3D:
	var center := cell_center(pos)
	var along := Vector3(1, 0, 0) if dir.y != 0 else Vector3(0, 0, 1)
	var edge_center := center + Vector3(dir.x, 0, dir.y) * CELL * 0.5
	var yaw := 0.0 if dir.y != 0 else PI * 0.5
	var body := StaticBody3D.new()
	body.add_to_group("nav_source")
	raid.add_child(body)
	var open: Array[int] = []
	for i in TILES:
		var a := _edge_tile(mine, dir, i)
		var b := _edge_tile(theirs, -dir, i) if not theirs.is_empty() else ""
		if linked and _walkable(a) and _walkable(b):
			open.append(i)
			continue
		if _closed(a) or _closed(b):
			continue
		var offset := along * (-CELL * 0.5 + TILE * (i + 0.5))
		kit.add("dungeon/wall" if tall else "dungeon/barrier", Transform3D(Basis(Vector3.UP, yaw), edge_center + offset))
		_box(body, along * TILE + (Vector3(1, 0, 1) - along) * 0.6 + Vector3(0, 3.0, 0), edge_center + offset + Vector3(0, 1.5, 0))
	if not linked or joined or open.is_empty():
		return null
	# The gate across the doorway's middle.
	var middle := (open[0] + open[-1] + 1) * 0.5
	var gate: Node3D = load(GATE_SCRIPT).new()
	gate.position = edge_center + along * (-CELL * 0.5 + TILE * middle)
	gate.rotation.y = yaw
	raid.add_child(gate)
	return gate


## The tile of `template` on its `dir` edge, `i` along it (west to east, north to south).
static func _edge_tile(template: Dictionary, dir: Vector2i, i: int) -> String:
	match dir:
		NORTH:
			return template.rows[0][i]
		SOUTH:
			return template.rows[TILES - 1][i]
		EAST:
			return template.rows[i][TILES - 1]
	return template.rows[i][0]


static func _walkable(tile: String) -> bool:
	return tile != "" and tile in ".=xGROd"


## A building block or the water: the edge is closed there already.
static func _closed(tile: String) -> bool:
	return tile in ["#", "H", "~", "V"]


## Whether the template's middle tiles on the `back` edge are building blocks ('#' or 'H').
static func _back_blocked(template: Dictionary, back: Vector2i) -> bool:
	var tiles := []
	for i in [3, 4]:
		match back:
			NORTH:
				tiles.append(template.rows[0][i])
			SOUTH:
				tiles.append(template.rows[TILES - 1][i])
			EAST:
				tiles.append(template.rows[i][TILES - 1])
			WEST:
				tiles.append(template.rows[i][0])
	return tiles.any(func(t: String) -> bool: return t in ["#", "H"])


## The walls a tile at (row, col) stands against: -1/+1 on x for the west/east edge, on y (z in the
## world) for the north/south edge.
static func _wall_sides(row: int, col: int) -> Array[Vector2i]:
	var sides: Array[Vector2i] = []
	if col == 0:
		sides.append(Vector2i(-1, 0))
	elif col == TILES - 1:
		sides.append(Vector2i(1, 0))
	if row == 0:
		sides.append(Vector2i(0, -1))
	elif row == TILES - 1:
		sides.append(Vector2i(0, 1))
	return sides


## The stone stair's collider ("Z", turned to rise west): an invisible wedge under the steps,
## 3 m up from its east foot to the wall, 1.5 m wide. Its foot runs 0.5 m past the bottom step so
## the slope (about 41 degrees) sits under the bodies' and the navmesh's 45-degree limit.
## Invisible rails along its sides and over its head keep you off the wall-tops it meets (a
## stair head flush with a 3 m wall let you walk out over the rooftops).
static func _stair_ramp(body: StaticBody3D, at: Vector3) -> void:
	for z: float in [-0.8, 0.8]:
		_box(body, Vector3(TILE, 5.0, 0.1), at + Vector3(0, 2.5, z))
	_box(body, Vector3(0.2, 2.0, 1.7), at + Vector3(-TILE * 0.5 - 0.1, 4.0, 0))
	var foot := TILE * 0.5 + 0.5
	var top := -TILE * 0.5
	var points := PackedVector3Array()
	for z: float in [-0.75, 0.75]:
		points.append_array([Vector3(foot, 0, z), Vector3(top, 0, z), Vector3(top, 3.0, z)])
	var wedge := ConvexPolygonShape3D.new()
	wedge.points = points
	var shape := CollisionShape3D.new()
	shape.shape = wedge
	shape.position = at
	body.add_child(shape)


static func _box(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
