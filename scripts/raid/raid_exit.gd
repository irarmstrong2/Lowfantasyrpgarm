extends Node3D
## The way out of the officer's yard: a cellar grate into the alleys. Opens once the officer
## is down; using it ends the raid.

signal used

var prompt := "Slip away through the cellars"
var active := false:
	set(value):
		active = value
		if is_node_ready():
			$Glow.visible = value


func _ready() -> void:
	add_to_group("interactable")
	$Glow.visible = active


func can_interact() -> bool:
	return active


func interact(_player: Node3D) -> void:
	active = false
	Sfx.play("door", global_position)
	used.emit()
