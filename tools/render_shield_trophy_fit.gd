extends SceneTree
## Matched earned shield trophies on the actual plank shield, then equipment switches.
const TROPHIES := preload("res://scripts/fx/brenner_trophies.gd")
const IDS := [&"tanners_row",&"candle_lane",&"lindenhall"]
var out := "C:/Users/irarm/Documents/Corvasse-review/shield-trophy-fit-2026-11-10"
var tag := "before"
var camera: Camera3D
var player: Node3D
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--tag="): tag = arg.trim_prefix("--tag=")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://shield_trophy_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	campaign.freed_week = {&"tanners_row":1,&"candle_lane":2,&"lindenhall":3}
	root.get_node("Story").tips_seen.assign(load("res://scripts/story/story_data.gd").TIPS.keys())
	root.get_node("Raid").end()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"quays"
	raid.raid_seed = 4242
	raid.show_card = false
	root.add_child(raid)
	current_scene = raid
	player = raid.player
	player.set_physics_process(false)
	player.body.rotation_degrees.y = 180
	for area in raid.find_children("*","Area3D",true,false): area.set_deferred("monitoring",false)
	while not raid.nav_ready: await process_frame
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active = false
	camera = Camera3D.new()
	raid.add_child(camera)
	camera.current = true
	camera.fov = 32
	_pose()
	for id: StringName in IDS:
		campaign.freed_week = {id:1}
		TROPHIES.dress(player.model,campaign.trophies())
		await _shot(tag+"-"+String(id)+"-close","close")
	campaign.freed_week = {&"tanners_row":1,&"candle_lane":2,&"lindenhall":3}
	TROPHIES.dress(player.model,campaign.trophies())
	for view in ["front","close","raid"]: await _shot(tag+"-all-"+view,view)
	if tag=="after":
		var items: Node = root.get_node("Items")
		for equipment in [[&"jack",1],[&"jack",3],[&"leathers",0],[&"leathers",3],[&"jack",0]]:
			items.wearing("brenner").armour = ItemData.gear(equipment[0],equipment[1])
			items.changed.emit()
			await process_frame
			await process_frame
			_pose()
			await _shot("after-switch-%s-%d" % equipment,"close")
	raid.queue_free()
	await process_frame
	await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("SHIELD TROPHY FIT RENDERED ",tag)
	quit()
func _pose() -> void:
	player.model._tree.active = false
	player.model._player.play("Blocking")
	player.model._player.seek(0.3,true)
	player.model._player.pause()
func _shot(name: String,view: String) -> void:
	var at: Vector3 = player.global_position
	var offset := Vector3(3.2,2.3,4.8)
	if view=="front": offset=Vector3(0,1.6,3.2)
	elif view=="raid": offset=Vector3(12,12,12)
	camera.global_position = at+offset
	camera.look_at(at+Vector3(0,0.85,0) if view!="raid" else at)
	for layer in root.find_children("*","CanvasLayer",true,false): layer.visible = false
	for label in root.find_children("*","Label3D",true,false): label.visible = false
	for frame in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
