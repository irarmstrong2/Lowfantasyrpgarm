extends "res://scripts/fx/fire_fx.gd"
## The existing burned cart only smoulders; no flame, glow, light or damage.
func _ready() -> void:
	size = 0.80
	area = Vector3(0.40, 0.025, 0.60)
	_draw_textures()
	var system := _smoke()
	# A light updraft lets a few wisps clear the existing rubble before they fade.
	system.process_material.initial_velocity_min = 0.8
	system.process_material.initial_velocity_max = 1.1
	system.process_material.damping_min = 0.08
	system.process_material.damping_max = 0.20
	# The cart has no firelight: cool ash grey separates the same smoke from black timber.
	system.process_material.color_ramp = _ramp([
		[0.0, Color(0.36,0.38,0.40,0.0)], [0.15, Color(0.40,0.42,0.44,0.60)],
		[0.6, Color(0.32,0.34,0.36,0.36)], [1.0, Color(0.27,0.29,0.31,0.0)]])
	_add(system, 12)
