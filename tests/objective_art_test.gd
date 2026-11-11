extends SceneTree
## Dressing respects the existing objective footprint, interaction states, and character rig.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var campaign: Node=root.get_node("Campaign")
	campaign.save_path="user://objective_art_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	var art:Script=load("res://scripts/fx/raid_objective_art.gd")
	var signatures:Array[String]=[]
	for district in [&"quays",&"saltmarket",&"tanners_row",&"shambles",&"weavers_steps",&"candle_lane",&"goldsmiths_walk",&"bourse",&"lindenhall",&"outer_ward",&"treasury",&"keep"]:
		var depot:Node3D=load("res://scenes/raid/supply_depot.tscn").instantiate()
		root.add_child(depot)
		var collision:Shape3D=depot.get_node("Collision").shape
		var fire:Node3D=depot.get_node("Fire")
		art.dress_depot(depot,district)
		art.dress_depot(depot,district)
		var skin:Node3D=depot.get_node("DistrictSupplyArt")
		var measure:=_measure(skin)
		var bounds:AABB=measure.bounds
		_expect(bounds.position.x>=-1.2 and bounds.end.x<=1.2 and bounds.position.z>=-1.1 and bounds.end.z<=1.1 and bounds.end.y<=1.8,"%s goods fit the existing collision footprint" % district)
		_expect(not measure.signature in signatures,"%s supplies have a distinct geometry/material arrangement" % district)
		signatures.append(measure.signature)
		_expect(skin.find_children("*","CollisionObject3D",true,false).is_empty(),"Supply art adds no physical objects")
		_expect(depot.get_node("Collision").shape==collision and depot.get_node("Fire")==fire,"Collision and fire nodes preserved")
		_expect(depot.can_interact() and not fire.visible,"Dressing does not burn or spend supplies")
		depot.interact(null)
		_expect(depot.lit and fire.visible and depot.get_node("Fire/Flames").emitting and not depot.can_interact(),"Original burn interaction still works")
		depot.queue_free()
		await process_frame
	var closed_signatures:Array[String]=[]
	for district in [&"quays",&"tanners_row",&"weavers_steps",&"goldsmiths_walk",&"bourse",&"treasury"]:
		var chest:Node3D=load("res://scenes/raid/cache_chest.tscn").instantiate()
		root.add_child(chest)
		var collision:Shape3D=chest.get_node("Collision").shape
		var lid:Node3D=chest.get_node("Chest").find_child("chest_lid",true,false)
		var lid_start:=lid.transform
		var lid_mesh:Mesh=lid.mesh
		art.dress_chest(chest,district)
		art.dress_chest(chest,district)
		var body_art:Node3D=chest.get_node("Chest/DistrictDispatchArt/ClosedBodyFittings")
		var lid_art:Node3D=lid.get_node("ClosedLidFittings")
		var seal:Node3D=chest.get_node("Chest/DistrictDispatchArt/DispatchSeal")
		var contents:Node3D=chest.get_node("Chest/DistrictDispatchArt/Contents")
		var contents_before:String=_measure(contents).signature
		var closed:=_closed_measure(chest,[body_art,lid_art,seal])
		var closed_bounds:AABB=closed.bounds
		_expect(closed_bounds.position.x>=-0.65 and closed_bounds.end.x<=0.65 and closed_bounds.position.z>=-0.55 and closed_bounds.end.z<=0.55 and closed_bounds.end.y<=1.0,"%s closed markings stay inside the original collision box"%district)
		_expect(not closed.signature in closed_signatures,"%s is distinct while closed, without relying on hidden contents"%district)
		closed_signatures.append(closed.signature)
		_expect(lid_art.get_parent()==lid and lid.mesh==lid_mesh,"Existing shell and hinge remain; exterior lid pieces follow that hinge")
		_expect(chest.find_children("ClosedLidFittings","Node3D",true,false).size()==1,"Repeated dressing adds only one set of lid fittings")
		var fitting:Node3D=lid_art.get_child(0)
		var fitting_before:=fitting.global_transform
		var body_before:=body_art.global_transform
		_expect(not chest.spent and seal.visible and lid.transform==lid_start,"Dispatch dressing preserves sealed state")
		chest.visible=false
		_expect(not chest.can_interact(),"Hidden dispatch objectives remain unavailable")
		chest.visible=true
		chest.interact(null)
		art._open_chest(chest,false)
		_expect(chest.spent and not chest.can_interact() and lid.rotation.x<-1.0,"Taking papers opens the existing lid and preserves one-shot state")
		_expect(not seal.visible and body_art.global_transform==body_before,"Wax releases while the fixed body fittings stay on the box")
		_expect(not fitting.global_transform.is_equal_approx(fitting_before),"Exterior markings and bound goods move with the opened lid")
		_expect(_measure(contents).signature==contents_before,"Existing district contents retain their shape/material/position")
		_expect(chest.get_node("Collision").shape==collision,"Dispatch collision preserved")
		chest.queue_free()
		await process_frame
	var player:Node3D=load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var lieutenant:Node3D=load("res://scenes/enemies/shock_trooper.tscn").instantiate()
	lieutenant.set_meta(&"lieutenant",true)
	root.add_child(lieutenant)
	lieutenant.set_physics_process(false)
	lieutenant.bt_player.active=false
	var instance:Node3D=lieutenant.model._instance
	var face:MeshInstance3D=instance.find_child("Barbarian_Head",true,false)
	var head_mesh:=face.mesh
	var axe:MeshInstance3D=instance.find_child("1H_Axe",true,false)
	var shield:MeshInstance3D=instance.find_child("Barbarian_Round_Shield",true,false)
	var grip:=axe.transform
	art.dress_lieutenant(lieutenant)
	art.dress_lieutenant(lieutenant)
	_expect(face.mesh==head_mesh and axe.visible and shield.visible and axe.transform==grip,"Lieutenant keeps original face and equipped weapons")
	_expect(instance.find_children("LieutenantMantle","BoneAttachment3D",true,false).size()==1 and instance.find_children("LieutenantHelm","BoneAttachment3D",true,false).size()==1,"Lieutenant dressing is attached to bones and idempotent")
	lieutenant.queue_free()
	player.queue_free()
	await process_frame
	root.get_node("Raid").end()
	var raid:Node3D=load("res://scenes/raid/raid.tscn").instantiate()
	raid.raid_seed=4242
	raid.show_card=false
	raid.event=""
	root.add_child(raid)
	current_scene=raid
	raid.player.set_physics_process(false)
	var controller:Node=raid.get_node_or_null("RaidObjectiveArt")
	if controller==null:
		controller=art.new()
		controller.name="RaidObjectiveArt"
		raid.add_child(controller)
	for frame in 900:
		await process_frame
		if raid.nav_ready and controller.dressed:break
	_expect(raid.nav_ready and controller.dressed,"Real raid hook dresses after navigation bake")
	for depot:Node3D in raid.depots:_expect(depot.has_node("DistrictSupplyArt"),"Real raid depots are dressed")
	var navigation:NavigationMesh=raid.get_node("NavigationRegion3D").navigation_mesh
	var polygons:=navigation.get_polygon_count()
	controller._dress_raid()
	for frame in 3:await process_frame
	_expect(navigation.get_polygon_count()==polygons,"Repeated dressing leaves navigation unchanged")
	raid.queue_free()
	await process_frame
	for sound:AudioStreamPlayer3D in root.get_node("Sfx").get_children():sound.stop()
	for music:AudioStreamPlayer in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false):music.stop()
	await create_timer(0.1).timeout # Retire real interaction cues before shutting down the audio thread.
	for frame in 3:await process_frame
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures:printerr("FAIL: "+failure)
	if failures.is_empty():print("OBJECTIVE ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)

func _measure(node:Node3D)->Dictionary:
	var box:=AABB()
	var first:=true
	var parts:Array[String]=[]
	for mesh:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		var transform:Transform3D=node.global_transform.affine_inverse()*mesh.global_transform
		var bounds:AABB=transform*mesh.mesh.get_aabb()
		box=bounds if first else box.merge(bounds)
		first=false
		var material:=mesh.get_active_material(0) as BaseMaterial3D
		var palette:=str(material.albedo_color) if material else ""
		if material and material.albedo_texture:palette+=material.albedo_texture.resource_path
		parts.append(str(bounds)+palette)
	return {"bounds":box,"signature":"|".join(parts).sha256_text()}

func _closed_measure(chest:Node3D,groups:Array)->Dictionary:
	var box:=AABB()
	var first:=true
	var pieces:Array[String]=[]
	for group:Node3D in groups:
		for mesh:MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
			var transform:Transform3D=chest.global_transform.affine_inverse()*mesh.global_transform
			var bounds:AABB=transform*mesh.get_aabb()
			box=bounds if first else box.merge(bounds)
			first=false
			var material:=mesh.get_active_material(0) as BaseMaterial3D
			pieces.append(str(bounds)+str(material.albedo_color))
	return {"bounds":box,"signature":"|".join(pieces).sha256_text()}

func _expect(ok:bool,message:String)->void:
	if not ok and message not in failures:failures.append(message)
