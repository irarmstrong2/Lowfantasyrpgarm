extends SceneTree
## Static portraits from the existing KayKit models. No source mesh or rig is written.
const MODEL := preload("res://scripts/character_model.gd")
const WARDROBE := preload("res://scripts/fx/character_wardrobe.gd")
const RUNNER := preload("res://scripts/fx/enemy_warden_tallow_art.gd")
const CAST := {
	"gaoler": ["Knight", ["Knight_Cape"], "varn"],
	"arlan": ["Knight", ["Knight_Helmet", "Knight_Cape"], ""],
	"coss": ["Mage", ["Mage_Hat", "Mage_Cape"], ""],
	"wick": ["Rogue", ["Rogue_Cape"], ""],
	"pells_man": ["Rogue_Hooded", [], ""],
	"jessen": ["Rogue", ["Rogue_Cape"], ""],
}
var out := "res://assets/ui/portraits"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	for id in CAST: await _portrait(id)
	print("SIX MISSING PORTRAITS EXPORTED ",out)
	quit()

func _portrait(id: String) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(400,400)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_4X
	root.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("171b20")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("8a94aa")
	environment.environment.ambient_light_energy = 0.16
	environment.environment.ssao_enabled = true
	environment.environment.ssao_intensity = 1.5
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	stage.add_child(environment)
	var wall: Node3D = load("res://assets/dungeon/wall.gltf.glb").instantiate()
	wall.scale = Vector3.ONE * 0.75
	wall.position = Vector3(0,0,-1.0)
	stage.add_child(wall)
	var key := DirectionalLight3D.new()
	key.light_color = Color("ffc18c") if id != "jessen" else Color("c2cfde")
	key.light_energy = 0.82
	key.rotation_degrees = Vector3(-25,-58,0)
	key.shadow_enabled = true
	stage.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("8b9dbd")
	fill.light_energy = 0.12
	fill.rotation_degrees = Vector3(-15,135,0)
	stage.add_child(fill)
	var spec: Array = CAST[id]
	var figure := MODEL.new()
	figure.model = load("res://assets/characters/%s.glb" % spec[0])
	figure.hidden_parts = PackedStringArray(spec[1])
	figure.costume = StringName(spec[2])
	figure.scale = Vector3.ONE * 0.75
	stage.add_child(figure)
	figure._tree.active = false
	figure._player.play("Idle")
	figure._player.seek(0.25,true)
	figure._player.pause()
	_palette(figure,id,spec[0])
	if id == "wick":
		# Reuse the already approved Tallow runner head and flat cap on this portrait copy.
		var art := RUNNER.new()
		art.wrapper = figure
		var skeleton: Skeleton3D = figure._instance.find_child("Skeleton3D",true,false)
		art._tallow_head(figure._instance,skeleton)
		art._flatcap(art._anchor(skeleton,"head","WickPortraitCap"))
		art.free()
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	camera.fov = 26
	var target := Vector3(0,1.29,0.02)
	camera.position = target + Vector3(0.28,0.07,2.45)
	camera.look_at(target)
	for frame in 18: await process_frame
	await RenderingServer.frame_post_draw
	assert(viewport.get_texture().get_image().save_jpg(out.path_join(id+".jpg"),0.96) == OK)
	viewport.queue_free()
	await process_frame
	await process_frame

func _palette(figure: Node3D, id: String, family: String) -> void:
	if id == "gaoler": return # The existing Varn finish, including the stock helmet.
	var colours: Array = {
		"arlan": ["555955","a99b87","b3a596","8b795e"],
		"coss": ["3b443e","c0b39a","b8a18a","58564b"],
		"wick": ["50483b","988670","b49b86","36241e"],
		"pells_man": ["4b493f","968a72","a68f78","37332c"],
		"jessen": ["272d32","afa995","b6a59c","343536"],
	}[id]
	for mesh: MeshInstance3D in figure._instance.find_children("*","MeshInstance3D",true,false):
		if String(mesh.get_parent().name).begins_with("handslot"): continue
		var material := ShaderMaterial.new()
		material.shader = WARDROBE.SHADER
		material.set_shader_parameter("family",0 if family == "Knight" else (2 if family == "Mage" else 1))
		var part := 1 if "Head" in mesh.name else (2 if "Cape" in mesh.name else (5 if "Arm" in mesh.name else (6 if "Leg" in mesh.name else 0)))
		material.set_shader_parameter("part",part)
		for pair in [["cloth",colours[0]],["linen",colours[1]],["skin",colours[2]],["hair",colours[3]],["leather",colours[0]],["steel","676b67"],["trim","857b62"]]:
			material.set_shader_parameter(pair[0],Color(pair[1]))
		mesh.material_override = material
