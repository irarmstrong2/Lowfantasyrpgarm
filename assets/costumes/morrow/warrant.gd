extends Node3D
## Morrow's folded warrant, sealed for service. Origin matches the item-preview convention.
const PARTS := preload("res://scripts/fx/art_parts.gd")

func _ready() -> void:
	PARTS.box(self, Vector3(0.58, 0.035, 0.37), Vector3.ZERO, Color("b8aa8d"))
	PARTS.box(self, Vector3(0.58, 0.012, 0.14), Vector3(0, 0.026, -0.10), Color("c4b697"))
	PARTS.box(self, Vector3(0.065, 0.010, 0.40), Vector3(0, 0.032, 0.01), Color("665043"))
	PARTS.cylinder(self, 0.060, 0.022, Vector3(0, 0.050, 0.02), Color("5c352e"))
