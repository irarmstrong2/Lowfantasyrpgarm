extends Node3D
## Something the player can use once (a strongbox, a quiet corner). Emits `used`; whoever
## built it decides what that means.

signal used(node: Node3D)

@export var prompt := "Use"

var spent := false


func _ready() -> void:
	add_to_group("interactable")


## Hidden ones wait: the prologue's case file shows once its room is clear.
func can_interact() -> bool:
	return not spent and is_visible_in_tree()


func interact(_player: Node3D) -> void:
	spent = true
	used.emit(self)
