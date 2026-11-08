extends Node
## Hands the view between the explore camera and the lock-on camera, which frames the
## player and their target together (zooming out as they spread apart).

const LOCKED_PRIORITY := 20

@export var player: Node3D
@export var lock_cam: Node3D


func _ready() -> void:
	player.lock_target_changed.connect(_on_lock_target_changed)


func _on_lock_target_changed(target: Node3D) -> void:
	if target:
		var targets: Array[Node3D] = [player, target]
		lock_cam.follow_targets = targets
		lock_cam.priority = LOCKED_PRIORITY
	else:
		lock_cam.priority = 0
