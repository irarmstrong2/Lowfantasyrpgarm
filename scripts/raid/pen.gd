extends Node3D
## One cage in a prison job: the salt sheds' pens (A Name in the Pens) or the Shambles' cold
## cellar (The Lad on the Stair). A prisoner sits inside behind a barred gate with a padlock.
## E breaks the lock: the gate swings open and the prisoner gets up. The job
## (scripts/raid/pens_job.gd) then sends them running for the far gate.
## RaidGenerator builds the cage's walls; this node owns the gate, the lock and the prisoner.

signal broken(pen: Node3D)

const MODEL := preload("res://scripts/character_model.gd")
const GATE := "res://assets/dungeon/wall_gated.gltf.glb"
const PADLOCK := "res://assets/items/padlock.fbx"
## Who sits in each cage: model, parts to hide, tint. The first is Nell Quarry.
const PRISONERS := [
	["res://assets/characters/Rogue.glb", ["Rogue_Cape"], Color(0.68, 0.6, 0.54)],
	["res://assets/characters/Barbarian.glb", ["Barbarian_Hat", "Barbarian_Cape"], Color(0.6, 0.58, 0.55)],
	["res://assets/characters/Knight.glb", ["Knight_Helmet", "Knight_Cape"], Color(0.55, 0.55, 0.56)],
]
## Prisoners a job names (pens_job.gd JOBS "prisoners"), by person: the same model, parts, tint.
## Pim Arlan, palace guard: a year in the cold cellars has left the livery grey.
const NAMED := {
	&"arlan": ["res://assets/characters/Knight.glb", ["Knight_Helmet", "Knight_Cape"], Color(0.66, 0.64, 0.62)],
	&"oddo": ["res://assets/characters/Barbarian.glb", ["Barbarian_Hat", "Barbarian_Cape"], Color(0.68, 0.64, 0.58)],
}
## A month in a cage: they make for the gate at a limping trot, and need most of the hold.
const RUN_SPEED := 1.6
## The gate sits on the tile's south side, half a tile from the cage's middle.
const FRONT := 1.5

var index := 0
## The person in the cage when a job names one (NAMED); &"" for one of the salt sheds' three.
var who: StringName = &""
var open := false
var running := false
var prisoner: Node3D

var _hinge: Node3D
var _gate_body: StaticBody3D
var _lock: Node3D
var _route: Array[Vector3] = []


## The padlock on the gate: what E finds. Kept separate from the cage so the player reaches it
## from the front.
class Lock extends Node3D:
	var pen: Node3D
	var prompt := "Break the lock"

	func _ready() -> void:
		add_to_group("interactable")

	func can_interact() -> bool:
		return not pen.open and is_visible_in_tree()

	func interact(_player: Node3D) -> void:
		pen.break_lock()


func _ready() -> void:
	_build_gate()
	_build_prisoner()
	# Enough to make out who's inside from the camera, at night.
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1, 0.72, 0.42)
	lamp.light_energy = 1.6
	lamp.omni_range = 4.6
	lamp.position = Vector3(0, 2.6, 0.4)
	add_child(lamp)


func _build_gate() -> void:
	# Hinged on its west end so it swings outward.
	_hinge = Node3D.new()
	_hinge.position = Vector3(-1.5, 0, FRONT)
	add_child(_hinge)
	var gate: Node3D = load(GATE).instantiate()
	gate.position = Vector3(1.5, 0, 0)
	gate.scale = Vector3.ONE * RaidKit.DUNGEON_SCALE
	_hinge.add_child(gate)
	_gate_body = StaticBody3D.new()
	_gate_body.add_to_group("nav_source")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 3.0, 0.4)
	shape.shape = box
	shape.position = Vector3(0, 1.5, FRONT)
	_gate_body.add_child(shape)
	add_child(_gate_body)

	_lock = Lock.new()
	_lock.pen = self
	_lock.position = Vector3(0.9, 0, FRONT + 0.3)
	add_child(_lock)
	var padlock := Node3D.new()
	var model: Node3D = load(PADLOCK).instantiate()
	padlock.add_child(model)
	ItemModel._restyle(model, true, Color(0.8, 0.74, 0.62))
	ItemModel._fit(padlock, model)
	padlock.scale = Vector3.ONE * 0.3
	padlock.position = Vector3(0, 1.15, 0.1)
	_lock.add_child(padlock)


## Puts a named person in the cage (pens_job.gd does, from the job's "prisoners").
func dress(person: StringName) -> void:
	if not NAMED.has(person) or open:
		return
	who = person
	if is_instance_valid(prisoner):
		prisoner.free()
	_build_prisoner()


func _build_prisoner() -> void:
	var look: Array = NAMED[who] if NAMED.has(who) else PRISONERS[index % PRISONERS.size()]
	prisoner = MODEL.new()
	prisoner.model = load(look[0])
	prisoner.hidden_parts = PackedStringArray(look[1])
	prisoner.tint = look[2]
	prisoner.idle_animation = "Sit_Floor_Idle"
	prisoner.scale = Vector3.ONE * 0.75
	prisoner.position = Vector3(0, 0, -0.2)
	add_child(prisoner)
	# The kit's sitting idle isn't marked to loop.
	var player: AnimationPlayer = prisoner.find_child("AnimationPlayer", true, false)
	if player and player.has_animation("Sit_Floor_Idle"):
		player.get_animation("Sit_Floor_Idle").loop_mode = Animation.LOOP_LINEAR


func break_lock() -> void:
	if open:
		return
	open = true
	_lock.get_child(0).visible = false
	# The gate's collider stays: the navmesh was baked with the cage shut, so an open cage would
	# be a hole a fleeing enemy could hide in, out of reach. The prisoner walks out regardless.
	Sfx.play("wall_slam", _lock.global_position)
	Fx.shake(0.25)
	# Outward, toward the sheds.
	var tween := create_tween()
	tween.tween_property(_hinge, "rotation:y", deg_to_rad(-105), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Standing from here on: the stand-up plays over a standing idle.
	var loco: AnimationNodeBlendSpace2D = prisoner._tree.tree_root.get_node("loco")
	var idle := AnimationNodeAnimation.new()
	idle.animation = "Idle"
	loco.set_blend_point_node(0, idle)
	prisoner.play_action("Sit_Floor_StandUp")
	broken.emit(self)


## Sends the prisoner out of the cage and along `route` (world points), then out of sight.
func run(route: Array[Vector3]) -> void:
	if running:
		return
	running = true
	_route = [global_position + Vector3(0, 0, FRONT + 1.2)]
	_route.append_array(route)


func _process(delta: float) -> void:
	if not running or not is_instance_valid(prisoner):
		return
	if _route.is_empty():
		prisoner.visible = false
		running = false
		return
	var target := _route[0]
	var at := prisoner.global_position
	var to := Vector3(target.x - at.x, 0, target.z - at.z)
	if to.length() < 0.3:
		_route.remove_at(0)
		return
	var step := to.normalized() * minf(RUN_SPEED * delta, to.length())
	prisoner.global_position = at + step
	# The pen is never turned, so its own frame is the world's.
	prisoner.rotation.y = atan2(to.x, to.z)
	prisoner.set_move_speed(RUN_SPEED)


## Where the lock is, for markers over it.
func lock_position() -> Vector3:
	return _lock.global_position
