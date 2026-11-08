extends StaticBody3D
## A stack of Varn supplies. Interact to set it alight; the raid's objective section has three.

signal burned(depot: Node3D)

var prompt := "Fire the stores"
var lit := false

@onready var fire: Node3D = $Fire


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("nav_source")
	fire.visible = false


func can_interact() -> bool:
	return not lit


func interact(_player: Node3D) -> void:
	lit = true
	fire.visible = true
	($Fire/Flames as CPUParticles3D).emitting = true
	Sfx.play("wall_slam", global_position)
	burned.emit(self)
