extends EnemyBase
## Garrison officer: the elite at the end of every raid. Calls out his attacks: a wide sweep
## up close, and a long lunge that covers ground when you keep your distance.
## Each has a voice and a habit of their own (`signature`, DistrictData "officer_signature"):
## a "line" at half health and a "death" line, and a "move":
##   crossbow (Ferren): a bolt for anyone standing off.   tallow (Dask): burning pots, likewise.
##   panic (Varga): hurt to half, quick and wild with long, open recoveries.
##   cleaver (Sorn): a quick chop after every sweep.
##   charge (Kask, Morrow): the lunge is a long, hard charge, also from its own band (6.5-10 m).
## Crossbow and tallow also answer the tree's "ranged" band (4.5-14 m) when the habit is ready.
##   wrath (Aster, Haldt): hurt to half, guard refilled and everything quicker.
##   reinforce (Halm, Corbel, Vant): hurt to half, "men" come through his section's spawn_wave.
## An officer can also bring his own weapon and moves: "weapon" (gear meshes shown, with "idle"),
## "moves" (his melee_actions in place of the greatsword's) and "combo" (Strand: the close-in
## attack opens a counted chain of cuts, each following the last unless he's staggered; Vane's
## rhythm, sweep, sweep, lunge, is one too). Strand and Haldt also give their guards orders.

const ORDER_WINDUP := 1.8
const ORDER_RECOVERY := 1.6
const ORDER_COOLDOWN := 8.0
const BROKEN_ORDER_HESITATION := 0.8
const STRAND_HEALTH_MULT := 0.9
var commands_enabled := false
var signature := {}
## The Commission's hunter (Campaign.HUNTER), not this district's officer.
var hunter := false
## Set by the raid section that spawned him (reinforcements come through it).
var section: Node
## Half health has brought out his trick (once).
var roused := false
const ROUSE_AT := 0.5
const WRATH_PACE := 0.7
## Panic: wind-ups this much quicker, recoveries this much longer.
const PANIC_PACE := 0.6
const PANIC_OPEN := 1.6
## Crossbow and tallow: only at a target further off than this, and not again for a while.
const RANGED_FROM := 4.5
const RANGED_COOLDOWN := {"crossbow": 5.0, "tallow": 7.0}
const RANGED_WINDUP := 0.9
const RANGED_RECOVERY := 0.6
const BOLT := preload("res://scenes/enemies/bolt.tscn")
const POT := preload("res://scripts/enemies/grenade.gd")
var ranged_cooldown := 2.0
var _chop_next := false
## Counted combo (DistrictData "combo"): the cut that follows the one ending, and how his
## counts have gone (finished: all three cuts; broken: staggered between them).
var _combo_next := &""
var counts_finished := 0
var counts_broken := 0
var _staggering := false
var _last_target: Node3D
var _ranged_aim := Vector3.ZERO
var _ranged_done := false
var _pot: Node3D
var escort: Array[EnemyBase] = []
var order_cooldown := 2.0
var orders_issued := 0
var orders_broken := 0
var _ordered: Array[EnemyBase] = []
var _sent := false
var _command_pending := false
var _order_ring: MeshInstance3D
var _order_words: Label3D
var _order_material: StandardMaterial3D


func _ready() -> void:
	# His own moves, tuned for him (DistrictData "moves"); the greatsword's otherwise.
	if signature.has("moves"):
		melee_actions = signature.moves.duplicate(true)
	if commands_enabled:
		# Strand, a first-tier commander: a readable duel remains after his two guards fall.
		# Haldt, at the top of the Citadel, gets no such softening.
		if squad() == "strand":
			max_health *= STRAND_HEALTH_MULT
		if squad() == "strand" and not signature.has("moves"):
			melee_actions = melee_actions.duplicate(true)
			melee_actions[&"sweep"].merge({"windup": 0.75, "recovery": 0.9}, true)
			melee_actions[&"lunge"].merge({"windup": 0.95, "recovery": 1.1}, true)
		_build_order_tell()
	if signature.get("move", "") == "charge":
		melee_actions = melee_actions.duplicate(true)
		melee_actions[&"lunge"].merge({"windup": 1.0, "lunge": 22.0, "marker": 8.0, "damage": 28.0, "width": 2.0,
			"bark": [signature.get("line", "Charge!")]}, true)
	elif signature.get("move", "") == "cleaver":
		melee_actions = melee_actions.duplicate(true)
		melee_actions[&"chop"] = {"windup": 0.22, "strike": 0.15, "recovery": 0.6, "damage": 14.0, "lunge": 3.0,
			"animation": "1H_Melee_Attack_Chop", "reach": 1.8, "width": 1.6}
	super()


## Hurt to half: the trick comes out, once.
func _on_damaged() -> void:
	super()
	if roused or health > max_health * ROUSE_AT or signature.is_empty():
		return
	roused = true
	if signature.get("line", "") != "":
		Fx.bark(global_position + Vector3.UP * 2.6, signature.line)
	var move: String = signature.get("move", "")
	if move == "wrath" or move == "panic":
		if move == "wrath":
			poise = max_poise
		melee_actions = melee_actions.duplicate(true)
		for action: Dictionary in melee_actions.values():
			action.windup = float(action.windup) * (WRATH_PACE if move == "wrath" else PANIC_PACE)
			action.recovery = float(action.recovery) * (WRATH_PACE if move == "wrath" else PANIC_OPEN)
	elif move == "reinforce" and is_instance_valid(section) and section.has_method("spawn_wave"):
		var men: Array[StringName] = []
		men.assign(signature.get("men", []))
		section.spawn_wave(men, section.spawns)


func _build_order_tell() -> void:
	_order_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.25
	ring.outer_radius = 1.45
	ring.rings = 48
	_order_material = StandardMaterial3D.new()
	_order_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_order_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_order_material.no_depth_test = true
	_order_material.albedo_color = Color(1.0, 0.75, 0.3, 0.85)
	ring.material = _order_material
	_order_ring.mesh = ring
	_order_ring.position.y = 0.06
	_order_ring.scale = Vector3(1, 0.05, 1)
	_order_ring.visible = false
	add_child(_order_ring)
	_order_words = Label3D.new()
	_order_words.font = Fx.FONT
	_order_words.font_size = 38
	_order_words.pixel_size = 0.006
	_order_words.position.y = 3.0
	_order_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_order_words.no_depth_test = true
	_order_words.modulate = Color(1.0, 0.85, 0.5)
	_order_words.outline_size = 8
	_order_words.visible = false
	add_child(_order_words)


func _physics_process(delta: float) -> void:
	order_cooldown = maxf(0.0, order_cooldown - delta)
	ranged_cooldown = maxf(0.0, ranged_cooldown - delta)
	super(delta)
	# Sorn: the cleaver comes down right behind the sweep.
	if _chop_next and state == State.ACTIVE:
		_chop_next = false
		if is_instance_valid(_last_target):
			super.start_action(&"chop", _last_target)
	# A counted combo (Strand): the next cut follows the last until the count is done.
	if _combo_next != &"" and state == State.ACTIVE:
		var next := _combo_next
		_combo_next = &""
		if is_instance_valid(_last_target):
			super.start_action(next, _last_target)


## Which squad he commands: his section's encounter ("strand", "haldt"), or by his district.
func squad() -> String:
	var encounter = section.get("encounter") if is_instance_valid(section) else null
	if encounter is String and encounter != "":
		return encounter
	return "haldt" if signature.get("district", &"") == &"keep" else "strand"


## The name he calls his orders under: the last word of his district's officer ("Haldt").
func call_name() -> String:
	var officer: String = DistrictData.DISTRICTS.get(StringName(signature.get("district", &"")), {}).get("officer", "")
	if officer == "":
		officer = "Haldt" if squad() == "haldt" else "Strand"
	return officer.split(" ")[-1]


## The habit that would replace `action_name` against `target` now, or &"" for none.
func habit_action(action_name: StringName, target: Node3D) -> StringName:
	var move: String = signature.get("move", "")
	if move in ["crossbow", "tallow"] and ranged_cooldown <= 0.0 and is_instance_valid(target) \
			and global_position.distance_to(target.global_position) > RANGED_FROM:
		return &"shoot" if move == "crossbow" else &"throw"
	# The tree's long-range band ("ranged") and the charge's own band ("charge") are only for
	# the officers with that habit; the rest let them pass.
	if action_name == &"ranged":
		return &""
	if action_name == &"charge":
		return &"lunge" if move == "charge" else &""
	# The close-in attack opens his count (Strand's cuts, Vane's rhythm).
	var combo: Array = signature.get("combo", [])
	if action_name == &"sweep" and not combo.is_empty():
		return combo[0]
	return &""


func _end_action() -> void:
	var ending := _action_name if state == State.ACTION else &""
	super()
	_chop_next = ending == &"sweep" and signature.get("move", "") == "cleaver"
	var combo: Array = signature.get("combo", [])
	var at := combo.find(ending)
	if at < 0 or _staggering:
		_combo_next = &""
		if at >= 0:
			counts_broken += 1
		return
	_combo_next = combo[at + 1] if at < combo.size() - 1 else &""
	if at == combo.size() - 1:
		counts_finished += 1


func stagger(push: Vector3, duration: float) -> void:
	# A stagger breaks the follow-up (stagger ends the action first, which would queue it).
	_staggering = true
	super(push, duration)
	_staggering = false
	_chop_next = false


func _die() -> void:
	if signature.get("death", "") != "":
		Fx.bark(global_position + Vector3.UP * 2.4, signature.death)
	super()


func start_action(action_name: StringName, target: Node3D) -> void:
	_last_target = target
	var habit := habit_action(action_name, target) if state == State.ACTIVE else &""
	# The tree's habit-only bands start nothing for an officer without that habit (or not yet).
	if action_name in [&"ranged", &"charge"] and habit == &"":
		return
	# Haldt, roused, throws off his guard: no more orders.
	var thrown_off: bool = roused and signature.get("move", "") == "wrath"
	if commands_enabled and not thrown_off and state == State.ACTIVE and order_cooldown <= 0.0 and escort.any(func(guard: EnemyBase) -> bool: return is_instance_valid(guard) and guard.state == State.ACTIVE):
		super(&"command", target)
		return
	if habit in [&"shoot", &"throw"]:
		ranged_cooldown = RANGED_COOLDOWN[signature.move]
	super(habit if habit != &"" else action_name, target)


func _begin_custom_action(action_name: StringName, _target: Node3D) -> void:
	if action_name in [&"shoot", &"throw"]:
		_begin_ranged(action_name, _target)
		return
	if action_name != &"command":
		super(action_name, _target)
		return
	_sent = false
	_command_pending = true
	_ordered.clear()
	order_cooldown = ORDER_COOLDOWN
	for guard in escort:
		if is_instance_valid(guard) and guard.state == State.ACTIVE:
			guard.bt_player.active = false
			_ordered.append(guard)
	_order_ring.visible = true
	_order_words.visible = true
	_order_words.text = "%s: Ready!\nShove to break" % call_name()
	_order_material.albedo_color = Color(1.0, 0.75, 0.3, 0.85)
	# A ring around the commander is an order; his forward marker remains a damaging attack.
	telegraph.visible = false
	_set_tell(0.25)


## Ferren's crossbow or Dask's tallow pot: a called wind-up, then the bolt or the pot.
func _begin_ranged(action_name: StringName, target: Node3D) -> void:
	_ranged_done = false
	_ranged_aim = target.global_position if is_instance_valid(target) else global_position - body.global_basis.z * 5.0
	Fx.bark(global_position + Vector3.UP * 2.4, "Loose!" if action_name == &"shoot" else "Catch!")
	if action_name == &"throw":
		_pot = POT.new()
		get_parent().add_child(_pot)
		_pot.aim(_ranged_aim, RANGED_WINDUP * windup_mult + 0.7)
		model.play_action("Throw", RANGED_WINDUP + 0.35)
	telegraph.visible = false


func _process_ranged(delta: float) -> Vector3:
	var windup := RANGED_WINDUP * windup_mult
	if not _ranged_done:
		_turn_toward(_ranged_aim - global_position, delta * 3.0)
		if _state_time >= windup:
			_ranged_done = true
			var from := global_position + Vector3.UP * 1.5
			if _action_name == &"shoot":
				var bolt := BOLT.instantiate()
				var flat := _ranged_aim + Vector3.UP * 1.1 - from
				bolt.direction = flat.normalized()
				bolt.damage = 22.0
				get_parent().add_child(bolt)
				bolt.global_position = from + bolt.direction * 0.6
				Sfx.play("bolt", from)
				# The release itself, rather than the aiming pose running on past it.
				model.play_action("2H_Ranged_Shoot", 0.4)
			elif is_instance_valid(_pot):
				_pot.release(from - body.global_basis.z * 0.3, 0.7)
				Sfx.play("swing", from)
		return Vector3.ZERO
	if _state_time >= windup + RANGED_RECOVERY:
		_end_action()
	return Vector3.ZERO


func _process_custom_action(delta: float) -> Vector3:
	if _action_name in [&"shoot", &"throw"]:
		return _process_ranged(delta)
	var windup := ORDER_WINDUP * windup_mult
	if _state_time < windup:
		_set_tell(_state_time / windup)
		_order_words.text = "%s: %s\nShove to break" % [call_name(), "Ready!" if _state_time < windup * 0.5 else "By the count!"]
		if is_instance_valid(_action_target):
			_turn_toward(_action_target.global_position - global_position, delta)
			for guard in _ordered:
				if is_instance_valid(guard) and guard.state == State.ACTIVE:
					guard.face_point(_action_target.global_position)
					if guard.melee_actions.has(&"thrust"):
						guard.move_toward_point(_action_target.global_position)
		return Vector3.ZERO
	if not _sent:
		_sent = true
		orders_issued += 1
		telegraph.visible = false
		_set_tell(0.0)
		_order_words.text = "%s: Strike!" % call_name()
		_order_material.albedo_color = Color(0.65, 0.88, 0.82, 0.6)
		for guard in _ordered:
			if is_instance_valid(guard) and guard.state == State.ACTIVE and is_instance_valid(_action_target):
				var order := order_for(guard, _action_target)
				if order != &"":
					guard.start_action(order, _action_target)
		_release_guards()
	if _state_time >= windup + ORDER_RECOVERY:
		_end_action()
	return Vector3.ZERO


## What "Strike!" sends each guard to do: an action he actually has. A spearman thrusts when
## he's close enough, a shock trooper charges, a crossbowman shoots; anyone else swings his
## first blow when he's in reach. &"" for nothing.
func order_for(guard: EnemyBase, target: Node3D) -> StringName:
	var close := guard.global_position.distance_to(target.global_position) < 3.0
	if guard.melee_actions.has(&"thrust"):
		return &"thrust" if close else &""
	if "charge_distance" in guard:
		return &"charge"
	if "bolt_speed" in guard:
		return &"shoot"
	if close and not guard.melee_actions.is_empty():
		return guard.melee_actions.keys()[0]
	return &""


func break_poise(amount: float) -> void:
	# A deliberate shield shove breaks the order; ordinary sword blows can stagger him too.
	super(amount * 4.0 if state == State.ACTION and _action_name == &"command" else amount)


func _end_custom_action() -> void:
	# A pot still in hand when he's staggered or killed goes nowhere.
	if not _ranged_done and is_instance_valid(_pot):
		_pot.cancel()
	_pot = null
	var interrupted := _command_pending and not _sent
	if interrupted:
		orders_broken += 1
		Fx.bark(global_position + Vector3.UP * 2.8, "The count is broken!")
	_release_guards(interrupted)
	_command_pending = false
	if is_instance_valid(_order_ring):
		_order_ring.visible = false
		_order_words.visible = false


func _release_guards(hesitate := false) -> void:
	for guard in _ordered:
		if is_instance_valid(guard) and guard.state in [State.ACTIVE, State.ACTION]:
			if hesitate:
				# They were waiting for his count: breaking it buys a short, earned opening.
				get_tree().create_timer(BROKEN_ORDER_HESITATION).timeout.connect(_resume_guard.bind(guard))
			else:
				_resume_guard(guard)
	_ordered.clear()


func _resume_guard(guard: EnemyBase) -> void:
	if is_instance_valid(guard) and guard.state in [State.ACTIVE, State.ACTION]:
		guard.bt_player.active = true
		guard.bt_player.restart()


func _init() -> void:
	melee_actions = {
		&"sweep": {"windup": 0.6, "strike": 0.2, "recovery": 0.7, "damage": 20.0, "lunge": 2.0,
			"animation": "2H_Melee_Attack_Slice", "reach": 2.2, "width": 3.4,
			"bark": ["Back, you dogs!", "Give them room to die!", "Again!"]},
		&"lunge": {"windup": 0.8, "strike": 0.25, "recovery": 0.9, "damage": 23.0, "lunge": 16.0,
			"animation": "2H_Melee_Attack_Stab", "reach": 1.6, "width": 1.2, "marker": 5.5,
			"bark": ["Hold still!", "There you are.", "For the Confederacy!"]},
	}
