class_name DistrictMaps
extends RefCounted
## Hand-built districts (docs/mockups/cycle7.html): each square of 24 m is one room template from
## SectionTemplates, and a place may span two squares ("place": joined with no gate between).
## Each stage of the district's operation takes its own route (start, ..., objective, ..., the
## cellar hatch) with side rooms off it. Districts without a map keep RaidGenerator's random rooms.

const MAPS := {
	&"quays": {
		# Opened up (docs/mockups/cycle8.html): every place built each raid, the city past the edge.
		"whole": true, "backdrop": true,
		"cells": {
			Vector2i(0, 0): {"template": &"quays_rope_walk_n", "place": "rope"},
			Vector2i(0, 1): {"template": &"quays_rope_walk_s", "place": "rope"},
			Vector2i(1, 0): {"template": &"quays_chandlers_lane"},
			Vector2i(2, 0): {"template": &"quays_customs_house"},
			Vector2i(3, 0): {"template": &"quays_customs_yard_walled"},
			Vector2i(1, 1): {"template": &"quays_net_menders"},
			Vector2i(2, 1): {"template": &"quays_fish_market_n", "place": "market"},
			Vector2i(2, 2): {"template": &"quays_fish_market_s", "place": "market"},
			Vector2i(3, 1): {"template": &"quays_checkpoint"},
			Vector2i(1, 2): {"template": &"quays_warehouse", "after": &"quays_warehouse_burned"},
			Vector2i(0, 2): {"template": &"quays_burned_ruin"},
			Vector2i(3, 2): {"template": &"quays_harbour_steps"},
			Vector2i(1, 3): {"template": &"quays_crane_wharf"},
			Vector2i(2, 3): {"template": &"quays_long_quay_w", "place": "quay"},
			Vector2i(3, 3): {"template": &"quays_long_quay_e", "place": "quay"},
		},
		# "burned": cells shown as they are after stage 1's fire ("after" template).
		"stages": {
			# "sides": room -> [kind, the route room it opens off].
			1: {"route": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3), Vector2i(2, 3)],
				"objective": Vector2i(1, 2), "sides": {Vector2i(0, 2): ["cache", Vector2i(1, 2)]}},
			2: {"route": [Vector2i(3, 3), Vector2i(2, 3), Vector2i(2, 2), Vector2i(2, 1), Vector2i(2, 0), Vector2i(1, 0)],
				"objective": Vector2i(2, 0), "sides": {Vector2i(3, 2): ["cache", Vector2i(2, 2)], Vector2i(1, 2): ["quiet", Vector2i(2, 2)]}, "burned": true},
			3: {"route": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 0)],
				"objective": Vector2i(3, 1), "sides": {Vector2i(1, 2): ["quiet", Vector2i(1, 1)]}, "burned": true},
		},
	},
	&"saltmarket": {
		# Hand-built and open (docs/mockups/cycle10.html): every place built each raid, the city past the edge.
		"whole": true, "backdrop": true,
		"cells": {
			Vector2i(0, 0): {"template": &"saltmarket_carters_lane"},
			Vector2i(1, 0): {"template": &"saltmarket_permit_market_w", "place": "market"},
			Vector2i(2, 0): {"template": &"saltmarket_permit_market_e", "place": "market"},
			Vector2i(3, 0): {"template": &"saltmarket_ferrens_yard"},
			Vector2i(0, 1): {"template": &"saltmarket_brine_channels"},
			Vector2i(1, 1): {"template": &"saltmarket_gallows_square"},
			Vector2i(2, 1): {"template": &"saltmarket_weighing_house", "after": &"saltmarket_weighing_house_burned"},
			Vector2i(3, 1): {"template": &"saltmarket_salt_gate"},
			Vector2i(0, 2): {"template": &"saltmarket_salt_pans_n", "place": "pans"},
			Vector2i(1, 2): {"template": &"saltmarket_salt_sheds"},
			Vector2i(2, 2): {"template": &"saltmarket_tally_yard"},
			Vector2i(3, 2): {"template": &"saltmarket_coopers_lane"},
			Vector2i(0, 3): {"template": &"saltmarket_salt_pans_s", "place": "pans"},
			Vector2i(1, 3): {"template": &"saltmarket_salt_quay_w", "place": "quay"},
			Vector2i(2, 3): {"template": &"saltmarket_salt_quay_e", "place": "quay"},
			Vector2i(3, 3): {"template": &"saltmarket_sluice"},
		},
		"stages": {
			1: {"route": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)],
				"objective": Vector2i(2, 1), "sides": {Vector2i(3, 2): ["cache", Vector2i(2, 2)]}},
			2: {"route": [Vector2i(0, 3), Vector2i(0, 2), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0)],
				"objective": Vector2i(1, 1), "sides": {Vector2i(2, 1): ["quiet", Vector2i(1, 1)]}, "burned": true},
			3: {"route": [Vector2i(1, 3), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 1), Vector2i(3, 0)],
				"objective": Vector2i(3, 1), "sides": {Vector2i(3, 3): ["cache", Vector2i(2, 3)], Vector2i(2, 1): ["quiet", Vector2i(2, 2)]}, "burned": true},
		},
		# A quest job's own route, by its objective (the prison break frees them from the salt sheds).
		"jobs": {
			&"pens": {"route": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 3)],
				"objective": Vector2i(1, 2), "sides": {}},
		},
	},
	&"tanners_row": {
		# Hand-built and open (docs/mockups/cycle11.html): every place built each raid, the city past the edge.
		"whole": true, "backdrop": true,
		"cells": {
			Vector2i(0, 0): {"template": &"tanners_climb"},
			Vector2i(1, 0): {"template": &"tanners_row_w", "place": "row"},
			Vector2i(2, 0): {"template": &"tanners_row_e", "place": "row"},
			Vector2i(3, 0): {"template": &"tanners_vargas_yard"},
			Vector2i(0, 1): {"template": &"tanners_curriers_n", "place": "curriers"},
			Vector2i(1, 1): {"template": &"tanners_varn_post"},
			Vector2i(2, 1): {"template": &"tanners_bark_store"},
			Vector2i(3, 1): {"template": &"tanners_drying_yard_n", "place": "drying"},
			Vector2i(0, 2): {"template": &"tanners_curriers_s", "place": "curriers"},
			Vector2i(1, 2): {"template": &"tanners_lime_pits"},
			Vector2i(2, 2): {"template": &"tanners_tannery_yard"},
			Vector2i(3, 2): {"template": &"tanners_drying_yard_s", "place": "drying"},
			Vector2i(0, 3): {"template": &"tanners_flayed_ox"},
			Vector2i(1, 3): {"template": &"tanners_runoff_ditch"},
			Vector2i(2, 3): {"template": &"tanners_hide_wharf_w", "place": "wharf"},
			Vector2i(3, 3): {"template": &"tanners_hide_wharf_e", "place": "wharf"},
		},
		"stages": {
			1: {"route": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 2), Vector2i(0, 3)],
				"objective": Vector2i(1, 1), "sides": {Vector2i(1, 0): ["cache", Vector2i(0, 0)]}},
			2: {"route": [Vector2i(2, 3), Vector2i(2, 2), Vector2i(2, 1), Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0)],
				"objective": Vector2i(2, 1), "sides": {Vector2i(3, 3): ["cache", Vector2i(2, 3)], Vector2i(1, 2): ["quiet", Vector2i(2, 2)]}},
			3: {"route": [Vector2i(1, 3), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 0)],
				"objective": Vector2i(2, 2), "sides": {Vector2i(0, 3): ["cache", Vector2i(1, 3)]}},
		},
		# A quest job's own route, by its objective (freeing the conscripts from the drying yard's cages).
		"jobs": {
			&"conscripts": {"route": [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 1), Vector2i(3, 0)],
				"objective": Vector2i(3, 2), "sides": {}},
		},
	},
}


static func has_map(district: StringName) -> bool:
	return MAPS.has(district)


## The stage's rooms as RaidGenerator cells, route first (start, ..., objective, ..., the hatch's
## room as "officer"), then the side rooms. Enemies are left for the generator to fill. `stage` 1-3.
static func cells(district: StringName, stage: int, job := &"") -> Array[Dictionary]:
	return cells_of(MAPS[district], stage, job)


## Whether the district's map has its own route for a quest job (by its objective, e.g. &"pens").
static func has_job(district: StringName, job: StringName) -> bool:
	return MAPS.has(district) and MAPS[district].get("jobs", {}).has(job)


## The plan a raid in `district` follows (the briefing's route map reads it).
static func plan_for(district: StringName, stage: int, job := &"") -> Dictionary:
	return _plan(MAPS[district], stage, job)


## The plan a raid follows: a quest job's own route when the map has one, else the stage's.
static func _plan(map: Dictionary, stage: int, job: StringName) -> Dictionary:
	if job != &"" and map.get("jobs", {}).has(job):
		return map.jobs[job]
	return map.stages[clampi(stage, 1, map.stages.size())]


## Opt-in district flags: "whole" (every square built each stage; those off the route are quiet
## "street" rooms after the sides) and "backdrop" (rooftops and water past the map's edge).
static func flag(district: StringName, key: String) -> bool:
	return MAPS.has(district) and MAPS[district].get(key, false)


## `cells` for a map dictionary shaped like MAPS' entries (tests pass their own).
static func cells_of(map: Dictionary, stage: int, job := &"") -> Array[Dictionary]:
	var plan := _plan(map, stage, job)
	var route: Array = plan.route
	var out: Array[Dictionary] = []
	for i in route.size():
		var pos: Vector2i = route[i]
		var kind := "combat"
		if i == 0:
			kind = "start"
		elif i == route.size() - 1:
			kind = "officer"
		elif pos == plan.objective:
			kind = "objective"
		# The way in first: the hatch faces it, and the fire burns it.
		var links: Array[Vector2i] = []
		if i > 0:
			links.append(route[i - 1] - pos)
		if i < route.size() - 1:
			links.append(route[i + 1] - pos)
		out.append(_cell(map, pos, kind, links, plan))
	for pos: Vector2i in plan.sides:
		var side: Array = plan.sides[pos]
		var from: Vector2i = pos - side[1]
		out[route.find(side[1])].links.append(from)
		out.append(_cell(map, pos, side[0], [-from] as Array[Vector2i], plan))
	if map.get("whole", false):
		for pos: Vector2i in map.cells:
			if not route.has(pos) and not plan.sides.has(pos):
				out.append(_cell(map, pos, "street", [] as Array[Vector2i], plan))
	return out


## Index of the objective's room in `cells(...)`.
static func objective_index(district: StringName, stage: int, job := &"") -> int:
	var map: Dictionary = MAPS[district]
	var plan := _plan(map, stage, job)
	return plan.route.find(plan.objective)


## Whether two squares belong to the same place (joined with no gate or wall between them).
static func same_place(district: StringName, a: Vector2i, b: Vector2i) -> bool:
	if not MAPS.has(district):
		return false
	var map_cells: Dictionary = MAPS[district].cells
	if not map_cells.has(a) or not map_cells.has(b):
		return false
	var place: String = map_cells[a].get("place", "")
	return place != "" and place == map_cells[b].get("place", "")


static func _cell(map: Dictionary, pos: Vector2i, kind: String, links: Array[Vector2i], plan: Dictionary) -> Dictionary:
	var spec: Dictionary = map.cells[pos]
	var template: StringName = spec.after if plan.get("burned", false) and spec.has("after") else spec.template
	return {"pos": pos, "kind": kind, "template": template, "links": links, "enemies": [] as Array[StringName], "map": true}
