extends SceneTree
## Actual raid startup only. Capture baseline before changing profiles, then rerun after.
var out := ""
var raid: Node3D
var records: Array = []
func _initialize() -> void:
 RenderingServer.viewport_set_update_mode(root.get_viewport_rid(),RenderingServer.VIEWPORT_UPDATE_ALWAYS)
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
 _run.call_deferred()
func _run() -> void:
 assert(not out.is_empty() and not DirAccess.dir_exists_absolute(out))
 assert(DirAccess.make_dir_recursive_absolute(out) == OK)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://night_14d_capture_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 for district in [&"keep", &"tanners_row"]:
  for seed_value in [4243,4242]: await _capture(district,seed_value)
 var f := FileAccess.open(out.path_join("evidence.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify(records,"\t"))
 f.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("NIGHT CAPTURE COMPLETE ",records.size())
 quit()
func _capture(district: StringName, seed_value: int) -> void:
 root.get_node("Raid").end()
 seed(seed_value)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = seed_value
 raid.stage = 3
 raid.event = ""
 raid.show_card = false
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.get_node("DistrictLandmarkArt").finished and frame > 12: break
 assert(raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished)
 var weather: Node = raid.get_node("NightEnvironment/Weather")
 assert(weather.raining == (seed_value % 3 == 0))
 for frame in 20:
  _freeze()
  await process_frame
 var chosen := -1
 var wanted: Array = [&"keep_hall", &"barracks"] if district == &"keep" else [&"tannery_yard", &"tanners_drying"]
 for i in raid.layout.cells.size():
  if raid.layout.cells[i].template in wanted and not raid.sections[i].spawns.is_empty():
   chosen = i
   break
 if chosen < 0:
  for i in raid.layout.cells.size():
   if not raid.sections[i].spawns.is_empty():
    chosen = i
    break
 assert(chosen >= 0)
 var cell: Dictionary = raid.layout.cells[chosen]
 var target: Vector3 = raid.sections[chosen].spawns[0]
 raid.player.global_position = target
 raid.player.reset_physics_interpolation()
 raid.get_node("PlayerRig/CameraRig")._physics_process(10.0)
 var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = source.fov
 camera.keep_aspect = source.keep_aspect
 camera.near = source.near
 camera.far = source.far
 camera.global_basis = source.global_basis
 camera.global_position = target + raid.get_node("PlayerRig/PlayerCam").follow_offset
 camera.current = true
 for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
 for label in root.find_children("*","Label3D",true,false): label.visible = false
 raid.process_mode = Node.PROCESS_MODE_DISABLED
 for frame in 8: await process_frame
 await RenderingServer.frame_post_draw
 var name := "%s-%d-%s.png" % [district,seed_value,cell.template]
 assert(root.get_texture().get_image().save_png(out.path_join(name)) == OK)
 var world: WorldEnvironment = raid.get_node("NightEnvironment/WorldEnvironment")
 var moon: DirectionalLight3D = raid.get_node("NightEnvironment/Moon")
 records.append({"district":district,"seed":seed_value,"weather":"rain" if weather.raining else "dry","template":cell.template,"cell":str(cell.pos),"player":str(target),"camera":str(camera.global_transform),"fov":camera.fov,"file":name,"fog_color":str(world.environment.fog_light_color),"fog_density":world.environment.fog_density,"ambient_color":str(world.environment.ambient_light_color),"ambient_energy":world.environment.ambient_light_energy,"moon_color":str(moon.light_color),"moon_energy":moon.light_energy,"nav_polygons":raid.region.navigation_mesh.get_polygon_count()})
 raid.queue_free()
 await process_frame
 await process_frame
func _freeze() -> void:
 if not is_instance_valid(raid) or raid.player == null: return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)
