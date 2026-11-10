extends Node
## Quays-only lighting treatment. The shared night environment is copied, not modified.

const FILL_NAME := "QuaysWarmFill"
var _raid: Node


func _ready() -> void:
	_apply.call_deferred()


func _apply() -> void:
	_raid = get_parent()
	if _raid == null or StringName(_raid.get("district")) != &"quays":
		return
	var world := _raid.get_node_or_null("NightEnvironment/WorldEnvironment") as WorldEnvironment
	var moon := _raid.get_node_or_null("NightEnvironment/Moon") as DirectionalLight3D
	if world == null or world.environment == null or moon == null:
		return
	world.environment = world.environment.duplicate(true)
	var environment := world.environment
	environment.ambient_light_color = Color(0.375, 0.41, 0.52)
	environment.ambient_light_energy = 0.77
	environment.tonemap_exposure = 1.06
	environment.ssao_intensity = 1.85
	moon.light_color = Color(0.54, 0.61, 0.82)
	moon.light_energy = 0.95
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
	light.light_color = Color("ffd19c")
	light.light_energy = 0.85
	actor.add_child(light)
