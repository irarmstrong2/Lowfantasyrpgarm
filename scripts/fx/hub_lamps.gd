extends Node3D
## Small warm lights by the Old Baths' quieter stations (Nell, the crew board, the stores and the
## fence), which sat in the dark between the braziers. It lives in night_environment.tscn and acts
## only in a scene that has hub `stations` (scripts/old_baths.gd); everywhere else it does nothing.
## Each light hangs under its station, so it shows and hides with it.

const FLICKER := preload("res://scripts/fx/flicker_light.gd")
## Station -> where its light hangs from the station: up, and out into the room.
const LIGHTS := {
	&"nell": Vector3(-0.6, 2.4, 0.4),
	&"crew": Vector3(0.0, 2.4, 0.8),
	&"stores": Vector3(0.0, 2.4, 0.8),
	&"sell": Vector3(0.7, 2.4, -0.6),
}


func _ready() -> void:
	# The hub fills `stations` in its own _ready, which comes after this one.
	await get_tree().process_frame
	var hub := _hub()
	if hub == null:
		return
	for id: StringName in LIGHTS:
		if hub.stations.has(id):
			var light: OmniLight3D = FLICKER.new()
			light.light_color = Color(1.0, 0.7, 0.42)
			light.light_energy = 1.1
			light.omni_range = 5.0
			light.flicker_strength = 0.12
			light.position = LIGHTS[id]
			hub.stations[id].add_child(light)


func _hub() -> Node:
	var node := get_parent()
	while node:
		if "stations" in node and node.stations is Dictionary:
			return node
		node = node.get_parent()
	return null
