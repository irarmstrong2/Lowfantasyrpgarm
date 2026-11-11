extends SceneTree
## Approved fixture art preserves the real boards, burned carts and navigation.
var edicts:Array=[]
var failures:Array[String]=[]
var carts_checked:=0
func _initialize()->void:_run.call_deferred()
func _run()->void:
	edicts=load("res://scripts/raid/street_life.gd").EDICTS
	var campaign:Node=root.get_node("Campaign")
	campaign.save_path="user://street_fixture_art_%d.json"%Time.get_ticks_usec()
	campaign.new_campaign()
	for district:StringName in DistrictData.DISTRICTS:await _check(district,false)
	await _check(&"quays",false,true)
	await _check(&"quays",true)
	_expect(carts_checked>0,"At least one naturally generated cart receives the smoke pass")
	print("CART COVERAGE ",carts_checked," natural carts; occupied 12-district fixtures, default Quays event, and freed no-op")
	for sound:AudioStreamPlayer3D in root.get_node("Sfx").get_children():sound.stop()
	for music:AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false):music.stop()
	await create_timer(0.1).timeout
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures:printerr("FAIL: "+failure)
	if failures.is_empty():print("STREET FIXTURE ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _check(district:StringName,freed:bool,natural_event:=false)->void:
	var campaign:Node=root.get_node("Campaign")
	if freed:campaign.contested[district]=1
	root.get_node("Raid").end()
	var raid:Node3D=load("res://scenes/raid/raid.tscn").instantiate()
	raid.district=district
	raid.raid_seed=4242
	raid.event="?" if natural_event else "" # Also cover the optional-event early return.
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
	var cart_refs:Array[WeakRef]=[]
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
	_expect(art.dressed,"Actual art hook completes with either event configuration")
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
	for fixture:Node3D in other_fixtures:
		if String(fixture.name).contains("BurnedCart"):
			_expect(_visuals(fixture,true)==other_fixtures[fixture],"Original cart/rubble meshes, materials, transforms and visibility stay untouched")
			cart_refs.append_array(_check_cart(fixture,art))
		elif fixture.name == &"Gibbet":
			_expect(fixture.has_node("StreetGibbetArt"),"Existing gibbet receives its separately checked approved finish")
		elif String(fixture.name).contains("UprisingBanner") or String(fixture.name).contains("ChalkMark"):
			_expect(fixture.has_node("WorldUprisingArt"),"Existing uprising fixture receives its separately checked surface finish")
		else:_expect(_visuals(fixture)==other_fixtures[fixture],"Other street fixture remains untouched: "+String(fixture.name))
	if freed:_expect(raid.find_children("WorldCartSmoke","Node3D",true,false).is_empty(),"Freed dressing receives no cart smoke")
	_expect(_shapes(raid)==shapes and get_nodes_in_group("nav_source")==sources,"Original collision objects and navigation sources retained")
	_expect(raid.region.navigation_mesh==navmesh and navmesh.get_polygon_count()==polygons,"Baked navigation remains unchanged")
	var count:=raid.find_children("*","MeshInstance3D",true,false).size()
	art.dress()
	_expect(raid.find_children("*","MeshInstance3D",true,false).size()==count,"Whole pass remains idempotent")
	print("EDICT COVERAGE ",district," freed=",freed,": ",originals.size()," original headings preserved")
	raid.queue_free()
	await process_frame
	await process_frame
	for reference:WeakRef in cart_refs:_expect(reference.get_ref()==null,"Cart smoke and particle nodes die with their original raid")
	if freed:campaign.contested.erase(district)

func _check_cart(cart:Node3D,art:Node3D)->Array[WeakRef]:
	carts_checked+=1
	var smoke:Node3D=cart.get_node_or_null("WorldCartSmoke")
	_expect(smoke!=null,"Natural BurnedCart receives one smoke child")
	if smoke==null:return []
	var particles:=smoke.find_children("*","GPUParticles3D",true,false)
	_expect(smoke.get_child_count()==1 and particles.size()==1,"Smoke only: no glow, flames, embers, lights, sound or gameplay nodes")
	if particles.size()!=1:return [weakref(smoke)]
	var system:GPUParticles3D=particles[0]
	var process:ParticleProcessMaterial=system.process_material
	var finish:StandardMaterial3D=system.draw_pass_1.material
	_expect(system.emitting and system.amount<=16 and is_equal_approx(system.lifetime,3.2),"Small, living smoke emitter uses the approved lifetime")
	_expect(finish.albedo_texture==smoke._smoke_texture and not finish.emission_enabled and finish.shading_mode==BaseMaterial3D.SHADING_MODE_PER_PIXEL and finish.billboard_mode==BaseMaterial3D.BILLBOARD_PARTICLES,"Existing lit smoke texture/shading retained without emission")
	var reference:GPUParticles3D=smoke._smoke()
	for property in ["direction","spread","gravity","turbulence_enabled","turbulence_noise_strength","turbulence_noise_scale","turbulence_influence_min","turbulence_influence_max"]:
		_expect(process.get(property)==reference.process_material.get(property),"Approved smoke motion retained: "+property)
	_expect(process.initial_velocity_min>=0.7 and process.initial_velocity_max<=1.2 and process.damping_min>=0.0 and process.damping_max<=0.3,"Gentle private updraft clears the rubble without a large plume")
	reference.free()
	# Probe the actual unaltered cart triangles beneath emission, rather than trusting a node label.
	var bed:MeshInstance3D=cart.find_child("cart",true,false) as MeshInstance3D
	_expect(bed!=null,"Existing kit cart mesh supplies the real bed")
	if bed:
		for x in [-1.0,0.0,1.0]:
			for z in [-1.0,0.0,1.0]:
				var emitted:=smoke.position+process.emission_shape_offset+Vector3(x*process.emission_box_extents.x,0,z*process.emission_box_extents.z)
				_expect(absf(emitted.x)<1.0 and absf(emitted.z)<1.45,"Smoke emission remains within the original cart footprint")
				var from:=bed.to_local(cart.to_global(emitted+Vector3.UP*0.12))
				var down:=bed.global_basis.inverse()*cart.global_basis*Vector3.DOWN
				var nearest:=INF
				var faces:=bed.mesh.get_faces()
				for i in range(0,faces.size(),3):
					var hit=Geometry3D.ray_intersects_triangle(from,down,faces[i],faces[i+1],faces[i+2])
					if hit!=null:nearest=minf(nearest,cart.to_local(bed.to_global(hit)).distance_to(emitted))
				_expect(nearest<0.06,"Emission sits on the tilted bed, not floating above the wreck")
	var count:=cart.get_child_count()
	art._burned_cart(cart)
	art.dress()
	_expect(cart.get_child_count()==count and cart.get_node("WorldCartSmoke")==smoke,"Repeated local and whole dressing keeps exactly one original smoke system")
	return [weakref(smoke),weakref(system)]
func _shapes(parent:Node)->Dictionary:
	var result:Dictionary={}
	for shape:CollisionShape3D in parent.find_children("*","CollisionShape3D",true,false):result[shape.get_instance_id()]=[shape.shape,shape.transform,shape.disabled]
	return result
func _visuals(parent:Node,ignore_smoke:=false)->Dictionary:
	var result:Dictionary={"children":parent.get_child_count()-(1 if ignore_smoke and parent.has_node("WorldCartSmoke") else 0),"transform":parent.transform}
	for mesh:MeshInstance3D in parent.find_children("*","MeshInstance3D",true,false):
		var materials:Array=[]
		for surface in mesh.mesh.get_surface_count():
			var material:=mesh.get_active_material(surface) as BaseMaterial3D
			materials.append([material,material.albedo_color,material.albedo_texture,material.roughness,material.metallic,material.cull_mode,material.transparency,material.emission_enabled] if material else [])
		result[mesh.get_instance_id()]=[mesh.mesh,mesh.transform,mesh.material_override,mesh.visible,materials]
	return result
func _expect(ok:bool,message:String)->void:
	if not ok and message not in failures:failures.append(message)
