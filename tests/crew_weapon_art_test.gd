extends SceneTree
## Alternate weapons follow the equipped line without replacing the animated rig.

var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var items: Node = root.get_node("Items")
	items.reset()
	var player: CharacterBody3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	await process_frame
	for data in [
		["brenner", &"axe", &"sword", ["1H_Sword"]],
		["nell", &"hooks", &"knives", ["Knife", "Knife_Offhand"]],
		["oddo", &"maul", &"polearm", ["2H_Axe"]],
		["ravel", &"cane", &"sword", ["1H_Wand"]],
	]:
		var id: String = data[0]
		items.outfit(id)
		player.set_crew(id)
		await process_frame
		await process_frame
		var rig: Node = player.model._instance
		items.wearing(id).weapon = ItemData.gear(data[1], 0)
		items.changed.emit()
		for part_name: String in data[3]:
			var source := rig.find_child(part_name, true, false) as MeshInstance3D
			_expect(source != null and not source.visible and source.get_parent().has_node("CrewWeaponArt"), id + " has the alternate weapon on " + part_name)
		if id == "ravel":
			_expect(rig.find_child("CrewWeaponSheath", true, false) != null, "Ravel holds the cane sheath in his free hand")
		var before := rig.find_child("CrewWeaponArt", true, false)
		items.wearing(id).weapon = ItemData.gear(data[1], 3)
		items.changed.emit()
		_expect(player.model._instance == rig and rig.find_child("CrewWeaponArt", true, false) != before, id + " upgrades the look on the same rig")
		items.wearing(id).weapon = ItemData.gear(data[2], 0)
		items.changed.emit()
		if id == "ravel":
			_expect(rig.find_child("CrewWeaponSheath", true, false) == null, "switching away removes the cane sheath")
		for part_name: String in data[3]:
			var source := rig.find_child(part_name, true, false) as MeshInstance3D
			_expect(source != null and source.visible and not source.get_parent().has_node("CrewWeaponArt"), id + " restores the original " + part_name)
	player.queue_free()
	await process_frame
	items.reset()
	if failures.is_empty():
		print("CREW WEAPON ART TEST PASSED")
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
