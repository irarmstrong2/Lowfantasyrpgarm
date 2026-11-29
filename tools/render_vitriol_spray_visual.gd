extends SceneTree
## Actual raid camera, manually invoked visual at the existing spray event position.
const SPRAY := preload("res://scripts/fx/vitriol_spray_visual.gd")
var out := ""
var raid: Node3D
func _initialize() -> void:
 RenderingServer.viewport_set_update_mode(root.get_viewport_rid(),RenderingServer.VIEWPORT_UPDATE_ALWAYS)
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
 _run.call_deferred()
func _run() -> void:
 assert(not out.is_empty() and not DirAccess.dir_exists_absolute(out))
 assert(DirAccess.make_dir_recursive_absolute(out) == OK)
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://vitriol_art_capture_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 root.get_node("Raid").end()
 seed(4243)
 raid = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = &"quays"
 raid.raid_seed = 4243
 raid.stage = 3
 raid.event = ""
 raid.show_card = false
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  _freeze()
  await process_frame
  if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and raid.get_node("RaidWorldArt").dressed and frame > 12: break
 assert(raid.nav_ready)
 raid.player.set_crew("ravel")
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
 var forward: Vector3 = raid.player._body_forward()
 var origin: Vector3 = raid.player.global_position + Vector3.UP * 1.2 + forward * .6
 var effect := SPRAY.burst(raid,origin,forward,6.5,30.0)
 assert(effect != null)
 var frames := 0
 for i in 5:
  _freeze()
  await process_frame
  await RenderingServer.frame_post_draw
  if not is_instance_valid(effect): break
  assert(root.get_texture().get_image().save_png(out.path_join("spray-%02d.png" % i)) == OK)
  frames += 1
 var f := FileAccess.open(out.path_join("evidence.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"district":"quays","seed":4243,"fov":camera.fov,"camera":str(camera.global_transform),"origin":str(origin),"forward":str(forward),"reach":6.5,"half_angle":30,"frames":frames},"\t"))
 f.close()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 print("VITRIOL CAPTURE COMPLETE ",frames," frames")
 raid.queue_free()
 await process_frame
 await process_frame
 quit()
func _freeze() -> void:
 if not is_instance_valid(raid) or raid.player == null: return
 raid.player.set_physics_process(false)
 for enemy in raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
