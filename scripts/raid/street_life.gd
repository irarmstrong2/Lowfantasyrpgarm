extends RefCounted
## The city's people and the marks of the occupation in a raid, placed after the layout is built
## and before the navmesh bakes, from the raid's seed (as world_things.gd does):
## - Townsfolk: two to four people of the district's own sort (dockfolk, tradesfolk, servants,
##   prisoners) standing about in the fight sections and quiet rooms. No AI and no collision: they
##   never take part. When their section's fight starts they cower, or run for an opening and are
##   gone. In a freed or contested district there are a few more, they stay, and one of them may
##   have a word for you. In a contested district one of them helps: once a raid, when you're
##   hurt below half near them, they throw a stone that staggers the nearest soldier.
## - Occupied districts: a gibbet with a hanged man in one section, the Varn's edict boards, and
##   a barricade or a burned cart. Freed districts instead: the uprising's mark chalked on a wall
##   and its green banner.
## Solid things stand on open tiles with clear neighbours (WorldThings.open_spots) and their
## colliders are nav sources, so the navmesh routes round them. Plain shapes and kit pieces for
## now; Codex dresses them.

const WorldThings := preload("res://scripts/raid/world_things.gd")
const KIT_SCALE := 0.75
const TOWN_SCALE := 3.0
const MODEL_SCALE := 0.75
## How many people: [occupied], [freed or contested].
const FOLK_COUNT := Vector2i(2, 4)
const FOLK_COUNT_FREE := Vector2i(4, 6)
const PER_SECTION := 2
## How far a person stands from a solid thing, or from another person.
const CLEARANCE := 1.8
const WOOD := Color(0.36, 0.24, 0.14)
const PAPER := Color(0.82, 0.76, 0.62)
const SEAL := Color(0.5, 0.08, 0.06)
const ROPE := Color(0.55, 0.45, 0.28)
const CHAR := Color(0.11, 0.09, 0.08)
const CHALK := Color(0.86, 0.84, 0.77)
const UPRISING := Color(0.2, 0.32, 0.17)
## How the hanged man's lying pose is stood up under the rope's end.
const HANG_TILT := PI * 0.5
const HANG_AT := Vector3(0, -1.45, 0)

## Who lives in each part of the city: [model, parts to hide, tint]. Drab, no weapons.
const FOLK := {
	# The Waterside: dockers, net-menders, fishwives.
	1: [["res://assets/characters/Barbarian.glb", ["Barbarian_Hat", "Barbarian_Cape"], Color(0.65, 0.6, 0.52)],
		["res://assets/characters/Rogue.glb", ["Rogue_Cape"], Color(0.62, 0.61, 0.57)],
		["res://assets/characters/Rogue_Hooded.glb", ["Rogue_Cape"], Color(0.57, 0.59, 0.55)]],
	# Low Town: tanners, chandlers, weavers.
	2: [["res://assets/characters/Rogue_Hooded.glb", ["Rogue_Cape"], Color(0.72, 0.64, 0.55)],
		["res://assets/characters/Mage.glb", ["Mage_Hat", "Mage_Cape"], Color(0.65, 0.6, 0.52)],
		["res://assets/characters/Barbarian.glb", ["Barbarian_Hat", "Barbarian_Cape"], Color(0.7, 0.65, 0.59)]],
	# The Terraces: house servants, grooms, clerks' boys.
	3: [["res://assets/characters/Mage.glb", ["Mage_Hat", "Mage_Cape"], Color(0.86, 0.83, 0.78)],
		["res://assets/characters/Rogue.glb", ["Rogue_Cape"], Color(0.81, 0.78, 0.74)]],
	# The Citadel: prisoners in grey, and the servants who keep the halls.
	4: [["res://assets/characters/Barbarian.glb", ["Barbarian_Hat", "Barbarian_Cape"], Color(0.6, 0.6, 0.6)],
		["res://assets/characters/Mage.glb", ["Mage_Hat", "Mage_Cape"], Color(0.75, 0.74, 0.72)],
		["res://assets/characters/Rogue.glb", ["Rogue_Cape"], Color(0.57, 0.57, 0.59)]],
}
## What one of them says in a freed or contested district, by tier: thanks, or a warning.
const LINES := {
	1: ["The boats go out again. That's your doing.", "They hanged my brother on the quay. Get the rest.",
		"Watch the warehouse roofs. They keep bows up there.", "We'll mend the nets. You mend the city."],
	2: ["First honest week's work in a year.", "They'll come back. Be ready when they do.",
		"My shop's open again. I owe you a meal.", "Soldiers in the next street. Three of them."],
	3: ["Six years I blacked their boots. No more.", "The master's fled. The house is ours now.",
		"They keep men in the cellars up the hill.", "Careful. Not everyone up here is glad you came."],
	4: ["They let us out. I'd stopped counting the days.", "I haven't seen the sky since spring.",
		"The guard changes at the bell. Go then.", "Don't trust the stewards. They sold us."],
}
## What the Varn post (the heading on an edict board), and what the uprising chalks up.
const EDICTS := ["BY ORDER", "CURFEW", "WANTED", "LEVY"]
const SLOGANS := ["THE CITY IS OURS", "WE REMEMBER", "NO MORE TITHES", "STILL HERE"]
## What the helper in a contested district shouts as the stone flies.
const STONE_LINES := ["Not in our street, you Varn bastard!", "That's for my brother!",
	"Get up! Get up, they're only men!", "We're done being quiet!"]


## Places them under `raid`'s sections and returns
## {"townsfolk": [people], "dressing": [nodes], "gibbet": node or null, "freed": bool,
## "helper": the person who'll throw a stone (contested districts only) or null}.
## `world` is WorldThings.place's result: its things keep their spots.
static func place(raid: Node3D, layout: Dictionary, sections: Array, templates: Dictionary, seed: int, world := {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "street life"])
	var district: StringName = layout.district
	var tier := clampi(int(DistrictData.get_district(district).get("tier", 1)), 1, 4)
	var freed: bool = (Campaign.hold.has(district) and Campaign.is_free(district)) or Campaign.is_contested(district)
	var out := {"townsfolk": [], "dressing": [], "gibbet": null, "freed": freed, "helper": null}
	# Taken spots: [section, local position] of everything standing already.
	var taken: Array = []
	for thing: Node3D in [world.get("board"), world.get("satchel"), world.get("event_thing")] + world.get("crates", []):
		if is_instance_valid(thing):
			taken.append([thing.get_parent(), thing.position])

	# The solid things, on open tiles with clear neighbours in the fight sections.
	var spots: Array = []
	for i in layout.cells.size():
		if layout.cells[i].kind == "combat":
			for local: Vector3 in WorldThings.open_spots(templates[layout.cells[i].template]):
				spots.append([sections[i], local])
	WorldThings._shuffle(spots, rng)
	var used := {}
	if freed:
		var mark := _chalk_mark(layout, sections, templates, rng)
		if mark:
			out.dressing.append(mark)
		var spot := _take(spots, used, taken)
		if not spot.is_empty():
			out.dressing.append(_banner(spot, rng))
	else:
		var spot := _take(spots, used, taken)
		if not spot.is_empty():
			out.gibbet = _gibbet(spot, tier, rng)
			out.dressing.append(out.gibbet)
		for e in rng.randi_range(1, 2):
			spot = _take(spots, used, taken)
			if not spot.is_empty():
				out.dressing.append(_edict_board(spot, rng))
		spot = _take(spots, used, taken)
		if not spot.is_empty():
			out.dressing.append(_barricade(spot, rng) if rng.randf() < 0.5 else _burned_cart(spot, rng))

	# The people: on any floor tile clear of the openings and of what stands there, in the fight
	# sections and the quiet rooms.
	var floor: Array = []
	for i in layout.cells.size():
		if layout.cells[i].kind in ["combat", "quiet"]:
			for local: Vector3 in floor_spots(templates[layout.cells[i].template]):
				floor.append([sections[i], local])
	WorldThings._shuffle(floor, rng)
	var count := rng.randi_range(FOLK_COUNT_FREE.x, FOLK_COUNT_FREE.y) if freed else rng.randi_range(FOLK_COUNT.x, FOLK_COUNT.y)
	var per_section := {}
	var looks: Array = FOLK[tier]
	var lines: Array = LINES[tier]
	for spot: Array in floor:
		if out.townsfolk.size() >= count:
			break
		if int(per_section.get(spot[0], 0)) >= PER_SECTION or not _clear(spot, taken):
			continue
		per_section[spot[0]] = int(per_section.get(spot[0], 0)) + 1
		taken.append(spot)
		var person := _person(spot, looks[rng.randi_range(0, looks.size() - 1)], rng)
		person.stays = freed
		person.flees = rng.randf() < 0.5
		# One of them (in a freed district) has a word for you.
		if freed and out.townsfolk.is_empty():
			person.line = lines[rng.randi_range(0, lines.size() - 1)]
		(spot[0] as Node3D).entered.connect(person.react)
		out.townsfolk.append(person)
	# In a contested district one of them, standing in a fight section, has had enough: once a
	# raid, when you're hurt below half near them, they throw a stone.
	if Campaign.is_contested(district):
		for person: Townsperson in out.townsfolk:
			if person.section.kind == "combat":
				person.stone_line = STONE_LINES[rng.randi_range(0, STONE_LINES.size() - 1)]
				out.helper = person
				break
	return out


## Floor tiles a person can stand on: open ('.'), off the openings' lanes, not by a fountain.
## People don't collide, so walls and props beside them are fine.
static func floor_spots(template: Dictionary) -> Array:
	var rows: Array = template.rows
	var out := []
	for y in range(1, 7):
		for x in range(1, 7):
			if rows[y][x] != ".":
				continue
			if (x in [3, 4] and y in [1, 6]) or (y in [3, 4] and x in [1, 6]):
				continue
			var by_fountain := false
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if rows[y + dy][x + dx] == "F":
						by_fountain = true
			if not by_fountain:
				out.append(Vector3(-12.0 + 3.0 * (x + 0.5), 0.0, -12.0 + 3.0 * (y + 0.5)))
	return out


## The next free spot, in a section with no dressing yet where it can.
static func _take(spots: Array, used: Dictionary, taken: Array) -> Array:
	var fallback := -1
	for i in spots.size():
		if not _clear(spots[i], taken, 2.5):
			continue
		if not used.has(spots[i][0]):
			used[spots[i][0]] = true
			taken.append(spots[i])
			return spots.pop_at(i)
		if fallback < 0:
			fallback = i
	if fallback < 0:
		return []
	taken.append(spots[fallback])
	return spots.pop_at(fallback)


static func _clear(spot: Array, taken: Array, distance := CLEARANCE) -> bool:
	return taken.all(func(other: Array) -> bool: return other[0] != spot[0] or (other[1] as Vector3).distance_to(spot[1]) >= distance)


# --- The people -------------------------------------------------------------------

static func _person(spot: Array, look: Array, rng: RandomNumberGenerator) -> Townsperson:
	var person := Townsperson.new()
	person.name = "Townsperson"
	person.model = load(look[0])
	person.hidden_parts = PackedStringArray(look[1])
	person.tint = (look[2] as Color).darkened(rng.randf_range(0.0, 0.12))
	person.costume = &"townsfolk"
	person.section = spot[0]
	person.scale = Vector3.ONE * MODEL_SCALE
	person.position = spot[1] + Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(-0.6, 0.6))
	# Facing the camera's side of the street, more or less (it looks from the south-east).
	person.rotation.y = rng.randf_range(-0.4, 1.9)
	person.add_to_group("townsfolk")
	person.add_to_group("street_life")
	(spot[0] as Node3D).add_child(person)
	return person


## One of the city's people: stands about; when their section's fight starts they cower or run
## for an opening and are gone. In a freed district they stay and look on. Never takes part.
class Townsperson extends "res://scripts/character_model.gd":
	const RUN := 4.2
	## Seconds before a runner who hasn't reached the opening slips away anyway.
	const RUN_TIME := 6.0
	## How near the player (and the soldier to the player) must be for the helper's stone.
	const STONE_RANGE := 10.0

	var section: Node3D
	## A freed or contested district: they stay where they are.
	var stays := false
	## In a fight: run for it (else cower).
	var flees := false
	## Said once as you come into their section (freed districts), or "".
	var line := ""
	## &"idle", &"watching", &"cowering", &"fleeing" or &"gone".
	var state := &"idle"
	## The helper (contested districts): what they shout as they throw, or "" for everyone else.
	var stone_line := ""
	var thrown := false
	var _route: Array[Vector3] = []
	var _running := 0.0

	func react(_section: Node3D = null) -> void:
		if state != &"idle":
			return
		var player := get_tree().get_first_node_in_group("player") as Node3D
		var from: Vector3 = player.global_position if player else section.global_position
		var fight: bool = not section.enemy_ids.is_empty()
		if stays or not fight:
			_face(from - global_position)
			state = &"watching"
			if line != "":
				Fx.bark(global_position + Vector3(0, 2.1, 0), line)
			return
		if flees and _plan_escape():
			state = &"fleeing"
		else:
			_cower(from)

	func _face(direction: Vector3) -> void:
		if Vector2(direction.x, direction.z).length() > 0.01:
			rotation.y = atan2(direction.x, direction.z)

	## Down on the ground with their back to it, hands over their head.
	func _cower(from: Vector3) -> void:
		state = &"cowering"
		_face(global_position - from)
		if _player.has_animation("Sit_Floor_Idle"):
			_player.get_animation("Sit_Floor_Idle").loop_mode = Animation.LOOP_LINEAR
			var loco: AnimationNodeBlendSpace2D = _tree.tree_root.get_node("loco")
			var idle := AnimationNodeAnimation.new()
			idle.animation = "Sit_Floor_Idle"
			loco.set_blend_point_node(0, idle)
		if _player.has_animation("Sit_Floor_Down"):
			play_action("Sit_Floor_Down")

	## The nearest opening that isn't the way the player came in, along the navmesh.
	func _plan_escape() -> bool:
		var exits: Array[Vector3] = []
		for dir: Vector2i in section.links:
			exits.append(section.global_position + Vector3(dir.x, 0, dir.y) * (RaidGenerator.CELL * 0.5 - 1.0))
		if exits.size() > 1:
			exits.remove_at(0)
		if exits.is_empty():
			return false
		exits.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(global_position) < b.distance_to(global_position))
		var map := get_world_3d().navigation_map
		var path := NavigationServer3D.map_get_path(map, global_position, exits[0], true)
		_route.assign(path if not path.is_empty() else PackedVector3Array([exits[0]]))
		return true

	## The helper's stone: once, when the player is below half health within STONE_RANGE of them
	## and a soldier is alive nearby, the nearest soldier to the player staggers.
	func _watch_for_stone() -> void:
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player == null or float(player.health) >= float(player.max_health) * 0.5 or float(player.health) <= 0.0:
			return
		if player.global_position.distance_to(global_position) > STONE_RANGE:
			return
		var nearest: Node3D = null
		for enemy: Node in get_tree().get_nodes_in_group("enemies"):
			if not enemy is Node3D or not enemy.has_method("stagger") or (enemy.has_method("is_alive") and not enemy.is_alive()):
				continue
			var far: float = (enemy as Node3D).global_position.distance_to(player.global_position)
			if far <= STONE_RANGE and (nearest == null or far < nearest.global_position.distance_to(player.global_position)):
				nearest = enemy
		if nearest == null:
			return
		thrown = true
		_face(nearest.global_position - global_position)
		nearest.stagger(Vector3.ZERO, 1.5)
		Fx.bark(global_position + Vector3(0, 2.1, 0), stone_line)
		_stone_flight(nearest.global_position)

	## A plain stone arcing to where the soldier stood (the stagger has already landed).
	func _stone_flight(to: Vector3) -> void:
		var stone := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.09
		ball.height = 0.16
		stone.mesh = ball
		get_parent().add_child(stone)
		var from := global_position + Vector3(0, 1.6, 0)
		stone.global_position = from
		var arc := func(t: float) -> void:
			if is_instance_valid(stone):
				stone.global_position = from.lerp(to + Vector3(0, 1.2, 0), t) + Vector3(0, sin(t * PI) * 1.2, 0)
		var flight := stone.create_tween()
		flight.tween_method(arc, 0.0, 1.0, 0.35)
		flight.tween_callback(stone.queue_free)

	func _process(delta: float) -> void:
		super(delta)
		if stone_line != "" and not thrown and state != &"gone":
			_watch_for_stone()
		if state != &"fleeing":
			return
		_running += delta
		while not _route.is_empty() and Vector2(_route[0].x - global_position.x, _route[0].z - global_position.z).length() < 0.3:
			_route.remove_at(0)
		if _route.is_empty() or _running > RUN_TIME:
			state = &"gone"
			visible = false
			queue_free()
			return
		var to := _route[0] - global_position
		to.y = 0.0
		global_position += to.normalized() * minf(RUN * delta, to.length())
		_face(to)
		set_move_speed(RUN)


# --- Occupied districts -------------------------------------------------------------

static func _body(spot: Array, size: Vector3, offset := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.add_to_group("nav_source")
	body.add_to_group("street_life")
	body.position = spot[1]
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = offset + Vector3(0, size.y * 0.5, 0)
	body.add_child(shape)
	(spot[0] as Node3D).add_child(body)
	return body


## A gibbet: a post, a braced beam, and a man hanged off it with a board round his neck.
static func _gibbet(spot: Array, tier: int, rng: RandomNumberGenerator) -> StaticBody3D:
	var body := _body(spot, Vector3(1.7, 3.3, 0.6), Vector3(0.05, 0, 0))
	body.name = "Gibbet"
	body.rotation.y = rng.randf_range(-0.35, 0.35)
	WorldThings._mesh(body, Vector3(0.24, 3.4, 0.24), Vector3(-0.6, 1.7, 0), WOOD.darkened(0.25))
	WorldThings._mesh(body, Vector3(1.6, 0.2, 0.2), Vector3(0.05, 3.3, 0), WOOD.darkened(0.25))
	var brace := MeshInstance3D.new()
	var brace_box := BoxMesh.new()
	brace_box.size = Vector3(0.12, 0.9, 0.12)
	brace_box.material = WorldThings._material(WOOD.darkened(0.3))
	brace.mesh = brace_box
	brace.position = Vector3(-0.33, 2.98, 0)
	brace.rotation.z = -PI * 0.25
	body.add_child(brace)
	WorldThings._mesh(body, Vector3(0.45, 0.12, 0.45), Vector3(-0.6, 0.06, 0), WOOD.darkened(0.35))
	# The hanged man turns slowly on the rope.
	var pivot := Node3D.new()
	pivot.name = "Hanged"
	pivot.position = Vector3(0.5, 3.2, 0)
	body.add_child(pivot)
	WorldThings._mesh(pivot, Vector3(0.04, 0.75, 0.04), Vector3(0, -0.37, 0), ROPE)
	var looks: Array = FOLK[tier]
	var look: Array = looks[rng.randi_range(0, looks.size() - 1)]
	var dead: Node3D = load("res://scripts/character_model.gd").new()
	dead.model = load(look[0])
	dead.hidden_parts = PackedStringArray(look[1])
	dead.tint = (look[2] as Color).darkened(0.25)
	dead.costume = &"hanged"
	# The kit's lying pose (arms down, limp), stood upright: he hangs.
	dead.idle_animation = "Lie_Pose"
	dead.scale = Vector3.ONE * MODEL_SCALE
	dead.rotation.x = HANG_TILT
	dead.position = HANG_AT
	pivot.add_child(dead)
	# The Varn's word for him.
	var board := Node3D.new()
	board.position = Vector3(0, -1.4, 0.26)
	pivot.add_child(board)
	WorldThings._mesh(board, Vector3(0.5, 0.26, 0.03), Vector3.ZERO, PAPER.darkened(0.3))
	board.add_child(_words("TRAITOR", Vector3(0, 0, 0.02), 0.0024, Color(0.12, 0.08, 0.06)))
	var sway := pivot.create_tween().set_loops()
	sway.tween_property(pivot, "rotation:y", 0.35, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sway.tween_property(pivot, "rotation:y", -0.35, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return body


## A Varn edict board: the notice board's look, its sheets sealed in red, a heading over them.
static func _edict_board(spot: Array, rng: RandomNumberGenerator) -> StaticBody3D:
	var body := _body(spot, Vector3(1.6, 2.0, 0.3))
	body.name = "EdictBoard"
	body.rotation.y = rng.randf_range(-0.5, 0.5)
	for side in [-0.7, 0.7]:
		WorldThings._mesh(body, Vector3(0.12, 2.0, 0.12), Vector3(side, 1.0, 0), WOOD)
	WorldThings._mesh(body, Vector3(1.6, 0.9, 0.08), Vector3(0, 1.45, 0), WOOD.darkened(0.2))
	for i in 3:
		var x := -0.48 + 0.48 * i
		WorldThings._mesh(body, Vector3(0.36, 0.46, 0.02), Vector3(x, 1.4 + 0.04 * (i % 2), 0.05), PAPER.darkened(0.08 * i))
		WorldThings._mesh(body, Vector3(0.08, 0.08, 0.02), Vector3(x, 1.22 + 0.04 * (i % 2), 0.065), SEAL)
	body.add_child(_words(EDICTS[rng.randi_range(0, EDICTS.size() - 1)], Vector3(0, 1.8, 0.05), 0.0045, PAPER))
	return body


## A barricade across the street: a timber barrier, broken furniture and a crate.
static func _barricade(spot: Array, rng: RandomNumberGenerator) -> StaticBody3D:
	var body := _body(spot, Vector3(2.6, 1.0, 0.8))
	body.name = "Barricade"
	body.rotation.y = 0.0 if rng.randf() < 0.5 else PI * 0.5
	_kit(body, "res://assets/dungeon/barrier.gltf.glb", KIT_SCALE * 0.85, Vector3.ZERO, 0.0)
	_kit(body, "res://assets/dungeon/table_medium_broken.gltf.glb", KIT_SCALE * 0.6, Vector3(-0.8, 0, 0.2), 0.4)
	_kit(body, "res://assets/dungeon/box_small.gltf.glb", KIT_SCALE, Vector3(0.7, 0, 0.3), 0.3)
	return body


## A cart burned where it stood, blackened and down on one side.
static func _burned_cart(spot: Array, rng: RandomNumberGenerator) -> StaticBody3D:
	var body := _body(spot, Vector3(2.0, 1.2, 2.9))
	body.name = "BurnedCart"
	body.rotation.y = rng.randf_range(-0.3, 0.3)
	var cart := _kit(body, "res://assets/town/cart.glb", TOWN_SCALE * 0.72, Vector3.ZERO, 0.0)
	cart.rotation.z = 0.12
	var charred := WorldThings._material(CHAR)
	for mesh: MeshInstance3D in cart.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = charred
	var wreckage := _kit(body, "res://assets/dungeon/table_medium_broken.gltf.glb", KIT_SCALE * 0.6, Vector3(0.6, 0, 1.1), 1.2)
	for mesh: MeshInstance3D in wreckage.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = charred
	return body


static func _kit(parent: Node3D, path: String, size: float, at: Vector3, yaw: float) -> Node3D:
	var piece: Node3D = load(path).instantiate()
	piece.scale = Vector3.ONE * size
	piece.position = at
	piece.rotation.y = yaw
	parent.add_child(piece)
	return piece


# --- Freed districts -----------------------------------------------------------------

## The uprising's banner on a pole: green cloth with the mark on it.
static func _banner(spot: Array, rng: RandomNumberGenerator) -> StaticBody3D:
	var body := _body(spot, Vector3(0.4, 3.0, 0.4))
	body.name = "UprisingBanner"
	body.rotation.y = rng.randf_range(-0.4, 0.4)
	WorldThings._mesh(body, Vector3(0.14, 3.6, 0.14), Vector3(0, 1.8, 0), WOOD.darkened(0.2))
	WorldThings._mesh(body, Vector3(1.2, 0.08, 0.08), Vector3(0, 3.45, 0.06), WOOD.darkened(0.2))
	WorldThings._mesh(body, Vector3(1.05, 1.6, 0.03), Vector3(0, 2.6, 0.1), UPRISING)
	body.add_child(_mark(Vector3(0, 2.65, 0.125), 0.55))
	return body


## The uprising's mark chalked on a wall the camera can see (a building's south face, or the tall
## north or west wall), with a few words under it; failing a wall, on the ground.
static func _chalk_mark(layout: Dictionary, sections: Array, templates: Dictionary, rng: RandomNumberGenerator) -> Node3D:
	var cells: Array = []
	for i in layout.cells.size():
		if layout.cells[i].kind == "combat":
			cells.append(i)
	WorldThings._shuffle(cells, rng)
	var positions := {}
	for cell: Dictionary in layout.cells:
		positions[cell.pos] = true
	for i: int in cells:
		var cell: Dictionary = layout.cells[i]
		var rows: Array = templates[cell.template].rows
		var walls: Array = []  # [local position on the face, yaw]
		for y in range(0, 7):
			for x in range(1, 7):
				if rows[y][x] in ["#", "H"] and rows[y + 1][x] == ".":
					walls.append([Vector3(-12.0 + 3.0 * (x + 0.5), 1.6, -12.0 + 3.0 * (y + 1) + 0.03), 0.0])
		if walls.is_empty() and not positions.has(cell.pos + Vector2i(0, -1)):
			for x in [1, 2, 5, 6]:
				if rows[0][x] == ".":
					walls.append([Vector3(-12.0 + 3.0 * (x + 0.5), 1.6, -12.0 + 0.45), 0.0])
		if walls.is_empty() and not positions.has(cell.pos + Vector2i(-1, 0)):
			for y in [1, 2, 5, 6]:
				if rows[y][0] == ".":
					walls.append([Vector3(-12.0 + 0.45, 1.6, -12.0 + 3.0 * (y + 0.5)), PI * 0.5])
		if walls.is_empty():
			continue
		var wall: Array = walls[rng.randi_range(0, walls.size() - 1)]
		var mark := Node3D.new()
		mark.name = "ChalkMark"
		mark.add_to_group("street_life")
		mark.position = wall[0]
		mark.rotation.y = wall[1]
		mark.add_child(_mark(Vector3(0, 0.15, 0), 0.9))
		mark.add_child(_words(SLOGANS[rng.randi_range(0, SLOGANS.size() - 1)], Vector3(0, -0.55, 0), 0.006, CHALK))
		(sections[i] as Node3D).add_child(mark)
		return mark
	return null


## The mark: a stroke rising through a broken bar, with its head like an arrow. `size` in metres.
static func _mark(at: Vector3, size: float) -> Node3D:
	var mark := Node3D.new()
	mark.position = at
	var strokes := [
		[Vector2(0.0, 0.05), Vector2(0.07, 0.9), 0.0],
		[Vector2(-0.13, 0.34), Vector2(0.07, 0.42), -0.75],
		[Vector2(0.13, 0.34), Vector2(0.07, 0.42), 0.75],
		[Vector2(-0.26, -0.28), Vector2(0.3, 0.07), 0.08],
		[Vector2(0.26, -0.3), Vector2(0.3, 0.07), -0.1],
	]
	var material := WorldThings._material(CHALK)
	material.emission_enabled = true
	material.emission = CHALK
	material.emission_energy_multiplier = 0.15
	for stroke: Array in strokes:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(stroke[1].x * size, stroke[1].y * size, 0.01)
		box.material = material
		mesh.mesh = box
		mesh.position = Vector3(stroke[0].x * size, stroke[0].y * size, 0)
		mesh.rotation.z = stroke[2]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.add_child(mesh)
	return mark


static func _words(text: String, at: Vector3, pixel: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.pixel_size = pixel
	label.font_size = 48
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.shaded = true
	return label
