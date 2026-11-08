extends OmniLight3D
## A small flame's light (wall torches, street lamps): it wavers like the braziers' (scripts/brazier.gd)
## but without their crackle, since there are many of them. No shadows: they're cheap.

@export var flicker_strength := 0.3
@export var flicker_speed := 9.0

var _base_energy := 0.0
var _noise := FastNoiseLite.new()
var _time := 0.0


func _ready() -> void:
	_base_energy = light_energy
	_noise.seed = randi()
	_noise.frequency = 0.5


func _process(delta: float) -> void:
	_time += delta * flicker_speed
	light_energy = _base_energy * (1.0 + _noise.get_noise_1d(_time) * flicker_strength)
