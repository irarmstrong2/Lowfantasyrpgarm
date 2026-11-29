class_name RaidKit
extends RefCounted
## Turns kit models (.glb) into batched geometry. Each piece's meshes are pulled out once, and
## every placement is collected into one MultiMeshInstance3D per mesh when finish() is called,
## so a whole raid is a few dozen draw nodes rather than thousands.

## Gives the batched level geometry its grime (soot, damp, mottling); see scripts/fx/grim_surfaces.gd.
const GRIM := preload("res://scripts/fx/grim_surfaces.gd")
const RUBBLE_ART := preload("res://scripts/fx/rubble_cover_art.gd")
## Scale that puts each kit on the 3 m tile grid used by sections.
const DUNGEON_SCALE := 0.75
const TOWN_SCALE := 3.0

var _pieces := {}  # name -> Array of [Mesh, Transform3D]
var _batches := {}  # Mesh -> Array[Transform3D]
var _piece_of := {}  # Mesh -> the piece it came from, which picks its grim style


## Places a kit piece. `name` is "dungeon/<file>" or "town/<file>" without extension.
func add(piece: String, where: Transform3D) -> void:
	if piece == "dungeon/rubble_half":
		for part in RUBBLE_ART.parts():
			var mesh: Mesh = part[0]
			if not _batches.has(mesh):
				_batches[mesh] = []
			_batches[mesh].append(where * part[1])
		return
	var scale := DUNGEON_SCALE if piece.begins_with("dungeon/") else TOWN_SCALE
	var placed := where * Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3.ZERO)
	for part in _parts(piece):
		var mesh: Mesh = part[0]
		if not _batches.has(mesh):
			_batches[mesh] = []
		_batches[mesh].append(placed * part[1])


## Builds the collected batches under `parent`.
func finish(parent: Node3D) -> void:
	for mesh: Mesh in _batches:
		var transforms: Array = _batches[mesh]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = transforms.size()
		for i in transforms.size():
			multimesh.set_instance_transform(i, transforms[i])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		GRIM.dress(instance, _piece_of.get(mesh, ""))
		parent.add_child(instance)
	_batches.clear()


func _parts(piece: String) -> Array:
	if _pieces.has(piece):
		return _pieces[piece]
	var path := "res://assets/%s.gltf.glb" % piece
	if not ResourceLoader.exists(path):
		path = "res://assets/%s.glb" % piece
	var root: Node3D = load(path).instantiate()
	var parts := []
	for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var local := Transform3D.IDENTITY
		var node: Node = mesh_instance
		while node != root:
			local = (node as Node3D).transform * local
			node = node.get_parent()
		parts.append([mesh_instance.mesh, local])
		_piece_of[mesh_instance.mesh] = piece
	root.free()
	_pieces[piece] = parts
	return parts
