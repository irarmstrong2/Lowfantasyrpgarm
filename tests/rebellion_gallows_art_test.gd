extends SceneTree
## Real job anchors, skinned feet, fitted ropes, trap clearance and unchanged release behavior.
var failures:Array[String]=[]
var raid:Node3D
func _initialize()->void:_run.call_deferred()
func _run()->void:
	var campaign:Node=root.get_node("Campaign")
	campaign.save_path="user://gallows_art_test_%d.json"%Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Raid").end()
	raid=load("res://scenes/raid/raid.tscn").instantiate()
	raid.district=&"saltmarket"
	raid.stage=2
	raid.raid_seed=77
	raid.event=""
	raid.show_card=false
	var world_art:Node3D=raid.get_node("RaidWorldArt")
	world_art.owner=null
	raid.remove_child(world_art)
	root.add_child(raid)
	current_scene=raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready:break
	var job:Node=raid.rebel_job
	_expect(job!=null and job.condemned.size()==3,"Real Saltmarket second stage supplies three original condemned")
	if job==null:quit(1);return
	job.set_process(false)
	var scaffold:Node3D=job.scaffold
	var initial:Array=[]
	for entry:Dictionary in job.condemned:
		initial.append([entry.node,entry.node.transform,entry.node.get_node("Figure"),entry.rope,entry.rope.mesh,entry.rope.transform,entry.trap,entry.trap.mesh,entry.trap.transform,entry.cut,entry.cut.transform,entry.cut.prompt,entry.tag])
	var original_shapes:=_shapes(scaffold)
	var sources:=get_nodes_in_group("nav_source").duplicate()
	var navigation:NavigationMesh=raid.region.navigation_mesh
	var polygons:=navigation.get_polygon_count()
	raid.add_child(world_art)
	for frame in 60:
		await process_frame
		if world_art.dressed:break
	var art:Node3D=scaffold.get_node_or_null("RebellionGallowsArt")
	_expect(art!=null,"Actual raid art hook dresses the original scaffold")
	if art==null:quit(1);return
	_expect(_shapes(scaffold)==original_shapes and get_nodes_in_group("nav_source")==sources and raid.region.navigation_mesh==navigation and navigation.get_polygon_count()==polygons,"Art keeps original collision and baked navigation")
	_expect(job.waiting()==3 and job.saved().is_empty() and job.hanged().is_empty() and not job.started,"Dressing changes no saved/hanged/start state")
	var model_refs:Array[WeakRef]=[]
	for i in 3:
		var entry:Dictionary=job.condemned[i]
		var saved:Array=initial[i]
		_expect([entry.node,entry.node.transform,entry.node.get_node("Figure"),entry.rope,entry.rope.mesh,entry.rope.transform,entry.trap,entry.trap.mesh,entry.trap.transform,entry.cut,entry.cut.transform,entry.cut.prompt,entry.tag]==saved,"Original anchors, resources, prompts and transforms retained")
		var person:Dictionary=art.people[i]
		var civilian:Node3D=person.civilian
		model_refs.append(weakref(civilian))
		var original:Node3D=civilian.model.model.instantiate()
		var head:MeshInstance3D=original.find_child(String(civilian.head.name),true,false)
		_expect(civilian.head.mesh==head.mesh and civilian.head.skin==head.skin,"Stock head geometry and skin unchanged")
		original.free()
		var bottom:=INF
		for mesh:MeshInstance3D in civilian.find_children("*","MeshInstance3D",true,false):
			if not mesh.is_visible_in_tree():continue
			for point in _vertices(mesh,civilian.rig):bottom=minf(bottom,scaffold.to_local(point).y)
		_expect(absf(bottom-(job.DECK+0.06))<0.015,"Actual skinned feet contact the original trap top")
		_expect(person.loop.global_position.distance_to(art._collar(person))<0.002 and person.loop.global_position.distance_to(civilian.neck_point())<0.06,"Noose fits the actual stock collar instead of the placeholder constant")
		_check_cords(art,person,0.9)
		_expect(civilian.bindings.visible and civilian.hood.visible and civilian.state==&"waiting","Waiting figures have fitted hoods and bound hands")
		var a:Vector3=civilian.rig.global_transform*civilian.rig.get_bone_global_pose(civilian.rig.find_bone("hand.l")).origin
		var b:Vector3=civilian.rig.global_transform*civilian.rig.get_bone_global_pose(civilian.rig.find_bone("hand.r")).origin
		_expect(a.distance_to(b)<0.45,"Bound wrists meet in front without enlarged hands")
	var count:=scaffold.find_children("*","MeshInstance3D",true,false).size()
	_expect(load("res://scripts/fx/rebellion_gallows_art.gd").dress(job)==art and scaffold.find_children("*","MeshInstance3D",true,false).size()==count,"Repeated dressing keeps one original set of art")
	job.hang(0)
	await _idle(0.5)
	var hung:Dictionary=art.people[0]
	_expect(job.hanged()==["Agna Pruett"] and not job.condemned[0].cut.can_interact(),"Original drop still records one death and disables its rope interaction")
	_expect(is_equal_approx(job.condemned[0].node.position.y,job.DECK-job.DROP) and is_equal_approx(job.condemned[0].trap.rotation.x,deg_to_rad(88.0)),"Original drop and trap animation reach their unchanged targets")
	_expect(hung.civilian.state==&"hanged" and hung.loop.global_position.distance_to(art._collar(hung))<0.002,"Limp stock pose and noose follow the actual dropped parent")
	_check_cords(art,hung,1.8)
	var boards:Node3D=job.condemned[0].trap.get_node("TrapBoards")
	var collisions:=0
	var low:=INF
	for mesh:MeshInstance3D in hung.civilian.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree():continue
		var vertices:=_vertices(mesh,hung.civilian.rig)
		for v in vertices:low=minf(low,scaffold.to_local(v).y)
		for board:MeshInstance3D in boards.find_children("*","MeshInstance3D",true,false):
			var inverse:=board.global_transform.affine_inverse()
			for t in range(0,vertices.size(),3):
				if _touches(PackedVector3Array([inverse*vertices[t],inverse*vertices[t+1],inverse*vertices[t+2]]),board.get_aabb()):collisions+=1
	_expect(collisions==0,"Actual hanging skin triangles clear the opened trap boards")
	_expect(low>0.10 and low<job.DECK,"Hanging feet stay below the deck and above the ground")
	job.condemned[1].cut.interact(raid.player)
	await _idle(0.1)
	var freed:Dictionary=art.people[1]
	_expect(freed.civilian.state==&"cut" and not freed.civilian.hood.visible and not freed.civilian.bindings.visible and not freed.loop.visible,"Cut state removes worn hood, bindings and noose without deleting stock head")
	_expect(is_equal_approx(job.condemned[1].rope.scale.y,0.35),"Existing cut rope retains its original short end")
	_check_cords(art,freed,0.35)
	await _idle(0.5)
	var at:Vector3=job.condemned[1].node.global_position
	_expect(freed.civilian.state==&"running" and freed.civilian.model._player.current_animation=="Running_A" and freed.civilian.model.rotation==Vector3.ZERO,"Grounded release clears limp rotations and plays the stock running clip")
	await _idle(0.25)
	_expect(job.condemned[1].node.global_position.distance_to(at)>0.4,"Original gameplay walk-off moves the existing released parent")
	job.condemned[1].cut.interact(raid.player)
	_expect(job.saved()==["Tobin Shaw"] and job.waiting()==1 and not job.complete,"Repeated cut cannot duplicate saved rewards or finish the job")
	_expect(_shapes(scaffold)==original_shapes and raid.region.navigation_mesh==navigation,"State transitions never alter collision/navigation")
	# The third entry still waits; cleanup must not leave art or stock puppets behind.
	raid.queue_free()
	await process_frame
	await process_frame
	for reference:WeakRef in model_refs:_expect(reference.get_ref()==null,"Original raid cleanup removes all civilian art")
	for sound:AudioStreamPlayer3D in root.get_node("Sfx").get_children():sound.stop()
	for music:AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false):music.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures:printerr("FAIL: "+failure)
	if failures.is_empty():print("REBELLION GALLOWS ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)

func _check_cords(art:Node3D,person:Dictionary,original_length:float)->void:
	var points:PackedVector3Array=art._rope_points(person)
	_expect(is_equal_approx(person.entry.rope.scale.y,original_length),"Original rope length remains gameplay-owned")
	_expect(points[0].distance_to(person.entry.rope.to_global(Vector3(0,0.5,0)))<0.002,"Fitted cord starts at the original beam anchor")
	for segment in points.size()-1:
		var cord:MeshInstance3D=person.cords[segment]
		var bottom:=cord.global_transform*Vector3(0,-0.5,0)
		var top:=cord.global_transform*Vector3(0,0.5,0)
		_expect(bottom.distance_to(points[segment])<0.002 and top.distance_to(points[segment+1])<0.002,"Rendered cylinder caps match desired world endpoints in every rope state")
		_expect(is_equal_approx(cord.global_basis.x.length(),1.0) and is_equal_approx(cord.global_basis.z.length(),1.0),"Rope thickness does not inherit changing gameplay length")
	if person.entry.state!="cut":
		for knot:MeshInstance3D in person.knots:
			_expect(knot.global_basis.is_equal_approx(person.entry.node.global_basis),"Knot rings retain body orientation and intended world thickness")
	else:
		_expect(points[1].distance_to(person.entry.rope.to_global(Vector3(0,-0.5,0)))<0.002,"Cut cord ends at the original dangling-end anchor")

func _vertices(mesh:MeshInstance3D,rig:Skeleton3D)->PackedVector3Array:
	var triangles:=PackedVector3Array()
	for surface in mesh.mesh.get_surface_count():
		var arrays:Array=mesh.mesh.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS]!=null else PackedFloat32Array()
		var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES]!=null else PackedInt32Array()
		var influences:int=weights.size()/vertices.size()
		var world_vertices:=PackedVector3Array()
		for i in vertices.size():
			var world:Vector3=mesh.global_transform*vertices[i]
			if mesh.skin and influences>0:
				world=Vector3.ZERO
				for j in influences:
					var weight:float=weights[i*influences+j]
					if weight<=0.0:continue
					var bind:int=bones[i*influences+j]
					var name:StringName=mesh.skin.get_bind_name(bind)
					var bone:int=rig.find_bone(name) if name!=&"" else mesh.skin.get_bind_bone(bind)
					world+=(rig.global_transform*rig.get_bone_global_pose(bone)*mesh.skin.get_bind_pose(bind)*vertices[i])*weight
			world_vertices.append(world)
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		if indices.is_empty():triangles.append_array(world_vertices)
		else:
			for index in indices:triangles.append(world_vertices[index])
	return triangles

func _touches(tri:PackedVector3Array,box:AABB)->bool:
	var poly:=tri
	for axis in 3:
		for upper in [false,true]:
			var limit:float=box.end[axis] if upper else box.position[axis]
			var clipped:=PackedVector3Array()
			for i in poly.size():
				var a:=poly[i]
				var b:=poly[(i+1)%poly.size()]
				var inside_a:bool=a[axis]<=limit if upper else a[axis]>=limit
				var inside_b:bool=b[axis]<=limit if upper else b[axis]>=limit
				if inside_a:clipped.append(a)
				if inside_a!=inside_b:clipped.append(a.lerp(b,(limit-a[axis])/(b[axis]-a[axis])))
			poly=clipped
			if poly.is_empty():return false
	return true
func _shapes(parent:Node)->Dictionary:
	var out:Dictionary={}
	for shape:CollisionShape3D in parent.find_children("*","CollisionShape3D",true,false):out[shape.get_instance_id()]=[shape.shape,shape.shape.size,shape.transform]
	return out
func _idle(seconds:float)->void:
	var until:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<until:
		_freeze()
		await process_frame
func _freeze()->void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active=false
func _expect(ok:bool,message:String)->void:
	if not ok and message not in failures:failures.append(message)
