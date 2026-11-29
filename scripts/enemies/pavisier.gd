extends EnemyBase
## A Varn pavisier (the Citadel): a tall pavise and a short blade. He screens the nearest
## crossbowman, planting himself between you and the bow, so the bolts come from behind a wall.
## Blows from the front land on the pavise and only wear his guard a little (GUARD_WEAR); get round
## him, kill the bow first, or break his guard with heavy blows, a shove or a kick. With no
## crossbowman left to screen he comes at you like a shieldman.

const LINES := ["Behind me!", "Loose!", "Hold the wall.", "Shoot, damn you!"]
## How wide the pavise covers (the dot of his facing and the way to the blow: 0.2 is about 80°).
const FRONT := 0.2
## Share of a blocked blow that wears his guard (his poise).
const GUARD_WEAR := 0.35
## How far in front of his crossbowman he stands, toward you.
const SCREEN := 1.6
## He looks for a crossbowman to screen within this range.
const WARD_RANGE := 14.0
const SHOVE_RANGE := 2.0

var ward: Node3D = null
var _shove_wait := 0.0


func _init() -> void:
	melee_actions = {
		&"shove": {"windup": 0.4, "strike": 0.12, "recovery": 0.6, "damage": 9.0, "lunge": 2.5,
			"animation": "1H_Melee_Attack_Slice_Horizontal", "reach": 1.5, "width": 1.8},
		&"thrust": {"damage": 14.0, "animation": "1H_Melee_Attack_Stab"},
	}


func take_damage(amount: float, from_position: Vector3) -> void:
	if not is_guarding_against(from_position):
		super(amount, from_position)
		return
	Sfx.play("parry", global_position)
	Fx.hit(global_position + Vector3.UP * 1.1, from_position, false)
	if randf() < 0.2:
		Fx.bark(global_position + Vector3.UP * 2.2, LINES.pick_random())
	break_poise(amount * GUARD_WEAR)


## Hook the shield: the pavise hauled aside for `seconds`.
func open_guard(seconds: float) -> void:
	guard_open_left = seconds
	Sfx.play("hit_armour", global_position)


## True when the pavise is up and toward the blow: on his feet, not mid-swing, facing it.
func is_guarding_against(from_position: Vector3) -> bool:
	if state != State.ACTIVE or guard_open_left > 0.0:
		return false
	var toward := from_position - global_position
	toward.y = 0.0
	# From straight above (fire, a building coming down): no shield turns that.
	if toward.length_squared() < 0.0001:
		return false
	return (-body.global_basis.z).dot(toward.normalized()) > FRONT


func _physics_process(delta: float) -> void:
	super(delta)
	if state != State.ACTIVE:
		return
	_shove_wait -= delta
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	if not _ward_ok():
		ward = _find_ward()
	# No bow to screen: his behaviour tree takes him at you, as a shieldman.
	bt_player.active = ward == null
	if ward == null:
		return
	var from_bow: Vector3 = player.global_position - ward.global_position
	from_bow.y = 0.0
	var spot: Vector3 = ward.global_position + from_bow.normalized() * SCREEN
	if global_position.distance_to(spot) > 0.5:
		move_toward_point(spot)
	face_point(player.global_position)
	if _shove_wait <= 0.0 and global_position.distance_to(player.global_position) < SHOVE_RANGE:
		_shove_wait = 2.0
		start_action(&"shove", player)


func _ward_ok() -> bool:
	return ward != null and is_instance_valid(ward) and ward.is_alive() and ward.global_position.distance_to(global_position) < WARD_RANGE


## The nearest living crossbowman, or null.
func _find_ward() -> Node3D:
	var best: Node3D = null
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node3D and enemy != self and enemy.scene_file_path.ends_with("crossbowman.tscn") and enemy.is_alive():
			var d: float = (enemy as Node3D).global_position.distance_to(global_position)
			if d < WARD_RANGE and (best == null or d < best.global_position.distance_to(global_position)):
				best = enemy
	return best
