extends SceneTree
## Matching views of the real enemy scenes, with their original rigs and action clips.
const ART := preload("res://scripts/fx/enemy_warden_tallow_art.gd")
var out := "C:/Users/irarm/Documents/Corvasse-review/warden-tallow-2026-11-10"
var pass_name := "after"
var only := ""
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out=arg.trim_prefix("--out=")
		if arg.begins_with("--pass="): pass_name=arg.trim_prefix("--pass=")
		if arg.begins_with("--only="): only=arg.trim_prefix("--only=")
	_run.call_deferred()
func _run() -> void:
	ART.enabled=pass_name=="after"
	DirAccess.make_dir_recursive_absolute(out)
	var campaign: Node=root.get_node("Campaign")
	campaign.save_path="user://warden_tallow_review_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	var stage:=Node3D.new()
	root.add_child(stage)
	current_scene=stage
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("232824")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("aab5ae")
	env.environment.ambient_light_sky_contribution=0.0
	env.environment.ambient_light_energy=0.4
	stage.add_child(env)
	var light:=DirectionalLight3D.new()
	light.light_energy=1.35
	light.rotation_degrees=Vector3(-40,-25,0)
	stage.add_child(light)
	var floor:=MeshInstance3D.new()
	floor.mesh=PlaneMesh.new()
	floor.mesh.size=Vector2(70,70)
	floor.material_override=StandardMaterial3D.new()
	floor.material_override.albedo_color=Color("373d36")
	floor.material_override.roughness=1.0
	stage.add_child(floor)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.current=true
	camera.fov=32
	for id in ["warden","tallow_lad"]:
		if only!="" and id!=only:continue
		var actor: Node3D=load("res://scenes/enemies/%s.tscn"%id).instantiate()
		stage.add_child(actor)
		actor.set_physics_process(false)
		actor.bt_player.active=false
		actor.get_node("Body").rotation_degrees.y=180
		for label in actor.find_children("*","Label3D",true,false):label.visible=false
		if pass_name=="after": ART.apply(actor.model,actor,StringName(id))
		actor.model._tree.active=false
		actor.model._player.play(actor.model.idle_animation)
		actor.model._player.seek(0.25,true)
		actor.model._player.pause()
		camera.position=Vector3(2.4,2.7,5.5)
		camera.look_at(Vector3(0,0.95,0))
		await _shot(id+"-close")
		camera.position=Vector3(12,12,12)
		camera.look_at(Vector3(0,0.75,0))
		await _shot(id+"-raid")
		camera.position=Vector3(2.4,2.7,-5.5)
		camera.look_at(Vector3(0,0.95,0))
		await _shot(id+"-back")
		if pass_name=="after":
			camera.position=Vector3(2.4,2.7,5.5)
			camera.look_at(Vector3(0,0.95,0))
			actor.model._tree.active=false
			for clip in (["2H_Melee_Attack_Stab","Running_A","Hit_A","Death_A"] if id=="warden" else ["Throw","Running_A","Hit_A","Death_A"]):
				actor.state=actor.State.ACTION if "Attack" in clip or clip=="Throw" else actor.State.ACTIVE
				actor.model._instance.get_node("WardenTallowArt")._process(0.0)
				var player:AnimationPlayer=actor.model._player
				if not player.has_animation(clip): continue
				for pose in 3:
					player.play(clip)
					player.seek(player.get_animation(clip).length*[0.18,0.46,0.75][pose],true)
					player.pause()
					await _shot(id+"-"+clip+"-%d"%pose)
			if id=="tallow_lad":
				var target:=Node3D.new()
				stage.add_child(target)
				target.position=Vector3(0,0,-4)
				actor.state=actor.State.ACTIVE
				actor.start_action(&"throw",target)
				actor.model._player.play("Throw")
				actor.model._player.seek(0.55,true)
				actor.model._player.pause()
				actor._release()
				camera.position=Vector3(3.6,4.0,8.0)
				camera.look_at(Vector3(0,0.9,0))
				await _shot(id+"-actual-release")
				actor._end_action()
				target.queue_free()
		actor.queue_free()
		await process_frame
	stage.queue_free()
	await process_frame
	for sound:AudioStreamPlayer3D in root.get_node("Sfx").get_children():sound.stop()
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("WARDEN TALLOW REVIEW RENDERED "+pass_name)
	quit()
func _shot(name:String)->void:
	for label:Label3D in root.find_children("*","Label3D",true,false):label.visible=false
	for frame in 10:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(pass_name+"-"+name+".png"))
