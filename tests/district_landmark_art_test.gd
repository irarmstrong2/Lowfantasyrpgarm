extends SceneTree
## Run without --headless to verify actual MultiMesh storage, retained nav and collision.
var failures: Array[String] = []
class LayoutProbe extends Node:
	var district: StringName
	var layout: Dictionary
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var shapes: Script = load("res://scripts/fx/district_landmark_shapes.gd")
	var art_script: Script = load("res://scripts/fx/district_landmark_art.gd")
	var data: Script = load("res://scripts/raid/district_data.gd")
	for id in data.DISTRICTS:
		var probe := LayoutProbe.new()
		probe.district = id
		var selector: Node3D = art_script.new()
		for seed in [1,5,73,4242,9000]:
			probe.layout = RaidGenerator.generate(seed,id)
			_expect(not selector._candidates(probe).is_empty(),"Safe existing fixture available in " + String(id) + " seed " + str(seed))
		selector.free()
		probe.free()
		var display := Node3D.new()
		root.add_child(display)
		shapes.build(display,id)
		_expect(display.find_children("*","MeshInstance3D",true,false).size() >= 6,"Built distinct trade landmark: " + String(id))
		_expect(display.find_children("*","CollisionObject3D",true,false).is_empty(),"Landmark has no collision")
		for mesh: MeshInstance3D in display.find_children("*","MeshInstance3D",true,false):
			var bounds: AABB = display.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
			_expect(bounds.position.x >= -1.25 and bounds.end.x <= 1.25 and bounds.position.z >= -1.25 and bounds.end.z <= 1.25,"Every mesh stays inside nominal existing footprint: " + String(id))
		display.queue_free()
		await process_frame
	if DisplayServer.get_name() == "headless":
		print("LANDMARK BUILDERS CHECKED; GPU placement checks require running this test without --headless")
		_finish()
		return
	var camp: Node = root.get_node("Campaign")
	camp.save_path = "user://landmark_art_test_%d.json" % Time.get_ticks_usec()
	camp.new_campaign()
	for id in data.DISTRICTS:
		root.get_node("Raid").end()
		var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
		for child in raid.get_children():
			if child.get_script() == art_script: child.free()
		raid.district = id
		raid.raid_seed = 4242
		raid.show_card = false
		root.add_child(raid)
		current_scene = raid
		raid.player.set_physics_process(false)
		while not raid.nav_ready: await process_frame
		for frame in 4: await process_frame
		var navmesh: NavigationMesh = raid.region.navigation_mesh
		var polys := navmesh.get_polygon_count()
		var collisions := raid.find_children("*","CollisionShape3D",true,false).size()
		var before := {}
		for batch: MultiMeshInstance3D in raid.get_node("Geometry").get_children():
			var positions: Array[Transform3D] = []
			for index in batch.multimesh.instance_count: positions.append(batch.multimesh.get_instance_transform(index))
			before[batch] = positions
		var art: Node3D = art_script.new()
		raid.add_child(art)
		while not art.finished: await process_frame
		_expect(is_instance_valid(art.landmark) and art.replaced_instances > 0,"Replaced one fixture in " + String(id))
		var removed := 0
		for batch: MultiMeshInstance3D in before:
			removed += before[batch].size()-batch.multimesh.instance_count
			for index in batch.multimesh.instance_count:
				_expect(batch.multimesh.get_instance_transform(index) in before[batch],"Other prop placements remain identical")
		_expect(removed == art.replaced_instances,"Only the chosen prop's instances were removed")
		_expect(raid.region.navigation_mesh == navmesh and navmesh.get_polygon_count() == polys,"Landmark preserves baked navigation")
		_expect(raid.find_children("*","CollisionShape3D",true,false).size() == collisions,"Landmark preserves collision")
		var first: Node3D = art.landmark
		art._dress()
		_expect(art.landmark == first,"Repeated dressing is idempotent")
		print("LANDMARK GPU VERIFIED ",id," marker=",art.source_marker," instances=",art.replaced_instances)
		raid.queue_free()
		await process_frame
		await process_frame
	if FileAccess.file_exists(camp.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(camp.save_path))
	_finish()
func _finish() -> void:
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("DISTRICT LANDMARK ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool,message: String) -> void:
	if not ok and message not in failures: failures.append(message)
