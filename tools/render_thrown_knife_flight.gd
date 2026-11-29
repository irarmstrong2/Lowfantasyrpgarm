extends SceneTree
## Real raid, actual projectile script and explore camera; visuals attached manually for comparison.
const ART := preload("res://scripts/fx/thrown_knife_visual.gd")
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
 campaign.save_path = "user://knife_flight_review_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
 await _flight(false)
 await _flight(true)
 var file := FileAccess.open(out.path_join("evidence.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(records,"\t"))
 file.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("KNIFE RAID FLIGHT CAPTURE COMPLETE ",records.size()," frames")
 quit()
func _flight(use_art: bool) -> void:
 root.get_node("Raid").end()
 seed(4243)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = &"quays"
 raid.raid_seed = 4243
 raid.stage = 3
 raid.show_card = false
 raid.event = ""
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed and frame > 12: break
 assert(raid.nav_ready)
 raid.player.set_crew("nell")
 raid.player.set_physics_process(false)
 raid.player.velocity = Vector3.ZERO
 raid.get_node("PlayerRig/CameraRig")._physics_process(20.0)
 var source: Camera3D = raid.get_node("PlayerRig/Camera3D")
 var camera := Camera3D.new()
 raid.add_child(camera)
 camera.fov = source.fov
 camera.keep_aspect = source.keep_aspect
 camera.global_basis = source.global_basis
 camera.global_position = raid.player.global_position + raid.get_node("PlayerRig/PlayerCam").follow_offset
 camera.current = true
 for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
 for label in root.find_children("*","Label3D",true,false): label.visible = false
 raid.player.lock_target = null
 raid.player._swing = {"damage":12.0}
 var prior: Array = raid.get_children()
 raid.player._throw_knife()
 var knife: Area3D
 for node in raid.get_children():
  if node not in prior and node is Area3D and node.get_script() and node.get_script().resource_path == "res://scripts/items/thrown_knife.gd": knife = node
 assert(knife != null)
 if use_art:
  var placeholder: MeshInstance3D
  for child in knife.get_children():
   if child is MeshInstance3D: placeholder = child
  assert(ART.apply(knife,placeholder) != null)
 for frame in 4:
  _freeze()
  await process_frame
  await RenderingServer.frame_post_draw
  if not is_instance_valid(knife): break
  var name := ("after" if use_art else "before") + "-%02d.png" % frame
  assert(root.get_texture().get_image().save_png(out.path_join(name)) == OK)
  records.append({"image":name,"district":"quays","seed":4243,"player":str(raid.player.global_position),"camera":str(camera.global_transform),"fov":camera.fov,"projectile":str(knife.global_position),"direction":str(knife.direction),"speed":knife.speed,"remaining_life":knife.lifetime,"art":use_art})
 if is_instance_valid(knife): knife.queue_free()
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
