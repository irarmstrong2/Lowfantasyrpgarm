extends EnemyBase
## Varn footman: shield and sword, one committed thrust. The backbone of every garrison.
## Two or more closing on you form a line: side by side across your front, shields up, at a
## steady walk, and a blow from the front on a shield in the line is partly turned. The line
## breaks when they're in reach to thrust. Get round its end, or split them up.

const LINE_REACH := 7.0
const LINE_GAP := 1.6
const LINE_PACE := 0.7
## Share of a frontal blow a shield in the line turns.
const LINE_TURNS := 0.35
const FRONT := 0.3
const LINE_LINES := ["Form up!", "Shields together!", "Step. Step.", "Hold the line!"]

## In a line this tick (set while he advances, read and cleared each physics frame).
var in_line := false
var _lined := false
var _called := false


func _init() -> void:
	melee_actions = {
		&"thrust": {"damage": 18.0, "animation": "1H_Melee_Attack_Stab"},
	}


## Pursuing you: with other footmen near you, take a place in the line instead of your spot.
func move_toward_point(point: Vector3) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if alerted and player and point.distance_to(player.global_position) < 0.5:
		var slot := line_slot(player)
		if slot != Vector3.INF:
			super(slot)
			_move_dir *= LINE_PACE
			_lined = true
			return
	super(point)


## His place in the line across `player`'s front, or Vector3.INF when there's no line: the
## footmen within LINE_REACH of you, ordered along the line so nobody crosses another.
func line_slot(player: Node3D) -> Vector3:
	var mates: Array[EnemyBase] = []
	for other in get_parent().get_children():
		if other is EnemyBase and other.get_script() == get_script() and other.is_alive() and other.alerted \
				and other.state != State.STAGGER and other.global_position.distance_to(player.global_position) < LINE_REACH:
			mates.append(other)
	if mates.size() < 2 or not self in mates:
		return Vector3.INF
	var middle := Vector3.ZERO
	for mate in mates:
		middle += mate.global_position
	middle /= mates.size()
	var toward := middle - player.global_position
	toward.y = 0.0
	if toward.length() < 0.1:
		return Vector3.INF
	var across := Vector3(-toward.z, 0.0, toward.x).normalized()
	mates.sort_custom(func(a: EnemyBase, b: EnemyBase) -> bool: return a.global_position.dot(across) < b.global_position.dot(across))
	var index := mates.find(self)
	if index == 0 and not _called:
		_called = true
		bark("", LINE_LINES.pick_random())
	var along := (index - (mates.size() - 1) * 0.5) * LINE_GAP
	# Close enough that the ends of a line of three can still reach you with a thrust.
	return player.global_position + toward.normalized() * 1.2 + across * along


## Hook the shield: his shield hauled out of the line for `seconds`.
func open_guard(seconds: float) -> void:
	guard_open_left = seconds
	Sfx.play("hit_armour", global_position)


func take_damage(amount: float, from_position: Vector3) -> void:
	if in_line and state == State.ACTIVE and guard_open_left <= 0.0:
		var toward := from_position - global_position
		toward.y = 0.0
		if toward.length_squared() > 0.0001 and (-body.global_basis.z).dot(toward.normalized()) > FRONT:
			Sfx.play("parry", global_position)
			amount *= 1.0 - LINE_TURNS
	super(amount, from_position)


func _physics_process(delta: float) -> void:
	in_line = _lined and state == State.ACTIVE
	_lined = false
	model.set_guard(in_line and guard_open_left <= 0.0)
	super(delta)
