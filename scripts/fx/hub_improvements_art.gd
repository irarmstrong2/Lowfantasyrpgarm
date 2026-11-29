extends Node3D
## Purchased prefabs dress the separate rooms; stations remain owned by the hub.
var _campaign: Node
var _bed_batches: Array[MultiMeshInstance3D] = []

func _init() -> void:
	name = "HubImprovementsArt"

func _ready() -> void:
	_campaign = get_node("/root/Campaign")
	# Retire the former infirmary bedrolls when the new cots are purchased.
	var bedroll: Node3D = load("res://assets/dungeon/bed_floor.gltf.glb").instantiate()
	var meshes: Array[Mesh] = []
	for mesh in bedroll.find_children("*", "MeshInstance3D", true, false): meshes.append(mesh.mesh)
	for batch in get_parent().find_children("*", "MultiMeshInstance3D", true, false):
		if batch.multimesh and batch.multimesh.mesh in meshes: _bed_batches.append(batch)
	bedroll.free()
	_campaign.changed.connect(_sync)
	_sync()

func _sync() -> void:
	for batch in _bed_batches: batch.visible = not _campaign.has_built(&"infirmary")
	var hub := get_parent()
	for station_id in [&"smith", &"map"]:
		if not hub.stations.has(station_id): continue
		for prop in hub.stations[station_id].get_children():
			if prop is Node3D and prop.scene_file_path.begins_with("res://assets/dungeon/"):
				prop.visible = not _campaign.has_built(&"forge" if station_id == &"smith" else &"map_room")
			elif station_id == &"map" and prop is OmniLight3D:
				prop.visible = not _campaign.has_built(&"map_room")
	for id in [&"infirmary", &"forge", &"map_room"]:
		var old := get_node_or_null(String(id))
		if not _campaign.has_built(id):
			if old:
				remove_child(old)
				old.queue_free()
			continue
		if old: continue
		var scene: PackedScene = load("res://assets/environment/old_baths/" + String(id) + "_furnishings.scn")
		var furnishing: Node3D = scene.instantiate()
		furnishing.name = String(id)
		match id:
			&"infirmary":
				furnishing.position = Vector3(14.0, 0.12, -7.7)
				furnishing.rotation.y = -PI / 2
			&"forge": furnishing.position = Vector3(19.55, 0.12, 4.5)
			&"map_room": furnishing.position = Vector3(1.5, 3.12, 21.0)
		add_child(furnishing)
