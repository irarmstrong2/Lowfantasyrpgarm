extends Node3D
## One 24 m section of a raid. Walking in springs its ambush: enemies appear at the spawn
## markers and the gates shut until they're all down.

signal entered(section: Node3D)
signal cleared(section: Node3D)
signal enemy_defeated(enemy: EnemyBase)

enum State { DORMANT, FIGHTING, CLEARED }

const ENEMIES := {
	&"footman": preload("res://scenes/enemies/footman.tscn"),
	&"crossbowman": preload("res://scenes/enemies/crossbowman.tscn"),
	&"shock_trooper": preload("res://scenes/enemies/shock_trooper.tscn"),
	&"gang_tough": preload("res://scenes/enemies/gang_tough.tscn"),
	&"officer": preload("res://scenes/enemies/officer.tscn"),
}

var kind := "combat"
var enemy_ids: Array[StringName] = []
var spawns: Array[Vector3] = []
var officer_spawn := Vector3.ZERO
## Template "x" spot for quiet rooms and caches.
var special_spot := Vector3.ZERO
var gates: Array[Node3D] = []
var enemies: Array[EnemyBase] = []
var state := State.DORMANT

var _alive := 0


func _ready() -> void:
	# Inset trigger so the player is well inside before the gates shut behind them.
	var trigger := Area3D.new()
	trigger.collision_layer = 0
	trigger.collision_mask = 2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(RaidGenerator.CELL - 7.0, 4.0, RaidGenerator.CELL - 7.0)
	shape.shape = box
	shape.position.y = 2.0
	trigger.add_child(shape)
	add_child(trigger)
	trigger.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if state != State.DORMANT or not body.is_in_group("player"):
		return
	entered.emit(self)
	if enemy_ids.is_empty():
		state = State.CLEARED
		cleared.emit(self)
		return
	state = State.FIGHTING
	for gate in gates:
		gate.hold(name)
	Sfx.play("door", body.global_position)
	var points := spawns.duplicate()
	for i in enemy_ids.size():
		var id := enemy_ids[i]
		var enemy: EnemyBase = ENEMIES[id].instantiate()
		enemy.respawn_time = 0.0
		get_parent().get_node("Enemies").add_child(enemy)
		var at: Vector3 = officer_spawn if id == &"officer" else points[i % points.size()]
		enemy.global_position = at + Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
		enemy.reset_physics_interpolation()
		enemy.defeated.connect(_on_enemy_defeated)
		enemies.append(enemy)
		_alive += 1


func _on_enemy_defeated(enemy: EnemyBase) -> void:
	_alive -= 1
	enemy_defeated.emit(enemy)
	if _alive > 0:
		return
	state = State.CLEARED
	for gate in gates:
		gate.release(name)
	Sfx.play("door", global_position)
	cleared.emit(self)
