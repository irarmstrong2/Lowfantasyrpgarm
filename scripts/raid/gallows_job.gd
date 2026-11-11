extends "res://scripts/raid/rebel_job.gd"
## Stop the hanging: three condemned townsfolk on a scaffold in the objective section, each with
## a name (the stage's "condemned": [name, who they are]). Walking in starts the hangman: every
## HANG_EVERY seconds, while any of the garrison here still stands to work the lever, the next one
## still on the boards drops, and stays hanging. E at the foot of a rope cuts them down first, and
## they run for the way you came. Done once nobody is left on the boards and the garrison here is
## down; the yard opens. A lost raid hangs all three (rebellion.gd): failing them is not cutting
## some down and dying, it's the whole scaffold full on Thursday.

const HANG_EVERY := 12.0
## The hangman's warning, this long before the drop.
const WARN_AT := 4.0
const WIDTH := 5.6
const DEPTH := 2.0
const DECK := 1.2
const BEAM := 2.4
## Between the nooses.
const GAP := 1.9
## How far the drop takes them.
const DROP := 0.9
## Where the noose sits on a figure, above its feet.
const NECK := 1.5
const RUN_SPEED := 2.4
const CONDEMNED := [["Agna Pruett", "a carter's widow"], ["Tobin Shaw", "a porter"], ["Cuddy Marl", "a net-mender"]]
const CLOTH := [Color(0.42, 0.36, 0.3), Color(0.33, 0.35, 0.33), Color(0.4, 0.33, 0.26)]
const DEATHS := [
	"The rope takes the weight. The crowd makes no sound.",
	"Feet kick at nothing, and then they stop.",
	"The trap bangs open. Nobody in the square looks away fast enough.",
]

## Each one on the boards: {"name", "who", "node", "rope", "trap", "cut", "tag", "state"}, the
## state "waiting", "cut" or "hanged".
var condemned: Array[Dictionary] = []
var started := false
var next_drop := HANG_EVERY
var scaffold: StaticBody3D
var _warned := false
var _sway := 0.0


func _kind() -> StringName:
	return &"gallows"


func _build() -> void:
	var at := Vector3.ZERO
	var tiles := spots()
	for spot: Vector3 in tiles:
		at += spot
	at /= tiles.size()
	scaffold = StaticBody3D.new()
	scaffold.name = "Gallows"
	scaffold.add_to_group("nav_source")
	scaffold.position = at
	section.add_child(scaffold)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(WIDTH, DECK, DEPTH)
	shape.shape = box
	shape.position.y = DECK * 0.5
	scaffold.add_child(shape)
	WorldThings._mesh(scaffold, Vector3(WIDTH, 0.12, DEPTH), Vector3(0, DECK - 0.06, 0), WOOD)
	WorldThings._mesh(scaffold, Vector3(WIDTH, DECK - 0.12, 0.08), Vector3(0, (DECK - 0.12) * 0.5, DEPTH * 0.5), WOOD.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		WorldThings._mesh(scaffold, Vector3(0.2, BEAM + 0.2, 0.2), Vector3(side * (WIDTH * 0.5 - 0.15), DECK + (BEAM + 0.2) * 0.5, 0), WOOD.darkened(0.1))
	WorldThings._mesh(scaffold, Vector3(WIDTH, 0.2, 0.2), Vector3(0, DECK + BEAM, 0), WOOD.darkened(0.1))
	# The hangman's lever, at the east end.
	WorldThings._mesh(scaffold, Vector3(0.08, 0.9, 0.08), Vector3(WIDTH * 0.5 - 0.5, DECK + 0.45, -0.5), IRON)

	var people: Array = stage.get("condemned", CONDEMNED)
	var names: Array[String] = []
	for i in people.size():
		var x := (i - (people.size() - 1) * 0.5) * GAP
		var entry := {"name": String(people[i][0]), "who": String(people[i][1]) if people[i].size() > 1 else "", "state": "waiting"}
		names.append(entry.name)
		var trap := MeshInstance3D.new()
		var plank := BoxMesh.new()
		plank.size = Vector3(0.9, 0.06, 0.9)
		plank.material = WorldThings._material(WOOD.darkened(0.45))
		trap.mesh = plank
		trap.position = Vector3(x, DECK + 0.03, 0)
		scaffold.add_child(trap)
		entry.trap = trap
		var node := Node3D.new()
		node.name = "Condemned%d" % i
		node.position = Vector3(x, DECK, 0)
		scaffold.add_child(node)
		_figure(node, CLOTH[i % CLOTH.size()], true)
		entry.node = node
		entry.tag = _tag(node, entry.name, 2.1)
		var rope := MeshInstance3D.new()
		var cord := BoxMesh.new()
		cord.size = Vector3(0.05, 1.0, 0.05)
		cord.material = WorldThings._material(ROPE)
		rope.mesh = cord
		scaffold.add_child(rope)
		entry.rope = rope
		_hang_rope(rope, x, BEAM - NECK)
		var cut := Node3D.new()
		cut.name = "Rope%d" % i
		cut.set_script(INTERACTABLE)
		cut.prompt = "Cut %s down" % entry.name
		cut.position = Vector3(x, 0, DEPTH * 0.5 + 0.6)
		scaffold.add_child(cut)
		cut.used.connect(_cut.bind(i))
		entry.cut = cut
		condemned.append(entry)
	section.entered.connect(_start)
	section.cleared.connect(func(_s: Node3D) -> void: _check_done())
	_record({"kind": "gallows", "district": raid.district, "condemned": names, "who": people.map(func(p: Array) -> String: return String(p[1]) if p.size() > 1 else ""),
		"saved": [], "hanged": [], "place": place(), "crime": stage.get("crime", "by order of the Commission")})


## A rope from the beam down to `length` below it, at `x` along the scaffold.
func _hang_rope(rope: MeshInstance3D, x: float, length: float) -> void:
	rope.scale = Vector3(1, length, 1)
	rope.position = Vector3(x, DECK + BEAM - length * 0.5, 0)


func order() -> String:
	return stage.get("order", "Cut the condemned down before they drop")


func _start(_section: Node3D) -> void:
	if started:
		return
	started = true
	next_drop = HANG_EVERY
	raid.hud.show_message("The hangman's at the lever. Cut their ropes before he pulls it.", 5.0)


func _process(delta: float) -> void:
	_sway += delta
	for i in condemned.size():
		if condemned[i].state == "hanged":
			(condemned[i].node as Node3D).rotation.z = sin(_sway * 1.3 + i) * 0.06
	if not started or complete or not raid.player.is_alive():
		return
	var next := _next_up()
	# Nobody left to work the lever once the garrison here is down.
	if next < 0 or section.living_count() <= 0:
		return
	next_drop -= delta
	if next_drop <= WARN_AT and not _warned:
		_warned = true
		Fx.bark(scaffold.global_position + Vector3.UP * (DECK + 2.6), "Next!")
		raid.hud.show_message("The hangman reaches for the lever. %s is next." % condemned[next].name, 3.0)
	if next_drop <= 0.0:
		hang(next)


## The next on the boards in the hangman's order, or -1.
func _next_up() -> int:
	for i in condemned.size():
		if condemned[i].state == "waiting":
			return i
	return -1


func waiting() -> int:
	return condemned.filter(func(c: Dictionary) -> bool: return c.state == "waiting").size()


func saved() -> Array[String]:
	var out: Array[String] = []
	for c: Dictionary in condemned:
		if c.state == "cut":
			out.append(c.name)
	return out


func hanged() -> Array[String]:
	var out: Array[String] = []
	for c: Dictionary in condemned:
		if c.state == "hanged":
			out.append(c.name)
	return out


## The drop: they fall through the trap and stay hanging.
func hang(index: int) -> void:
	var entry: Dictionary = condemned[index]
	if entry.state != "waiting":
		return
	entry.state = "hanged"
	next_drop = HANG_EVERY
	_warned = false
	entry.cut.spent = true
	var node: Node3D = entry.node
	var tween := create_tween()
	tween.tween_property(node, "position:y", DECK - DROP, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(node, "position:y", DECK - DROP + 0.06, 0.08)
	tween.tween_property(node, "position:y", DECK - DROP, 0.12)
	create_tween().tween_property(entry.trap, "rotation:x", deg_to_rad(88.0), 0.18)
	_hang_rope(entry.rope, node.position.x, BEAM - NECK + DROP)
	(entry.tag as Label3D).modulate = Color(0.62, 0.22, 0.16)
	Sfx.play("wall_slam", node.global_position)
	Fx.shake(0.2)
	raid.hud.show_message("%s drops. %s" % [entry.name, DEATHS[index % DEATHS.size()]], 4.0)
	_record({"hanged": hanged()})
	_check_done()


func _cut(_rope: Node3D, index: int) -> void:
	var entry: Dictionary = condemned[index]
	if entry.state != "waiting":
		return
	entry.state = "cut"
	_hang_rope(entry.rope, (entry.node as Node3D).position.x, 0.35)
	var node: Node3D = entry.node
	var down := create_tween()
	down.tween_property(node, "position", Vector3(node.position.x, 0.0, DEPTH * 0.5 + 0.9), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	down.tween_callback(func() -> void: _walk_off(node, _way_out(node.global_position), RUN_SPEED))
	Sfx.play("dodge", node.global_position)
	raid.hud.show_message("You cut %s down. Off the boards and running." % entry.name, 3.0)
	_record({"saved": saved()})
	_check_done()


func _check_done() -> void:
	if waiting() == 0 and section.state == section.State.CLEARED:
		_finish()


func line() -> Array:
	if not started:
		return ["Get to " + place(), ""]
	var left := waiting()
	if left == 0:
		return ["Clear " + place(), "%d left" % section.living_count()]
	if section.living_count() > 0:
		return ["Cut %s down" % thing(), "%d on the boards · drop in %d s" % [left, ceili(maxf(next_drop, 0.0))]]
	return ["Cut %s down" % thing(), "%d on the boards" % left]


func goal() -> Array:
	if not started and section.state == section.State.DORMANT:
		return [section, DistrictOperation.label(place())]
	var rope := next_thing(raid.player.global_position)
	if rope:
		return [rope, condemned[int(String(rope.name).trim_prefix("Rope"))].name]
	return []


func next_thing(from := Vector3.ZERO) -> Node3D:
	return _nearest(condemned.filter(func(c: Dictionary) -> bool: return c.state == "waiting").map(func(c: Dictionary) -> Node3D: return c.cut), from)


func doing() -> String:
	return "cutting a rope"


func done_line() -> String:
	var dead := hanged()
	if dead.is_empty():
		return "All of them off the boards. Nobody hangs today."
	if dead.size() == 1:
		return "%s still hangs there." % dead[0]
	return "%s and %s still hang there." % [", ".join(dead.slice(0, dead.size() - 1)), dead[-1]]
