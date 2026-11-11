extends Node3D
## Dress the existing hatch hinges and chain. Collision and interaction stay with raid_exit.gd.
const PARTS := preload("res://scripts/fx/art_parts.gd")
const WOOD := Color("514437")
const IRON := Color("4a4d49")
const STONE := Color("55544e")

func _ready() -> void:
	_dress.call_deferred()

func _dress() -> void:
	var hatch := get_parent()
	if hatch == null or hatch.get("_doors") == null:
		return
	var leaf_width: float = hatch.WIDTH * 0.5 - hatch.KERB * 0.5
	var slope: float = atan2(hatch.BACK - hatch.FRONT, hatch.DEPTH)
	var leaf_depth: float = hatch.DEPTH / cos(slope)
	for hinge: Node3D in hatch._doors:
		for old: Node in hinge.get_children():
			if old is MeshInstance3D:
				old.visible = false
		var side: float = hinge.get_meta(&"side")
		var center := -side * leaf_width * 0.5
		for plank in 4:
			var x := center - leaf_width * 0.5 + (plank + 0.5) * leaf_width * 0.25
			var length := leaf_depth - (0.025 if plank % 2 == 0 else 0.0)
			PARTS.box(hinge, Vector3(leaf_width * 0.25 - 0.012, 0.065, length), Vector3(x, 0.035, 0), WOOD.lightened(0.025 * (plank % 3)))
		for z in [-0.59, 0.59]:
			PARTS.box(hinge, Vector3(leaf_width * 0.88, 0.032, 0.10), Vector3(center, 0.087, z), IRON)
			for end in [-1.0, 1.0]:
				PARTS.cylinder(hinge, 0.021, 0.018, Vector3(center + end * leaf_width * 0.33, 0.112, z), IRON.lightened(0.07))
		# A hinge knuckle and a handle remain attached as the leaf swings up.
		for z in [-0.59, 0.59]:
			var barrel := PARTS.cylinder(hinge, 0.045, 0.21, Vector3(0, 0.05, z), IRON)
			barrel.rotation.x = PI * 0.5
		var handle := PARTS.ring(hinge, 0.085, Vector3(center - side * leaf_width * 0.25, 0.10, 0.10), IRON)
		handle.scale.z = 1.25
	var chain: Node3D = hatch._chain
	for old: Node in chain.get_children():
		if old is MeshInstance3D:
			old.visible = false
	for i in 15:
		var x := (i - 7) * 0.105
		var link := PARTS.ring(chain, 0.085, Vector3(x, 0.035, 0.05 * (1.0 - absf(x))), IRON)
		link.scale.x = 1.2
		if i % 2 == 1:
			link.rotation.x = PI * 0.42
	PARTS.box(chain, Vector3(0.22, 0.075, 0.23), Vector3(0, 0.11, 0.12), IRON.lightened(0.05))
	PARTS.ring(chain, 0.080, Vector3(0, 0.09, -0.01), IRON.lightened(0.05))
	PARTS.cylinder(chain, 0.021, 0.006, Vector3(0, 0.152, 0.11), Color("171918"))
	PARTS.box(chain, Vector3(0.018, 0.006, 0.04), Vector3(0, 0.153, 0.14), Color("171918"))
	# Mortar joints and capstones sit outside the existing navigation/collision source.
	for side in [-1.0, 1.0]:
		for block in 4:
			PARTS.box(self, Vector3(0.235, 0.065, 0.43), Vector3(side * (hatch.WIDTH - hatch.KERB) * 0.5, hatch.BACK + 0.025, -0.22 - block * 0.45), STONE.lightened(0.025 * (block % 2)))
	for block in 5:
		PARTS.box(self, Vector3(0.42, 0.07, hatch.KERB + 0.015), Vector3((block - 2) * 0.44, hatch.FRONT + 0.015, -hatch.KERB * 0.5), STONE)
	for child: Node in hatch.get_children():
		if child is MeshInstance3D:
			child.material_override = PARTS.material(Color("31332f") if child.position.y > 0.04 else Color("090b0a"))
	for step in 3:
		var drop: float = hatch.FRONT - 0.055 * step
		PARTS.box(self, Vector3(hatch.WIDTH - hatch.KERB * 2.0, 0.04, 0.16), Vector3(0, drop, -0.28 - 0.17 * step), STONE.darkened(0.05 + step * 0.20))
	# Dark interior liners hide the yard wall behind the shallow, non-traversable opening.
	PARTS.box(self, Vector3(hatch.WIDTH - hatch.KERB * 2.0, 0.83, 0.025), Vector3(0, 0.44, -0.74), Color("090b0a"))
	for side in [-1.0, 1.0]:
		PARTS.box(self, Vector3(0.015, 0.78, hatch.DEPTH - hatch.KERB * 2.0), Vector3(side * (hatch.WIDTH * 0.5 - hatch.KERB - 0.01), 0.44, -hatch.DEPTH * 0.5), Color("252722"))
	if hatch._below:
		hatch._below.light_energy = 0.65
		hatch._below.omni_range = 1.8
