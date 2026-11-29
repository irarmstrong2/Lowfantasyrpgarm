extends SceneTree
const PROPS := preload("res://scripts/fx/breakout_props.gd")
const DECOR := preload("res://scripts/raid/raid_decor.gd")
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var floor_y: float = DECOR._top_of("dungeon/floor_tile_large")
	var stage := Node3D.new()
	root.add_child(stage)
	for item in [PROPS.sword(), PROPS.plank()]:
		stage.add_child(item)
		var meshes: Array = item.find_children("*", "MeshInstance3D", true, false)
		if item is MeshInstance3D: meshes.push_front(item)
		var bottom := INF
		for mesh: MeshInstance3D in meshes:
			bottom = minf(bottom, (mesh.global_transform * mesh.get_aabb()).position.y)
		if absf(bottom - floor_y) > 0.003:
			push_error("%s bottom %.4f differs from floor %.4f" % [item.name, bottom, floor_y])
			quit(1)
			return
		if not item.find_children("*", "CollisionShape3D", true, false).is_empty():
			push_error("Pickup art must not add collision")
			quit(1)
			return
		print(item.name, " bottom=", bottom, " floor=", floor_y)
	stage.queue_free()
	print("BREAKOUT PICKUP FIT PASSED")
	quit()

