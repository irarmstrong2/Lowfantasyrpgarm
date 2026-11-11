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
			var candidates: Array = selector._candidates(probe)
			_expect(candidates.any(func(c: Dictionary) -> bool: return c.kind in ["combat","officer"]),"Safe main fixture available in " + String(id) + " seed " + str(seed))
			for cell: Dictionary in probe.layout.cells:
				var has_fixture := candidates.any(func(c: Dictionary) -> bool: return c.cell==cell.pos)
				# The Outer Ward gatehouse is only architecture, with no free-standing trade fixture.
				_expect(has_fixture or cell.template==&"outer_gatehouse","Section has a safe trade prop or documented architectural-only fallback: "+String(id)+" "+String(cell.template))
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
		var main_height := _bounds(display).end.y
		_expect(main_height>=4.15 and main_height<=5.3,"Main trade silhouette clears generic man-high cargo: "+String(id))
		display.queue_free()
		await process_frame
		var small := Node3D.new()
		root.add_child(small)
		shapes.build_small(small,id)
		var small_bounds := _bounds(small)
		_expect(small_bounds.end.y<2.0 and small_bounds.end.y>0.8,"Section fixture stays modest beside the main landmark: "+String(id))
		_expect(small_bounds.position.x>=-1.2 and small_bounds.end.x<=1.2 and small_bounds.position.z>=-1.2 and small_bounds.end.z<=1.2,"Small trade fixture stays inside nominal footprint: "+String(id))
		small.queue_free()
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
		var originals := {}
		for batch: MultiMeshInstance3D in raid.get_node("Geometry").get_children():
			var positions: Array[Transform3D] = []
			for index in batch.multimesh.instance_count: positions.append(batch.multimesh.get_instance_transform(index))
			before[batch] = positions
			originals[batch] = batch.multimesh
		var art: Node3D = art_script.new()
		raid.add_child(art)
		while not art.finished: await process_frame
		_expect(is_instance_valid(art.landmark) and art.replaced_instances > 0,"Replaced main fixture in " + String(id))
		var used_positions: Array[Vector3] = []
		for placement: Dictionary in art.placements:
			_expect(not placement.at in used_positions,"A fixture is only replaced once")
			used_positions.append(placement.at)
			var bounds := _bounds(placement.node)
			bounds = placement.node.transform*bounds
			var half: Vector3 = placement.size*0.5
			_expect(bounds.position.x>=placement.at.x-half.x-0.001 and bounds.end.x<=placement.at.x+half.x+0.001 and bounds.position.z>=placement.at.z-half.z-0.001 and bounds.end.z<=placement.at.z+half.z+0.001,"Actual landmark and satellite stay inside blocked footprint: "+String(id))
		for cell: Dictionary in raid.layout.cells:
			var count := 0
			for placement: Dictionary in art.placements:
				if not placement.main and placement.cell==cell.pos: count+=1
			_expect(count==1 or (count==0 and cell.pos in art.skipped_sections),"Each eligible section has exactly one small trade fixture")
			_expect(not cell.pos in art.skipped_sections or cell.template==&"outer_gatehouse","Only architectural-only gatehouse is skipped in this fixture")
		var removed := 0
		for batch: MultiMeshInstance3D in before:
			_expect(originals[batch].instance_count==before[batch].size(),"Original shared MultiMesh resource remains untouched")
			removed += before[batch].size()-batch.multimesh.instance_count
			for index in batch.multimesh.instance_count:
				_expect(batch.multimesh.get_instance_transform(index) in before[batch],"Other prop placements remain identical")
		_expect(removed == art.replaced_instances,"Only the chosen prop's instances were removed")
		_expect(raid.region.navigation_mesh == navmesh and navmesh.get_polygon_count() == polys,"Landmark preserves baked navigation")
		_expect(raid.find_children("*","CollisionShape3D",true,false).size() == collisions,"Landmark preserves collision")
		var first: Node3D = art.landmark
		var count: int = art.placements.size()
		art._dress()
		_expect(art.landmark == first and art.placements.size()==count,"Repeated dressing is idempotent")
		print("LANDMARK GPU VERIFIED ",id," marker=",art.source_marker," instances=",art.replaced_instances," fixtures=",count," skipped=",art.skipped_sections)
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

func _bounds(parent: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in parent.find_children("*","MeshInstance3D",true,false):
		var part: AABB = parent.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
		bounds = part if first else bounds.merge(part)
		first = false
	return bounds
