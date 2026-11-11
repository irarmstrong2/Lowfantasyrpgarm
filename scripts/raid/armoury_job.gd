extends "res://scripts/raid/rebel_job.gd"
## Arm the people: weapon racks (the stage's "thing", one of them its "one") to break open with
## E. The first one open brings the garrison back for them, WAVE men in from the way on, and
## another WAVE every WAVE_EVERY seconds (MAX_WAVES in all) while any rack is still shut: the
## quicker they're open, the fewer come. Done once every rack is open and the section is clear:
## the yard opens. A won raid lifts the people and makes the district's next reprisal less
## likely; a lost one, once a rack was opened, hangs whoever the Varn find arms on (rebellion.gd).

const WAVE := 2
const WAVE_EVERY := 12.0
const MAX_WAVES := 3
const STEEL := Color(0.42, 0.43, 0.45)

var racks: Array[Node3D] = []
var opened := 0
var waves := 0
## Seconds to the next wave; below zero until the first rack's open.
var next_wave := -1.0
var started := false
var _rng := RandomNumberGenerator.new()


func _kind() -> StringName:
	return &"armoury"


func one() -> String:
	return stage.get("one", "the weapon rack")


func _build() -> void:
	_rng.seed = hash([raid.raid_seed, "armoury"])
	for at: Vector3 in spots():
		var rack := WorldThings._thing([section, at], "Break open %s" % one(), Vector3(2.1, 1.8, 0.5))
		rack.name = "Rack%d" % racks.size()
		for side: float in [-0.95, 0.95]:
			WorldThings._mesh(rack, Vector3(0.12, 1.8, 0.12), Vector3(side, 0.9, 0), WOOD)
		WorldThings._mesh(rack, Vector3(2.0, 0.1, 0.14), Vector3(0, 1.62, 0), WOOD)
		WorldThings._mesh(rack, Vector3(2.0, 0.1, 0.14), Vector3(0, 0.3, 0), WOOD)
		var arms := Node3D.new()
		arms.name = "Arms"
		rack.add_child(arms)
		for i in 5:
			var x := -0.7 + 0.35 * i
			WorldThings._mesh(arms, Vector3(0.05, 1.7, 0.05), Vector3(x, 0.95, -0.05), WOOD.lightened(0.15))
			WorldThings._mesh(arms, Vector3(0.1, 0.26, 0.03), Vector3(x, 1.92, -0.05), STEEL)
		# The chain and lock across the front.
		var bar := Node3D.new()
		bar.name = "Bar"
		rack.add_child(bar)
		WorldThings._mesh(bar, Vector3(2.0, 0.07, 0.07), Vector3(0, 1.0, 0.12), IRON)
		WorldThings._mesh(bar, Vector3(0.18, 0.2, 0.1), Vector3(0.3, 0.9, 0.16), IRON.lightened(0.2))
		rack.used.connect(_open_rack)
		racks.append(rack)
	section.entered.connect(func(_s: Node3D) -> void: started = true)
	section.cleared.connect(func(_s: Node3D) -> void: _check_done())
	_record({"kind": "armoury", "district": raid.district, "opened": 0, "place": place(),
		"won": stage.get("won", ""), "lost": stage.get("lost", ""), "rumour": stage.get("won_rumour", "")})


func order() -> String:
	return stage.get("order", "Break open " + thing())


func _open_rack(rack: Node3D) -> void:
	opened += 1
	rack.get_node("Arms").visible = false
	rack.get_node("Bar").visible = false
	Sfx.play("hit_armour", rack.global_position)
	if waves == 0:
		_send_wave()
	if opened < racks.size():
		raid.hud.show_message("%s is open, and its arms are going out hand to hand.  (%d of %d)" % [DistrictOperation.label(one()), opened, racks.size()], 3.5)
	else:
		raid.hud.show_message("The last rack is empty. Every blade in it has a Corvasse hand on it now.", 4.0)
	_record({"opened": opened})
	_check_done()


func _send_wave() -> void:
	waves += 1
	next_wave = WAVE_EVERY
	section.spawn_wave(_men(WAVE, _rng), _way_on())
	if waves > 1:
		raid.hud.show_message("More of the garrison, back for the racks!", 3.0)


func _process(delta: float) -> void:
	if complete or next_wave < 0.0 or opened >= racks.size() or waves >= MAX_WAVES or not raid.player.is_alive():
		return
	next_wave -= delta
	if next_wave <= 0.0:
		_send_wave()


func _check_done() -> void:
	if opened >= racks.size() and section.state == section.State.CLEARED:
		_finish()


func line() -> Array:
	if not started and opened == 0:
		return ["Get to " + place(), ""]
	if opened < racks.size():
		var more := " · more in %d s" % ceili(next_wave) if next_wave >= 0.0 and waves < MAX_WAVES else ""
		return ["Break open " + thing(), "%d / %d%s" % [opened, racks.size(), more]]
	return ["Hold " + place(), "%d left" % section.living_count()]


func goal() -> Array:
	if section.state == section.State.DORMANT:
		return [section, DistrictOperation.label(place())]
	var rack := next_thing(raid.player.global_position)
	return [rack, DistrictOperation.label(one())] if rack else []


func next_thing(from := Vector3.ZERO) -> Node3D:
	return _nearest(racks, from)


func doing() -> String:
	return "breaking open a rack"


func done_line() -> String:
	return stage.get("done", "%s is empty, and the people are armed." % DistrictOperation.label(place()))
