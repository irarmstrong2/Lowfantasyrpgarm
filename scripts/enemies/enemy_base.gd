class_name EnemyBase
extends CharacterBody3D
## Shared body for every enemy. A behavior tree (BTPlayer child) decides *what* to do and calls
## start_action(name, target); this script and its subclasses decide *how*: movement, telegraphed
## actions, poise/stagger, damage feedback, death and respawn.
##
## Melee actions are data: subclasses fill `melee_actions` with profiles (see MELEE_DEFAULTS).
## Non-melee actions (shooting, charging) override _begin_custom_action / _process_custom_action.

signal defeated(enemy: EnemyBase)

enum State { ACTIVE, ACTION, STAGGER, DEAD }

const MELEE_DEFAULTS := {
	"windup": 0.7, "strike": 0.15, "recovery": 0.75, "damage": 20.0, "lunge": 6.0,
	"animation": "1H_Melee_Attack_Stab",
	"reach": 1.7, "width": 1.4,  # hitbox size in front of the body
	"marker": 0.0,  # ground marker length; 0 = same as reach (longer for lunges)
	"bark": [],  # shouted lines; one is picked when the windup starts
}

## Scales every telegraphed wind-up: melee wind-ups here, the crossbow's aim and the trooper's
## charge tell in their scripts. Campaign sets it from the difficulty (1.15 on Recruit).
## Read when an enemy spawns (aim, charge) or starts a swing (melee).
static var windup_mult := 1.0
## Elite soldiers (apply_elite, rolled by the raid's sections): a trait, its tag over him, and
## more coin. "health"/"poise"/"speed" multiply his own; "pace" his wind-ups; "hit" his blows;
## "burn" sets you alight for that many seconds when he lands one.
const ELITES := {
	&"armoured": {"name": "Armoured", "color": Color(0.72, 0.78, 0.9), "health": 1.5, "poise": 2.0},
	&"swift": {"name": "Swift", "color": Color(0.55, 0.88, 0.55), "speed": 1.35, "pace": 0.75},
	&"burning": {"name": "Burning", "color": Color(1.0, 0.52, 0.2), "burn": 2},
	&"hardened": {"name": "Hardened", "color": Color(0.92, 0.8, 0.42), "health": 1.25, "hit": 1.25, "pace": 0.9},
}
const ELITE_COIN := 2
const BURN_DPS := 7.0
var elite := &""
var pace := 1.0
var hit_mult := 1.0
var burn_seconds := 0

@export var move_speed := 3.6
@export var turn_speed := 8.0
## Ground acceleration and braking (m/s²): they take a moment to get going and to stop.
@export var acceleration := 26.0
@export var braking := 22.0
@export var max_health := 70.0
## Damage the enemy can absorb before staggering. Refills after a short pause without hits.
@export var max_poise := 30.0
@export var poise_regen := 15.0
@export var poise_regen_delay := 2.5
@export var stagger_time := 1.1
## Seconds before a dead enemy returns to its start point; 0 keeps it dead.
@export var respawn_time := 8.0
## Coin dropped on death (random in range).
@export var coin_drop := Vector2i.ZERO

## Shared across enemies: the last time any of them barked (msec), and the gap between.
static var _last_bark := -100000
## Brenner in Defaced plate (Campaign.crew_bonus "dread"): gang toughs run sooner, clerks lose
## their nerve, and the garrison says who he is. Set by the raid at its start.
static var dread := false
## The week's condition in this raid (Campaign.CONDITIONS key; the raid sets it).
static var condition := &""
const BARK_GAP_MS := 2500

var health := 0.0
var poise := 0.0
var state := State.ACTIVE
## Set by the player while locked on to this enemy (keeps the overhead bars visible).
var targeted := false
## Seconds the current stagger lasts (longer when stunned against a wall).
var stagger_duration := 0.0
## Seconds his shield or guard is still hauled aside (open_guard: Oddo's Hook the shield). Only
## the men with a guard to open (footman, shieldman, pavisier, duellist) have open_guard().
var guard_open_left := 0.0

var melee_actions := {}

var _state_time := 0.0
var _move_dir := Vector3.ZERO
var _face_dir := Vector3.ZERO
## Walking momentum; actions and staggers bleed it off rather than dropping it.
var _walk_velocity := Vector3.ZERO
var _knockback := Vector3.ZERO
var _poise_wait := 0.0
var _action_name := &""
var _action: Dictionary = {}
var _action_target: Node3D
var _hit_landed := false
var _home := Vector3.ZERO
var _telegraph_material: StandardMaterial3D
var _hit_shape: BoxShape3D

## A hand-built room's man (raid_section.post_guards) waits at his post or walks his patrol until
## he sees or hears you, is hurt, or his room is sprung. Everyone else is alerted from the start.
var alerted := true
var post_section: Node
var patrol: Array[Vector3] = []
const SIGHT_RANGE := 12.0
const SIGHT_HALF_ANGLE := 60.0
const HEARING := 4.0
const SENSE_EVERY := 0.2
var _sense_left := 0.0
var _patrol_to := 1
## Which way a posted man looks (his post's way, or the way he's walking his patrol).
var post_look := Vector3.ZERO
var _watch_dir := Vector3.ZERO

@onready var body: Node3D = $Body
@onready var model: Node3D = $Body/Model
@onready var hitbox: Area3D = $Body/Hitbox
@onready var telegraph: MeshInstance3D = $Body/Telegraph
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var bt_player: BTPlayer = $BTPlayer


func _ready() -> void:
	health = max_health
	poise = max_poise
	_home = global_position
	_telegraph_material = telegraph.get_active_material(0).duplicate()
	telegraph.material_override = _telegraph_material
	_hit_shape = ($Body/Hitbox/Shape as CollisionShape3D).shape.duplicate()
	($Body/Hitbox/Shape as CollisionShape3D).shape = _hit_shape
	_set_tell(0.0)


func _physics_process(delta: float) -> void:
	_state_time += delta
	guard_open_left = maxf(guard_open_left - delta, 0.0)
	if not alerted:
		_tick_post(delta)
	if not is_on_floor():
		velocity += get_gravity() * delta

	var planar := Vector3.ZERO
	var wanted := _move_dir * move_speed if state == State.ACTIVE else Vector3.ZERO
	_walk_velocity = _walk_velocity.move_toward(wanted, (acceleration if wanted != Vector3.ZERO else braking) * delta)
	match state:
		State.ACTIVE:
			planar = _walk_velocity
			if _move_dir != Vector3.ZERO:
				_turn_toward(_move_dir, delta)
			elif _face_dir != Vector3.ZERO:
				_turn_toward(_face_dir, delta)
		State.ACTION:
			planar = _walk_velocity + (_process_melee(delta) if _action_is_melee() else _process_custom_action(delta))
		State.STAGGER:
			if _state_time >= stagger_duration:
				_recover()

	planar += _knockback
	_knockback = _knockback.move_toward(Vector3.ZERO, 25.0 * delta)
	velocity.x = planar.x
	velocity.z = planar.z
	move_and_slide()
	_slide_walk_velocity()
	if state == State.ACTION and not _action_is_melee():
		_after_custom_move()
	model.set_move_speed(Vector2(velocity.x, velocity.z).length() if state == State.ACTIVE else 0.0)

	# Behavior tree tasks set these every tick they want movement.
	_move_dir = Vector3.ZERO
	_face_dir = Vector3.ZERO
	_process_poise(delta)


## Makes him an elite (ELITES): call before he's added to the tree. A tag in the trait's colour
## goes over his head.
func apply_elite(id: StringName) -> void:
	var data: Dictionary = ELITES.get(id, {})
	if data.is_empty():
		return
	elite = id
	max_health *= float(data.get("health", 1.0))
	max_poise *= float(data.get("poise", 1.0))
	move_speed *= float(data.get("speed", 1.0))
	pace = float(data.get("pace", 1.0))
	hit_mult = float(data.get("hit", 1.0))
	burn_seconds = int(data.get("burn", 0))
	coin_drop *= ELITE_COIN
	var tag := Label3D.new()
	tag.name = "EliteTag"
	tag.text = data.name
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.pixel_size = 0.005
	tag.font_size = 40
	tag.outline_size = 10
	tag.modulate = data.color
	tag.position = Vector3(0, 2.6, 0)
	add_child(tag)
	if burn_seconds > 0:
		var glow := OmniLight3D.new()
		glow.light_color = data.color
		glow.light_energy = 1.2
		glow.omni_range = 2.5
		glow.position = Vector3(0, 1.2, 0)
		add_child(glow)


## A burning elite's blow: the player burns once a second for burn_seconds (their burn_taken
## meta scales it, as it does burning ground).
func _set_alight(target: Node3D) -> void:
	for i in burn_seconds:
		await get_tree().create_timer(1.0, false).timeout
		if not is_instance_valid(target) or not target.is_alive():
			return
		target.take_damage(BURN_DPS * float(target.get_meta(&"burn_taken", 1.0)), target.global_position)


# --- Called by behavior tree tasks -------------------------------------------

## How hard a killing blow throws the body back (m/s, bled off like any knockback).
const KILL_THROW := 7.0


func is_alive() -> bool:
	return state != State.DEAD


## Staggered: wide open, and the player's blows do more (Player.opening_mult).
func is_open() -> bool:
	return state == State.STAGGER


func is_busy() -> bool:
	return state == State.ACTION


## Kept for the original melee tree and tests.
func is_attacking() -> bool:
	return is_busy()


## Override to make an enemy break off (see GangTough).
func is_frightened() -> bool:
	return false


func move_toward_point(point: Vector3) -> void:
	nav_agent.target_position = point
	var dir := nav_agent.get_next_path_position() - global_position
	dir.y = 0.0
	if dir.length() < 0.05:
		# No path yet (navmesh still baking): head straight for it.
		dir = point - global_position
		dir.y = 0.0
	_move_dir = dir.normalized()


## Steps directly away from a point, sliding along walls.
func move_away_from(point: Vector3) -> void:
	var dir := global_position - point
	dir.y = 0.0
	_move_dir = dir.normalized()


## Waiting at a post: stand facing its way, or walk the patrol; look and listen for the player.
func _tick_post(delta: float) -> void:
	if state != State.ACTIVE:
		return
	if patrol.size() >= 2:
		var to: Vector3 = patrol[_patrol_to]
		var flat := to - global_position
		flat.y = 0.0
		if flat.length() < 0.6:
			_patrol_to = (_patrol_to + 1) % patrol.size()
		else:
			move_toward_point(to)
			_watch_dir = _move_dir
	else:
		# The base clears facing every frame (the trees re-set it each tick): hold the post's way.
		_move_dir = Vector3.ZERO
		_face_dir = post_look
		_watch_dir = post_look
	_sense_left -= delta
	if _sense_left <= 0.0:
		_sense_left = SENSE_EVERY
		if senses_player():
			_raise()


## Close enough to hear, or in front of him, in range and with nothing solid between.
func senses_player() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or not player.is_alive():
		return false
	var to := player.global_position - global_position
	to.y = 0.0
	var away := to.length()
	if away <= HEARING:
		return true
	if away > SIGHT_RANGE:
		return false
	var facing := _watch_dir
	if facing == Vector3.ZERO or facing.normalized().dot(to / away) < cos(deg_to_rad(SIGHT_HALF_ANGLE)):
		return false
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, player.global_position + Vector3.UP * 1.2, 1)
	query.exclude = [get_rid(), player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## He's seen you: his whole room turns on you.
func _raise() -> void:
	if is_instance_valid(post_section) and post_section.has_method("alert_all"):
		post_section.alert_all()
	else:
		alert()


func alert() -> void:
	if alerted:
		return
	alerted = true
	patrol.clear()
	_move_dir = Vector3.ZERO


func face_point(point: Vector3) -> void:
	_face_dir = point - global_position
	_face_dir.y = 0.0


func start_action(action_name: StringName, target: Node3D) -> void:
	if state != State.ACTIVE:
		return
	state = State.ACTION
	_state_time = 0.0
	_action_name = action_name
	_action_target = target
	_hit_landed = false
	if melee_actions.has(action_name):
		_action = MELEE_DEFAULTS.merged(melee_actions[action_name], true)
		_action.windup = float(_action.windup) * windup_mult * pace
		_begin_melee()
	else:
		_action = {}
		_begin_custom_action(action_name, target)


## Melee shorthand used by the original tree.
func start_attack(target: Node3D) -> void:
	start_action(melee_actions.keys()[0], target)


# --- Combat --------------------------------------------------------------------

## A line from BarkData for this kind of enemy ("spot", "hurt", "ally_down"), or `text`
## itself; one shout at a time across all enemies, so a fight doesn't become a chorus.
func bark(kind: String, text := "") -> void:
	var now := Time.get_ticks_msec()
	if state == State.DEAD or now - _last_bark < BARK_GAP_MS:
		return
	var words := text if text != "" else BarkData.line(StringName(scene_file_path.get_file().get_basename()), kind)
	if dread and kind == "spot" and text == "" and randf() < 0.5:
		words = BarkData.DREAD.pick_random()
	if words == "":
		return
	_last_bark = now
	Fx.bark(global_position + Vector3.UP * 2.2, words)


func take_damage(amount: float, from_position: Vector3) -> void:
	if state == State.DEAD:
		return
	if not alerted:
		_raise()
	if health - amount > 0.0 and randf() < 0.2:
		bark("hurt")
	health -= amount
	poise -= amount
	_poise_wait = poise_regen_delay
	model.flash()
	Sfx.play("hit", global_position)
	Fx.hit(global_position + Vector3.UP * 1.1, from_position, amount >= 20.0)
	Fx.damage_number(global_position + Vector3.UP * 1.7, amount, "heavy" if amount >= 20.0 else "normal")

	var away := global_position - from_position
	away.y = 0.0
	away = away.normalized()
	if health <= 0.0:
		_knockback = away * KILL_THROW
		_die()
	else:
		if poise <= 0.0:
			stagger(away * 5.0, stagger_time)
		else:
			_knockback = away * 1.5
		_on_damaged()


## Poise damage with no wound (a parried blow, a shield shove). Staggers when poise runs out.
func break_poise(amount: float) -> void:
	if state == State.DEAD:
		return
	poise -= amount
	_poise_wait = poise_regen_delay
	if poise <= 0.0:
		# Thrown back the way they came.
		stagger(body.global_basis.z * 3.0, stagger_time)


## Shoves the body along the ground: `push` is the starting velocity, which bleeds off at 25 m/s²
## (10 m/s carries about 2 m).
func knock_back(push: Vector3) -> void:
	if state != State.DEAD:
		push.y = 0.0
		_knockback = push


func stagger(push: Vector3, duration: float) -> void:
	_end_action()
	state = State.STAGGER
	_state_time = 0.0
	stagger_duration = duration
	poise = max_poise
	_knockback = push
	model.play_action("Hit_B", minf(duration, 1.2))
	Sfx.play("stagger", global_position)
	Fx.shake(0.5)
	bt_player.active = false


## Hook for subclasses (e.g. deciding to run away).
func _on_damaged() -> void:
	pass


func _recover() -> void:
	state = State.ACTIVE
	bt_player.active = true
	bt_player.restart()


func _die() -> void:
	_end_action()
	state = State.DEAD
	bt_player.active = false
	collision_layer = 0
	model.die()
	Sfx.play("death", global_position)
	if coin_drop.y > 0:
		Sfx.play("coins", global_position)
	defeated.emit(self)
	if respawn_time <= 0.0:
		return
	await get_tree().create_timer(respawn_time).timeout
	global_position = _home
	reset_physics_interpolation()
	model.revive()
	health = max_health
	poise = max_poise
	collision_layer = 4
	_recover()


func _end_action() -> void:
	if state == State.ACTION:
		state = State.ACTIVE
	telegraph.visible = false
	_set_tell(0.0)
	_end_custom_action()


# --- Melee actions ------------------------------------------------------------

func _action_is_melee() -> bool:
	return not _action.is_empty()


func _begin_melee() -> void:
	var reach: float = _action.reach
	var width: float = _action.width
	_hit_shape.size = Vector3(width, 1.4, reach)
	hitbox.position.z = -(reach * 0.5 + 0.35)
	var marker: float = _action.marker if _action.marker > 0.0 else reach
	telegraph.position.z = -(marker * 0.5 + 0.35)
	telegraph.visible = true
	model.play_action(_action.animation, _action.windup + _action.strike + _action.recovery * 0.5)
	if not _action.bark.is_empty():
		Fx.bark(global_position + Vector3.UP * 2.4, _action.bark.pick_random())


func _process_melee(delta: float) -> Vector3:
	var windup: float = _action.windup
	var strike_end: float = windup + _action.strike
	if _state_time < windup:
		var p := _state_time / windup
		# Tracks the target early in the windup, then commits so it can be dodged.
		if p < 0.7 and is_instance_valid(_action_target):
			_turn_toward(_action_target.global_position - global_position, delta * 2.0)
		_set_tell(p)
		return Vector3.ZERO

	if _state_time < strike_end:
		if telegraph.visible:
			Sfx.play("swing", global_position)
		telegraph.visible = false
		_set_tell(0.0)
		if not _hit_landed:
			for target in hitbox.get_overlapping_bodies():
				if target.is_in_group("player"):
					target.take_damage(float(_action.damage) * hit_mult, global_position, self)
					_hit_landed = true
					if burn_seconds > 0:
						_set_alight(target)
		return -body.global_basis.z * float(_action.lunge)

	if _state_time >= strike_end + float(_action.recovery):
		_end_action()
	return Vector3.ZERO


## Telegraph strength 0..1: ground marker opacity/size and body glow.
func _set_tell(amount: float) -> void:
	model.set_glow(amount)
	_telegraph_material.albedo_color = Settings.telegraph_color(amount * 0.55)
	var width: float = _action.get("width", 1.4) / 1.4 if _action_is_melee() else 1.0
	var reach := 1.0
	if _action_is_melee():
		reach = (_action.marker if _action.marker > 0.0 else _action.reach) / 1.7
	var grow := lerpf(0.4, 1.0, amount)
	telegraph.scale = Vector3(width * grow, 1.0, reach * grow)


# --- Custom (non-melee) actions: override in subclasses -------------------------

func _begin_custom_action(_name: StringName, _target: Node3D) -> void:
	_end_action()


func _process_custom_action(_delta: float) -> Vector3:
	return Vector3.ZERO


## Called right after move_and_slide during a custom action (e.g. to detect wall impacts).
func _after_custom_move() -> void:
	pass


func _end_custom_action() -> void:
	pass


# --- Helpers ------------------------------------------------------------------

func _process_poise(delta: float) -> void:
	if _poise_wait > 0.0:
		_poise_wait -= delta
	elif poise < max_poise:
		poise = minf(poise + poise_regen * delta, max_poise)


## Contacts take the into-the-obstacle part out of the walking momentum, so it slides along walls.
func _slide_walk_velocity() -> void:
	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		normal.y = 0.0
		if normal.length_squared() > 0.01 and _walk_velocity.dot(normal) < 0.0:
			_walk_velocity = _walk_velocity.slide(normal.normalized())


func _turn_toward(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	body.rotation.y = lerp_angle(body.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-turn_speed * delta))


func _flat_direction_to(point: Vector3) -> Vector3:
	var offset := point - global_position
	offset.y = 0.0
	return offset.normalized()
