extends SceneTree
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	var previous: Dictionary = campaign.flags.duplicate(true)
	var scene := load("res://scenes/enemies/officer.tscn") as PackedScene
	var ordinary := scene.instantiate()
	root.add_child(ordinary)
	ordinary.bt_player.active = false
	ordinary.set_physics_process(false)
	var original_body: Mesh = ordinary.model.find_child("Knight_Body", true, false).mesh
	_expect(ordinary.model.find_child("MorrowHat", true, false) == null, "regular officers keep their own costume")
	for marks in 4:
		campaign.flags["hunter_marks"] = marks
		var hunter := scene.instantiate()
		hunter.hunter = true
		root.add_child(hunter)
		hunter.bt_player.active = false
		hunter.set_physics_process(false)
		await process_frame
		var model: Node = hunter.model
		_expect(model.find_child("Knight_Body", true, false).mesh != original_body, "the hunter wears civilian sleeves and coat")
		_expect(model.find_child("MorrowHat", true, false) != null and model.find_child("MorrowCoat", true, false) != null, "hat and coat are on the existing bones")
		_expect(not model.find_child("2H_Sword", true, false).visible and model.find_child("1H_Sword", true, false).visible, "the hunter carries the short sword")
		_expect((model.find_child("MorrowBandage", true, false) != null) == (marks >= 1), "bandage follows the hunter's earned marks")
		_expect((model.find_child("MorrowBrace", true, false) != null) == (marks >= 2), "brace follows the hunter's earned marks")
		_expect(is_instance_valid(model._tree) and model._player.has_animation("2H_Melee_Attack_Slice"), "the existing combat animations remain available")
		hunter.queue_free()
		await process_frame
	ordinary.queue_free()
	campaign.flags = previous
	var warrant := load(ItemData.model_path(ItemData.gear(&"morrows_warrant"))) as PackedScene
	_expect(warrant != null, "the warrant item points to its sealed-paper asset")
	if warrant:
		var item := warrant.instantiate()
		root.add_child(item)
		_expect(item.get_child_count() >= 4, "the warrant contains paper, ribbon and a seal")
		item.queue_free()
	await process_frame
	if failures.is_empty():
		print("MORROW ART TEST PASSED")
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
