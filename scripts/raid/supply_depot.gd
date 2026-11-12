extends StaticBody3D
## A stack of Varn supplies. Interact to set it alight; the raid's objective section has three.
## Once one is lit the fire takes the rest by itself (warehouse_fire.gd), so the others stop
## taking a light.

signal burned(depot: Node3D)

var prompt := "Fire the stores"
var lit := false
## The fire's already in the warehouse: it will take this one without you.
var catching := false

@onready var fire: Node3D = $Fire


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("nav_source")
	fire.visible = false


func can_interact() -> bool:
	return not lit and not catching


func interact(_player: Node3D) -> void:
	lit = true
	fire.visible = true
	$Fire/Flames.emitting = true
	Sfx.play("wall_slam", global_position)
	burned.emit(self)
