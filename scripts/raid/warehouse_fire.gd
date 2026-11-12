extends Node
## The stores job as a fire to start and get out of (docs/design.md, "Fire the warehouse"): set any
## one stack alight and the fire takes the next every CATCH_EVERY seconds, the ground round each
## burning stack spreads and burns whoever stands in it (Varn too), the way back shuts behind a
## wall of flame, the way on opens even mid-fight, and the alarm puts more men in the next
## section's ambush. BLAST_AT seconds after the first stack catches, the warehouse goes up: whoever
## is still inside takes BLAST_DAMAGE, and the Varn caught in it die. The stacks are the raid's
## depots (supply_depot.gd), each still `burned` as it catches, so the quest count and the yard
## gate work as before.

signal blasted

const CATCH_EVERY := 5.0
const BLAST_AT := 18.0
const BLAST_DAMAGE := 40.0
## The ground round a burning stack: this far at first, spreading to SPREAD_TO over SPREAD_TIME.
const SPREAD_FROM := 1.6
const SPREAD_TO := 4.0
const SPREAD_TIME := 8.0
const BURN_DPS := 8.0
const TICK := 0.5
## More men in the next section's ambush once the alarm's up.
const ALARM_MEN: Array[StringName] = [&"footman", &"crossbowman"]
const FIRE_FX := "res://scripts/fx/fire_fx.gd"

var raid: Node3D
var section: Node3D
var depots: Array = []
## The section you came in by and the one ahead (path order), and the gates to each.
var back_section: Node3D
var next_section: Node3D
var back_gate: Node3D
var next_gate: Node3D
var started := false
var blown := false
## Seconds since the first stack caught.
var elapsed := 0.0
var _caught_at := {}  # depot -> elapsed when it caught
var _tick_left := TICK


func setup(for_raid: Node3D, objective: Node3D, stacks: Array) -> void:
	raid = for_raid
	section = objective
	depots = stacks
	var path: Array = raid.sections.filter(func(s: Node3D) -> bool: return s.kind in ["start", "combat", "objective", "officer"])
	var at := path.find(section)
	if at > 0:
		back_section = path[at - 1]
		back_gate = _shared_gate(section, back_section)
	if at >= 0 and at < path.size() - 1:
		next_section = path[at + 1]
		next_gate = _shared_gate(section, next_section)
	for depot in depots:
		depot.prompt = "Set the warehouse alight"
		depot.burned.connect(_on_caught)
	set_physics_process(false)


func _shared_gate(a: Node3D, b: Node3D) -> Node3D:
	for gate: Node3D in a.gates:
		if gate in b.gates:
			return gate
	return null


## Seconds until it goes up (0 once it has, or before it's lit).
func remaining() -> float:
	return maxf(BLAST_AT - elapsed, 0.0) if started and not blown else 0.0


func _on_caught(depot: Node3D) -> void:
	_caught_at[depot] = elapsed
	if started:
		return
	started = true
	for other in depots:
		other.catching = true
	set_physics_process(true)
	# The way back burns; the way on opens, even with the warehouse's own fight still going.
	if back_gate:
		back_gate.hold("fire")
		_flames(back_gate.global_position, Vector3(2.8, 0.05, 0.5), 1.3)
	if next_gate:
		next_gate.release(section.name)
	if next_section and next_section.state == next_section.State.DORMANT:
		next_section.enemy_ids.append_array(ALARM_MEN)
	raid.hud.show_message("The warehouse is alight. Get out ahead before it goes up: %d seconds." % int(BLAST_AT), 5.0)
	Fx.shake(0.4)


func _physics_process(delta: float) -> void:
	elapsed += delta
	# The fire takes the next stack in turn.
	var lit := depots.filter(func(d: Node3D) -> bool: return d.lit).size()
	if lit < depots.size() and elapsed >= CATCH_EVERY * lit:
		for depot in depots:
			if not depot.lit:
				depot.interact(null)
				break
	_tick_left -= delta
	if _tick_left <= 0.0:
		_tick_left = TICK
		_burn()
	if elapsed >= BLAST_AT and not blown:
		_blast()


## How far the ground burns round this stack now.
func radius(depot: Node3D) -> float:
	if not _caught_at.has(depot):
		return 0.0
	return lerpf(SPREAD_FROM, SPREAD_TO, clampf((elapsed - float(_caught_at[depot])) / SPREAD_TIME, 0.0, 1.0))


func _burning_at(point: Vector3) -> bool:
	for depot: Node3D in _caught_at:
		var flat := Vector2(point.x - depot.global_position.x, point.z - depot.global_position.z)
		if flat.length() <= radius(depot):
			return true
	return false


func _burn() -> void:
	var player: Node3D = raid.player
	if is_instance_valid(player) and player.is_alive() and _burning_at(player.global_position):
		player.take_damage(BURN_DPS * TICK * float(player.get_meta(&"burn_taken", 1.0)), player.global_position + player.global_transform.basis.z)
	for enemy in _enemies():
		if _burning_at(enemy.global_position):
			enemy.take_damage(BURN_DPS * TICK, enemy.global_position + Vector3.UP)
	# The flames spread with the ground.
	for depot: Node3D in _caught_at:
		var step := int(radius(depot))
		if not depot.has_meta(&"spread_shown") or int(depot.get_meta(&"spread_shown")) < step:
			depot.set_meta(&"spread_shown", step)
			var r := radius(depot)
			_flames(depot.global_position, Vector3(r * 0.7, 0.05, r * 0.7), 0.9)


## Inside the warehouse section (its 24 m cell, less the walls).
func inside(point: Vector3) -> bool:
	var half := RaidGenerator.CELL * 0.5 - 1.0
	var flat := point - section.global_position
	return absf(flat.x) <= half and absf(flat.z) <= half


func _blast() -> void:
	blown = true
	set_physics_process(false)
	var player: Node3D = raid.player
	var caught: bool = is_instance_valid(player) and player.is_alive() and inside(player.global_position)
	if caught:
		# From behind, so a raised shield doesn't turn a building coming down.
		player.take_damage(BLAST_DAMAGE, player.global_position + player.global_transform.basis.z * 2.0)
	for enemy in _enemies():
		if inside(enemy.global_position):
			enemy.take_damage(enemy.max_health * 3.0, enemy.global_position + Vector3.UP)
	Fx.shake(1.0)
	Sfx.play("wall_slam", section.global_position)
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.55, 0.2)
	flash.light_energy = 8.0
	flash.omni_range = RaidGenerator.CELL
	section.add_child(flash)
	flash.position = Vector3.UP * 3.0
	create_tween().tween_property(flash, "light_energy", 1.2, 2.5)
	for x in [-6.0, 0.0, 6.0]:
		for z in [-6.0, 0.0, 6.0]:
			_flames(section.global_position + Vector3(x, 0, z), Vector3(2.4, 0.05, 2.4), 1.4)
	raid.hud.show_message("The warehouse goes up!" + ("  You were still in it." if caught else ""), 4.0)
	blasted.emit()


func _enemies() -> Array:
	var holder: Node = raid.get_node_or_null("Enemies")
	if holder == null:
		return []
	return holder.get_children().filter(func(e: Node) -> bool: return e is EnemyBase and e.is_alive())


func _flames(at: Vector3, area: Vector3, size: float) -> void:
	var script: Script = load(FIRE_FX)
	if script == null:
		return
	var fire: Node3D = script.new()
	fire.size = size
	fire.area = area
	raid.add_child(fire)
	fire.global_position = at
