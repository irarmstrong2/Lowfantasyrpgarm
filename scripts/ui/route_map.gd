class_name RouteMap
extends Control
## The briefing's map of this raid's route (docs/mockups/cycle12.html): the hand-built district's
## 4 by 4 squares drawn from their own tiles (walls, water, planks, floor), this raid's places lit
## and the rest faint, the route through the real openings in the raid's colour, with the way in,
## the job (a diamond), the cellar hatch (a crossed square) and the side rooms; the places listed
## beside it in order. Drawn at run time, no images.

## The raid's colour: stages 1-3, and a quest job's own route.
const COLOURS := {1: Color("d8763f"), 2: Color("73b0a4"), 3: Color("d6b25c"), "job": Color("b08ad0")}
const WALL := {"#": Color("5a4e42"), "H": Color("6a5236")}
const WATER := Color("24393b")
const PLANKS := Color("4e4232")
const ROOF := Color("3b3229")
const OPEN_FLOOR := Color("2a241e")
const ROOM_FLOOR := Color("3b332a")
const LINE := Color("0c0b0a")
const CACHE := Color("c7994d")
const QUIET := Color("948a78")
const MAX_SQUARE := 60.0
const GX := 12.0
const GY := 10.0
## Each square's place name, by its template (two squares of one place share it).
const NAMES := {
	&"quays_rope_walk_n": "The Rope Walk", &"quays_rope_walk_s": "The Rope Walk", &"quays_chandlers_lane": "Chandlers' Lane",
	&"quays_customs_house": "The Customs House", &"quays_customs_yard_walled": "The Customs Yard", &"quays_net_menders": "Net-menders' Court",
	&"quays_fish_market_n": "The Fish Market", &"quays_fish_market_s": "The Fish Market", &"quays_checkpoint": "The Customs Checkpoint",
	&"quays_warehouse": "The Warehouse", &"quays_warehouse_burned": "The Burned Warehouse", &"quays_burned_ruin": "The Burned Store",
	&"quays_harbour_steps": "The Harbour Steps", &"quays_crane_wharf": "The Crane Wharf", &"quays_long_quay_w": "The Long Quay",
	&"quays_long_quay_e": "The Long Quay",
	&"saltmarket_carters_lane": "Carters' Lane", &"saltmarket_permit_market_w": "The Permit Market", &"saltmarket_permit_market_e": "The Permit Market",
	&"saltmarket_ferrens_yard": "Ferren's Yard", &"saltmarket_brine_channels": "The Brine Channels", &"saltmarket_gallows_square": "Gallows Square",
	&"saltmarket_weighing_house": "The Weighing House", &"saltmarket_weighing_house_burned": "The Weighing House, gutted",
	&"saltmarket_salt_gate": "The Salt Gate", &"saltmarket_salt_pans_n": "The Salt Pans", &"saltmarket_salt_pans_s": "The Salt Pans",
	&"saltmarket_salt_sheds": "The Salt Sheds", &"saltmarket_tally_yard": "The Tally Yard", &"saltmarket_coopers_lane": "Coopers' Lane",
	&"saltmarket_salt_quay_w": "The Salt Quay", &"saltmarket_salt_quay_e": "The Salt Quay", &"saltmarket_sluice": "The Sluice",
	&"tanners_climb": "The Climb", &"tanners_row_w": "The Row", &"tanners_row_e": "The Row", &"tanners_vargas_yard": "Varga's Yard",
	&"tanners_curriers_n": "Curriers' Street", &"tanners_curriers_s": "Curriers' Street", &"tanners_varn_post": "The Varn Post",
	&"tanners_bark_store": "The Bark Store", &"tanners_drying_yard_n": "The Drying Yard", &"tanners_drying_yard_s": "The Drying Yard",
	&"tanners_lime_pits": "The Lime Pits", &"tanners_tannery_yard": "The Tannery Yard", &"tanners_flayed_ox": "The Flayed Ox",
	&"tanners_runoff_ditch": "The Runoff Ditch", &"tanners_hide_wharf_w": "The Hide Wharf", &"tanners_hide_wharf_e": "The Hide Wharf",
}

var district: StringName
## The route the raid takes: {"route", "objective", "sides"} (DistrictMaps' plan), and its colour.
var plan: Dictionary = {}
var colour := Color.WHITE
var burned := false
## The places in order: [{"cells": [Vector2i], "name", "kind": in|job|hatch|num, "n"}].
var stops: Array = []


## The route for a raid in `id`: a quest job's own route when the map has one (`job`: the job's
## objective), else the stage's (1-3).
func setup(id: StringName, stage: int, job := &"") -> void:
	district = id
	if not DistrictMaps.has_job(id, job):
		job = &""
	plan = DistrictMaps.plan_for(id, stage, job)
	colour = COLOURS.job if job != &"" else COLOURS[stage]
	burned = bool(plan.get("burned", false))
	custom_minimum_size = Vector2(520, 180)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_find_stops()


func _cell(pos: Vector2i) -> Dictionary:
	return DistrictMaps.MAPS[district].cells.get(pos, {})


func _template(pos: Vector2i) -> StringName:
	var cell := _cell(pos)
	return cell.get("after", cell.template) if burned and cell.has("after") else cell.template


func _rows(pos: Vector2i) -> Array:
	return SectionTemplates.TEMPLATES[_template(pos)].rows


func place_name(pos: Vector2i) -> String:
	return NAMES.get(_template(pos), String(_template(pos)).capitalize())


func _find_stops() -> void:
	stops.clear()
	var route: Array = plan.route
	for pos: Vector2i in route:
		var last: Dictionary = stops[-1] if not stops.is_empty() else {}
		if not last.is_empty() and DistrictMaps.same_place(district, last.cells[0], pos):
			last.cells.append(pos)
			continue
		stops.append({"cells": [pos], "name": place_name(pos)})
	for i in stops.size():
		var stop: Dictionary = stops[i]
		stop.n = i + 1
		stop.kind = "in" if i == 0 else "job" if plan.objective in stop.cells else "hatch" if route[-1] in stop.cells else "num"


func _square() -> float:
	return floorf(minf(MAX_SQUARE, (minf(size.y, 300.0) - 22.0) / 4.0))


func _draw() -> void:
	if plan.is_empty():
		return
	var c := _square()
	var t := c / 8.0
	var h := minf(size.y, 300.0)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, h)), Color("12100e"))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, h)), Color("2a241e"), false, 1.0)
	# Past the edge: rooftops north, west and east; the water south.
	var faint := Color(ROOF, 0.5)
	var x := GX
	while x < GX + 4 * c:
		draw_rect(Rect2(x + 1, 2, 10, GY - 4), faint)
		x += 13
	var y := GY
	while y < GY + 3 * c:
		draw_rect(Rect2(2, y + 1, GX - 4, 10), faint)
		draw_rect(Rect2(GX + 4 * c + 2, y + 1, 8, 10), faint)
		y += 13
	draw_rect(Rect2(1, GY + 4 * c, GX + 4 * c + 10, h - GY - 4 * c - 1), WATER)
	# The squares: walls, water, planks and floor only; this raid's places lit.
	for pos: Vector2i in DistrictMaps.MAPS[district].cells:
		var origin := _at(pos, c)
		var alpha := 1.0 if _lit(pos) else 0.5
		var open: bool = SectionTemplates.TEMPLATES[_template(pos)].get("open", false)
		draw_rect(Rect2(origin, Vector2(c, c)), Color(OPEN_FLOOR if open else ROOM_FLOOR, alpha))
		var rows := _rows(pos)
		for r in 8:
			for i in 8:
				var tile: String = rows[r][i]
				var fill := Color.TRANSPARENT
				if WALL.has(tile):
					fill = WALL[tile]
				elif tile in ["~", "V"]:
					fill = WATER
				elif tile == "=":
					fill = PLANKS
				if fill.a > 0.0:
					draw_rect(Rect2(origin + Vector2(i, r) * t, Vector2(t, t)), Color(fill, alpha))
	# A dark line where two places meet; none inside a place that spans two squares.
	for pos: Vector2i in DistrictMaps.MAPS[district].cells:
		var origin := _at(pos, c)
		for dir: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			if _cell(pos + dir).is_empty() or DistrictMaps.same_place(district, pos, pos + dir):
				continue
			var a := origin + (Vector2(c, 0) if dir.x else Vector2(0, c))
			draw_line(a, a + (Vector2(0, c) if dir.x else Vector2(c, 0)), LINE, 1.5)
	draw_rect(Rect2(GX, GY, 4 * c, 4 * c), LINE, false, 1.5)
	# Side rooms: a dotted spur from the route room they open off.
	for pos: Vector2i in plan.sides:
		var from: Vector2i = plan.sides[pos][1]
		draw_dashed_line(_mid(from, c), _mid(pos, c), Color(colour, 0.9), 2.5, 4.0)
		_side_mark(plan.sides[pos][0], _mid(pos, c))
	# The route, through the real openings between squares.
	var points := _route_points(c)
	draw_polyline(points, Color(LINE, 0.7), 7.0, true)
	draw_polyline(points, colour, 4.0, true)
	var k := 1.0 if c >= 56 else 0.85
	for stop: Dictionary in stops:
		var at: Vector2i = plan.objective if stop.kind == "job" else plan.route[-1] if stop.kind == "hatch" else stop.cells[0]
		_mark(stop.kind, _mid(at, c), stop.n, k)
	_draw_list(c, h)


func _draw_list(c: float, h: float) -> void:
	var lx := GX + 4 * c + 26
	var sides: Array = plan.sides.keys()
	var rows := stops.size() + (sides.size() * 1.8 + 1 if not sides.is_empty() else 0.0)
	var rh := minf(25.0, (h - 46.0) / rows)
	draw_string(UiTheme.FONT, Vector2(lx, 26), "The route", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UiTheme.DIM)
	var y := 26 + rh + 6
	var width := size.x - lx - 26
	for stop: Dictionary in stops:
		_mark(stop.kind, Vector2(lx + 10, y - 6), stop.n, 0.72)
		draw_string(UiTheme.FONT, Vector2(lx + 26, y), stop.name, HORIZONTAL_ALIGNMENT_LEFT, width, 17, Color("e0d4b3"))
		y += rh
	if sides.is_empty():
		return
	y += 2
	draw_string(UiTheme.FONT, Vector2(lx, y), "Off the way", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiTheme.DIM)
	y += rh - 2
	for pos: Vector2i in sides:
		var kind: String = plan.sides[pos][0]
		_side_mark(kind, Vector2(lx + 10, y - 6))
		draw_string(UiTheme.FONT, Vector2(lx + 26, y), place_name(pos), HORIZONTAL_ALIGNMENT_LEFT, width, 16, Color("cbbf9f"))
		y += rh * 0.8
		draw_string(UiTheme.ITALIC, Vector2(lx + 26, y), "a strongbox" if kind == "cache" else "a quiet corner", HORIZONTAL_ALIGNMENT_LEFT, width, 15, QUIET)
		y += rh


func _lit(pos: Vector2i) -> bool:
	return pos in plan.route or plan.sides.has(pos)


func _at(pos: Vector2i, c: float) -> Vector2:
	return Vector2(GX + pos.x * c, GY + pos.y * c)


func _mid(pos: Vector2i, c: float) -> Vector2:
	return _at(pos, c) + Vector2(c, c) / 2.0


## The route's corners: from each square's middle along to the opening into the next, through it,
## and on to the next square's middle.
func _route_points(c: float) -> PackedVector2Array:
	var t := c / 8.0
	var route: Array = plan.route
	var points := PackedVector2Array([_mid(route[0], c)])
	for i in range(1, route.size()):
		var a: Vector2i = route[i - 1]
		var b: Vector2i = route[i]
		var open := _opening(a, b)
		var corner := _at(a, c)
		var m: float = (int(open[0]) + int(open[-1]) + 1) / 2.0 * t if not open.is_empty() else c / 2.0
		var door := Vector2(corner.x + (c if b.x > a.x else 0.0), corner.y + m) if b.x != a.x \
			else Vector2(corner.x + m, corner.y + (c if b.y > a.y else 0.0))
		var last := points[-1]
		var next := _mid(b, c)
		if b.x != a.x:
			points.append_array([Vector2(last.x, door.y), door, Vector2(next.x, door.y)])
		else:
			points.append_array([Vector2(door.x, last.y), door, Vector2(door.x, next.y)])
	return points


## The tiles open on both sides of the edge from `a` into `b`.
func _opening(a: Vector2i, b: Vector2i) -> Array:
	var ra := _rows(a)
	var rb := _rows(b)
	var walk := func(tile: String) -> bool: return not tile in ["#", "H", "~", "V"]
	var open := []
	for q in 8:
		var pair := ["", ""]
		if b.x > a.x:
			pair = [ra[q][7], rb[q][0]]
		elif b.x < a.x:
			pair = [ra[q][0], rb[q][7]]
		elif b.y > a.y:
			pair = [ra[7][q], rb[0][q]]
		else:
			pair = [ra[0][q], rb[7][q]]
		if walk.call(pair[0]) and walk.call(pair[1]):
			open.append(q)
	return open


func _mark(kind: String, at: Vector2, n: int, k: float) -> void:
	match kind:
		"in":
			draw_circle(at, 11 * k, LINE)
			draw_arc(at, 11 * k, 0, TAU, 24, colour, 3.0)
			draw_string(UiTheme.FONT, at + Vector2(-20, 4.5 * k), "in", HORIZONTAL_ALIGNMENT_CENTER, 40, int(13 * k), colour)
		"job":
			var r := 10 * k * sqrt(2.0)
			var diamond := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
			draw_colored_polygon(diamond, COLOURS[3])
			diamond.append(diamond[0])
			draw_polyline(diamond, LINE, 2.5)
		"hatch":
			var r := 10 * k
			draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2), LINE)
			draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2), colour, false, 3.0)
			var s := r * 0.55
			draw_line(at + Vector2(-s, -s), at + Vector2(s, s), colour, 2.5)
			draw_line(at + Vector2(s, -s), at + Vector2(-s, s), colour, 2.5)
		_:
			draw_circle(at, 9 * k, LINE)
			draw_arc(at, 9 * k, 0, TAU, 24, colour, 2.0)
			draw_string(UiTheme.FONT, at + Vector2(-20, 4.5 * k), str(n), HORIZONTAL_ALIGNMENT_CENTER, 40, int(13 * k), Color("e0d4b3"))


func _side_mark(kind: String, at: Vector2) -> void:
	if kind == "cache":
		draw_rect(Rect2(at - Vector2(6, 5), Vector2(12, 10)), LINE)
		draw_rect(Rect2(at - Vector2(6, 5), Vector2(12, 10)), CACHE, false, 2.0)
	else:
		draw_circle(at, 6, LINE)
		draw_arc(at, 6, 0, TAU, 20, QUIET, 2.0)
