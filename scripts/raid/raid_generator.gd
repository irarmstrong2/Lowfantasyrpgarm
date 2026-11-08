class_name RaidGenerator
extends RefCounted
## Builds a raid in two steps:
## 1. generate(seed, district): a pure-data layout. Same seed and district, same layout.
##    A main path of sections climbs "uphill" (north, away from the camera) from the start to
##    the officer's yard, with the objective about 60% of the way, plus 1-2 side sections.
## 2. build(layout, raid): geometry, colliders, gates and markers under the raid node.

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
	"r": ["dungeon/rubble_half", Vector3.ZERO, true],
}


static func generate(seed: int, district: StringName) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var data := DistrictData.get_district(district)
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
				template = &"yard"
			elif i == objective_at:
				kind = "objective"
				template = &"depot"
			var links: Array[Vector2i] = []
			if i > 0:
				links.append(path[i - 1] - path[i])
			if i < length - 1:
				links.append(path[i + 1] - path[i])
			cells.append({"pos": path[i], "kind": kind, "template": template, "links": links,
				"enemies": _encounter(kind, data, rng)})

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
		return {"seed": seed, "district": district, "cells": cells}
	push_error("Could not lay out a raid for seed %d" % seed)
	return {}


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
			enemies.assign([&"officer", &"footman", &"footman"])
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


## Builds the layout under `raid`. Returns {sections, depots, exit, start, quiet, caches}.
static func build(layout: Dictionary, raid: Node3D) -> Dictionary:
	var kit := RaidKit.new()
	var geometry := Node3D.new()
	geometry.name = "Geometry"
	raid.add_child(geometry)
	var by_pos := {}
	for cell: Dictionary in layout.cells:
		by_pos[cell.pos] = cell

	var result := {"sections": [], "depots": [], "exit": null, "start": Vector3.ZERO, "quiet": [], "caches": []}
	var sections_by_pos := {}
	for cell: Dictionary in layout.cells:
		var section: Node3D = load(SECTION_SCRIPT).new()
		section.name = "Section_%s_%d_%d" % [cell.kind, cell.pos.x, cell.pos.y]
		section.position = cell_center(cell.pos)
		section.kind = cell.kind
		section.enemy_ids.assign(cell.enemies)
		raid.add_child(section)
		sections_by_pos[cell.pos] = section
		result.sections.append(section)
		_build_cell(cell, section, kit, result, layout.seed)

	# Edges: each shared or outer cell edge once.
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
			var gate := _build_edge(cell.pos, dir, linked, tall, kit, raid)
			if gate:
				sections_by_pos[cell.pos].gates.append(gate)
				sections_by_pos[other].gates.append(gate)
	kit.finish(geometry)
	return result


static func cell_center(pos: Vector2i) -> Vector3:
	return Vector3(pos.x * CELL, 0.0, pos.y * CELL)


static func _edge_key(a: Vector2i, b: Vector2i) -> String:
	return "%s|%s" % [a, b] if (a.x < b.x or (a.x == b.x and a.y < b.y)) else "%s|%s" % [b, a]


static func _build_cell(cell: Dictionary, section: Node3D, kit: RaidKit, result: Dictionary, seed: int) -> void:
	var template: Dictionary = SectionTemplates.TEMPLATES[cell.template]
	var center := cell_center(cell.pos)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, cell.pos])

	var solid := StaticBody3D.new()
	solid.add_to_group("nav_source")
	section.add_child(solid)
	_box(solid, Vector3(CELL, 1.0, CELL), Vector3(0, -0.5, 0))

	for row in TILES:
		var line: String = template.rows[row]
		for col in TILES:
			var local := Vector3(-CELL * 0.5 + TILE * (col + 0.5), 0.0, -CELL * 0.5 + TILE * (row + 0.5))
			kit.add(template.floor, Transform3D(Basis.IDENTITY, center + local))
			var char := line[col]
			if PROPS.has(char):
				var prop: Array = PROPS[char]
				var yaw := rng.randi_range(0, 3) * PI * 0.5 if prop[2] else 0.0
				kit.add(prop[0], Transform3D(Basis(Vector3.UP, yaw), center + local))
				if prop[1] != Vector3.ZERO:
					var size: Vector3 = prop[1]
					if is_equal_approx(fmod(yaw, PI), PI * 0.5):
						size = Vector3(size.z, size.y, size.x)
					_box(solid, size, local + Vector3(0, size.y * 0.5, 0))
			match char:
				"f":
					var brazier: Node3D = load(BRAZIER_SCENE).instantiate()
					brazier.add_to_group("nav_source")
					brazier.position = local
					section.add_child(brazier)
				"s":
					section.spawns.append(center + local)
				"O":
					section.officer_spawn = center + local
				"o":
					var depot: Node3D = load(DEPOT_SCENE).instantiate()
					depot.position = local
					section.add_child(depot)
					result.depots.append(depot)
				"x":
					match cell.kind:
						"start":
							result.start = center + local
						"officer":
							var exit: Node3D = load(EXIT_SCENE).instantiate()
							exit.position = local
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


static func _box(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
