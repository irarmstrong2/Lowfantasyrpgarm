extends Node3D
## A place in the hub the player can use any number of times (map table, crew board, smith, a
## person to talk to). Emits `used`; the hub decides what opens.

signal used(station: Node3D)

@export var prompt := "Use"


func _ready() -> void:
	add_to_group("interactable")


func can_interact() -> bool:
	return visible


func interact(_player: Node3D) -> void:
	used.emit(self)
