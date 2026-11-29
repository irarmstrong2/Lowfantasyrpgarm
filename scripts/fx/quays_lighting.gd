extends Node
## Raid lighting palettes. The shared night environment is copied, not modified.

## Ambient colour, ambient energy, exposure, moon colour, moon energy, character fill.
## Small differences keep the city coherent and the characters readable at the raid camera.
const PALETTES := {
	&"quays": [Color(0.375, 0.41, 0.52), 0.77, 1.06, Color(0.54, 0.61, 0.82), 0.95, Color("ffd19c")],
	&"saltmarket": [Color(0.38, 0.42, 0.49), 0.78, 1.06, Color(0.57, 0.64, 0.78), 0.94, Color("f1cba4")],
	&"tanners_row": [Color(0.39, 0.38, 0.40), 0.78, 1.05, Color(0.55, 0.56, 0.68), 0.90, Color("e8ba91")],
	&"shambles": [Color(0.40, 0.37, 0.39), 0.76, 1.05, Color(0.55, 0.55, 0.68), 0.91, Color("efba95")],
	&"weavers_steps": [Color(0.37, 0.38, 0.47), 0.78, 1.06, Color(0.56, 0.58, 0.79), 0.94, Color("efc7a4")],
	&"candle_lane": [Color(0.40, 0.38, 0.40), 0.77, 1.05, Color(0.57, 0.56, 0.68), 0.90, Color("ffd09a")],
	&"goldsmiths_walk": [Color(0.40, 0.40, 0.45), 0.78, 1.06, Color(0.60, 0.61, 0.76), 0.94, Color("f7d3a4")],
	&"bourse": [Color(0.37, 0.40, 0.46), 0.77, 1.06, Color(0.56, 0.61, 0.77), 0.94, Color("f3c99c")],
	&"lindenhall": [Color(0.36, 0.41, 0.42), 0.78, 1.06, Color(0.54, 0.63, 0.72), 0.93, Color("e9cba5")],
	&"outer_ward": [Color(0.35, 0.39, 0.48), 0.78, 1.07, Color(0.51, 0.60, 0.80), 0.97, Color("e9c5a5")],
	&"treasury": [Color(0.38, 0.39, 0.43), 0.79, 1.06, Color(0.57, 0.59, 0.72), 0.91, Color("f5c493")],
	&"keep": [Color(0.35, 0.38, 0.47), 0.78, 1.07, Color(0.52, 0.58, 0.79), 0.98, Color("f0c3a0")],
}

const FILL_NAME := "QuaysWarmFill"
var _raid: Node
var _fill_color := Color.WHITE


func _ready() -> void:
	_apply.call_deferred()


func _apply() -> void:
	_raid = get_parent()
	if _raid == null:
		return
	var district := StringName(_raid.get("district"))
	if not PALETTES.has(district):
		return
	var palette: Array = PALETTES[district]
	_fill_color = palette[5]
	var world := _raid.get_node_or_null("NightEnvironment/WorldEnvironment") as WorldEnvironment
	var moon := _raid.get_node_or_null("NightEnvironment/Moon") as DirectionalLight3D
	if world == null or world.environment == null or moon == null:
		return
	world.environment = world.environment.duplicate(true)
	var environment := world.environment
	var sky: Dictionary = DistrictData.SKIES.get(district, {})
	# The startup sky owns these fields when supplied. Retain the older exposure and
	# character fills without undoing its district mood (or the rain's later dimming).
	if not sky.has("ambient_color"): environment.ambient_light_color = palette[0]
	if not sky.has("ambient_energy"): environment.ambient_light_energy = palette[1]
	environment.tonemap_exposure = palette[2]
	environment.ssao_intensity = 1.85
	if not sky.has("moon_color"): moon.light_color = palette[3]
	if not sky.has("moon_energy"): moon.light_energy = palette[4]
	for group in ["player", "enemies"]:
		for actor in get_tree().get_nodes_in_group(group):
			_add_fill(actor)
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is CharacterBody3D and (node.is_in_group("player") or node.is_in_group("enemies")):
		_add_fill.call_deferred(node)


func _add_fill(actor: Node) -> void:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or not _raid.is_ancestor_of(actor):
		return
	if actor.has_node(FILL_NAME):
		return
	var light := OmniLight3D.new()
	light.name = FILL_NAME
	light.position = Vector3(0.1, 2.6, 0.6)
	light.omni_range = 5.0
	light.omni_attenuation = 1.25
	light.shadow_enabled = false
	light.light_color = _fill_color
	light.light_energy = 0.85
	actor.add_child(light)
