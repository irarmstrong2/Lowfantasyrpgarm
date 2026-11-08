extends Node3D
## Something the player can use once (a strongbox, a quiet corner). Emits `used`; whoever
## built it decides what that means.

signal used(node: Node3D)

@export var prompt := "Use"

var spent := false


func _ready() -> void:
	add_to_group("interactable")


func can_interact() -> bool:
	return not spent


func interact(_player: Node3D) -> void:
	spent = true
	used.emit(self)
