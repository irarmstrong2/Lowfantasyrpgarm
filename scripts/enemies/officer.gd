extends EnemyBase
## Garrison officer: the elite at the end of every raid. Calls out his attacks: a wide sweep
## up close, and a long lunge that covers ground when you keep your distance.
## From the Terraces up each has a trick of their own (`signature`, DistrictData
## "officer_signature"): "charge" (the lunge becomes a long, hard charge), "wrath" (hurt to half,
## he refills his guard and everything comes quicker), "reinforce" (hurt to half, he calls
## "men" into the yard through his section's spawn_wave).

const ORDER_WINDUP := 1.8
const ORDER_RECOVERY := 1.6
const ORDER_COOLDOWN := 8.0
const BROKEN_ORDER_HESITATION := 0.8
const STRAND_HEALTH_MULT := 0.9
var commands_enabled := false
var signature := {}
## Set by the raid section that spawned him (reinforcements come through it).
var section: Node
## Half health has brought out his trick (once).
var roused := false
const ROUSE_AT := 0.5
const WRATH_PACE := 0.7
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
	if commands_enabled:
		# A first-tier commander: a readable duel remains after his two guards fall.
		max_health *= STRAND_HEALTH_MULT
		melee_actions = melee_actions.duplicate(true)
		melee_actions[&"sweep"].merge({"windup": 0.75, "recovery": 0.9}, true)
		melee_actions[&"lunge"].merge({"windup": 0.95, "recovery": 1.1}, true)
		_build_order_tell()
	if signature.get("move", "") == "charge":
		melee_actions = melee_actions.duplicate(true)
		melee_actions[&"lunge"].merge({"windup": 1.0, "lunge": 22.0, "marker": 8.0, "damage": 28.0, "width": 1.6,
			"bark": [signature.get("line", "Charge!")]}, true)
	super()


## Hurt to half: the trick comes out, once.
func _on_damaged() -> void:
	super()
	if roused or health > max_health * ROUSE_AT or not signature.get("move", "") in ["wrath", "reinforce"]:
		return
	roused = true
	bark("", signature.get("line", ""))
	if signature.move == "wrath":
		poise = max_poise
		melee_actions = melee_actions.duplicate(true)
		for action: Dictionary in melee_actions.values():
			action.windup = float(action.windup) * WRATH_PACE
			action.recovery = float(action.recovery) * WRATH_PACE
	elif is_instance_valid(section) and section.has_method("spawn_wave"):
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
	super(delta)


func start_action(action_name: StringName, target: Node3D) -> void:
	if commands_enabled and state == State.ACTIVE and order_cooldown <= 0.0 and escort.any(func(guard: EnemyBase) -> bool: return is_instance_valid(guard) and guard.state == State.ACTIVE):
		super(&"command", target)
	else:
		super(action_name, target)


func _begin_custom_action(action_name: StringName, _target: Node3D) -> void:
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
	_order_words.text = "Strand: Ready!\nShove to break"
	_order_material.albedo_color = Color(1.0, 0.75, 0.3, 0.85)
	# A ring around the commander is an order; his forward marker remains a damaging attack.
	telegraph.visible = false
	_set_tell(0.25)


func _process_custom_action(delta: float) -> Vector3:
	var windup := ORDER_WINDUP * windup_mult
	if _state_time < windup:
		_set_tell(_state_time / windup)
		_order_words.text = "Strand: %s\nShove to break" % ("Ready!" if _state_time < windup * 0.5 else "By the count!")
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
		_order_words.text = "Strand: Strike!"
		_order_material.albedo_color = Color(0.65, 0.88, 0.82, 0.6)
		for guard in _ordered:
			if is_instance_valid(guard) and guard.state == State.ACTIVE and is_instance_valid(_action_target):
				if guard.melee_actions.has(&"thrust"):
					if guard.global_position.distance_to(_action_target.global_position) < 3.0:
						guard.start_action(&"thrust", _action_target)
				else:
					guard.start_action(&"shoot", _action_target)
		_release_guards()
	if _state_time >= windup + ORDER_RECOVERY:
		_end_action()
	return Vector3.ZERO


func break_poise(amount: float) -> void:
	# A deliberate shield shove breaks the order; ordinary sword blows can stagger him too.
	super(amount * 4.0 if state == State.ACTION and _action_name == &"command" else amount)


func _end_custom_action() -> void:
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
