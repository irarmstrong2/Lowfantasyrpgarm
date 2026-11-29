extends SceneTree
## The briefing's route map (docs/mockups/cycle12.html): every hand-built district and stage shows
## the route the raid takes (its way in, job, hatch and side rooms as DistrictMaps.cells() builds
## them) and still fits the panel; other districts keep the old briefing.

var failures: Array[String] = []
var campaign: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	campaign = root.get_node("Campaign")
	campaign.save_path = "user://test_route_map.json"
	campaign.new_campaign()
	for district: StringName in DistrictMaps.MAPS:
		for stage in [1, 2, 3]:
			await _check(district, stage)
	# Without a map: no route, today's picture.
	var briefing := await _open(&"shambles")
	_expect(briefing.route_map == null and briefing.find_children("RouteMap", "", true, false).is_empty(), "the Shambles' briefing has no route map")
	briefing.close()
	await _frames(2)
	if failures.is_empty():
		print("ROUTE MAP TEST PASSED")
		quit(0)
	else:
		for failure in failures:
			print("FAIL: " + failure)
		quit(1)


func _check(district: StringName, stage: int) -> void:
	campaign.hold[district] = 4 - stage
	var briefing := await _open(district)
	var name := "%s %d" % [district, stage]
	var map: RouteMap = briefing.route_map
	if map == null:
		failures.append("%s: no route map" % name)
		briefing.close()
		return
	var cells: Array[Dictionary] = DistrictMaps.cells(district, stage)
	var start: Vector2i = cells.filter(func(c: Dictionary) -> bool: return c.kind == "start")[0].pos
	var job: Vector2i = cells.filter(func(c: Dictionary) -> bool: return c.kind == "objective")[0].pos
	var hatch: Vector2i = cells.filter(func(c: Dictionary) -> bool: return c.kind == "officer")[0].pos
	var sides: Array = cells.filter(func(c: Dictionary) -> bool: return c.kind in ["cache", "quiet"]).map(func(c: Dictionary) -> Vector2i: return c.pos)
	var stops: Array = map.stops
	var job_stop: Array = stops.filter(func(s: Dictionary) -> bool: return s.kind == "job")
	_expect(stops[0].kind == "in" and start in stops[0].cells, "%s: the way in is the start" % name)
	_expect(job_stop.size() == 1 and job in job_stop[0].cells, "%s: one job mark, on the objective" % name)
	_expect(stops[-1].kind == "hatch" and hatch in stops[-1].cells, "%s: the hatch ends the route" % name)
	_expect(map.plan.sides.keys().all(func(p: Vector2i) -> bool: return p in sides) and map.plan.sides.size() == sides.size(), "%s: the side rooms match" % name)
	_expect(stops.all(func(s: Dictionary) -> bool: return not String(s.name).contains("_")), "%s: every place has its name" % name)
	# It fits: at least its 180 px, and the columns don't scroll.
	var scroll: ScrollContainer = briefing.find_children("Columns", "ScrollContainer", true, false)[0]
	var content: Control = scroll.get_child(0)
	_expect(map.size.y >= 180.0 and content.get_combined_minimum_size().y <= scroll.size.y + 1.0,
		"%s: the map has room (%d px) and the columns fit (%d of %d)" % [name, map.size.y, content.get_combined_minimum_size().y, scroll.size.y])
	briefing.close()
	await _frames(2)


func _open(district: StringName) -> CanvasLayer:
	var briefing: CanvasLayer = load("res://scripts/ui/raid_briefing.gd").new()
	root.add_child(briefing)
	briefing.open(district)
	await _frames(3)
	return briefing


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)
