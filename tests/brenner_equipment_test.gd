extends SceneTree
## The real rig receives all earned trophies, including after the shield changes.

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var items: Node = root.get_node("Items")
	items.reset()
	var player: Node = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	await process_frame
	var model: Node = player.model
	_expect(model.find_child("BrennerShackle", true, false) != null, "the prisoner starts with the broken shackle")
	var trophies := load("res://scripts/fx/brenner_trophies.gd")
	var ids: Array = trophies.TROPHIES.keys()
	_expect(trophies.dress(model, ids) == ids.size(), "all officer trophies fit the animated rig")
	for id: StringName in ids:
		var part := model.find_child("Trophy_%s" % id, true, false)
		_expect(part != null and part.get_child_count() > 0, "%s has a visible trophy" % id)
	var round := model.find_child("Round_Shield", true, false)
	_expect(round.find_child("Trophy_tanners_row", true, false) != null, "the early shield carries Varga's knot")
	for i in 3:
		items.reforge("brenner", "armour")
	await process_frame
	await process_frame
	_expect(model.find_child("BrennerShackle", true, false) == null, "the prisoner shackle leaves with later armor")
	trophies.dress(model, ids)
	await process_frame
	var badge := model.find_child("Badge_Shield", true, false)
	_expect(badge.visible and badge.find_child("Trophy_tanners_row", true, false) != null, "the upgraded shield carries Varga's knot")
	_expect(model.find_child("BrennerEquipment", true, false) != null, "the spiked armor stays attached")
	var shoulders := model.find_children("BrennerShoulder", "", true, false)
	_expect(shoulders.size() == 2, "the late armor has one shoulder piece per arm")
	for shoulder: Node in shoulders:
		_expect(shoulder.get_parent() is BoneAttachment3D, "each shoulder follows its arm bone")
	var cape: MeshInstance3D = model.find_child("Knight_Cape", true, false)
	_expect(cape.mesh != cape.get_meta("brenner_original_mantle"), "the late mantle uses the worn silhouette")
	var sword: MeshInstance3D = model.find_child("1H_Sword", true, false)
	var early_blade: Mesh = sword.mesh
	var armor_parts: Node = model.find_child("BrennerEquipment", true, false)
	for i in 3:
		items.reforge("brenner", "weapon")
	_expect(sword.mesh != early_blade and model.find_child("BrennerEquipment", true, false) == armor_parts,
		"weapon upgrades change the blade independently of the armor")
	player.queue_free()
	await process_frame
	items.reset()
	if failures.is_empty():
		print("BRENNER EQUIPMENT TEST PASSED")
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
