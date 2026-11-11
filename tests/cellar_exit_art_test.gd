extends SceneTree
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var hatch: Node3D = load("res://scenes/raid/raid_exit.tscn").instantiate()
	root.add_child(hatch)
	await process_frame
	await process_frame
	_expect(hatch.find_children("*", "CollisionShape3D", true, false).size() == 4, "decorative hatch art adds no collision")
	_expect(hatch._doors.size() == 2 and hatch._chain.visible and not hatch.can_interact(), "the hatch starts chained and locked")
	var door: Node3D = hatch._doors[0]
	_expect(door.get_child_count() > 15 and hatch._chain.get_child_count() > 15, "planks and ironwork follow the existing door and chain nodes")
	hatch.active = true
	_expect(not hatch._chain.visible and hatch.can_interact(), "opening the exit removes the complete chain and lock")
	_expect(absf(door.rotation.z) > 1.0 and hatch.get_node("Glow").light_energy == hatch.LAMP_OPEN, "the existing hinge and lantern behavior still works")
	var used := [false]
	hatch.used.connect(func() -> void: used[0] = true)
	hatch.interact(null)
	_expect(used[0] and not hatch.active and hatch._chain.visible, "interaction still signals the raid and closes the exit")
	hatch.queue_free()
	await process_frame
	if failures.is_empty():
		print("CELLAR EXIT ART TEST PASSED")
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
