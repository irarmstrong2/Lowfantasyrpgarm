extends "res://scripts/raid/rebel_job.gd"
## Feed the bread line: a Varn granary (or ration store, or larder: the stage's "thing", one of
## them its "one") with three stores to break open with E. Each one brings the quartermaster's
## men down on you, WAVE of them in from the way on. Done once all three are open and the
## section is clear: the yard opens. A won raid lifts the people and raises Notice (they'll know
## who did it); a lost one, once a store was opened, hangs people for the flour (rebellion.gd).

const WAVE := 2
const SACK := Color(0.66, 0.6, 0.47)
const FLOUR := Color(0.86, 0.83, 0.76)
## The Varn seal on the sacks.
const SEAL := Color(0.62, 0.45, 0.18)

var stores: Array[Node3D] = []
var opened := 0
var started := false
var _rng := RandomNumberGenerator.new()


func _kind() -> StringName:
	return &"bread"


func one() -> String:
	return stage.get("one", "the flour store")


func _build() -> void:
	_rng.seed = hash([raid.raid_seed, "bread"])
	for at: Vector3 in spots():
		var store := WorldThings._thing([section, at], "Break open %s" % one(), Vector3(1.6, 1.2, 1.4))
		store.name = "Store%d" % stores.size()
		WorldThings._mesh(store, Vector3(1.7, 0.14, 1.5), Vector3(0, 0.07, 0), WOOD.darkened(0.2))
		for x: float in [-0.4, 0.4]:
			for z: float in [-0.35, 0.35]:
				WorldThings._mesh(store, Vector3(0.7, 0.42, 0.62), Vector3(x, 0.35, z), SACK.darkened(absf(x + z) * 0.1))
		var top := Node3D.new()
		top.name = "Top"
		store.add_child(top)
		for x: float in [-0.35, 0.35]:
			WorldThings._mesh(top, Vector3(0.68, 0.4, 0.6), Vector3(x, 0.78, 0), SACK)
			WorldThings._mesh(top, Vector3(0.2, 0.12, 0.61), Vector3(x, 0.8, 0), SEAL)
		store.used.connect(_open_store)
		stores.append(store)
	section.entered.connect(func(_s: Node3D) -> void: started = true)
	section.cleared.connect(func(_s: Node3D) -> void: _check_done())
	_record({"kind": "bread", "district": raid.district, "opened": 0, "place": place(),
		"won": stage.get("won", ""), "lost": stage.get("lost", ""), "rumour": stage.get("won_rumour", "")})


func order() -> String:
	return stage.get("order", "Break open " + thing())


## A store broken open: the sacks spill, and the quartermaster's men come.
func _open_store(store: Node3D) -> void:
	opened += 1
	store.get_node("Top").visible = false
	var spill := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.1
	disc.bottom_radius = 1.1
	disc.height = 0.01
	disc.material = WorldThings._material(FLOUR)
	spill.mesh = disc
	spill.position = Vector3(0.2, 0.13, 0.9)
	store.add_child(spill)
	Sfx.play("wall_slam", store.global_position)
	section.spawn_wave(_men(WAVE, _rng), _way_on())
	if opened < stores.size():
		raid.hud.show_message("%s is open, and the street's already at it. The quartermaster's men are coming.  (%d of %d)" % [DistrictOperation.label(one()), opened, stores.size()], 4.0)
	else:
		raid.hud.show_message("The last of it is open. Hold them off while the street carries it away.", 4.0)
	_record({"opened": opened})
	_check_done()


func _check_done() -> void:
	if opened >= stores.size() and section.state == section.State.CLEARED:
		_finish()


func line() -> Array:
	if not started and opened == 0:
		return ["Get to " + place(), ""]
	if opened < stores.size():
		return ["Break open " + thing(), "%d / %d" % [opened, stores.size()]]
	return ["Hold " + place(), "%d left" % section.living_count()]


func goal() -> Array:
	if section.state == section.State.DORMANT:
		return [section, DistrictOperation.label(place())]
	var store := next_thing(raid.player.global_position)
	return [store, DistrictOperation.label(one())] if store else []


func next_thing(from := Vector3.ZERO) -> Node3D:
	return _nearest(stores, from)


func doing() -> String:
	return "breaking open a store"


func done_line() -> String:
	return stage.get("done", "%s is empty, and the bread line is full." % DistrictOperation.label(place()))
