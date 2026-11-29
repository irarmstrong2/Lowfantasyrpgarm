extends CharacterBody3D
## Player controller for an isometric action RPG. Movement has weight: the body speeds up, brakes
## and skids rather than snapping to the stick, and leans into turns.
## - WASD moves (camera-relative); Shift sprints, draining stamina.
## - Left click attacks toward the cursor (3-hit combo); out of a sprint it's a running thrust.
## - Space rolls with i-frames.
## - Right mouse raises the shield: frontal hits cost stamina instead of health, and the first
##   instant of a raised guard parries. F shoves with the shield.
## - Q / middle mouse locks on to the enemy nearest the cursor. Locked, the player keeps facing
##   it: strafing, backpedalling and rolling in any direction.
## - E uses the nearest interactable (any node in the "interactable" group with can_interact(),
##   interact(player) and `prompt`); R binds wounds with a field dressing.
## - Who it is comes from scripts/story/crew_data.gd (set_crew): Brenner by default. Nell has no
##   shield: right mouse is a short catch instead, her rolls chain twice, F kicks, and her blows
##   from behind cut deeper.

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal died
signal lock_target_changed(target: Node3D)
signal interact_target_changed(target: Node3D)
signal dressings_changed(count: int)
## A frontal blow landed on the raised shield; `parried` if it came in the guard's opening instant.
## A blow caught without a shield (the catch) is always `parried`.
signal blocked(parried: bool)
## The shield went up or came down.
signal guard_changed(up: bool)
## A blocked blow cost more stamina than was left: the player reels for guard_break_time.
signal guard_broken
## Stamina ran out mid-sprint; Shift has to be let go before sprinting again.
signal sprint_spent
## A flask started working (true) or wore off (false).
signal flask_changed(active: bool)
## set_crew() put someone else on the player (a CrewData id).
signal crew_changed(id: String)
## A blow landed from behind (or set up by Ghost) and did behind_mult damage.
signal struck_from_behind(target: Node3D)
## A learned move fired (a CrewData "moves" id): the first-use tip, and tests.
signal move_used(id: StringName)

enum State { FREE, ATTACK, DODGE, HURT, BIND, DEAD, CATCH }

## The isometric camera looks down a 45-degree diagonal, so input is rotated to match.
const ISO_YAW := PI / 4.0

## One entry per swing. Times are in seconds; the animation is stretched to fit the swing.
## Optional keys: cost (stamina; attack_cost if absent), next (the COMBO step a queued click chains
## into), heavy (bigger shake and hitstop), poise (total poise damage, when more than the damage),
## push (knockback speed in m/s), carry (keeps the run's momentum through the wind-up) and
## brake (slowdown during recovery, m/s²).
const COMBO := [
	{"windup": 0.10, "active": 0.10, "recovery": 0.28, "damage": 15.0, "lunge": 3.0, "animation": "1H_Melee_Attack_Slice_Diagonal", "next": 1},
	{"windup": 0.08, "active": 0.10, "recovery": 0.30, "damage": 18.0, "lunge": 3.5, "animation": "1H_Melee_Attack_Slice_Horizontal", "next": 2},
	{"windup": 0.22, "active": 0.14, "recovery": 0.55, "damage": 34.0, "lunge": 6.0, "animation": "1H_Melee_Attack_Chop", "heavy": true, "poise": 45.0, "push": 4.0},
]
## Attacking out of a sprint: a running thrust that keeps the run's momentum.
const SPRINT_THRUST := {"windup": 0.08, "active": 0.14, "recovery": 0.42, "damage": 22.0, "lunge": 9.0, "cost": 18.0,
	"animation": "1H_Melee_Attack_Stab", "carry": true, "brake": 40.0, "next": 1}
## Shield shove: barely a wound, but it knocks the wind out of them and drives them back about 2 m.
const SHOVE := {"windup": 0.12, "active": 0.12, "recovery": 0.36, "damage": 5.0, "poise": 25.0, "push": 10.0,
	"lunge": 2.0, "cost": 20.0, "animation": "Block_Attack"}

@export var move_speed := 5.5
@export var turn_speed := 14.0
## Ground acceleration toward the input's velocity, and braking with no input (m/s²).
@export var acceleration := 45.0
@export var braking := 35.0
## Share of acceleration left when reversing: turning back on yourself skids.
@export var reverse_grip := 0.7
## Locked on, stepping straight back moves at this share of move_speed.
@export var backpedal_mult := 0.7
## The body rolls into turns: this much per rad/s of turning at full speed, up to max_lean_degrees.
@export var lean_per_turn_rate := 0.05
@export var max_lean_degrees := 8.0
@export var max_health := 100.0
@export var max_stamina := 100.0
@export var stamina_regen := 30.0
@export var stamina_regen_delay := 0.7
@export var attack_cost := 14.0
@export var dodge_cost := 25.0
@export var dodge_speed := 13.0
@export var dodge_time := 0.32
## Sprint (hold Shift): faster, drains stamina with no regeneration, and won't start below
## sprint_min_stamina. Running dry needs the key let go before sprinting again.
@export var sprint_mult := 1.45
@export var sprint_drain := 12.0
@export var sprint_min_stamina := 10.0
## Shield (hold right mouse): a slow walk. Hits from within block_arc_degrees of straight ahead
## cost block_cost stamina per point of damage instead of health; at 0 stamina the guard breaks.
@export var block_move_mult := 0.45
@export var block_arc_degrees := 70.0
@export var block_cost := 0.8
@export var guard_break_time := 0.8
## The first parry_window seconds of a raised guard parry: no cost, and the attacker loses
## parry_poise. A new window needs parry_rearm seconds since the last, so mashing doesn't work.
@export var parry_window := 0.15
@export var parry_poise := 40.0
@export var parry_rearm := 0.4
## Hit-stun: being struck interrupts attacks and pushes the player back.
@export var hurt_time := 0.3
## Enemies within this distance can be locked on to; the lock breaks beyond lock_break_range.
@export var lock_range := 15.0
@export var lock_break_range := 20.0
@export var interact_range := 2.4
## Binding a wound: rooted for bind_time while bind_heal health comes back. A hit stops it.
@export var bind_time := 1.0
@export var bind_heal := 40.0
## A blow landing within this many degrees of an enemy's back counts as from behind (behind_mult).
@export var behind_arc_degrees := 60.0

var health := 0.0
var stamina := 0.0
var state := State.FREE
## Raid modifiers from crew level, gear and Advantages.
var damage_mult := 1.0
## An opening: a blow on a staggered enemy does this much more.
var opening_mult := 1.5
## A riposte: the first blow to land within RIPOSTE_TIME of a parry (or a catch) does this much more.
var riposte_mult := 2.0
const RIPOSTE_TIME := 1.5
const TROPHIES := preload("res://scripts/fx/brenner_trophies.gd")
## The breakout (prologue.gd), before he has a sword: the shackle's chain wrapped round his
## fist. Short, weak swings; the shove is a kick.
const CHAIN_COMBO := [
	{"windup": 0.08, "active": 0.1, "recovery": 0.24, "damage": 9.0, "lunge": 2.0, "animation": "Unarmed_Melee_Attack_Punch_A", "blunt": true, "next": 1},
	{"windup": 0.08, "active": 0.1, "recovery": 0.3, "damage": 12.0, "lunge": 2.5, "animation": "Unarmed_Melee_Attack_Punch_B", "blunt": true, "next": 0},
]
const CHAIN_KICK := {"windup": 0.12, "active": 0.12, "recovery": 0.36, "damage": 4.0, "poise": 25.0, "push": 8.0,
	"lunge": 1.5, "cost": 18.0, "animation": "Unarmed_Melee_Attack_Kick", "blunt": true}
var _riposte_left := 0.0
## A follow-up move (Shield bash, Turn the blade) has been used on this riposte.
var _followed_up := false
var damage_taken_mult := 1.0
var lock_target: Node3D
var interact_target: Node3D
## Field dressings left this raid.
var dressings := 2

var _state_time := 0.0
var _swing: Dictionary = COMBO[0]
var _attack_queued := false
var _hit_this_swing: Array[Node] = []
var _regen_wait := 0.0
var _dodge_dir := Vector3.ZERO
var _invulnerable := false
var _hurt_push := Vector3.ZERO
var _hurt_duration := 0.0
var _swing_sounded := false
var _step_timer := 0.0
var _bind_healed := 0.0
var _sprinting := false
var _sprint_spent := false
var _guard_up := false
## Kit and skills (Items, SkillData): the fire pot's aim, the flask, and skill effects that
## aren't plain stats.
const THROW_RANGE := 9.0
const FLASK_TIME := 20.0
const FLASK_REGEN := 1.6
var shove_poise_bonus := 0.0
var hold_the_line := false
var second_wind := false
var free_bolt_blocks := false
var _aiming := false
var _aim_ring: MeshInstance3D
var _flask_left := 0.0
var _free_block_left := 0.0
var _second_wind_used := false
var _parry_left := 0.0
var _parry_rearm_left := 0.0
var _last_yaw := 0.0
var _dust_wait := 0.0
## Who the player is (a CrewData id; set_crew() changes it), and what that brings. The defaults
## are Brenner's.
var crew_id := "brenner"
var has_shield := true
var combo: Array = COMBO
var thrust: Dictionary = SPRINT_THRUST
## What F does: the shield shove, or Nell's kick.
var f_move: Dictionary = SHOVE
## Rolls in a row before landing (a second may start once the first is past halfway), and the
## seconds after the last roll before they all come back.
var dodge_charges := 1
var dodge_refill := 0.0
## Rolls carry this much further (Long roll).
var dodge_reach := 1.0
## Damage for a blow from behind.
var behind_mult := 1.0
## No shield: right mouse catches. A blow landing in its first catch_window seconds is turned aside
## like a parry; for catch_recovery seconds after, nothing is.
var catch_window := 0.0
var catch_recovery := 0.0
## Nell's skills: cheaper cuts (Quick hands), bleeding (Red ribbon), the last cut twice (Flurry),
## and a roll through a blow setting up a blow from behind (Ghost).
const BLEED_TICKS := 3
var swing_discount := 0.0
var bleed_dps := 0.0
var flurry := false
## The sixth skills (SkillData): Iron wall, Long night (kill_heal), Executioner, Unseen, Smoke and
## mirrors (vanish), Old sweat, and Wildfire's wider pots.
var iron_wall := false
var kill_heal := 0.0
var executioner := false
var unseen := false
var vanish := false
var old_sweat := false
var pot_radius := 1.0
## Cleave (Brenner's sword): the heavy blow sweeps everyone within CLEAVE_REACH in front.
var cleave := false
const CLEAVE_REACH := 2.2
## Momentum: stamina back for each kill.
var kill_stamina := 0.0
var ghost := false
var _dodges_left := 1
var _dodge_refill_left := 0.0
var _dodge_queued := false
var _caught := false
var _ghost_ready := false
var _second_cut := false
## Wounds still bleeding: target -> {"ticks": left, "wait": seconds to the next}.
var _bleeding := {}
var _base_speed := -1.0

## Moves skills unlock (SkillData "kind": "move", CrewData "moves"): trigger -> the learned move
## (with its "id"), built by apply_loadout. Empty, every gesture does what it always did.
var moves := {}
## The order _pick_attack checks triggers in; the first that fits the gesture wins. "hold_block"
## is a stance (_process_catch), not a gesture.
const TRIGGER_ORDER := ["roll_attack", "after_parry", "block_attack", "locked_f", "recovery_f", "after_powder", "hold_attack"]
## Attack held this long turns the first cut into the "hold_attack" move. The cut starts on the
## press as ever; held, its wind-up waits at its end, so a tap is never late.
const HOLD_TIME := 0.35
## The share at the end of a roll in which attack fires the "roll_attack" move.
const ROLL_WINDOW := 0.4
## Seconds after Ravel's powder in which attack fires "after_powder".
const POWDER_TIME := 1.0
var _holding := false
var _hold_time := 0.0
var _swing_cost := 0.0
var _rolled_back := false
var _powder_left := 0.0
var _haft_set := false
var _thrown := false
## Move id -> seconds before it can be used again (CrewData "cooldown").
var _cooldowns := {}

@onready var body: Node3D = $Body
@onready var model: Node3D = $Body/Model
@onready var hitbox: Area3D = $Body/Hitbox
## The sword's hitbox depth (player.tscn's HitShape); reach stretches it forward.
const HIT_DEPTH := 1.6
@onready var lock_marker: Node3D = $LockMarker


func _ready() -> void:
	health = max_health
	stamina = max_stamina
	_last_yaw = body.rotation.y


## A hit-stop still running when the raid ends never gets to undo itself (its await dies with the
## player), which left the next raid at a twentieth of the speed.
func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _physics_process(delta: float) -> void:
	_state_time += delta
	_parry_left = maxf(_parry_left - delta, 0.0)
	_riposte_left = maxf(_riposte_left - delta, 0.0)
	_powder_left = maxf(_powder_left - delta, 0.0)
	for id in _cooldowns:
		_cooldowns[id] = maxf(_cooldowns[id] - delta, 0.0)
	_parry_rearm_left -= delta
	_free_block_left = maxf(_free_block_left - delta, 0.0)
	if _flask_left > 0.0:
		_flask_left -= delta
		if _flask_left <= 0.0:
			flask_changed.emit(false)
	_dust_wait -= delta
	_refill_dodges(delta)
	_process_bleeding(delta)
	if not is_on_floor():
		velocity += get_gravity() * delta

	_update_lock_on()
	_update_interact()
	match state:
		State.FREE:
			_process_free(delta)
		State.ATTACK:
			_process_attack(delta)
		State.DODGE:
			_process_dodge(delta)
		State.HURT:
			_process_hurt(delta)
		State.BIND:
			_process_bind(delta)
		State.DEAD:
			_accelerate_toward(Vector3.ZERO, delta)
		State.CATCH:
			_process_catch(delta)

	move_and_slide()
	_update_body(delta)
	_process_stamina(delta)


func is_alive() -> bool:
	return state != State.DEAD


func is_invulnerable() -> bool:
	return _invulnerable


func is_sprinting() -> bool:
	return _sprinting


func is_guard_up() -> bool:
	return _guard_up


## True when the raised shield faces `from_position`: within block_arc_degrees of straight ahead.
## With no shield, only the catch's window counts (a crossbow bolt is knocked away too).
func is_guarding(from_position: Vector3) -> bool:
	if not has_shield:
		return is_catching() and _faces(from_position)
	# Guarded thrust: the shield stays up while he draws back to strike.
	var guarded: bool = state == State.ATTACK and _swing.get("guarded", false) and _state_time < float(_swing.windup)
	if not guarded and (state != State.FREE or not _guard_up):
		return false
	var to := from_position - global_position
	to.y = 0.0
	if to.length() < 0.05:
		return false
	return to.normalized().dot(_body_forward()) >= cos(deg_to_rad(block_arc_degrees))


func heal(amount: float) -> void:
	health = minf(health + amount, max_health)
	health_changed.emit(health, max_health)


func set_dressings(count: int) -> void:
	dressings = count
	dressings_changed.emit(dressings)


## True in the opening of a catch (no shield), while a blow landing would be turned aside.
func is_catching() -> bool:
	return state == State.CATCH and _state_time < catch_window


## Rolls in hand right now (the HUD's roll pips).
func rolls_ready() -> int:
	return _dodges_left


## How far the spent rolls are on their way back, 0 to 1: they all return together,
## dodge_refill seconds after the last roll ends.
func roll_refill_progress() -> float:
	if _dodges_left >= dodge_charges:
		return 1.0
	if state == State.DODGE or dodge_refill <= 0.0:
		return 0.0
	return clampf(1.0 - _dodge_refill_left / dodge_refill, 0.0, 1.0)


## True when the player stands where a blow on `target` would count as from behind.
func is_behind(target: Node3D) -> bool:
	return _is_behind(target)


## Puts a crew member (CrewData) on the player at full health: model, health, stamina, speed,
## costs, moves, rolls, the catch and whether there's a shield. Campaign raids call this before
## apply_loadout(), which adds levels, gear and skills on top.
func set_crew(id: String) -> void:
	var data := CrewData.get_crew(id)
	if data.is_empty():
		push_warning("No crew member called %s" % id)
		return
	crew_id = id
	if _base_speed < 0.0:
		_base_speed = move_speed
	move_speed = _base_speed * float(data.speed_mult)
	max_health = data.max_health
	health = max_health
	max_stamina = data.max_stamina
	stamina = max_stamina
	attack_cost = data.attack_cost
	dodge_cost = data.dodge_cost
	dodge_charges = data.dodge_charges
	dodge_refill = data.dodge_refill
	dodge_reach = 1.0
	behind_mult = data.behind_mult
	catch_window = data.catch_window
	catch_recovery = data.catch_recovery
	combo = data.combo.duplicate(true)
	thrust = data.thrust.duplicate(true)
	f_move = data.f_move.duplicate(true)
	_swing = combo[0]
	_dodges_left = dodge_charges
	_ghost_ready = false
	moves = {}
	_cooldowns = {}
	if _guard_up:
		_set_guard(false)
	has_shield = data.has_shield
	# A longer weapon reaches further: stretch the hitbox forward (Oddo's polearm).
	var reach: float = data.get("reach", 1.0)
	var hit_shape := hitbox.get_child(0) as CollisionShape3D
	if hit_shape and hit_shape.shape is BoxShape3D:
		(hit_shape.shape as BoxShape3D).size.z = HIT_DEPTH * reach
		# Grow forward only: the near edge stays where the sword's is.
		hit_shape.position.z = -HIT_DEPTH * (reach - 1.0) * 0.5
	var scene: PackedScene = load(data.model)
	var gear := PackedStringArray(data.gear)
	if model.model != scene or model.gear != gear:
		model.rebuild(scene, gear, PackedStringArray(data.hidden), data.tint)
	model.run_speed = move_speed
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)
	# Brenner wears what he took off the officers he killed; not in a memory, that's before it.
	if id == "brenner" and get_tree().current_scene and get_tree().current_scene.get("is_memory") != true:
		TROPHIES.dress.call_deferred(model, Campaign.trophies())
	crew_changed.emit(id)


## The breakout: what Brenner has in hand. "chain" (nothing but his shackle's chain), "sword"
## (the gaoler's sword, no shield yet) or "armed" (sword and the door plank for a shield).
## Health and stamina are left as they are.
func arm(stage: String) -> void:
	var data := CrewData.get_crew("brenner")
	if _guard_up:
		_set_guard(false)
	catch_window = 0.0
	catch_recovery = 0.0
	if stage == "chain":
		combo = CHAIN_COMBO.duplicate(true)
		thrust = CHAIN_COMBO[1].duplicate(true)
		f_move = CHAIN_KICK.duplicate(true)
	else:
		combo = data.combo.duplicate(true)
		thrust = data.thrust.duplicate(true)
		f_move = data.f_move.duplicate(true)
	_swing = combo[0]
	has_shield = stage == "armed"
	var gear := PackedStringArray([])
	if stage != "chain":
		gear.append("1H_Sword")
	if stage == "armed":
		gear.append("Round_Shield")
	model.rebuild(model.model, gear, model.hidden_parts, model.tint)


## Applies a crew member's raid stats (Campaign.crew_bonus) at full health. damage_taken_mult
## is the difficulty's; Advantages taken later in the raid multiply onto it.
func apply_loadout(bonus: Dictionary) -> void:
	max_health = bonus.max_health
	health = max_health
	damage_mult = bonus.damage_mult
	damage_taken_mult = bonus.get("damage_taken_mult", 1.0)
	max_stamina = bonus.get("max_stamina", max_stamina)
	stamina = max_stamina
	# Skills that set a stat outright (scripts/story/skill_data.gd).
	for key in ["block_cost", "parry_window", "guard_break_time", "dodge_cost", "bind_time", "hurt_time",
			"dodge_charges", "catch_window", "behind_mult", "dodge_reach", "dodge_refill"]:
		if bonus.has(key):
			set(key, bonus[key])
	# Armour weight slows the run (Campaign.crew_bonus "speed_mult").
	move_speed = _base_speed * float(CrewData.get_crew(crew_id).get("speed_mult", 1.0)) * float(bonus.get("speed_mult", 1.0)) if _base_speed > 0.0 else move_speed
	model.run_speed = move_speed
	shove_poise_bonus = bonus.get("shove_poise", 0.0)
	hold_the_line = bonus.get("hold_the_line", false)
	second_wind = bonus.get("second_wind", false)
	free_bolt_blocks = bonus.get("free_bolt_blocks", false)
	if not has_shield:
		# Hold the line and Ferren's bracer both work through the shield.
		hold_the_line = false
		free_bolt_blocks = false
	# Another weapon line's moves (Brenner's axe), or back to their own.
	var data := CrewData.get_crew(crew_id)
	var moves_line: Dictionary = data.get("lines", {}).get(bonus.get("weapon_line", &""), {})
	combo = (moves_line.combo if moves_line.has("combo") else data.get("combo", COMBO)).duplicate(true)
	# A Heavy-tempered weapon: every blow breaks more guard.
	var heavy := float(bonus.get("swing_poise", 0.0))
	if heavy > 0.0:
		for swing: Dictionary in combo:
			swing.poise = float(swing.get("poise", swing.get("damage", 0.0))) + heavy
	attack_cost = float(moves_line.get("attack_cost", data.get("attack_cost", attack_cost)))
	_swing = combo[0]
	swing_discount = bonus.get("swing_discount", 0.0)
	bleed_dps = bonus.get("bleed", 0.0)
	flurry = bonus.get("flurry", false)
	iron_wall = bonus.get("iron_wall", false)
	kill_heal = float(bonus.get("kill_heal", 0.0))
	executioner = bonus.get("executioner", false)
	unseen = bonus.get("unseen", false)
	vanish = bonus.get("vanish", false)
	old_sweat = bonus.get("old_sweat", false)
	pot_radius = float(bonus.get("pot_radius", 1.0))
	opening_mult = bonus.get("opening_mult", 1.5)
	riposte_mult = bonus.get("riposte_mult", 2.0)
	cleave = bonus.get("cleave", false)
	kill_stamina = bonus.get("kill_stamina", 0.0)
	ghost = bonus.get("ghost", false)
	# Learned moves by trigger: the crew member's own, or their weapon line's in its place.
	var known: Dictionary = data.get("moves", {}).duplicate(true)
	known.merge(moves_line.get("moves", {}), true)
	moves = {}
	_cooldowns = {}
	for id in bonus.get("moves", []):
		if known.has(StringName(id)):
			var move: Dictionary = known[StringName(id)].duplicate(true)
			move.id = StringName(id)
			moves[move.trigger] = move
	_dodges_left = dodge_charges
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)


## `attacker`, when given, is whoever struck the blow: parrying it costs them poise.
func take_damage(amount: float, from_position: Vector3, attacker: Node = null) -> void:
	if _invulnerable or state == State.DEAD:
		# Ghost: rolling through a blow sets up the next cut as if from behind.
		if _invulnerable and ghost and attacker != null:
			_ghost_ready = true
		return
	amount *= damage_taken_mult
	if amount <= 0.0:
		return
	if is_guarding(from_position):
		if not has_shield:
			_catch_blow(from_position, attacker)
			return
		_take_on_shield(amount, from_position, attacker)
		return
	# Old sweat: in a crowd, he's been here before.
	if old_sweat and _enemies_within(4.0).size() >= 3:
		amount *= 0.85
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	model.flash()
	Fx.shake(0.7)
	Fx.hit(global_position + Vector3.UP * 1.1, from_position)
	Fx.damage_number(global_position + Vector3.UP * 1.7, amount, "player")
	Sfx.play("hurt", global_position)
	if health <= 0.0:
		_enter_state(State.DEAD)
		model.die()
		Sfx.play("death", global_position)
		died.emit()
		return
	if second_wind and not _second_wind_used and health < max_health * 0.25:
		# Second wind (Veteran): once a raid, a quarter of the way to dying brings 25 back.
		_second_wind_used = true
		heal(25.0)
		Fx.bark(global_position + Vector3.UP * 2.2, "Not yet.")
	_knock_off_balance(from_position, hurt_time, 5.0, "Hit_A")


# --- Moving ----------------------------------------------------------------------

func _process_free(delta: float) -> void:
	var dir := _input_direction()
	_update_guard()
	_update_sprint(dir, delta)
	var speed := move_speed
	if _sprinting:
		speed *= sprint_mult
	elif _guard_up:
		speed *= block_move_mult
	elif lock_target and dir != Vector3.ZERO:
		# Locked on, stepping back is slower than pressing in.
		var back := clampf(-dir.dot(_flat_direction_to(lock_target)), 0.0, 1.0)
		speed *= lerpf(1.0, backpedal_mult, back)
	if is_slick():
		# Grease underfoot: half speed.
		speed *= 0.5
	var was_still := _planar_velocity().length() < 0.6
	_accelerate_toward(dir * speed, delta)
	_kick_dust(dir, was_still)

	if lock_target and not _sprinting:
		_turn_toward(_flat_direction_to(lock_target), delta)
	elif _guard_up:
		# Unlocked, the shield follows the cursor.
		var aim := _mouse_aim_direction()
		if aim != Vector3.ZERO:
			_turn_toward(aim, delta)
	elif dir != Vector3.ZERO:
		_turn_toward(dir, delta)
	_footsteps(delta)

	if Input.is_action_just_pressed("dodge") and stamina >= dodge_cost and _dodges_left > 0:
		_start_dodge(dir)
	elif Input.is_action_just_pressed("attack") and stamina > 0.0:
		var move := _pick_attack("attack")
		if not move.is_empty():
			_start_move(move)
		else:
			# Still carrying a sprint's speed: the running thrust.
			var running := _sprinting or _planar_velocity().length() > move_speed * 1.2
			_start_swing(thrust if running else combo[0])
			# A first cut from a standstill: held on, it may become the hold move.
			_holding = not running and moves.has("hold_attack")
			_hold_time = 0.0
	elif not has_shield and Input.is_action_just_pressed("block"):
		_start_catch()
	elif Input.is_action_just_pressed("shove") and stamina > 0.0:
		var move := _pick_attack("f")
		if not move.is_empty():
			_start_move(move)
		else:
			var shove := f_move.duplicate()
			shove.poise += shove_poise_bonus
			_start_swing(shove)
			_powder_left = POWDER_TIME
	elif Input.is_action_just_pressed("bind") and dressings > 0 and health < max_health:
		_start_bind()
	elif InputMap.has_action("drink") and Input.is_action_just_pressed("drink"):
		_drink()
	elif InputMap.has_action("smoke") and Input.is_action_just_pressed("smoke"):
		_smoke()
	elif InputMap.has_action("draught") and Input.is_action_just_pressed("draught"):
		_draught()
	_update_throw()


# --- Kit: fire pots and flasks ------------------------------------------------------------

## Holding the throw key shows where the pot will land and how wide it burns; letting go throws.
func _update_throw() -> void:
	if not InputMap.has_action("throw"):
		return
	var have := Items.belt_count(&"fire_pot") > 0
	if have and Input.is_action_pressed("throw"):
		_aiming = true
		_show_ring(_throw_target())
	elif _aiming:
		_aiming = false
		_hide_ring()
		if have and Items.use_kit(&"fire_pot"):
			_throw(_throw_target())


func _throw_target() -> Vector3:
	var target := lock_target.global_position if lock_target else _mouse_aim_point()
	target.y = global_position.y
	var offset := target - global_position
	if offset.length() > THROW_RANGE:
		target = global_position + offset.normalized() * THROW_RANGE
	return target


func _throw(target: Vector3) -> void:
	var aim := target - global_position
	aim.y = 0.0
	if aim.length() > 0.1:
		body.rotation.y = _yaw_for(aim.normalized())
	model.play_action("Throw", 0.5)
	Sfx.play("swing", global_position)
	var pot: Node3D = load("res://scripts/items/fire_pot.gd").new()
	get_tree().current_scene.add_child(pot)
	pot.radius = pot.RADIUS * pot_radius  # Wildfire burns wider
	pot.launch(global_position + Vector3.UP * 1.5 + _body_forward() * 0.3, target)


func _show_ring(at: Vector3) -> void:
	if _aim_ring == null:
		_aim_ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 2.05
		torus.outer_radius = 2.2
		torus.rings = 48
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(0.95, 0.72, 0.35, 0.75)
		material.no_depth_test = true
		torus.material = material
		_aim_ring.mesh = torus
		_aim_ring.scale = Vector3(1, 0.05, 1)
		_aim_ring.top_level = true
		add_child(_aim_ring)
	_aim_ring.visible = true
	_aim_ring.global_position = at + Vector3.UP * 0.05


func _hide_ring() -> void:
	if _aim_ring:
		_aim_ring.visible = false


## A smoke bomb (X): a cloud bursts round you, and every man within SMOKE_REACH loses you and
## reels for SMOKE_STAGGER seconds: a way out of a crowd, or an opening.
const SMOKE_REACH := 4.0
const SMOKE_STAGGER := 2.0


func _smoke() -> void:
	if not Items.use_kit(&"smoke_bomb"):
		return
	model.play_action("Throw", 0.4)
	Sfx.play("wall_slam", global_position)
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node3D and enemy.has_method("stagger") and enemy.is_alive() \
				and (enemy as Node3D).global_position.distance_to(global_position) <= SMOKE_REACH:
			enemy.stagger(Vector3.ZERO, SMOKE_STAGGER)
	_set_lock_target(null)
	_smoke_cloud()


## The cloud: a grey ball that swells and thins out over a couple of seconds.
func _smoke_cloud() -> void:
	var cloud := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.62, 0.62, 0.6, 0.55)
	ball.material = material
	cloud.mesh = ball
	get_tree().current_scene.add_child(cloud)
	cloud.global_position = global_position + Vector3.UP * 0.6
	var tween := cloud.create_tween().set_parallel(true)
	tween.tween_property(cloud, "scale", Vector3(SMOKE_REACH, 1.6, SMOKE_REACH), 0.5)
	tween.tween_property(material, "albedo_color:a", 0.0, 2.2)
	tween.chain().tween_callback(cloud.queue_free)


## A bitter draught (B): all your wind back at a swallow.
func _draught() -> void:
	if not Items.use_kit(&"draught"):
		return
	stamina = max_stamina
	stamina_changed.emit(stamina, max_stamina)
	model.play_action("Use_Item", 0.4)
	Sfx.play("dodge", global_position)


## A flask (V): stamina comes back faster for a while, and a little health.
func _drink() -> void:
	if not Items.use_kit(&"flask"):
		return
	_flask_left = FLASK_TIME
	heal(10.0)
	model.play_action("Use_Item", 0.5)
	Sfx.play("dodge", global_position)
	flask_changed.emit(true)


func is_aiming_throw() -> bool:
	return _aiming


## Moves the planar velocity toward `target` at the acceleration, braking or (reversing) skid rate.
func _accelerate_toward(target: Vector3, delta: float) -> void:
	var current := _planar_velocity()
	var rate := braking
	if target != Vector3.ZERO:
		rate = acceleration
		if current.length() > 0.5:
			var reversal := clampf(-current.normalized().dot(target.normalized()), 0.0, 1.0)
			rate *= lerpf(1.0, reverse_grip, reversal)
	_set_planar_velocity(current.move_toward(target, rate * delta))


func _update_sprint(dir: Vector3, delta: float) -> void:
	var held := Input.is_action_pressed("sprint")
	if not held:
		_sprint_spent = false
	var want := held and dir != Vector3.ZERO and not _guard_up and not _sprint_spent
	if want and not _sprinting and stamina < sprint_min_stamina:
		want = false
	if want and not _sprinting:
		Fx.dust(global_position, -dir, 8)
		_dust_wait = 0.4
	_sprinting = want
	if not _sprinting:
		return
	stamina = maxf(stamina - sprint_drain * delta, 0.0)
	_regen_wait = stamina_regen_delay
	stamina_changed.emit(stamina, max_stamina)
	if stamina <= 0.0:
		_sprinting = false
		_sprint_spent = true
		sprint_spent.emit()


## Dust at the feet: pushing off from a standstill, and skidding into a stop or a hard turn back.
func _kick_dust(dir: Vector3, was_still: bool) -> void:
	if _dust_wait > 0.0 or _guard_up:
		return
	var planar := _planar_velocity()
	if was_still and dir != Vector3.ZERO:
		Fx.dust(global_position, -dir, 6)
		_dust_wait = 0.4
	elif planar.length() > move_speed * 0.8 and (dir == Vector3.ZERO or planar.normalized().dot(dir) < -0.3):
		Fx.dust(global_position + planar.normalized() * 0.3, planar.normalized(), 10)
		_dust_wait = 0.5


func _footsteps(delta: float) -> void:
	_step_timer -= delta
	if _planar_velocity().length() > 1.0 and _step_timer <= 0.0:
		_step_timer = 0.24 if _sprinting else (0.45 if _guard_up else 0.33)
		Sfx.play("step", global_position, -9.0 if _sprinting else -12.0)


## Leans the body into turns (and a touch forward while sprinting), and feeds the locomotion blend.
func _update_body(delta: float) -> void:
	var planar := _planar_velocity()
	var yaw := body.rotation.y
	var turn_rate := wrapf(yaw - _last_yaw, -PI, PI) / maxf(delta, 0.0001)
	_last_yaw = yaw
	var lean := 0.0
	var local := Vector2.ZERO
	if state == State.FREE:
		var max_lean := deg_to_rad(max_lean_degrees)
		lean = clampf(turn_rate * lean_per_turn_rate * clampf(planar.length() / move_speed, 0.0, 1.0), -max_lean, max_lean)
		var forward := _body_forward()
		local = Vector2(planar.dot(forward.cross(Vector3.UP)), planar.dot(forward)) / model.run_speed
	var settle := 1.0 - exp(-10.0 * delta)
	body.rotation.z = lerpf(body.rotation.z, lean, settle)
	body.rotation.x = lerpf(body.rotation.x, deg_to_rad(-4.0) if _sprinting else 0.0, settle)
	model.set_move_vector(local)


# --- Attacks -----------------------------------------------------------------------

func _start_swing(swing: Dictionary) -> void:
	_enter_state(State.ATTACK)
	_swing = swing
	_attack_queued = false
	_hit_this_swing.clear()
	_swing_sounded = false
	_second_cut = false
	var cost: float = swing.get("cost", attack_cost)
	if not swing.get("blunt", false):
		cost = maxf(cost - swing_discount, 0.0)
	_swing_cost = cost
	_thrown = false
	_spend_stamina(cost)
	var aim := _flat_direction_to(lock_target) if lock_target else _mouse_aim_direction()
	if aim != Vector3.ZERO:
		body.rotation.y = _yaw_for(aim)
	model.play_action(swing.animation, swing.windup + swing.active + swing.recovery)


func _process_attack(delta: float) -> void:
	var active_start: float = _swing.windup
	var active_end: float = active_start + _swing.active
	var total: float = active_end + _swing.recovery
	var forward := _body_forward()
	if _holding:
		# The first cut, still held: its wind-up waits, and held long enough it's the hold move.
		_hold_time += delta
		if not Input.is_action_pressed("attack"):
			_holding = false
		elif _hold_time >= HOLD_TIME:
			_holding = false
			var held := _pick_attack("hold")
			if not held.is_empty():
				stamina = minf(stamina + _swing_cost, max_stamina)
				_start_move(held)
				return
		else:
			_state_time = minf(_state_time, active_start - 0.0001)

	if _state_time < active_start:
		# Plant for the wind-up; a running thrust keeps its run instead.
		var keep: Vector3 = forward * _swing.lunge if _swing.get("carry", false) else Vector3.ZERO
		_set_planar_velocity(_planar_velocity().move_toward(keep, 60.0 * delta))
	elif _state_time < active_end:
		if not _swing_sounded:
			_swing_sounded = true
			Sfx.play("swing", global_position)
		_set_planar_velocity(forward * _swing.lunge)
		# Flurry: the last cut of the chain lands again in the second half of its stroke.
		if flurry and _swing.get("finisher", false) and not _second_cut and _state_time >= active_start + _swing.active * 0.5:
			_second_cut = true
			_hit_this_swing.clear()
			Sfx.play("swing", global_position)
		if _swing.get("throw", false) or _swing.has("cone"):
			if not _thrown:
				_thrown = true
				if _swing.get("throw", false):
					_throw_knife()
				else:
					_spray()
		else:
			_apply_hits()
	else:
		_set_planar_velocity(_planar_velocity().move_toward(Vector3.ZERO, _swing.get("brake", 30.0) * delta))

	if Input.is_action_just_pressed("attack") and _state_time > active_start:
		_attack_queued = true

	if _state_time >= active_end:
		if Input.is_action_just_pressed("dodge") and stamina >= dodge_cost and _dodges_left > 0:
			_start_dodge(_input_direction())
			return
		if Input.is_action_just_pressed("shove") and stamina > 0.0:
			var f := _pick_attack("f")
			if not f.is_empty():
				_start_move(f)
				return
		var next: int = _swing.get("next", -1)
		if _attack_queued and next >= 0 and stamina > 0.0:
			_start_swing(combo[next])
			return
		if _attack_queued and next < 0 and stamina > 0.0:
			# A click that chains nowhere: Ravel's cut after the powder, if he knows it.
			var after := _pick_attack("attack")
			if not after.is_empty():
				_start_move(after)
				return

	if _state_time >= total:
		_enter_state(State.FREE)


func _apply_hits() -> void:
	var heavy: bool = _swing.get("heavy", false)
	var targets: Array = hitbox.get_overlapping_bodies()
	if heavy and cleave:
		targets.append_array(_cleave_targets())
	if _swing.has("sweep"):
		targets.append_array(_sweep_targets(float(_swing.sweep), float(_swing.get("arc", 0.0))))
	for target in targets:
		if target in _hit_this_swing or not target.has_method("take_damage"):
			continue
		_hit_this_swing.append(target)
		var damage: float = _swing.damage * damage_mult
		var telling := false
		# A staggered enemy is wide open; a blow straight after a parry is the riposte.
		if target.has_method("is_open") and target.is_open():
			damage *= opening_mult
			telling = true
			_tip(&"opening")
			# Executioner: a heavy blow on a staggered man near the end finishes him.
			if executioner and heavy and target.get("health") != null and float(target.health) < float(target.max_health) / 3.0:
				damage = maxf(damage, float(target.health) + 1.0)
		if _riposte_left > 0.0:
			if _swing.get("trigger", "") == "after_parry":
				# A follow-up (Shield bash, Turn the blade) opens him for the riposte rather than spending it:
				# the next cut still lands at double.
				_riposte_left = RIPOSTE_TIME
				_followed_up = true
			else:
				damage *= riposte_mult
				_riposte_left = 0.0
			telling = true
		# From behind (or set up by Ghost): the blow they never saw.
		if behind_mult > 1.0 and (_ghost_ready or _swing.get("from_behind", false) or _is_behind(target)):
			damage *= behind_mult
			_ghost_ready = false
			struck_from_behind.emit(target)
			# Unseen: the blow they never saw gives back a roll.
			if unseen:
				_dodges_left = mini(_dodges_left + 1, dodge_charges)
		if _swing.has("bleed"):
			# Bleeder: its own deeper wound.
			_bleeding[target] = {"wait": 1.0, "ticks": int(_swing.get("bleed_ticks", BLEED_TICKS)), "dps": float(_swing.bleed)}
		elif bleed_dps > 0.0 and not _swing.get("blunt", false):
			# Red ribbon: a fresh cut keeps an open wound bleeding three more seconds.
			var wound: Dictionary = _bleeding.get(target, {"wait": 1.0})
			wound.ticks = BLEED_TICKS
			_bleeding[target] = wound
		# Hook the shield: the guard comes away before the blow lands.
		if _swing.has("opens_guard") and target.has_method("open_guard"):
			target.open_guard(float(_swing.opens_guard))
		target.take_damage(damage, global_position)
		var killed: bool = target.has_method("is_alive") and not target.is_alive()
		# Long night: every man killed gives some blood back.
		if killed and kill_heal > 0.0:
			heal(kill_heal)
		if killed and kill_stamina > 0.0:
			stamina = minf(stamina + kill_stamina, max_stamina)
			stamina_changed.emit(stamina, max_stamina)
		var extra_poise: float = _swing.get("poise", 0.0) - damage
		if extra_poise > 0.0 and target.has_method("break_poise"):
			target.break_poise(extra_poise)
		if _swing.has("push") and target.has_method("knock_back"):
			target.knock_back(_flat_direction_to(target) * float(_swing.push))
		# Shield bash, Turn the blade: he reels, whatever his poise.
		if _swing.has("staggers") and target.has_method("stagger") and target.has_method("is_alive") and target.is_alive():
			target.stagger(_flat_direction_to(target) * 3.0, float(_swing.staggers))
		# Hook the shield: hauled toward you (a knockback bleeds off at 25 m/s/s, so v = sqrt(50 d)).
		if _swing.has("pull") and target.has_method("knock_back"):
			target.knock_back(-_flat_direction_to(target) * sqrt(50.0 * float(_swing.pull)))
		Fx.shake(0.7 if killed else (0.55 if heavy or telling else 0.2))
		_hitstop(0.12 if killed else (0.1 if heavy or telling else 0.05))


# --- Moves skills unlock -------------------------------------------------------------

const KNIFE := preload("res://scripts/items/thrown_knife.gd")


## Which learned move `gesture` fires now, or {} when it does what it always has. Gestures are
## "attack" (a click), "f" (F) and "hold" (attack held HOLD_TIME into a first cut). Triggers are
## checked in TRIGGER_ORDER and the first that fits wins: roll window > riposte window > block
## held > locked-on F > a cut's recovery > after the powder > hold.
func _pick_attack(gesture: String) -> Dictionary:
	if stamina <= 0.0:
		return {}
	for trigger: String in TRIGGER_ORDER:
		var move: Dictionary = moves.get(trigger, {})
		if not move.is_empty() and float(_cooldowns.get(move.id, 0.0)) <= 0.0 and _trigger_fits(trigger, gesture, move):
			return move
	return {}


func _trigger_fits(trigger: String, gesture: String, move: Dictionary) -> bool:
	match trigger:
		"roll_attack":
			return gesture == "attack" and state == State.DODGE and _state_time >= dodge_time * (1.0 - ROLL_WINDOW) \
				and (_rolled_back or not move.get("backward", false))
		"after_parry":
			# Once per parry or catch: the follow-up keeps the riposte open, but doesn't chain into itself.
			return gesture == "f" and _riposte_left > 0.0 and not _followed_up
		"block_attack":
			return gesture == "attack" and _guard_up and state == State.FREE
		"locked_f":
			if gesture != "f" or not is_instance_valid(lock_target):
				return false
			var distance := global_position.distance_to(lock_target.global_position)
			return distance >= float(move.get("min_range", 0.0)) and distance <= float(move.get("max_range", INF)) \
				and (not move.has("needs") or lock_target.has_method(String(move.needs)))
		"recovery_f":
			# Only out of a cut of the chain (or the running thrust), not out of F or another move.
			return gesture == "f" and state == State.ATTACK and (combo.has(_swing) or _swing == thrust) \
				and _state_time >= float(_swing.windup) + float(_swing.active)
		"after_powder":
			return gesture == "attack" and _powder_left > 0.0
		"hold_attack":
			return gesture == "hold"
	return false


## The learned move whose window is open now, for the HUD's move-ready chip (cycle 13): {id, name,
## action, seconds_left, window}, or {} when none is. Only the timed windows (a roll's last part,
## the riposte, a hold on a first cut), checked in TRIGGER_ORDER as _pick_attack does. Reads only.
func ready_move() -> Dictionary:
	if stamina <= 0.0:
		return {}
	for trigger: String in TRIGGER_ORDER:
		var move: Dictionary = moves.get(trigger, {})
		if move.is_empty() or float(_cooldowns.get(move.id, 0.0)) > 0.0:
			continue
		var found := {}
		match trigger:
			"roll_attack":
				if _trigger_fits(trigger, "attack", move):
					found = {"action": "attack", "seconds_left": dodge_time - _state_time, "window": dodge_time * ROLL_WINDOW}
			"after_parry":
				if _trigger_fits(trigger, "f", move):
					found = {"action": "shove", "seconds_left": _riposte_left, "window": RIPOSTE_TIME}
			"hold_attack":
				if _holding and state == State.ATTACK:
					found = {"action": "attack", "seconds_left": HOLD_TIME - _hold_time, "window": HOLD_TIME}
		if not found.is_empty():
			found.id = move.id
			found.name = SkillData.find(crew_id, move.id).get("name", String(move.id).capitalize())
			found.seconds_left = maxf(found.seconds_left, 0.0)
			return found
	return {}


func _start_move(move: Dictionary) -> void:
	var swing := move
	if move.get("keep_chain", false):
		# Kick-in: after it, the next cut follows on from the one it broke into.
		swing = move.duplicate()
		swing.next = int(_swing.get("next", -1))
	if move.has("cooldown"):
		_cooldowns[move.id] = float(move.cooldown)
	_powder_left = 0.0
	_start_swing(swing)
	move_used.emit(move.id)


## Thrown knife: one flies at the lock target (or straight ahead).
func _throw_knife() -> void:
	var aim := _flat_direction_to(lock_target) if is_instance_valid(lock_target) else _body_forward()
	var knife: Area3D = KNIFE.new()
	knife.direction = aim
	knife.damage = float(_swing.damage) * damage_mult
	var parent: Node = get_tree().current_scene if get_tree().current_scene else get_parent()
	parent.add_child(knife)
	knife.global_position = global_position + Vector3.UP * 1.2 + aim * 0.6


## Vitriol: a short spray in a cone ahead ("cone" m, "cone_degrees" each side). A man holding a
## guard toward it has the guard worn "guard_wear" times its poise.
func _spray() -> void:
	var half := cos(deg_to_rad(float(_swing.get("cone_degrees", 30.0))))
	Sfx.play("swing", global_position)
	for enemy: Node3D in _enemies_within(float(_swing.cone)):
		var to := enemy.global_position - global_position
		to.y = 0.0
		if to.length() > 0.01 and to.normalized().dot(_body_forward()) < half:
			continue
		var damage := float(_swing.damage) * damage_mult
		if enemy.has_method("is_guarding_against") and enemy.is_guarding_against(global_position) and enemy.has_method("break_poise"):
			enemy.break_poise(float(_swing.get("poise", damage)) * float(_swing.get("guard_wear", 1.0)))
		enemy.take_damage(damage, global_position)


## Set the haft (Oddo, right mouse held): what a man charging onto the point from `from_position`
## takes, or 0 when it isn't set toward him. The shock trooper's charge asks.
func haft_against(from_position: Vector3) -> float:
	if not _haft_set or state != State.CATCH or not _faces(from_position):
		return 0.0
	return float(moves.get("hold_block", {}).get("damage", 0.0))


## A tip card the first time something happens (StoryData.TIPS), when the story is running.
func _tip(id: StringName) -> void:
	var story := get_node_or_null("/root/Story")
	if story:
		story.show_tip(id)


## Cleave: everyone the hitbox could strike within CLEAVE_REACH, in the half-circle ahead.
func _cleave_targets() -> Array:
	return _sweep_targets(CLEAVE_REACH, 0.0)


## Everyone the hitbox could strike within `reach` whose direction has at least `arc` dot with
## the facing (0: the half-circle ahead; below 0 reaches round the sides).
func _sweep_targets(reach: float, arc: float) -> Array:
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = reach
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP)
	query.collision_mask = hitbox.collision_mask
	query.exclude = [get_rid()]
	var found: Array = []
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var body: Node = hit.collider
		if not body is Node3D:
			continue
		var to := (body as Node3D).global_position - global_position
		to.y = 0.0
		if to.length() > 0.01 and _body_forward().dot(to.normalized()) > arc:
			found.append(body)
	return found


# --- Rolling ---------------------------------------------------------------------

## Standing in a Tallow lad's grease (scripts/enemies/grease_pot.gd keeps "slick_until" just
## ahead of now while you're in it): half speed, and the feet won't take a roll.
func is_slick() -> bool:
	return Time.get_ticks_msec() / 1000.0 < float(get_meta(&"slick_until", 0.0))


func _start_dodge(dir: Vector3) -> void:
	if is_slick():
		# A slip, not a roll. A queued roll goes too, or _process_dodge would retry it every
		# frame and never finish the roll under way.
		_dodge_queued = false
		return
	if dir == Vector3.ZERO:
		# Nothing held: roll the way you face, or step back from a locked target.
		dir = -_body_forward() if lock_target else _body_forward()
	_dodge_dir = dir.normalized()
	# Away from where he faced (Oddo's Backstep jab wants a roll back).
	_rolled_back = _dodge_dir.dot(_body_forward()) < -0.3
	_enter_state(State.DODGE)
	_invulnerable = true
	_spend_stamina(dodge_cost)
	_dodges_left -= 1
	_dodge_refill_left = dodge_refill
	_dodge_queued = false
	var clip := "Dodge_Forward"
	if lock_target:
		# Locked on, the body keeps facing the target and rolls whichever way it's going.
		clip = _dodge_clip(_dodge_dir)
	else:
		body.rotation.y = _yaw_for(_dodge_dir)
	model.play_action(clip, dodge_time)
	Sfx.play("dodge", global_position)
	Fx.dust(global_position, -_dodge_dir, 8)
	_dust_wait = 0.3


func _process_dodge(delta: float) -> void:
	var t := _state_time / dodge_time
	_set_planar_velocity(_dodge_dir * lerpf(dodge_speed, move_speed * 0.5, t) * dodge_reach)
	if lock_target:
		_turn_toward(_flat_direction_to(lock_target), delta)
	# Invulnerable for the first 75% of the roll; the tail end is punishable.
	_invulnerable = t < 0.75
	# A roll left in hand (Nell): one pressed past a quarter of this roll goes once it's halfway.
	if _dodges_left > 0 and t >= 0.25 and Input.is_action_just_pressed("dodge"):
		_dodge_queued = true
	if _dodge_queued and t >= 0.5 and stamina >= dodge_cost:
		_start_dodge(_input_direction())
		return
	# Late in the roll, attack fires the roll move (Roll cut, Slip, Backstep jab, Lunge).
	if Input.is_action_just_pressed("attack"):
		var move := _pick_attack("attack")
		if not move.is_empty():
			_invulnerable = false
			_start_move(move)
			return
	if t >= 1.0:
		_invulnerable = false
		_enter_state(State.FREE)


## The roll animation for a direction, relative to where the body faces.
func _dodge_clip(dir: Vector3) -> String:
	var forward := _body_forward()
	var ahead := dir.dot(forward)
	var side := dir.dot(forward.cross(Vector3.UP))
	if absf(ahead) >= absf(side):
		return "Dodge_Forward" if ahead >= 0.0 else "Dodge_Backward"
	return "Dodge_Right" if side > 0.0 else "Dodge_Left"


# --- The shield ------------------------------------------------------------------

func _update_guard() -> void:
	if not has_shield:
		return
	var want := Input.is_action_pressed("block") and stamina > 0.0
	if want != _guard_up:
		_set_guard(want)
	if want and Input.is_action_just_pressed("block") and _parry_rearm_left <= 0.0:
		_parry_left = parry_window
		_parry_rearm_left = parry_rearm


func _set_guard(up: bool) -> void:
	_guard_up = up
	model.set_guard(up)
	if not up:
		_parry_left = 0.0
	guard_changed.emit(up)


func _take_on_shield(amount: float, from_position: Vector3, attacker: Node) -> void:
	var at := global_position + Vector3.UP * 1.1 + _body_forward() * 0.45
	if _parry_left > 0.0:
		# Parried: the blow is turned aside and the attacker is thrown off balance.
		_parry_left = 0.0
		_parry_rearm_left = 0.0
		Fx.parry(at)
		Sfx.play("parry", at)
		Fx.shake(0.35)
		model.play_action("Block", 0.3)
		if attacker and attacker.has_method("break_poise"):
			attacker.break_poise(parry_poise)
		# Iron wall: the parry staggers everyone close, not just the man who swung.
		if iron_wall:
			for enemy: Node3D in _enemies_within(3.0):
				enemy.stagger(Vector3.ZERO, 1.2)
		if hold_the_line:
			_free_block_left = 2.0
		_riposte_left = RIPOSTE_TIME
		_followed_up = false
		_tip(&"riposte")
		blocked.emit(true)
		_hitstop(0.07)
		return
	var cost := amount * block_cost
	# Hold the line (after a parry) and Ferren's bracer (bolts come with no attacker) block free.
	if _free_block_left > 0.0 or (free_bolt_blocks and attacker == null):
		cost = 0.0
	if cost >= stamina:
		# Guard broken: the arm gives, and the player reels.
		_spend_stamina(stamina)
		Sfx.play("stagger", at)
		Fx.sparks(at, from_position, 10)
		Fx.shake(0.6)
		blocked.emit(false)
		_knock_off_balance(from_position, guard_break_time, 4.0, "Hit_B")
		guard_broken.emit()
		return
	_spend_stamina(cost)
	Sfx.play("hit_armour", at)
	Fx.sparks(at, from_position, 6)
	Fx.shake(0.25)
	blocked.emit(false)
	if state != State.FREE:
		# On the shield mid-thrust (Guarded thrust): the thrust goes on.
		return
	model.play_action("Block_Hit", 0.4)
	var away := global_position - from_position
	away.y = 0.0
	_set_planar_velocity(away.normalized() * 3.5)


# --- The catch (no shield) ---------------------------------------------------------
# Right mouse without a shield: a planted moment, facing the cursor or the lock target. A blow
# landing in its first catch_window seconds is turned aside like a parry; miss it and there are
# catch_recovery seconds when nothing is. Catch one and you're free to answer it at once.

func _start_catch() -> void:
	_enter_state(State.CATCH)
	_caught = false
	var aim := _flat_direction_to(lock_target) if lock_target else _mouse_aim_direction()
	if aim != Vector3.ZERO:
		body.rotation.y = _yaw_for(aim)
	model.play_action("Block", catch_window + catch_recovery)


func _process_catch(delta: float) -> void:
	_set_planar_velocity(_planar_velocity().move_toward(Vector3.ZERO, 60.0 * delta))
	if lock_target:
		_turn_toward(_flat_direction_to(lock_target), delta)
	if _haft_set:
		# Set the haft: rooted, point out, until right mouse is let go.
		if not Input.is_action_pressed("block"):
			_enter_state(State.FREE)
		return
	if _caught and Input.is_action_just_pressed("shove") and stamina > 0.0:
		# Turn the blade: F straight after a catch (only once learned; otherwise as ever).
		var turn := _pick_attack("f")
		if not turn.is_empty():
			_start_move(turn)
			return
	if _caught:
		# Caught one: the rest of the window still turns blows aside, or a cut or a roll ends it.
		if Input.is_action_just_pressed("attack") and stamina > 0.0:
			_start_swing(combo[0])
			return
		if Input.is_action_just_pressed("dodge") and stamina >= dodge_cost and _dodges_left > 0:
			_start_dodge(_input_direction())
			return
		if _state_time >= catch_window:
			_enter_state(State.FREE)
		return
	if _state_time >= catch_window + catch_recovery:
		if moves.has("hold_block") and Input.is_action_pressed("block"):
			_haft_set = true
			model.play_action("Block", 30.0)
			return
		_enter_state(State.FREE)


## A blow caught in the window: no damage, and the attacker loses parry_poise (a bolt has no
## attacker; it's just knocked away).
func _catch_blow(from_position: Vector3, attacker: Node) -> void:
	var at := global_position + Vector3.UP * 1.1 + _body_forward() * 0.45
	_caught = true
	Fx.parry(at)
	Sfx.play("parry", at)
	Fx.sparks(at, from_position, 6)
	Fx.shake(0.35)
	model.play_action("Block", 0.3)
	if attacker and attacker.has_method("break_poise"):
		attacker.break_poise(parry_poise)
	# Smoke and mirrors: a caught blade and she's gone; every man near reels.
	if vanish:
		for enemy: Node3D in _enemies_within(4.0):
			enemy.stagger(Vector3.ZERO, 2.0)
	_riposte_left = RIPOSTE_TIME
	_followed_up = false
	_tip(&"riposte")
	blocked.emit(true)
	_hitstop(0.07)


## Living enemies within `reach` of the player.
func _enemies_within(reach: float) -> Array:
	var out := []
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node3D and enemy.has_method("is_alive") and enemy.is_alive() and enemy.has_method("stagger") \
				and (enemy as Node3D).global_position.distance_to(global_position) <= reach:
			out.append(enemy)
	return out


## True when `from_position` is within block_arc_degrees of straight ahead.
func _faces(from_position: Vector3) -> bool:
	var to := from_position - global_position
	to.y = 0.0
	if to.length() < 0.05:
		return false
	return to.normalized().dot(_body_forward()) >= cos(deg_to_rad(block_arc_degrees))


## True when the player stands within behind_arc_degrees of straight behind `target` (by the way
## its body faces).
func _is_behind(target: Node3D) -> bool:
	var facing: Node3D = target.get("body") if target.get("body") is Node3D else target
	var back := facing.global_basis.z
	back.y = 0.0
	var to_me := global_position - target.global_position
	to_me.y = 0.0
	if back.length() < 0.01 or to_me.length() < 0.05:
		return false
	return to_me.normalized().dot(back.normalized()) >= cos(deg_to_rad(behind_arc_degrees))


## Rolls come back all at once, dodge_refill seconds after the last one ends.
func _refill_dodges(delta: float) -> void:
	if state == State.DODGE or _dodges_left >= dodge_charges:
		return
	_dodge_refill_left -= delta
	if _dodge_refill_left <= 0.0:
		_dodges_left = dodge_charges


## Red ribbon: each open wound bleeds bleed_dps once a second, BLEED_TICKS times.
func _process_bleeding(delta: float) -> void:
	for target in _bleeding.keys():
		if not is_instance_valid(target) or (target.has_method("is_alive") and not target.is_alive()):
			_bleeding.erase(target)
			continue
		var wound: Dictionary = _bleeding[target]
		wound.wait -= delta
		if wound.wait > 0.0:
			continue
		wound.wait += 1.0
		wound.ticks -= 1
		target.take_damage(float(wound.get("dps", bleed_dps)), target.global_position)
		if wound.ticks <= 0:
			_bleeding.erase(target)


# --- Other states ----------------------------------------------------------------

func _start_bind() -> void:
	_enter_state(State.BIND)
	_bind_healed = 0.0
	set_dressings(dressings - 1)
	model.play_action("Use_Item", bind_time)
	Sfx.play("dodge", global_position)


## Healing arrives over the whole binding, so being interrupted early wastes most of it.
func _process_bind(delta: float) -> void:
	_accelerate_toward(Vector3.ZERO, delta)
	var due := bind_heal * minf(_state_time / bind_time, 1.0)
	if due > _bind_healed:
		heal(due - _bind_healed)
		_bind_healed = due
	if _state_time >= bind_time:
		_enter_state(State.FREE)


## Knocked off balance for `duration` seconds: pushed away from the blow, with no control until it ends.
func _knock_off_balance(from_position: Vector3, duration: float, push: float, animation: String) -> void:
	var away := global_position - from_position
	away.y = 0.0
	_hurt_push = away.normalized() * push
	_hurt_duration = duration
	_enter_state(State.HURT)
	model.play_action(animation, duration + 0.2)


func _process_hurt(delta: float) -> void:
	_set_planar_velocity(_hurt_push)
	_hurt_push = _hurt_push.move_toward(Vector3.ZERO, 25.0 * delta)
	if _state_time >= _hurt_duration:
		_enter_state(State.FREE)


## Every state change goes through here: leaving FREE drops the shield and ends a sprint.
func _enter_state(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	_haft_set = false
	_holding = false
	if new_state != State.FREE:
		if _guard_up:
			_set_guard(false)
		_sprinting = false
		_aiming = false
		_hide_ring()


# --- Lock-on and interaction -------------------------------------------------------

func _update_lock_on() -> void:
	if state == State.DEAD:
		_set_lock_target(null)
		return
	if Input.is_action_just_pressed("lock_on"):
		_set_lock_target(null if lock_target else _find_lock_candidate(_mouse_aim_point()))
	if lock_target == null:
		return
	if not lock_target.is_alive():
		# Target fell: hop to the next nearest enemy, if any.
		_set_lock_target(_find_lock_candidate(global_position))
	elif global_position.distance_to(lock_target.global_position) > lock_break_range:
		_set_lock_target(null)


func _update_interact() -> void:
	var best: Node3D = null
	var best_distance := interact_range
	if state != State.DEAD:
		for node: Node3D in get_tree().get_nodes_in_group("interactable"):
			var distance := global_position.distance_to(node.global_position)
			if distance < best_distance and node.can_interact():
				best = node
				best_distance = distance
	if best != interact_target:
		interact_target = best
		interact_target_changed.emit(best)
	if best and state == State.FREE and Input.is_action_just_pressed("interact"):
		best.interact(self)


func _find_lock_candidate(near_point: Vector3) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_alive() or global_position.distance_to(enemy.global_position) > lock_range:
			continue
		var distance := near_point.distance_to(enemy.global_position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best


func _set_lock_target(target: Node3D) -> void:
	if target == lock_target:
		return
	if is_instance_valid(lock_target):
		lock_target.targeted = false
	lock_target = target
	if target:
		target.targeted = true
	lock_marker.visible = target != null
	lock_target_changed.emit(target)


func _process(_delta: float) -> void:
	if lock_target:
		var bob := sin(Time.get_ticks_msec() * 0.005) * 0.1
		lock_marker.global_position = lock_target.global_position + Vector3(0.0, 3.0 + bob, 0.0)
		lock_marker.rotate_y(0.04)


# --- Stamina and helpers -------------------------------------------------------------

func _process_stamina(delta: float) -> void:
	if state == State.ATTACK or state == State.DODGE or _sprinting:
		return
	if _regen_wait > 0.0:
		_regen_wait -= delta
	elif stamina < max_stamina:
		var regen := stamina_regen * (FLASK_REGEN if _flask_left > 0.0 else 1.0)
		stamina = minf(stamina + regen * delta, max_stamina)
		stamina_changed.emit(stamina, max_stamina)


func _spend_stamina(amount: float) -> void:
	stamina = maxf(stamina - amount, 0.0)
	_regen_wait = stamina_regen_delay
	stamina_changed.emit(stamina, max_stamina)


func _hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func _input_direction() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, ISO_YAW)


func _mouse_aim_direction() -> Vector3:
	var offset := _mouse_aim_point() - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > 0.2 else Vector3.ZERO


## Where the cursor meets waist height; the player's own position if it can't be resolved.
func _mouse_aim_point() -> Vector3:
	if Settings.using_pad:
		return _pad_aim_point()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return global_position
	var mouse := get_viewport().get_mouse_position()
	var ground := Plane(Vector3.UP, global_position.y + 1.0)
	var hit: Variant = ground.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	return hit if hit != null else global_position


## The pad's cursor: where the right stick points, farther the harder it's pushed; let go,
## a few strides along the way she's walking (or facing).
func _pad_aim_point() -> Vector3:
	var stick := Vector2.ZERO
	if InputMap.has_action("aim_left"):
		stick = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	var dir := _input_direction()
	var reach := 4.0
	if stick != Vector2.ZERO:
		dir = Vector3(stick.x, 0.0, stick.y).rotated(Vector3.UP, ISO_YAW)
		reach = lerpf(2.0, THROW_RANGE, stick.length())
	if dir == Vector3.ZERO:
		dir = _body_forward()
	return global_position + dir.normalized() * reach + Vector3.UP


func _flat_direction_to(target: Node3D) -> Vector3:
	var offset := target.global_position - global_position
	offset.y = 0.0
	return offset.normalized()


## Where the body faces on the ground plane (ignoring its lean).
func _body_forward() -> Vector3:
	var yaw := body.rotation.y
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func _turn_toward(dir: Vector3, delta: float) -> void:
	body.rotation.y = lerp_angle(body.rotation.y, _yaw_for(dir), 1.0 - exp(-turn_speed * delta))


func _yaw_for(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func _planar_velocity() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)


func _set_planar_velocity(v: Vector3) -> void:
	velocity.x = v.x
	velocity.z = v.z
