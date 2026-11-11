extends Node
## A rebellion job in a raid's objective section, with people at stake: the gallows (stop the
## hanging), the collaborator (the informer), bread (feed the bread line) or the armoury (arm the
## people). Each is a small script that extends this one (gallows_job.gd, collaborator_job.gd,
## bread_job.gd, armoury_job.gd); an operation's stage names one as its "objective"
## (DistrictData), with its own words for who and what.
## The raid builds it before the navmesh bakes (raid.gd) and asks it for the tracker's line
## (line()), the marker (goal()) and whether it's done (complete). The bot asks it for the next
## thing to use (next_thing()). What happened goes into Raid.job on a campaign raid, and
## Campaign.finish_raid turns it into the people's spirits, Notice, the report and the Gazette
## (scripts/raid/rebellion.gd).
## Plain shapes for now; Codex dresses them.

signal done

const WorldThings := preload("res://scripts/raid/world_things.gd")
const INTERACTABLE := preload("res://scripts/one_shot_interactable.gd")
## The objective template's tile where the job's things stand (SectionTemplates).
const SPOT := "v"
const WOOD := Color(0.34, 0.23, 0.14)
const IRON := Color(0.25, 0.24, 0.24)
const ROPE := Color(0.62, 0.5, 0.3)
const SKIN := Color(0.62, 0.5, 0.42)
## The condemned's hoods.
const SACKING := Color(0.56, 0.5, 0.4)

var raid: Node3D
var section: Node3D
## The operation's stage (DistrictData "operation"), for its words; empty outside an operation.
var stage: Dictionary = {}
var complete := false


func setup(for_raid: Node3D, for_section: Node3D, for_stage: Dictionary) -> void:
	raid = for_raid
	section = for_section
	stage = for_stage
	_build()


## Builds the job's things in the section (before the navmesh bakes).
func _build() -> void:
	pass


## The raid's opening order ("Cut the debtors down before they drop").
func order() -> String:
	return stage.get("order", "")


## [text, progress] for the tracker's raid line while the job is under way.
func line() -> Array:
	return ["Reach " + place(), ""]


## [node, words] for the marker, or [] while the fight is the thing.
func goal() -> Array:
	return [section, DistrictOperation.label(place())] if section.state == section.State.DORMANT else []


## The next thing to use (a rope, the informer, a store, a rack), nearest `from`; null for none.
func next_thing(_from := Vector3.ZERO) -> Node3D:
	return null


## What the bot is doing when it uses next_thing().
func doing() -> String:
	return "using " + thing()


## Said when the job's done, before the yard's order.
func done_line() -> String:
	return "%s is done." % DistrictOperation.label(place())


func place() -> String:
	return DistrictOperation.place(stage) if not stage.is_empty() else DistrictOperation.PLACES.get(_kind(), "the yard")


func thing() -> String:
	return DistrictOperation.thing(stage) if not stage.is_empty() else DistrictOperation.THINGS.get(_kind(), "the job")


func _kind() -> StringName:
	return &""


func _finish() -> void:
	if complete:
		return
	complete = true
	done.emit()


## Writes what happened into Raid.job, on a campaign raid only.
func _record(values: Dictionary) -> void:
	if Raid.active:
		Raid.job.merge(values, true)


## The section-local spots of the template's job tiles, row by row.
func spots() -> Array[Vector3]:
	var cell: Dictionary = raid.layout.cells[raid.sections.find(section)]
	var rows: Array = SectionTemplates.TEMPLATES[cell.template].rows
	var out: Array[Vector3] = []
	for y in rows.size():
		for x in String(rows[y]).length():
			if rows[y][x] == SPOT:
				out.append(Vector3(-12.0 + 3.0 * (x + 0.5), 0.0, -12.0 + 3.0 * (y + 0.5)))
	if out.is_empty():
		out.append(Vector3.ZERO)
	return out


## The nearest of `things` that can still be used, or null.
func _nearest(things: Array, from: Vector3) -> Node3D:
	var best: Node3D = null
	for node: Node3D in things:
		if is_instance_valid(node) and node.can_interact() and (best == null or from.distance_to(node.global_position) < from.distance_to(best.global_position)):
			best = node
	return best


## `count` of the stage's soldiers (its leaned pool, or the district's), from `rng`.
func _men(count: int, rng: RandomNumberGenerator) -> Array[StringName]:
	var pool: Dictionary = stage.get("pool", DistrictData.get_district(raid.district).get("pool", {&"footman": 1}))
	pool = RaidGenerator.without_tallow(pool, Campaign.has_deal(&"tallow"))
	var ids: Array[StringName] = []
	for i in count:
		ids.append(RaidGenerator._weighted(pool, rng))
	return ids


## Where men come in from: the opening toward the officer's yard (the way on), as in the pens.
func _way_on() -> Array[Vector3]:
	var points: Array[Vector3] = []
	if section.links.size() < 2:
		points.assign(section.spawns)
		return points
	var out := Vector3(section.links[1].x, 0, section.links[1].y)
	var across := Vector3(-out.z, 0, out.x)
	for offset: float in [-1.6, 1.6, 0.0]:
		points.append(section.global_position + out * 9.5 + across * offset)
	return points


## The way you came in, as world points from `from` out of the section (the saved go this way).
func _way_out(from: Vector3) -> Array[Vector3]:
	var way_in: Vector2i = section.links[0] if not section.links.is_empty() else Vector2i(0, 1)
	var out := Vector3(way_in.x, 0, way_in.y)
	var centre: Vector3 = section.global_position
	var route: Array[Vector3] = [Vector3(from.x, 0, from.z) + (centre - from).normalized() * 2.5, centre + out * 11.5, centre + out * 16.0]
	return route


## A townsman in plain shapes (Codex dresses them): body, head (hooded for the condemned), legs.
## Its feet are at its origin.
func _figure(parent: Node3D, cloth: Color, hooded := false) -> Node3D:
	var man := Node3D.new()
	man.name = "Figure"
	parent.add_child(man)
	WorldThings._mesh(man, Vector3(0.48, 0.72, 0.3), Vector3(0, 1.06, 0), cloth)
	WorldThings._mesh(man, Vector3(0.28, 0.3, 0.28), Vector3(0, 1.6, 0), SACKING if hooded else SKIN)
	WorldThings._mesh(man, Vector3(0.42, 0.7, 0.26), Vector3(0, 0.35, 0), cloth.darkened(0.4))
	# Arms down the sides.
	for side: float in [-0.3, 0.3]:
		WorldThings._mesh(man, Vector3(0.12, 0.62, 0.14), Vector3(side, 1.08, 0), cloth.darkened(0.15))
	return man


## A name over someone's head, like a lieutenant's.
func _tag(parent: Node3D, words: String, height: float) -> Label3D:
	var tag := Label3D.new()
	tag.text = words
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.pixel_size = 0.005
	tag.font_size = 36
	tag.outline_size = 10
	tag.modulate = Color(0.89, 0.84, 0.71)
	tag.position = Vector3(0, height, 0)
	parent.add_child(tag)
	return tag


## Walks `who` along `route` (world points) at `speed`, then hides it.
func _walk_off(who: Node3D, route: Array[Vector3], speed: float) -> void:
	var tween := create_tween()
	var at := who.global_position
	for point: Vector3 in route:
		var to := Vector3(point.x, at.y, point.z)
		var flat := Vector3(to.x - at.x, 0, to.z - at.z)
		if flat.length() > 0.05:
			tween.tween_callback(func() -> void:
				if is_instance_valid(who):
					who.rotation.y = atan2(flat.x, flat.z))
		tween.tween_property(who, "global_position", to, flat.length() / speed)
		at = to
	tween.tween_callback(func() -> void:
		if is_instance_valid(who):
			who.visible = false)
