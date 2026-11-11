extends SceneTree
## Actual street-life spawns and reactions, with the same seed and cameras on both passes.
var out:="C:/Users/irarm/Documents/Corvasse-review/townsfolk-2026-11-11"
var tag:="after"
var only:=""
var survey:=false
var raid:Node3D
var camera:Camera3D
var covered:Dictionary={}
var reactions:Dictionary={}
const DISTRICTS:=[&"quays",&"shambles",&"goldsmiths_walk",&"outer_ward"]
const FAMILIES:=[3,3,2,3]

func _initialize()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
		if arg.begins_with("--tag="):tag=arg.trim_prefix("--tag=")
		if arg.begins_with("--only="):only=arg.trim_prefix("--only=")
		if arg=="--survey":survey=true
	_run.call_deferred()

func _run()->void:
	DirAccess.make_dir_recursive_absolute(out.path_join(tag))
	var campaign:Node=root.get_node("Campaign")
	campaign.save_path="user://townsfolk_render_%d.json"%Time.get_ticks_usec()
	if survey:
		await _survey()
		await _finish()
		return
	if FileAccess.file_exists(out.path_join("capture_locations.json")):
		await _selected()
		await _finish()
		return
	for tier_index in 4:
		var district:StringName=DISTRICTS[tier_index]
		if only!="" and String(district)!=only:continue
		var count:=0
		for number in [4242,77,1701,2,3,4,5,6]:
			await _build(district,number,false)
			var people:Array=raid.world.street.townsfolk.duplicate()
			people.sort_custom(func(a:Node3D,b:Node3D)->bool:return a.section.kind=="combat" and b.section.kind!="combat")
			for person:Node3D in people:
				var family:String=person.model.resource_path.get_file().get_basename()
				var key:="%s-%s"%[district,family]
				if not covered.has(key):
					await _capture(key+"-idle",person)
					covered[key]=true
					count+=1
				if person.section.kind=="combat" and person.state==&"idle":
					var reaction:="fleeing" if person.flees else "cowering"
					var state_key:="%s-%s"%[district,reaction]
					if not reactions.has(state_key):
						person.react()
						await _idle(0.25 if person.state==&"fleeing" else 1.0)
						if is_instance_valid(person):
							await _capture(state_key,person)
							reactions[state_key]=String(person.state)
			print("TOWNSFOLK REVIEW ",tag," ",district," seed=",number," families=",count)
			await _clear()
			if count>=FAMILIES[tier_index] and reactions.has("%s-fleeing"%district) and reactions.has("%s-cowering"%district):break
		await _build(district,4242,true)
		var watcher:Node3D=raid.world.street.townsfolk[0]
		watcher.react()
		await _idle(0.1)
		await _capture("%s-freed-watching"%district,watcher)
		print("TOWNSFOLK WATCH ",district," ",watcher.state," count=",raid.world.street.townsfolk.size())
		await _clear()
	print("TOWNSFOLK COVERAGE ",covered.keys()," reactions=",reactions)
	await _finish()

func _finish()->void:
	var campaign:Node=root.get_node("Campaign")
	for sound in root.get_node("Sfx").get_children():
		if sound is AudioStreamPlayer3D:sound.stop()
	for sound in root.get_node("Music").find_children("*","AudioStreamPlayer",true,false):sound.stop()
	await create_timer(0.2).timeout
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	quit()

func _survey()->void:
	var best:Dictionary={}
	for district:StringName in DISTRICTS:
		for number in [4242,77,1701,2,3,4,5,6]:
			await _build(district,number,false)
			for index in raid.world.street.townsfolk.size():
				var person:Node3D=raid.world.street.townsfolk[index]
				var family:String=person.model.resource_path.get_file().get_basename()
				_pick(best,"%s-%s-idle"%[district,family],person,number,index,false,"idle")
				if person.section.kind=="combat":
					var state:="fleeing" if person.flees else "cowering"
					_pick(best,"%s-%s"%[district,state],person,number,index,false,state)
			await _clear()
		await _build(district,4242,true)
		for index in raid.world.street.townsfolk.size():_pick(best,"%s-freed-watching"%district,raid.world.street.townsfolk[index],4242,index,true,"watching")
		await _clear()
	var file:=FileAccess.open(out.path_join("capture_locations.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(best,"\t"))
	print("NATURAL TOWNSFOLK CAPTURE LOCATIONS ",best.size())

func _pick(best:Dictionary,label:String,person:Node3D,number:int,index:int,freed:bool,state:String)->void:
	var score:=0.0
	var target:=person.global_position+Vector3.UP
	for light:OmniLight3D in raid.find_children("*","OmniLight3D",true,false):
		var distance:=light.global_position.distance_to(target)
		if distance>=light.omni_range:continue
		var ray:=PhysicsRayQueryParameters3D.create(target,light.global_position,1)
		if not raid.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
		score+=light.light_energy*pow(1.0-distance/light.omni_range,2.0)
	if not best.has(label) or score>float(best[label].score):
		best[label]={"district":String(raid.district),"seed":number,"index":index,"freed":freed,"state":state,"family":person.model.resource_path.get_file().get_basename(),"score":score,"position":[person.global_position.x,person.global_position.y,person.global_position.z]}

func _selected()->void:
	var selected:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(out.path_join("capture_locations.json")))
	var groups:Dictionary={}
	for label:String in selected:
		var shot:Dictionary=selected[label]
		if only!="" and shot.district!=only:continue
		var key:="%s/%d/%s"%[shot.district,shot.seed,shot.freed]
		if not groups.has(key):groups[key]=[]
		groups[key].append(label)
	for group:String in groups:
		var labels:Array=groups[group]
		labels.sort_custom(func(a:String,b:String)->bool:return selected[a].state=="idle" and selected[b].state!="idle")
		var first:Dictionary=selected[labels[0]]
		await _build(StringName(first.district),int(first.seed),first.freed)
		for label:String in labels:
			var shot:Dictionary=selected[label]
			var person:Node3D=raid.world.street.townsfolk[int(shot.index)]
			assert(person.model.resource_path.get_file().get_basename()==shot.family)
			if shot.state!="idle":
				person.react()
				await _idle(0.25 if shot.state=="fleeing" else (1.0 if shot.state=="cowering" else 0.1))
			assert(String(person.state)==shot.state)
			await _capture(label,person)
			print("TOWNSFOLK SELECTED ",tag," ",label," ",group," actor=",shot.index," state=",person.state)
		await _clear()

func _build(district:StringName,number:int,freed:bool)->void:
	var campaign:Node=root.get_node("Campaign")
	campaign.new_campaign()
	if freed:campaign.contested[district]=1
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	root.get_node("Raid").end()
	seed(number)
	raid=load("res://scenes/raid/raid.tscn").instantiate()
	raid.district=district
	raid.raid_seed=number
	raid.event=""
	raid.show_card=false
	if tag=="before":
		var source:=GDScript.new()
		source.source_code=FileAccess.get_file_as_string(out.path_join("raid_world_art_before.gd.txt"))
		assert(source.reload()==OK)
		raid.get_node("RaidWorldArt").set_script(source)
	root.add_child(raid)
	current_scene=raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed:break
	assert(raid.nav_ready)
	raid.player.body.visible=false
	camera=Camera3D.new()
	raid.add_child(camera)
	camera.current=true
	camera.fov=32
	await _idle(0.1)

func _capture(label:String,person:Node3D)->void:
	paused=true
	var centre:=person.global_position+Vector3(0,0.80,0)
	for view in ["close","raid"]:
		camera.global_position=_close_camera(person,centre) if view=="close" else centre+Vector3(12,12,12)
		camera.look_at(centre)
		for layer in root.find_children("*","CanvasLayer",true,false):layer.visible=false
		for text in root.find_children("*","Label3D",true,false):text.visible=false
		for frame in 5:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(tag).path_join(label+"-"+view+".png"))
	paused=false

func _close_camera(person:Node3D,centre:Vector3)->Vector3:
	# Move the review camera around real obstructions; never move the person or hide world geometry.
	var basis:=person.global_basis.orthonormalized()
	for offset in [Vector3(2.0,1.8,4.0),Vector3(-2.0,1.8,4.0),Vector3(0,2.5,4.0),Vector3(0,3.5,3.5)]:
		var position:Vector3=centre+basis*offset
		var clear:=true
		for height in [-0.3,0.4]:
			var ray:=PhysicsRayQueryParameters3D.create(centre+Vector3.UP*height,position,1)
			if not raid.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():clear=false
		# Rubble can extend outside its navigation collider. Respect the visible prop envelope too.
		if clear:
			for mesh:MeshInstance3D in raid.find_children("*","MeshInstance3D",true,false):
				if mesh.skin!=null or not mesh.is_visible_in_tree() or mesh.transparency>=0.99 or person.is_ancestor_of(mesh):continue
				var bounds:=mesh.get_aabb()
				var world_size:=bounds.size*mesh.global_basis.get_scale().abs()
				if world_size.length()>6.0:continue # Large room shells use their actual colliders above.
				var inverse:=mesh.global_transform.affine_inverse()
				if bounds.intersects_segment(inverse*centre,inverse*position)!=null:
					clear=false
					break
		if clear:return position
	return centre+basis*Vector3(0,4.0,2.5)

func _clear()->void:
	raid.queue_free()
	await process_frame
	await process_frame

func _idle(seconds:float)->void:
	var until:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<until:
		_freeze()
		await process_frame

func _freeze()->void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		if enemy.get("bt_player")!=null:enemy.bt_player.active=false
