extends SceneTree
## Actual reinforcement entrances, officer slot and enemies; saves matched art evidence.
const DOORS := preload("res://scripts/fx/quays_doors_art.gd")
const UNIFORMS := preload("res://scripts/fx/quays_enemy_art.gd")
const OUT := "C:/Users/irarm/Documents/Corvasse-review/quays-completion"
var raid: Node3D
var camera: Camera3D

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.get_node("Campaign").save_path = "user://quays_completion_review.json"
	root.get_node("Campaign").new_campaign()
	root.get_node("Raid").end()
	DOORS.enabled = false
	UNIFORMS.enabled = false
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"quays"
	raid.stage = 3
	raid.raid_seed = 4242
	raid.show_card = false
	raid.event = ""
	root.add_child(raid)
	current_scene = raid
	for frame in 900:
		_freeze()
		await process_frame
		if raid.nav_ready and raid.get_node("RaidWorldArt").dressed and raid.has_node("QuaysCellsArt"): break
	assert(raid.nav_ready and raid.has_node("QuaysCellsArt"))
	for layer in raid.find_children("*", "CanvasLayer", true, false): layer.visible = false
	for label in raid.find_children("*", "Label3D", true, false): label.visible = false
	camera = Camera3D.new()
	raid.add_child(camera)
	camera.fov = 32
	camera.current = true
	var shapes := raid.find_children("*","CollisionShape3D",true,false)
	var nav: NavigationMesh = raid.region.navigation_mesh
	DOORS.enabled = true
	var doors: Node3D = DOORS.dress(raid)
	assert(doors.doors.size() > 0)
	assert(doors.find_children("*","CollisionObject3D",true,false).is_empty())
	assert(shapes == raid.find_children("*","CollisionShape3D",true,false) and nav == raid.region.navigation_mesh)
	var hinge: Node3D = doors.doors[0].hinge
	var door_at := hinge.global_position + Vector3(0,1,0)
	var normal: Vector3 = hinge.get_parent().global_basis.z
	camera.global_position = door_at + normal*9 + Vector3(4,7,0)
	camera.look_at(door_at)
	doors.visible = false
	await _shot("doors-before")
	doors.visible = true
	await _shot("doors-after")
	doors.set_process(false)
	hinge.rotation.y = -1.25
	await _shot("doors-open")
	var officer: Node3D
	for enemy in raid.get_node("Enemies").get_children():
		if enemy.get("signature") != null: officer = enemy
	assert(officer != null)
	var wrapper: Node3D = officer.get_node("Body/Model")
	var sword: MeshInstance3D = wrapper._instance.find_child("1H_Sword",true,false)
	assert(sword.visible and sword.has_meta("sabre_source"))
	assert(not wrapper._instance.find_child("2H_Sword",true,false).visible)
	var sabre: Mesh = sword.mesh
	var finish: Material = sword.material_override
	var guard: Node3D = sword.get_node("StrandSabreGuard")
	var target := officer.global_position + Vector3(0,0.75,0)
	camera.global_position = target + wrapper.global_basis.z*5 + Vector3(3,2,0)
	camera.look_at(target)
	sword.mesh = sword.get_meta("sabre_source")
	sword.material_override = null
	guard.visible = false
	await _shot("strand-before")
	sword.mesh = sabre
	sword.material_override = finish
	guard.visible = true
	await _shot("strand-after")
	# The original animation tree still drives the same hand slot and blade.
	wrapper.play_action("1H_Melee_Attack_Chop",1.0)
	for frame in 20:
		_freeze()
		await physics_frame
		await process_frame
	await _shot("strand-cut")
	for enemy in raid.get_node("Enemies").get_children(): enemy.visible = false
	raid.player.visible = false
	var actors: Array[Node3D] = []
	var middle := RaidGenerator.cell_center(raid.layout.cells[0].pos)
	var i := 0
	for kind in [&"footman",&"crossbowman",&"gang_tough",&"clerk",&"warden"]:
		var actor: Node3D = load("res://scenes/enemies/%s.tscn" % kind).instantiate()
		actor.position = middle + Vector3((i-2)*2.3,0,0)
		raid.get_node("Enemies").add_child(actor)
		actor.set_physics_process(false)
		actor.bt_player.active = false
		actor.rotation.y = PI
		actors.append(actor)
		i += 1
	camera.global_position = middle + Vector3(12,12,12)
	camera.look_at(middle+Vector3(0,0.5,0))
	await _shot("five-before")
	UNIFORMS.enabled = true
	for actor in actors:
		var model: Node3D = actor.get_node("Body/Model")
		UNIFORMS.apply(model,actor,actor.get_script().resource_path.get_file().trim_suffix(".gd"))
		assert(model._instance.has_node("QuaysUniform"))
	await _shot("five-after")
	camera.global_position = middle + Vector3(1,5,12)
	camera.look_at(middle+Vector3(0,0.8,0))
	await _shot("five-close")
	for actor in actors: actor.visible = false
	for actor in actors:
		actor.visible = true
		actor.global_position = middle
		camera.global_position = middle + Vector3(4,4,6)
		camera.look_at(middle+Vector3(0,0.7,0))
		await _shot(actor.get_script().resource_path.get_file().trim_suffix(".gd")+"-after")
		actor.visible = false
	raid.queue_free()
	await process_frame
	await process_frame
	print("QUAYS COMPLETION REVIEW PASSED: visual-only doors, original nav/collision, sabre in animated one-hand slot, five uniforms")
	quit()

func _shot(file: String) -> void:
	for frame in 5:
		_freeze()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join(file+".png"))

func _freeze() -> void:
	raid.player.set_physics_process(false)
	for enemy in raid.get_node("Enemies").get_children():
		enemy.set_physics_process(false)
		enemy.bt_player.active = false
