extends Node3D
## A 6 m opening between two raid sections. Shut while anything holds it (an ambush in either
## section, or the yard being barred until the objective is done): a barricade appears and
## blocks the way.

const BARRIER := preload("res://assets/dungeon/barrier.gltf.glb")

var _holds := {}
var _body := StaticBody3D.new()
var _shape := CollisionShape3D.new()
var _visuals := Node3D.new()


func _ready() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 3.0, 0.6)
	_shape.shape = box
	_shape.position.y = 1.5
	_body.add_child(_shape)
	add_child(_body)
	add_child(_visuals)
	for x in [-1.5, 1.5]:
		var piece: Node3D = BARRIER.instantiate()
		piece.scale = Vector3.ONE * RaidKit.DUNGEON_SCALE
		piece.position.x = x
		_visuals.add_child(piece)
	_apply()


func is_closed() -> bool:
	return not _holds.is_empty()


func hold(reason: String) -> void:
	_holds[reason] = true
	_apply()


func release(reason: String) -> void:
	_holds.erase(reason)
	_apply()


func _apply() -> void:
	var closed := is_closed()
	_shape.set_deferred("disabled", not closed)
	_visuals.visible = closed
