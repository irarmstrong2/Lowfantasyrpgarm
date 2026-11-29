extends RefCounted
## Loose versions of the existing stage-zero equipment. No collision or pickup behaviour.

const EQUIPMENT := preload("res://scripts/fx/brenner_equipment.gd")
const WARDROBE := preload("res://scripts/fx/character_wardrobe.gd")


static func sword() -> Node3D:
	# Use the very same mesh and material as the blade that appears in Brenner's hand.
	var kit: Node3D = load("res://assets/characters/Knight.glb").instantiate()
	var source := kit.find_child("1H_Sword", true, false) as MeshInstance3D
	var loose := MeshInstance3D.new()
	loose.name = "GaolerSword"
	loose.mesh = source.mesh
	EQUIPMENT.blade(loose, 0)
	for i in source.mesh.get_surface_count():
		loose.set_surface_override_material(i, WARDROBE.material(source.get_active_material(i), source,
			"res://assets/characters/Knight.glb", &"brenner", 0, 0))
	loose.scale = Vector3.ONE * 0.75
	loose.rotation = Vector3(PI / 2, 0, 0.4)
	# The guardroom tile top is 0.0375 m; rest the blade on it.
	loose.position.y = 0.088
	kit.free()
	return loose


static func plank() -> Node3D:
	var loose := Node3D.new()
	loose.name = "LooseDoorPlank"
	EQUIPMENT.door_plank(loose)
	loose.scale = Vector3.ONE * 0.75
	# The loose boards lie at the cell threshold, clear of the moving gate and prompt.
	loose.rotation = Vector3(-PI / 2, 0.18, 0)
	loose.position = Vector3(0, -0.096, 1.5)
	return loose
