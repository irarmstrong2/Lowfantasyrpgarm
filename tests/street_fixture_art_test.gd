extends SceneTree
## Approved board reuse preserves the real street fixture, wording and navigation.
var edicts:Array=[]
var failures:Array[String]=[]
func _initialize()->void:_run.call_deferred()
func _run()->void:
	edicts=load("res://scripts/raid/street_life.gd").EDICTS
	var campaign:Node=root.get_node("Campaign")
	campaign.save_path="user://street_fixture_art_%d.json"%Time.get_ticks_usec()
	campaign.new_campaign()
	for district:StringName in DistrictData.DISTRICTS:await _check(district,false)
	await _check(&"quays",true)
	for sound:AudioStreamPlayer3D in root.get_node("Sfx").get_children():sound.stop()
	for music:AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false):music.stop()
	await create_timer(0.1).timeout
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures:printerr("FAIL: "+failure)
	if failures.is_empty():print("STREET FIXTURE ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _check(district:StringName,freed:bool)->void:
	var campaign:Node=root.get_node("Campaign")
	if freed:campaign.contested[district]=1
	root.get_node("Raid").end()
	var raid:Node3D=load("res://scenes/raid/raid.tscn").instantiate()
	raid.district=district
	raid.raid_seed=4242
	raid.event="" # The fixture pass must run before the optional-event early return.
	raid.show_card=false
	var art:Node3D=raid.get_node("RaidWorldArt")
	art.owner=null
	raid.remove_child(art)
	root.add_child(raid)
	current_scene=raid
	for frame in 900:
		raid.player.set_physics_process(false)
		for enemy in raid.get_node("Enemies").get_children():
			enemy.set_physics_process(false)
			enemy.bt_player.active=false
		await process_frame
		if raid.nav_ready:break
	_expect(raid.nav_ready,"Real raid navigation completed: "+String(district))
	var originals:Dictionary={}
	var other_fixtures:Dictionary={}
	# Count the gameplay-owned headings, independent of the production node-name filter.
	for fixture:Node3D in raid.world.street.dressing:
		var headings:Array=fixture.find_children("*","Label3D",true,false).filter(func(label:Label3D)->bool:return label.text in edicts)
		if not headings.is_empty():
			originals[fixture]={"heading":headings[0],"text":headings[0].text,"transform":fixture.transform,"children":fixture.get_child_count()}
		else:other_fixtures[fixture]=_visuals(fixture)
	_expect(originals.is_empty() if freed else not originals.is_empty(),"Expected original edict count for %s freed=%s"%[district,freed])
	var shapes:=_shapes(raid)
	var sources:=get_nodes_in_group("nav_source").duplicate()
	var navmesh:NavigationMesh=raid.region.navigation_mesh
	var polygons:=navmesh.get_polygon_count()
	raid.add_child(art)
	for frame in 60:
		await process_frame
		if art.dressed:break
	_expect(art.dressed,"Actual art hook completes without an event")
	for board:Node3D in originals:
		var saved:Dictionary=originals[board]
		var heading:Label3D=saved.heading
		_expect(board.has_node("WorldNoticeArt"),"Every original heading receives approved board art: "+String(district))
		_expect(is_instance_valid(heading) and heading.get_parent()==board and heading.text==saved.text and heading.visible,"Original visible Label3D and exact wording retained")
		_expect(board.transform==saved.transform and board.get_child_count()==saved.children+1,"Only one visual group added to the original board")
		if board.has_node("WorldNoticeArt"):
			for mesh:MeshInstance3D in board.get_node("WorldNoticeArt").find_children("*","MeshInstance3D",true,false):
				var bounds:AABB=(board.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
				_expect(bounds.position.x>=-0.8001 and bounds.end.x<=0.8001 and bounds.position.z>=-0.1501 and bounds.end.z<=0.1501 and bounds.position.y>=-0.0001 and bounds.end.y<=2.0001,"Approved reuse stays inside original edict collider")
			var count:=board.get_child_count()
			art._edict_board(board)
			_expect(board.get_child_count()==count,"Per-board repeat guard prevents duplicate artwork")
	for fixture:Node3D in other_fixtures:_expect(_visuals(fixture)==other_fixtures[fixture],"Other street fixture remains untouched: "+String(fixture.name))
	_expect(_shapes(raid)==shapes and get_nodes_in_group("nav_source")==sources,"Original collision objects and navigation sources retained")
	_expect(raid.region.navigation_mesh==navmesh and navmesh.get_polygon_count()==polygons,"Baked navigation remains unchanged")
	var count:=raid.find_children("*","MeshInstance3D",true,false).size()
	art.dress()
	_expect(raid.find_children("*","MeshInstance3D",true,false).size()==count,"Whole pass remains idempotent")
	print("EDICT COVERAGE ",district," freed=",freed,": ",originals.size()," original headings preserved")
	raid.queue_free()
	await process_frame
	await process_frame
	if freed:campaign.contested.erase(district)
func _shapes(parent:Node)->Dictionary:
	var result:Dictionary={}
	for shape:CollisionShape3D in parent.find_children("*","CollisionShape3D",true,false):result[shape.get_instance_id()]=[shape.shape,shape.transform,shape.disabled]
	return result
func _visuals(parent:Node)->Dictionary:
	var result:Dictionary={"children":parent.get_child_count()}
	for mesh:MeshInstance3D in parent.find_children("*","MeshInstance3D",true,false):result[mesh.get_instance_id()]=[mesh.mesh,mesh.transform,mesh.material_override,mesh.visible]
	return result
func _expect(ok:bool,message:String)->void:
	if not ok and message not in failures:failures.append(message)
