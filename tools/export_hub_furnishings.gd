extends SceneTree
## Package the approved purchased furnishings; never edit or replace the live Old Baths.
const DEST := "res://assets/environment/old_baths"
const PIVOTS := {
	"infirmary":Vector3(-7.4,0.12,-0.6),
	"forge":Vector3(7.45,0.12,-2.9),
	"map_room":Vector3(-1.5,0.12,4.0),
}
const FLICKER := "res://scripts/fx/flicker_light.gd"
var out := ""
var measurements := {}

func _initialize()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
	_run.call_deferred()

func _run()->void:
	DirAccess.make_dir_recursive_absolute(DEST)
	var campaign:Node=root.get_node("Campaign")
	campaign.save_path="user://hub_furnishings_export_%d.json"%Time.get_ticks_usec()
	campaign.new_campaign()
	campaign.services.assign([&"smith",&"apothecary",&"fence"])
	for id:String in PIVOTS:campaign.flags["built_"+id]=true
	var hub:Node3D=load("res://scenes/old_baths.tscn").instantiate()
	root.add_child(hub)
	current_scene=hub
	hub.player.set_physics_process(false)
	for frame in 4:await process_frame
	var art:Node3D=hub.get_node("HubImprovementsArt")
	for id:String in PIVOTS:
		var source:Node3D=art.get_node(id)
		var prefab:=Node3D.new()
		prefab.name=id.to_pascal_case()+"Furnishings"
		for child:Node3D in source.get_children():_copy(child,prefab,PIVOTS[id])
		if id=="map_room":
			# The improvement adds the map and paperwork to this pre-existing table.
			# Copy the real supporting table, candles and candle light, never its interaction.
			var station:Node3D=hub.stations[&"map"]
			for child in station.get_children():
				if child is Light3D or (child is Node3D and child.visible and ("table_long" in child.scene_file_path or "candle_triple" in child.scene_file_path)):
					_copy(child,prefab,PIVOTS[id])
		elif id=="forge":
			# The existing smith work area also has a warm fill light, separate from the coals.
			for child in hub.stations[&"smith"].get_children():
				if child is Light3D:_copy(child,prefab,PIVOTS[id])
		var visual:=_bounds(prefab,false)
		var solid:=_bounds(prefab,true)
		prefab.set_meta("source_hub_floor_pivot",PIVOTS[id])
		prefab.set_meta("placement_floor_y",0.0)
		prefab.set_meta("visual_bounds",visual)
		prefab.set_meta("solid_bounds",solid)
		prefab.set_meta("source_art","res://scripts/fx/hub_improvements_art.gd")
		var note:="Standalone existing map table and candle lighting; no wall needed."
		if id=="infirmary":
			prefab.set_meta("required_wall_plane_x",-1.30)
			prefab.set_meta("required_wall_normal",Vector3.RIGHT)
			note="Shelf mounts to a west wall with its inward face at local X=-1.30. Bed-center pivot at floor level."
		elif id=="forge":
			prefab.set_meta("required_wall_plane_x",1.15)
			prefab.set_meta("required_wall_normal",Vector3.LEFT)
			note="Wall soot sits against an east wall with inward face at local X=1.15. Furnace-center pivot at floor level."
		prefab.set_meta("placement_note",note)
		_verify(prefab)
		var packed:=PackedScene.new()
		assert(packed.pack(prefab)==OK)
		var path:=DEST.path_join(id+"_furnishings.scn")
		assert(ResourceSaver.save(packed,path,ResourceSaver.FLAG_COMPRESS)==OK)
		var check:Node3D=load(path).instantiate()
		_verify(check)
		assert(_bounds(check,false).is_equal_approx(visual),"Portable bounds survive save/reload")
		assert(check.find_children("*","MeshInstance3D",true,false).size()==prefab.find_children("*","MeshInstance3D",true,false).size(),"All source mesh pieces survive export")
		assert(check.find_children("*","Light3D",true,false).size()==prefab.find_children("*","Light3D",true,false).size(),"All source lights survive export")
		measurements[id]={"source_pivot":str(PIVOTS[id]),"solid_min":str(solid.position),"solid_max":str(solid.end),"solid_size":str(solid.size),"visual_min":str(visual.position),"visual_max":str(visual.end),"visual_size":str(visual.size),"mesh_count":prefab.find_children("*","MeshInstance3D",true,false).size(),"light_count":prefab.find_children("*","Light3D",true,false).size(),"placement":note}
		print(id.to_upper()+" "+JSON.stringify(measurements[id]))
		check.free()
		prefab.free()
	hub.queue_free()
	await process_frame
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("HUB FURNISHINGS EXPORTED AND CHECKED")
	if not out.is_empty():await _render()
	quit()

func _copy(source:Node3D,prefab:Node3D,pivot:Vector3)->void:
	# Copy presentation nodes without runtime signals, groups or script connections.
	var copy:=source.duplicate(0) as Node3D
	copy.transform=Transform3D(Basis.IDENTITY,-pivot)*source.global_transform
	prefab.add_child(copy,true)
	_clean(copy,prefab,source)

func _clean(node:Node,prefab:Node,source:Node)->void:
	node.owner=prefab
	node.scene_file_path="" # Inline the copied kit parts; do not re-instance their original scenes.
	var original_script:Script=source.get_script()
	if original_script and original_script.resource_path==FLICKER:
		node.set_script(original_script)
		node.flicker_strength=source.flicker_strength
		node.flicker_speed=source.flicker_speed
	else:node.set_script(null)
	if node is GeometryInstance3D:node.material_overlay=null
	var children:=node.get_children()
	var originals:=source.get_children()
	for index in children.size():
		var child:Node=children[index]
		if child is CollisionObject3D or child is CollisionShape3D or child is NavigationRegion3D or child is NavigationAgent3D:
			child.free()
		else:_clean(child,prefab,originals[index])

func _bounds(prefab:Node3D,solid_only:bool)->AABB:
	var bounds:=AABB()
	var first:=true
	for mesh:MeshInstance3D in prefab.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh==null:continue
		if solid_only and mesh.material_override is ShaderMaterial and mesh.material_override.shader.resource_path.ends_with("work_residue.gdshader"):continue
		var relative:=Transform3D.IDENTITY
		var current:Node3D=mesh
		while current!=prefab:
			relative=current.transform*relative
			current=current.get_parent()
		var piece:=relative*mesh.get_aabb()
		bounds=piece if first else bounds.merge(piece)
		first=false
	return bounds

func _verify(prefab:Node3D)->void:
	assert(prefab.transform==Transform3D.IDENTITY,"Placement root is the local floor pivot")
	for node in prefab.find_children("*","Node",true,false):
		assert(not node is CollisionObject3D and not node is CollisionShape3D and not node is NavigationRegion3D and not node is NavigationAgent3D,"Portable art has no collision or navigation")
		assert(node.get_groups().is_empty(),"Portable art has no gameplay groups")
		var script:Script=node.get_script()
		assert(script==null or script.resource_path==FLICKER,"Only original self-contained cosmetic flicker may remain")
		for signal_info in node.get_signal_list():assert(node.get_signal_connection_list(signal_info.name).is_empty(),"Portable art has no runtime connections")
		if node is GeometryInstance3D:assert(node.material_overlay==null)

func _render()->void:
	DirAccess.make_dir_recursive_absolute(out)
	var file:=FileAccess.open(out.path_join("prefab-measurements.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(measurements,"\t"))
	file.close()
	for id:String in PIVOTS:
		var stage:=Node3D.new()
		root.add_child(stage)
		current_scene=stage
		var env:=WorldEnvironment.new()
		env.environment=Environment.new()
		env.environment.background_mode=Environment.BG_COLOR
		env.environment.background_color=Color("222723")
		env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color=Color("a7afa5")
		env.environment.ambient_light_energy=0.65
		stage.add_child(env)
		var key:=DirectionalLight3D.new()
		key.rotation_degrees=Vector3(-45,-30,0)
		key.light_energy=1.1
		key.shadow_enabled=true
		stage.add_child(key)
		var prefab:Node3D=load(DEST.path_join(id+"_furnishings.scn")).instantiate()
		stage.add_child(prefab)
		var solid:AABB=prefab.get_meta("solid_bounds")
		_floor(stage,Vector3(10,0.12,10),Vector3(0,-0.06,0),Color("393d37"))
		if id=="infirmary":_floor(stage,Vector3(0.18,2.2,4.6),Vector3(-1.39,1.1,0.2),Color("555a50"))
		elif id=="forge":_floor(stage,Vector3(0.18,2.1,3.2),Vector3(1.24,1.05,0.25),Color("555a50"))
		# Separate review guides: never exported with the actual furnishings.
		for axis in [Vector3(0.34,0.008,0.025),Vector3(0.025,0.008,0.34)]:_floor(stage,axis,Vector3(0,0.005,0),Color("b79757"))
		var camera:=Camera3D.new()
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=6.2 if id=="infirmary" else 4.9
		stage.add_child(camera)
		camera.position=Vector3(-6 if id=="forge" else 6,6,7)
		camera.look_at(Vector3(0,0.65,0.25))
		camera.current=true
		var ui:=CanvasLayer.new()
		stage.add_child(ui)
		_label(ui,id.replace("_"," ").capitalize()+" — portable approved furnishings",Vector2(42,24),30)
		_label(ui,"Gold cross: floor pivot  |  Neutral floor/wall are fitting guides only",Vector2(42,68),21)
		_label(ui,"Solid footprint: %.3f × %.3f m  |  Height: %.3f m"%[solid.size.x,solid.size.z,solid.end.y],Vector2(42,842),21)
		for frame in 20:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(id+"-furnishings-fit.png"))
		stage.queue_free()
		await process_frame
	print("HUB FURNISHINGS FITTING STILLS RENDERED "+out)

func _floor(parent:Node3D,size:Vector3,at:Vector3,colour:Color)->void:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	mesh.mesh.size=size
	mesh.position=at
	mesh.material_override=StandardMaterial3D.new()
	mesh.material_override.albedo_color=colour
	mesh.material_override.roughness=1.0
	parent.add_child(mesh)

func _label(parent:Node,words:String,at:Vector2,point_size:int)->void:
	var label:=Label.new()
	label.text=words
	label.position=at
	label.add_theme_font_size_override("font_size",point_size)
	label.add_theme_color_override("font_color",Color("dfd3b9"))
	parent.add_child(label)
