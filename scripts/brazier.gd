extends OmniLight3D
## Flickering firelight, and the crackle of the fire when you're near.

@export var flicker_strength := 0.35
@export var flicker_speed := 9.0

var _base_energy := 0.0
var _noise := FastNoiseLite.new()
var _time := 0.0


func _ready() -> void:
	_base_energy = light_energy
	_noise.seed = randi()
	_noise.frequency = 0.5
	var stream: AudioStream = Music.load_loop(Music.AMBIENCE_DIR, &"fire")
	if stream:
		var crackle := AudioStreamPlayer3D.new()
		crackle.stream = stream
		crackle.bus = &"SFX"
		crackle.volume_db = Music.AMBIENCE_DB[&"fire"]
		crackle.unit_size = 2.5
		crackle.max_distance = 14.0
		add_child(crackle)
		crackle.play(randf() * maxf(stream.get_length() - 1.0, 0.0))


func _process(delta: float) -> void:
	_time += delta * flicker_speed
	light_energy = _base_energy * (1.0 + _noise.get_noise_1d(_time) * flicker_strength)
