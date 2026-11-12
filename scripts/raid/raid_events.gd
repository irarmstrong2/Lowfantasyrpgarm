extends Node
## One thing that happens during a raid (some raids, from the raid's seed), on top of its job:
##   "bell":     reach the job and an alarm bell starts; cut its rope (in the job's section) within
##               BELL_TIME or the garrison sends REINFORCEMENTS more men to the officer's yard.
##   "patrol":   a while after the job is done, a patrol comes on you where you stand.
##   "prisoner": a man chained in one of the fights; cut him loose and, if you get out, the people
##               hear of it (Raid.prisoner_freed: Campaign.finish_raid lifts their spirits).
## The raid adds it after the layout is built (raid.gd) and before the navmesh bakes.

const WorldThings := preload("res://scripts/raid/world_things.gd")

## The prisoner is cut loose: the post (the interactable) and its Man, sent once, before Man is
## queued for deletion, so art on him can be taken off first.
signal prisoner_released(body: StaticBody3D, man: Node3D)
const KINDS := ["bell", "patrol", "prisoner"]
## The chance a raid has an event at all.
const CHANCE := 0.6
const BELL_TIME := 60.0
const REINFORCEMENTS := 3
const PATROL_AFTER := 20.0
const PATROL := 2
const BELL_WARNINGS := [30.0, 10.0]
const ROPE := Color(0.62, 0.5, 0.3)
const IRON := Color(0.25, 0.24, 0.24)

var raid: Node3D
## The event this raid ("" for none); the raid (or a test) can set it before setup().
var kind := ""
## The bell-rope or the prisoner (an interactable), when the event has one.
var thing: Node3D
var bell_left := -1.0
var patrol_left := -1.0
var _warned := []
var _released := false


## The event for a raid's seed, or "".
static func pick(seed: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "raid event"])
	if rng.randf() >= CHANCE:
		return ""
	return KINDS[rng.randi_range(0, KINDS.size() - 1)]


func setup(owner_raid: Node3D, event: String) -> void:
	raid = owner_raid
	kind = event
	match kind:
		"bell":
			var job := _section("objective")
			var spot := _spot(job)
			if job and spot != Vector3.INF:
				thing = _rope([job, spot])
				thing.used.connect(_cut_rope)
				job.entered.connect(func(_s: Node3D) -> void: _ring(), CONNECT_ONE_SHOT)
			else:
				kind = ""
		"prisoner":
			var fights: Array = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "combat")
			for section: Node3D in fights:
				var spot := _spot(section)
				if spot != Vector3.INF:
					thing = _prisoner([section, spot])
					thing.used.connect(_free_prisoner)
					# Coming into his fight: the tip, the first time.
					section.entered.connect(func(_s: Node3D) -> void: Story.show_tip(&"prisoner"), CONNECT_ONE_SHOT)
					break
			if thing == null:
				kind = ""


func _process(delta: float) -> void:
	if not is_instance_valid(raid) or not raid.player.is_alive():
		return
	if bell_left > 0.0:
		bell_left -= delta
		for at: float in BELL_WARNINGS:
			if bell_left <= at and not at in _warned:
				_warned.append(at)
				raid.hud.show_message("The bell's still ringing: %d s till they come." % ceili(bell_left), 3.0)
		if bell_left <= 0.0:
			_reinforce()
	if kind == "patrol":
		if patrol_left < 0.0 and raid.objective_done():
			patrol_left = PATROL_AFTER
		elif patrol_left > 0.0:
			patrol_left -= delta
			if patrol_left <= 0.0 and not _send_patrol():
				patrol_left = 2.0  # not somewhere a patrol can find you: try again shortly


## The bell: the garrison has been told.
func _ring() -> void:
	bell_left = BELL_TIME
	Sfx.play("door", thing.global_position)
	raid.hud.show_message("An alarm bell! Cut the bell-rope in %d s, or the garrison sends more men to the yard." % int(BELL_TIME), 6.0)
	Story.show_tip(&"bell")


func _cut_rope(_rope: Node3D) -> void:
	bell_left = -1.0
	kind = "cut"
	raid.hud.show_message("You cut the bell-rope. The bell stops.", 4.0)


## The bell rang out: more men in the officer's yard (waiting there, or in through its spawns).
func _reinforce() -> void:
	bell_left = -1.0
	if is_instance_valid(thing):
		thing.spent = true
	var yard := _section("officer")
	if yard == null:
		return
	var men: Array[StringName] = []
	for i in REINFORCEMENTS:
		men.append(_from_pool())
	# Into the yard's fight, through its door to wait with the posted men, or kept for when it springs.
	if yard.state in [yard.State.DORMANT, yard.State.FIGHTING]:
		yard.add_men(men)
	raid.hud.show_message("The bell's done its work: %d more men in the yard." % men.size(), 5.0)


## A patrol on you, if you're in a section that's clear (not mid-fight, not the yard).
func _send_patrol() -> bool:
	for section: Node3D in raid.sections:
		if section.kind in ["combat", "objective"] and section.state == section.State.CLEARED and _inside(section) and not section.spawns.is_empty():
			var men: Array[StringName] = []
			for i in PATROL:
				men.append(_from_pool())
			section.spawn_wave(men, section.spawns)
			raid.hud.show_message("A patrol comes on you!", 4.0)
			Story.show_tip(&"patrol")
			kind = "patrolled"
			return true
	return false


func _free_prisoner(_man: Node3D) -> void:
	if Raid.active:
		Raid.prisoner_freed = true
	raid.hud.show_message("\"They'd have hanged me Thursday.\" He's away into the alleys. Get out alive and the city will hear of it.", 6.0)
	var man := thing.get_node_or_null("Man") as Node3D
	if man != null and not _released:
		_released = true
		prisoner_released.emit(thing, man)
	for child in thing.get_children():
		if child.name == "Man":
			child.queue_free()


func _from_pool() -> StringName:
	var pool: Dictionary = DistrictData.get_district(raid.district).get("pool", {&"footman": 1})
	var ids := RaidGenerator.without_tallow(pool, Campaign.has_deal(&"tallow")).keys()
	return ids[randi() % ids.size()]


func _section(section_kind: String) -> Node3D:
	for section: Node3D in raid.sections:
		if section.kind == section_kind:
			return section
	return null


func _inside(section: Node3D) -> bool:
	var off: Vector3 = raid.player.global_position - section.global_position
	return absf(off.x) < RaidGenerator.CELL * 0.5 and absf(off.z) < RaidGenerator.CELL * 0.5


## An open floor spot in `section` (its template's, as world_things picks them), not one the
## world's things already stand on.
func _spot(section: Node3D) -> Vector3:
	if section == null:
		return Vector3.INF
	var index: int = raid.sections.find(section)
	var cell: Dictionary = raid.layout.cells[index]
	var spots: Array = WorldThings.open_spots(SectionTemplates.TEMPLATES[cell.template])
	var taken := []
	for node: Node in section.get_children():
		# The world's things, and the street's people and dressing (street_life.gd).
		if (node is StaticBody3D and node.has_method("can_interact")) or node.is_in_group(&"street_life"):
			taken.append((node as Node3D).position)
	for local: Vector3 in spots:
		if taken.all(func(p: Vector3) -> bool: return p.distance_to(local) > 2.0):
			return local
	return Vector3.INF


## The bell-rope: a post with a bell hung off it and the rope down to where you can reach.
func _rope(spot: Array) -> StaticBody3D:
	var body := WorldThings._thing(spot, "Cut the bell-rope", Vector3(0.6, 2.6, 0.6))
	WorldThings._mesh(body, Vector3(0.18, 2.8, 0.18), Vector3(0, 1.4, 0), Color(0.36, 0.24, 0.14))
	WorldThings._mesh(body, Vector3(0.9, 0.12, 0.12), Vector3(0.4, 2.7, 0), Color(0.36, 0.24, 0.14))
	var bell := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.12
	cone.bottom_radius = 0.3
	cone.height = 0.4
	cone.material = WorldThings._material(IRON)
	bell.mesh = cone
	bell.position = Vector3(0.75, 2.4, 0)
	body.add_child(bell)
	WorldThings._mesh(body, Vector3(0.04, 1.6, 0.04), Vector3(0.75, 1.4, 0), ROPE)
	return body


## The prisoner: a man in chains against a post (a plain figure for now).
func _prisoner(spot: Array) -> StaticBody3D:
	var body := WorldThings._thing(spot, "Cut the prisoner loose", Vector3(0.8, 1.8, 0.8))
	WorldThings._mesh(body, Vector3(0.2, 2.2, 0.2), Vector3(0, 1.1, -0.25), Color(0.36, 0.24, 0.14))
	var man := Node3D.new()
	man.name = "Man"
	body.add_child(man)
	WorldThings._mesh(man, Vector3(0.5, 0.8, 0.3), Vector3(0, 0.9, 0), Color(0.42, 0.38, 0.32))
	WorldThings._mesh(man, Vector3(0.3, 0.3, 0.3), Vector3(0, 1.5, 0), Color(0.62, 0.5, 0.42))
	WorldThings._mesh(man, Vector3(0.45, 0.5, 0.3), Vector3(0, 0.25, 0), Color(0.3, 0.27, 0.24))
	WorldThings._mesh(man, Vector3(0.7, 0.06, 0.06), Vector3(0, 1.15, -0.1), IRON)
	return body
