extends Node3D
## The way out of the officer's yard: a cellar hatch set against the yard's back wall, its front
## (the node's +Z, where you stand to use it) facing into the yard. A low stone kerb holds two
## sloping wooden doors, chained and padlocked while the yard holds. Once the officer (or the
## rearguard) is down the chain falls, the doors swing open onto steps going down into the dark, the
## lantern beside it brightens and lamplight shows from below. Using it ends the raid. (The raid's
## marker names it on screen.)
## Built from plain shapes and the kit's torch for now; Codex dresses it (brief part 13).

signal used

var prompt := "Slip away through the cellars"
var active := false:
	set(value):
		active = value
		if is_node_ready():
			_show(value)

## The kerb: width across the front, depth back toward the wall, front and back heights (the
## doors slope up toward the wall, like a house's cellar doors).
const WIDTH := 2.2
const DEPTH := 1.8
const FRONT := 0.45
const BACK := 0.95
const KERB := 0.22
## A lit torch on a wooden post beside the hatch (the kit's street lamp looked modern there).
const LANTERN := "res://assets/dungeon/torch_lit.gltf.glb"
const LANTERN_SCALE := 0.9
const POST_HEIGHT := 1.5
const LAMP_HEIGHT := 1.75
const STONE := Color(0.52, 0.48, 0.43)
const WOOD := Color(0.44, 0.29, 0.16)
## The lantern: low while the yard holds (so the hatch can be found), full once it's open.
const LAMP_SHUT := 0.6
const LAMP_OPEN := 3.0
const IRON := Color(0.12, 0.12, 0.13)
const DARK := Color(0.015, 0.012, 0.01)

var _doors: Array[Node3D] = []
var _chain: Node3D
var _below: OmniLight3D


func _ready() -> void:
	add_to_group("interactable")
	_build()
	_show(active)


func can_interact() -> bool:
	return active


func interact(_player: Node3D) -> void:
	active = false
	Sfx.play("door", global_position)
	used.emit()


func _build() -> void:
	var body := StaticBody3D.new()
	body.add_to_group("nav_source")
	add_child(body)
	var mid := Vector3(0, 0, -DEPTH * 0.5)
	# The kerb: front, back and two sides, around a dark pit.
	_block(body, Vector3(WIDTH, FRONT, KERB), Vector3(0, FRONT * 0.5, -KERB * 0.5), STONE)
	_block(body, Vector3(WIDTH, BACK, KERB), Vector3(0, BACK * 0.5, -DEPTH + KERB * 0.5), STONE)
	for side in [-1.0, 1.0]:
		_block(body, Vector3(KERB, BACK, DEPTH), Vector3(side * (WIDTH - KERB) * 0.5, BACK * 0.5, mid.z), STONE)
	# Inside: three steps down from the front kerb into the dark.
	for i in 3:
		var drop := FRONT - 0.15 * (i + 1)
		_mesh(Vector3(WIDTH - KERB * 2.0, 0.08, 0.32), Vector3(0, drop, -KERB - 0.16 - 0.32 * i), STONE.darkened(0.25 + 0.2 * i))
	_mesh(Vector3(WIDTH - KERB * 2.0, 0.02, DEPTH - KERB * 2.0), Vector3(0, 0.01, mid.z), DARK)
	# The doors, hinged on the side kerbs: closed they slope over the pit; open they stand up.
	var slope := atan2(BACK - FRONT, DEPTH)
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * (WIDTH * 0.5 - KERB * 0.5), (FRONT + BACK) * 0.5, mid.z)
		hinge.rotation.x = slope
		add_child(hinge)
		var leaf := _mesh(Vector3(WIDTH * 0.5 - KERB * 0.5, 0.06, DEPTH / cos(slope)), Vector3(-side * (WIDTH * 0.25 - KERB * 0.25), 0.03, 0), WOOD, hinge)
		# Planks: dark seams across the leaf.
		for s in 3:
			_mesh(Vector3(WIDTH * 0.5 - KERB * 0.5, 0.065, 0.03), Vector3(leaf.position.x, 0.035, -0.55 + 0.55 * s), WOOD.darkened(0.45), hinge)
		hinge.set_meta(&"side", side)
		_doors.append(hinge)
	# The chain across the doors, and its padlock.
	_chain = Node3D.new()
	_chain.position = Vector3(0, (FRONT + BACK) * 0.5 + 0.08, mid.z)
	_chain.rotation.x = slope
	add_child(_chain)
	for angle in [0.5, -0.5]:
		var link := _mesh(Vector3(WIDTH * 0.9, 0.05, 0.05), Vector3.ZERO, IRON, _chain)
		link.rotation.y = angle
	_mesh(Vector3(0.18, 0.2, 0.08), Vector3(0, 0.05, 0.02), IRON.lightened(0.15), _chain)
	# The lantern beside it, lit once it's open (the Glow light under its cap).
	var post_at := Vector3(WIDTH * 0.5 + 0.45, 0, -0.4)
	_mesh(Vector3(0.14, POST_HEIGHT, 0.14), post_at + Vector3.UP * POST_HEIGHT * 0.5, WOOD.darkened(0.3))
	var lantern: Node3D = load(LANTERN).instantiate()
	lantern.scale = Vector3.ONE * LANTERN_SCALE
	lantern.position = post_at + Vector3.UP * POST_HEIGHT
	add_child(lantern)
	$Glow.position = post_at + Vector3.UP * LAMP_HEIGHT
	$Glow.light_color = Color(1.0, 0.68, 0.38)
	# Lamplight from the cellar below, once the doors are up.
	_below = OmniLight3D.new()
	_below.light_color = Color(1.0, 0.6, 0.3)
	_below.light_energy = 1.6
	_below.omni_range = 2.8
	_below.position = Vector3(0, 0.3, -DEPTH * 0.5)
	add_child(_below)


## Locked: doors down and chained, lantern out. Open: chain gone, doors up, lantern lit, sign up.
func _show(open: bool) -> void:
	for hinge: Node3D in _doors:
		var side: float = hinge.get_meta(&"side")
		hinge.rotation.z = -side * deg_to_rad(105.0) if open else 0.0
	if _chain:
		_chain.visible = not open
	$Glow.light_energy = LAMP_OPEN if open else LAMP_SHUT
	if _below:
		_below.visible = open


func _block(body: StaticBody3D, size: Vector3, at: Vector3, color: Color) -> void:
	_mesh(size, at, color)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)


func _mesh(size: Vector3, at: Vector3, color: Color, parent: Node3D = self) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	box.material = material
	mesh.mesh = box
	mesh.position = at
	parent.add_child(mesh)
	return mesh
