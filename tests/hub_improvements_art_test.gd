extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://hub_improvements_art_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	campaign.services.assign([&"smith",&"apothecary",&"fence"])
	var hub: Node3D = load("res://scenes/old_baths.tscn").instantiate()
	root.add_child(hub)
	hub.player.set_physics_process(false)
	await process_frame
	var art: Node3D = hub.get_node("HubImprovementsArt")
	var shapes := hub.find_children("*","CollisionShape3D",true,false)
	var stations: Dictionary = hub.stations.duplicate()
	_expect(art.get_child_count() == 0,"Unbought rooms have no improvement art")
	_expect(not art._bed_batches.is_empty(),"Baseline bedroll batches identified")
	for id in [&"infirmary",&"forge",&"map_room"]:
		campaign.flags["built_"+String(id)] = true
		campaign.changed.emit()
		await process_frame
		var part := art.get_node_or_null(String(id))
		_expect(part != null and part.get_child_count() > 0,"Purchase creates " + String(id))
		var count := art.get_child_count()
		campaign.changed.emit()
		await process_frame
		_expect(art.get_child_count() == count and art.get_node(String(id)) == part,"Refresh does not duplicate furnishings")
	_expect(hub.find_children("*","CollisionShape3D",true,false) == shapes,"Furnishings add no collision or navigation blockers")
	_expect(hub.stations == stations,"Existing stations and interactions retain identity")
	for bed in art._bed_batches: _expect(not bed.visible,"New cots replace baseline bedrolls")
	for id in [&"infirmary",&"forge",&"map_room"]: campaign.flags.erase("built_"+String(id))
	campaign.changed.emit()
	await process_frame
	_expect(art.get_child_count() == 0,"Removed flags restore the baseline")
	for bed in art._bed_batches: _expect(bed.visible,"Baseline bedrolls restore")
	hub.queue_free()
	await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("HUB IMPROVEMENTS ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool, message: String) -> void:
	if not ok and message not in failures: failures.append(message)
