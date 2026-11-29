extends EnemyBase
## A Commission clerk with the patrol: no blade worth the name, a ledger and a whistle. He
## keeps his distance, and if he's still standing WHISTLE_TIME after he sees you, two footmen
## come running. Kill him first. (raid_section.gd hands him his section, for the footmen.)
## In a hand-built room he runs for its nearest door instead, and whistles as soon as he's there.

signal whistled(enemy: EnemyBase)

const WHISTLE_TIME := 6.0
const SEES := 12.0
const KEEPS_AWAY := 5.0
const LINES := ["Guards! Guards!", "Your name, sir? For the record.", "This will be noted.", "Someone fetch the sergeant!"]

## The section he's in (RaidSection), which sends in the footmen when he whistles.
var section: Node3D
var whistle_left := WHISTLE_TIME
var has_whistled := false
var _seen := false
## The door he's running for (hand-built rooms), and how close counts as there.
var _door := Vector3.INF
const DOOR_REACH := 1.5


func _init() -> void:
	melee_actions = {
		&"shove": {"windup": 0.5, "strike": 0.1, "recovery": 0.6, "damage": 5.0, "lunge": 2.0,
			"animation": "1H_Melee_Attack_Stab", "reach": 1.2, "width": 1.2},
	}


func _ready() -> void:
	super()
	# He doesn't fight; he keeps away and counts.
	bt_player.active = false


func _physics_process(delta: float) -> void:
	super(delta)
	# At his post he only counts; once he's seen you, he's for the whistle.
	if state != State.ACTIVE or not alerted:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var away := global_position.distance_to(player.global_position)
	if not _seen and away < SEES:
		_seen = true
		Fx.bark(global_position + Vector3.UP * 2.2, LINES.pick_random())
	if not _seen or has_whistled:
		if _seen:
			_keep_away(player, away)
		return
	# In a hand-built room he runs for its nearest door and whistles from there.
	if _door == Vector3.INF and is_instance_valid(section) and section.get("hand_built") == true and not section.doors.is_empty():
		_door = section.doors[0]
		for door: Vector3 in section.doors:
			if door.distance_to(global_position) < _door.distance_to(global_position):
				_door = door
		Fx.bark(global_position + Vector3.UP * 2.2, "I'll fetch the guard!")
	if _door != Vector3.INF:
		move_toward_point(_door)
		if Vector2(_door.x - global_position.x, _door.z - global_position.z).length() < DOOR_REACH:
			_whistle()
			return
	else:
		_keep_away(player, away)
	whistle_left -= delta * (0.6 if dread else 1.0)  # in dread, his lips won't hold the whistle
	if whistle_left <= 0.0:
		_whistle()


func _keep_away(player: Node3D, away: float) -> void:
	if away < KEEPS_AWAY:
		move_away_from(player.global_position)
	else:
		face_point(player.global_position)


func _whistle() -> void:
	has_whistled = true
	model.play_action("Cheer", 1.0)
	Fx.bark(global_position + Vector3.UP * 2.2, "*whistle*")
	Sfx.play("door", global_position)
	whistled.emit(self)
	if is_instance_valid(section) and section.has_method("spawn_wave"):
		var footmen: Array[StringName] = [&"footman", &"footman"]
		section.spawn_wave(footmen, section.spawns)


func _recover() -> void:
	super()
	bt_player.active = false
