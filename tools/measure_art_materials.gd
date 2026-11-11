extends SceneTree
## Read-only scene/material inventory and matching views. Writes evidence only, with an isolated save.
const A := preload("res://scripts/fx/environment_art_parts.gd")
var out := "C:/Users/irarm/Documents/Corvasse-review/material-cache-2026-11-10"
var label := "before"
var compare := ""
var _signatures := {}
var _textures := {}
var _failures: Array[String] = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out=arg.trim_prefix("--out=")
		if arg.begins_with("--label="): label=arg.trim_prefix("--label=")
		if arg.begins_with("--compare="): compare=arg.trim_prefix("--compare=")
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Use the real renderer for actual raid geometry and material stills.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out.path_join(label))
	var campaign: Node=root.get_node("Campaign")
	campaign.save_path="user://art_material_measure_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	var result := {"raids":{},"variants":{}}
	for id: StringName in DistrictData.DISTRICTS:
		seed(4242)
		root.get_node("Raid").end()
		var raid: Node3D=load("res://scenes/raid/raid.tscn").instantiate()
		raid.district=id
		raid.raid_seed=4242
		raid.show_card=false
		root.add_child(raid)
		current_scene=raid
		raid.player.set_physics_process(false)
		for area in raid.find_children("*","Area3D",true,false): area.set_deferred("monitoring",false)
		while not raid.nav_ready or not raid.get_node("DistrictLandmarkArt").finished or not raid.get_node("RaidWorldArt").dressed or not raid.get_node("RaidObjectiveArt").dressed:
			await process_frame
		for enemy in raid.get_node("Enemies").get_children():
			enemy.set_physics_process(false)
			enemy.bt_player.active=false
		for frame in 3: await process_frame
		_signatures.clear()
		var counted := _snapshot(raid)
		result.raids[String(id)]=counted
		print("MATERIAL COUNT ",label," ",id," meshes=",counted.meshes," surface_slots=",counted.surface_slots," unique=",counted.unique_materials," standard=",counted.unique_standard," overlays=",counted.unique_overlays)
		raid.queue_free()
		await process_frame
		await process_frame
	await _variants(result.variants)
	var file:=FileAccess.open(out.path_join(label+".json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(result,"\t",true))
	file.close()
	if compare!="": _compare(result,JSON.parse_string(FileAccess.get_file_as_string(compare)))
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in _failures: push_error(failure)
	print("MATERIAL MEASUREMENT COMPLETE ",label," signature mismatches=",_failures.size())
	quit(0 if _failures.is_empty() else 1)

func _snapshot(parent: Node) -> Dictionary:
	var counted := {"meshes":0,"surface_slots":0,"unique_materials":0,"unique_standard":0,"unique_overlays":0,"slots":{}}
	var materials := {}
	var standard := {}
	var overlays := {}
	_collect(parent,"",counted,materials,standard,overlays)
	counted.unique_materials=materials.size()
	counted.unique_standard=standard.size()
	counted.unique_overlays=overlays.size()
	return counted

func _collect(node: Node,path: String,counted: Dictionary,materials: Dictionary,standard: Dictionary,overlays: Dictionary) -> void:
	if node is GeometryInstance3D and node.is_visible_in_tree():
		var geometry: Mesh
		if node is MeshInstance3D: geometry=node.mesh
		elif node is MultiMeshInstance3D and node.multimesh and node.multimesh.instance_count>0: geometry=node.multimesh.mesh
		if geometry:
			counted.meshes+=1
			for surface in geometry.get_surface_count():
				var material: Material=node.get_active_material(surface) if node is MeshInstance3D else (node.material_override if node.material_override else geometry.surface_get_material(surface))
				counted.surface_slots+=1
				if material:
					materials[material.get_instance_id()]=true
					if material is BaseMaterial3D:
						standard[material.get_instance_id()]=true
						counted.slots[path+":"+str(surface)]=_signature(material)
			if node.material_overlay:
				overlays[node.material_overlay.get_instance_id()]=true
				if node.material_overlay is BaseMaterial3D: counted.slots[path+":overlay"]=_signature(node.material_overlay)
	for i in node.get_child_count(): _collect(node.get_child(i),path+"/"+str(i),counted,materials,standard,overlays)

func _signature(material: BaseMaterial3D) -> String:
	var id:=material.get_instance_id()
	if _signatures.has(id): return _signatures[id]
	var values := {}
	# All stored BaseMaterial properties, not a hand-picked list. Identity metadata is not a visual property.
	for property: Dictionary in material.get_property_list():
		var key: String=property.name
		if not property.usage & PROPERTY_USAGE_STORAGE or key.begins_with("resource_") or key=="script": continue
		values[key]=_value(material.get(key))
	var signature:=JSON.stringify(values,"",true).sha256_text()
	_signatures[id]=signature
	return signature

func _value(value: Variant) -> String:
	if value is Texture2D:
		var id: int=value.get_instance_id()
		if not _textures.has(id):
			var pixels: Image=value.get_image()
			_textures[id]="texture:"+value.resource_path+":"+(str(pixels.get_size())+":"+str(pixels.get_format())+":"+pixels.get_data().hex_encode().sha256_text() if pixels else "none")
		return _textures[id]
	if value is Material: return "next_pass:"+_signature(value) if value is BaseMaterial3D else "shader:"+str(value.shader.resource_path)
	if value is Resource: return "resource:"+value.get_class()+":"+value.resource_path
	# Binary Variant representation keeps all float/colour bits, including alpha and HDR values.
	return var_to_bytes(value).hex_encode()

func _compare(result: Dictionary,baseline: Dictionary) -> void:
	for group in ["raids","variants"]:
		for id: String in result[group]:
			var after: Dictionary=result[group][id]
			var before: Dictionary=baseline[group].get(id,{})
			if before.is_empty() or after.meshes!=before.meshes or after.surface_slots!=before.surface_slots or after.slots!=before.slots:
				_failures.append("Material properties or visible geometry changed: "+group+"/"+id)
			else: print("MATERIAL SIGNATURES IDENTICAL ",group,"/",id)

func _variants(result: Dictionary) -> void:
	var stage:=Node3D.new()
	root.add_child(stage)
	current_scene=stage
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_COLOR
	environment.environment.background_color=Color("232824")
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color("aab5ae")
	environment.environment.ambient_light_energy=0.4
	environment.environment.ambient_light_sky_contribution=0.0
	stage.add_child(environment)
	var key:=DirectionalLight3D.new()
	key.light_energy=1.35
	key.rotation_degrees=Vector3(-40,-25,0)
	stage.add_child(key)
	var floor:=MeshInstance3D.new()
	floor.mesh=PlaneMesh.new()
	floor.mesh.size=Vector2(70,70)
	floor.material_override=StandardMaterial3D.new()
	floor.material_override.albedo_color=Color("373d36")
	floor.material_override.roughness=1.0
	stage.add_child(floor)
	var camera:=Camera3D.new()
	camera.fov=32
	camera.current=true
	stage.add_child(camera)
	for id in ["hood","bell","ember","lantern_dask","lantern_vant","apron","rings"]:
		var figure: Node3D
		if id=="hood":
			root.get_node("Items").wearing("brenner").armour=ItemData.gear(&"leathers",2)
			figure=load("res://scenes/player.tscn").instantiate()
		elif id in ["lantern_dask","lantern_vant","rings"]:
			figure=load("res://scenes/enemies/officer.tscn").instantiate()
			var district: StringName={"lantern_dask":&"candle_lane","lantern_vant":&"treasury","rings":&"goldsmiths_walk"}[id]
			figure.signature=DistrictData.DISTRICTS[district].officer_signature.duplicate(true).merged({"district":district})
		elif id=="apron": figure=load("res://scenes/enemies/tallow_lad.tscn").instantiate()
		else: figure=Node3D.new()
		stage.add_child(figure)
		figure.set_physics_process(false)
		if id=="bell":
			var builder: Node3D=load("res://scripts/fx/raid_world_art.gd").new()
			builder._bell_shell(figure)
			figure.position.y=1.4
			builder.free()
		elif id=="ember": A.ember(figure,Vector3(0,0.2,0),Vector3(0.8,0.4,0.7))
		else:
			if id!="hood": figure.bt_player.active=false
			figure.get_node("Body").rotation_degrees.y=180
			figure.model._tree.active=false
			figure.model._player.play(figure.model.idle_animation)
			figure.model._player.seek(0.25,true)
			figure.model._player.pause()
		for layer in figure.find_children("*","CanvasLayer",true,false): layer.visible=false
		for title in figure.find_children("*","Label3D",true,false): title.visible=false
		for frame in 3: await process_frame
		_signatures.clear()
		result[id]=_snapshot(figure)
		for view in ["close","raid"]:
			camera.position=Vector3(2.4,2.7,5.5) if view=="close" else Vector3(12,12,12)
			var aim:=Vector3(0,0.95,0)
			if id=="bell" and view=="close": camera.position=Vector3(1.6,0.7,3.5)
			if id=="ember" and view=="close": camera.position=Vector3(1.7,1.7,3.1);aim.y=0.2
			camera.look_at(aim)
			for frame in 6: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(label).path_join(id+"-"+view+".png"))
		figure.queue_free()
		await process_frame
		await process_frame
	stage.queue_free()
	await process_frame
