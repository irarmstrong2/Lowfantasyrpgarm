extends SceneTree
const ART := preload("res://scripts/fx/enemy_warden_tallow_art.gd")
var failures:Array[String]=[]
func _initialize()->void:_run.call_deferred()
func _run()->void:
	var campaign:Node=root.get_node("Campaign")
	campaign.save_path="user://warden_tallow_test_%d.json"%Time.get_ticks_usec()
	campaign.new_campaign()
	for id in [&"warden",&"tallow_lad"]:
		ART.enabled=false
		var actor:Node3D=load("res://scenes/enemies/%s.tscn"%id).instantiate()
		root.add_child(actor)
		actor.set_physics_process(false)
		actor.bt_player.active=false
		var model:Node3D=actor.model
		var prefix:="Barbarian" if id==&"warden" else "Rogue"
		var head:MeshInstance3D=model._instance.find_child(prefix+"_Head",true,false)
		var original_mesh:Mesh=head.mesh
		var original_skin:Skin=head.skin
		var original_actions:Dictionary=actor.melee_actions.duplicate(true)
		var shapes:=actor.find_children("*","CollisionShape3D",true,false).size()
		var skeleton:Skeleton3D=model._instance.find_child("Skeleton3D",true,false)
		var bones:=skeleton.get_bone_count()
		ART.enabled=true
		ART.apply(model,actor,id)
		await process_frame
		var art:Node=model._instance.get_node("WardenTallowArt")
		var source:Node3D=model._instance.find_child("2H_Axe" if id==&"warden" else "Throwable",true,false)
		_expect(not source.visible and art.held.visible,"Only replacement held equipment visible: "+String(id))
		_expect(art.held.get_parent()==source.get_parent() and art.held.position.is_equal_approx(source.position),"Original animated hand grip retained: "+String(id))
		_expect(skeleton.get_bone_count()==bones,"Original animation rig retained: "+String(id))
		if id==&"warden":
			_expect(head.mesh==original_mesh and head.skin==original_skin,"Warden head is unchanged by the Tallow fix")
		else:
			var donor:Node3D=load("res://assets/characters/Knight.glb").instantiate()
			var approved:MeshInstance3D=donor.find_child("Knight_Head",true,false)
			var donor_skeleton:Skeleton3D=donor.find_child("Skeleton3D",true,false)
			_expect(head.mesh!=approved.mesh and head.mesh!=original_mesh,"Runner variant is private; original Knight and Rogue meshes remain untouched")
			_expect(head.get_meta("tallow_head_variant","")=="runner_flatcap_stubble","Head change stays scoped to the Tallow runner variant")
			var vertices:PackedVector3Array=head.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var originals:PackedVector3Array=approved.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			_expect(vertices.size()==originals.size() and head.mesh.get_aabb().end.y<2.15 and approved.mesh.get_aabb().end.y>2.31,"Crop lowers the tall forelock without rebuilding the head")
			for attribute in [Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_INDEX]:
				_expect(head.mesh.surface_get_arrays(0)[attribute]==approved.mesh.surface_get_arrays(0)[attribute],"Runner head keeps the kit's skin weights and topology")
			var uv:PackedVector2Array=approved.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
			var coordinates:PackedVector2Array=head.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			for index in vertices.size():
				var point:=originals[index]
				var existing_mouth:=absf(point.x)<0.21 and point.y>1.37 and point.y<1.435 and point.z>0.35
				if floori(uv[index].x*8.0)!=1 and not existing_mouth:
					_expect(vertices[index].is_equal_approx(point),"Cap fitting leaves original skull, face and eyes unchanged")
				_expect(coordinates[index].is_equal_approx(Vector2(vertices[index].x,vertices[index].y)),"Stubble coordinates remain on the skinned face surface")
			for bind in head.skin.get_bind_count():
				var name:StringName=approved.skin.get_bind_name(bind)
				if name==&"":name=donor_skeleton.get_bone_name(approved.skin.get_bind_bone(bind))
				_expect(skeleton.get_bone_name(head.skin.get_bind_bone(bind))==name,"Donor skin binds to the same named Rogue bone")
			_expect(head.material_override.get_shader_parameter("hair")==Color("36241e"),"Dull auburn hair separates the runner from Brenner's grey-brown")
			_expect(head.material_override.shader.resource_path=="res://shaders/officer_face.gdshader" and head.material_override.get_shader_parameter("beard")>0.3,"Existing face shader carries subtle stubble without a face overlay")
			var cap:BoneAttachment3D=skeleton.get_node("TallowFlatCap")
			_expect(cap.bone_name=="head" and cap.find_children("*","MeshInstance3D",true,false).size()==2,"Fitted cap follows the existing head bone with only crown and peak meshes")
			donor.free()
		var count:=model.find_children("*","MeshInstance3D",true,false).size()
		ART.apply(model,actor,id)
		_expect(count==model.find_children("*","MeshInstance3D",true,false).size(),"Repeated dressing is idempotent")
		if id==&"warden":
			_expect(model.idle_animation=="Idle","Warden retains original one-hand idle")
			model._tree.active=false
			model._player.play("Idle")
			model._player.seek(0.25,true)
			model._player.pause()
			await process_frame
			await process_frame
			_expect(art.held.global_basis.y.normalized().dot(Vector3.UP)>0.95,"Warden's hook points above the head in actual carry")
			_expect(model.find_child("WardenSouwester",true,false)!=null and model.find_child("WardenOilskin",true,false)!=null,"Warden has approved hat and coat")
		else:
			_expect(model.find_child("TallowPotSack",true,false)!=null,"Tallow runner carries spare pots")
		var idle:Transform3D=art.held.global_transform
		var cap_idle:Transform3D=skeleton.get_node("TallowFlatCap").global_transform if id==&"tallow_lad" else Transform3D.IDENTITY
		actor.state=actor.State.ACTION
		art._process(0.0)
		if id==&"warden":_expect(art.held.transform.is_equal_approx(source.transform),"Original two-hand attack grip is restored for the jab")
		model._tree.active=false
		model._player.play("2H_Melee_Attack_Stab" if id==&"warden" else "Throw")
		model._player.seek(0.35,true)
		model._player.pause()
		await process_frame
		await process_frame
		_expect(not art.held.global_transform.is_equal_approx(idle),"Replacement follows actual attack animation: "+String(id))
		if id==&"tallow_lad":
			_expect(not skeleton.get_node("TallowFlatCap").global_transform.is_equal_approx(cap_idle),"Cap follows the animated head during the unchanged throw clip")
			actor.state=actor.State.ACTIVE
			var target:=Node3D.new()
			root.add_child(target)
			target.position=Vector3(0,0,-5)
			actor.start_action(&"throw",target)
			var projectile:Node3D=actor.pot
			art._process(0.0)
			_expect(art.held.visible and projectile!=null,"Jug stays held through wind-up")
			actor._release()
			art._process(0.0)
			_expect(not art.held.visible and projectile.get("flying"),"Jug leaves hand only after actual release")
			var flight_visual:Node3D=projectile.get("_pot")
			_expect(projectile.get("_ring")!=null and projectile.get("_slick")==null,"Original warning and pre-landing state remain intact")
			_expect(flight_visual.has_meta("tallow_jug") and flight_visual.get_node_or_null("TallowFlyingJug")!=null,"Flying visual matches clay jug")
			var kids:=flight_visual.get_child_count()
			art._process(0.0)
			_expect(flight_visual.get_child_count()==kids,"Flying visual dresses only once")
			actor._end_action()
			art._process(0.0)
			_expect(art.held.visible,"Next jug appears after throw recovery")
			projectile.queue_free()
			target.queue_free()
		_expect(actor.melee_actions==original_actions and actor.find_children("*","CollisionShape3D",true,false).size()==shapes,"Damage, timing and collision unchanged: "+String(id))
		actor.queue_free()
		await process_frame
		var integrated:Node3D=load("res://scenes/enemies/%s.tscn"%id).instantiate()
		root.add_child(integrated)
		integrated.set_physics_process(false)
		integrated.bt_player.active=false
		_expect(integrated.model.find_child("WardenTallowArt",true,false)!=null,"Real character-model hook dresses "+String(id))
		integrated.queue_free()
		await process_frame
	for sound:AudioStreamPlayer3D in root.get_node("Sfx").get_children():sound.stop()
	await create_timer(0.1).timeout # Let the audio thread retire the real throw cue before exit.
	for frame in 3:await process_frame
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures:push_error(failure)
	if failures.is_empty():print("WARDEN TALLOW ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok:bool,message:String)->void:
	if not ok:failures.append(message)
