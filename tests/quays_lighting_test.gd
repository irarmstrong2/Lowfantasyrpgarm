extends SceneTree
## Check the Quays treatment, late-spawned enemies and isolation from other districts.

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://quays_lighting_test.json"
	campaign.new_campaign()
	root.get_node("Raid").end()
	var quays := _raid(&"quays")
	root.add_child(quays)
	await process_frame
	await process_frame
	var world: WorldEnvironment = quays.get_node("NightEnvironment/WorldEnvironment")
	_expect(is_equal_approx(world.environment.ambient_light_energy, 0.77), "Quays has the selected ambient light")
	_expect(quays.player.has_node("QuaysWarmFill"), "the player has warm fill")
	var footman: Node = load("res://scenes/enemies/footman.tscn").instantiate()
	quays.get_node("Enemies").add_child(footman)
	await process_frame
	await process_frame
	_expect(footman.has_node("QuaysWarmFill"), "an enemy spawned later receives warm fill")
	var fill := footman.get_node_or_null("QuaysWarmFill") as OmniLight3D
	_expect(fill != null and not fill.shadow_enabled, "enemy fill does not cast shadows")
	quays.queue_free()
	await process_frame
	await process_frame
	var other := _raid(&"saltmarket")
	root.add_child(other)
	await process_frame
	await process_frame
	var other_world: WorldEnvironment = other.get_node("NightEnvironment/WorldEnvironment")
	_expect(is_equal_approx(other_world.environment.ambient_light_energy, 0.5), "other districts retain their original environment")
	_expect(not other.player.has_node("QuaysWarmFill"), "other districts do not receive Quays fill")
	other.queue_free()
	await process_frame
	if FileAccess.file_exists(campaign.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty():
		print("QUAYS LIGHTING TEST PASSED")
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)


func _raid(district: StringName) -> Node3D:
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = district
	raid.raid_seed = 4242
	raid.show_card = false
	return raid


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
