extends Node
## Hands the view between the explore camera and the lock-on camera, which frames the
## player and their target together (zooming out as they spread apart).
## The explore camera leads the player's movement a little, and eases back while sprinting.

const LOCKED_PRIORITY := 20

@export var player: Node3D
@export var lock_cam: Node3D
@export var player_cam: Node3D
## How far the explore camera looks ahead of a moving player (m), and how quickly it gets there.
@export var lead_distance := 1.5
@export var lead_rate := 2.5
## How far it draws back along its view while the player sprints (m).
@export var sprint_pullback := 1.5
## How far it draws back while the player is in an open street (a section whose template is "open").
@export var open_pullback := 4.0

var _base_offset := Vector3.ZERO
var _lead := Vector3.ZERO
var _pullback := 0.0
var _open_pullback := 0.0


func _ready() -> void:
	player.lock_target_changed.connect(_on_lock_target_changed)
	if player_cam:
		_base_offset = player_cam.follow_offset


func _physics_process(delta: float) -> void:
	if player_cam == null:
		return
	var moving: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z) / player.move_speed
	var lead: Vector3 = moving.limit_length(1.0) * lead_distance if player.is_alive() else Vector3.ZERO
	_lead = _lead.lerp(lead, 1.0 - exp(-lead_rate * delta))
	_pullback = lerpf(_pullback, sprint_pullback if player.is_sprinting() else 0.0, 1.0 - exp(-2.0 * delta))
	_open_pullback = lerpf(_open_pullback, open_pullback if _in_open_street() else 0.0, 1.0 - exp(-1.5 * delta))
	player_cam.follow_offset = _base_offset + _lead + _base_offset.normalized() * (_pullback + _open_pullback)


## Whether the player stands in a raid section built "open" (RaidGenerator puts those in the group).
func _in_open_street() -> bool:
	for section: Node3D in get_tree().get_nodes_in_group(&"open_section"):
		var offset: Vector3 = player.global_position - section.global_position
		if absf(offset.x) <= RaidGenerator.CELL * 0.5 and absf(offset.z) <= RaidGenerator.CELL * 0.5:
			return true
	return false


func _on_lock_target_changed(target: Node3D) -> void:
	if target:
		var targets: Array[Node3D] = [player, target]
		lock_cam.follow_targets = targets
		lock_cam.priority = LOCKED_PRIORITY
	else:
		lock_cam.priority = 0
