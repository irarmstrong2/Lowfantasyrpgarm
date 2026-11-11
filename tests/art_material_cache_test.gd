extends SceneTree
## Shared finishes must not spread per-part emission, textures, metal or hit flashes.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://art_material_cache_test_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	_basics()
	_environment_variants()
	await _character_variants()
	if FileAccess.file_exists(campaign.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures: printerr("FAIL: " + failure)
	print("ART MATERIAL CACHE TEST ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, " checks)")
	quit(0 if failures.is_empty() else 1)

func _basics() -> void:
	var parent := Node3D.new()
	root.add_child(parent)
	var colour := Color(0.2134, 0.3746, 0.5278, 0.81)
	var regular := P.material(colour)
	var two_sided := P.material(colour, true)
	_expect(regular == P.material(colour) and two_sided == P.material(colour, true), "Equal exact colours reuse each finish")
	_expect(regular != two_sided, "One-sided and two-sided finishes are distinct")
	var nearby := colour
	nearby.r += 0.000001
	var alpha := colour
	alpha.a += 0.000001
	_expect(P.material(nearby) != regular and P.material(alpha) != regular, "Near-identical colours and alpha are not rounded together")
	_expect(P.material(Color(1.1,0.3,0.2)) != P.material(Color(1.2,0.3,0.2)), "HDR colours are not clamped into one key")
	var box := P.box(parent, Vector3.ONE, Vector3.ZERO, colour)
	var cylinder := P.cylinder(parent, 0.2, 1.0, Vector3.ZERO, colour)
	var ring := P.ring(parent, 0.2, Vector3.ZERO, colour)
	var panel := P.panel(parent, PackedVector3Array([Vector3.ZERO,Vector3.UP,Vector3.RIGHT]), colour)
	_expect(box.material_override == regular and cylinder.material_override == regular and ring.material_override == regular, "Primitive helpers share the same regular finish")
	_expect(panel.material_override == two_sided and regular.cull_mode == BaseMaterial3D.CULL_BACK, "Panel culling does not mutate solid parts")
	_expect(two_sided.cull_mode == BaseMaterial3D.CULL_DISABLED, "Panel stays two-sided")
	_expect(regular.albedo_color == colour and is_equal_approx(regular.roughness,0.95), "Exact colour and matte finish are preserved")
	_expect(not regular.emission_enabled and regular.albedo_texture == null and regular.metallic == 0.0, "Shared base stays plain")
	var overlay_a := StandardMaterial3D.new()
	var overlay_b := StandardMaterial3D.new()
	box.material_overlay = overlay_a
	cylinder.material_overlay = overlay_b
	overlay_a.albedo_color = Color(1.0,0.12,0.05,0.3)
	_expect(box.material_overlay != cylinder.material_overlay and overlay_b.albedo_color == Color.WHITE and regular.albedo_color == colour, "Hit-flash overlays remain private to their owner")
	parent.free()

func _environment_variants() -> void:
	var parent := Node3D.new()
	root.add_child(parent)
	A.ember(parent, Vector3.ZERO, Vector3.ONE)
	A.ember(parent, Vector3.ONE, Vector3.ONE)
	var coals := parent.find_children("*", "MeshInstance3D", true, false)
	_expect(coals.size() == 2 and coals[0].material_override != coals[1].material_override, "Each ember keeps its private specialization")
	for coal in coals:
		var finish: StandardMaterial3D = coal.material_override
		_expect(finish.emission_enabled and finish.emission == Color("c65d27") and is_equal_approx(finish.emission_energy_multiplier,1.4), "Ember keeps its exact glow")
	_expect(not P.material(Color("9b4324")).emission_enabled, "Ember glow cannot leak into equal-colour solids")
	var bell := Node3D.new()
	parent.add_child(bell)
	var builder: Node3D = load("res://scripts/fx/raid_world_art.gd").new()
	builder._bell_shell(bell)
	var colour: Color = builder.IRON.darkened(0.12)
	_expect(bell.get_child(0).material_override == P.material(colour,true), "Bell uses the cached two-sided finish")
	_expect(P.material(colour).cull_mode == BaseMaterial3D.CULL_BACK, "Bell culling cannot change iron solids")
	builder.free()
	parent.free()

func _character_variants() -> void:
	root.get_node("Items").wearing("brenner").armour = ItemData.gear(&"leathers",2)
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	await process_frame
	var hood: MeshInstance3D = player.find_child("BrennerLeatherHood",true,false)
	_expect(hood != null, "Actual player receives the leather hood")
	if hood:
		_expect(hood.material_override == P.material(Color("383b34"),true), "Hood uses the shared two-sided finish")
		_expect(P.material(Color("383b34")).cull_mode == BaseMaterial3D.CULL_BACK, "Hood cannot change same-colour solid culling")
		_expect(hood.material_overlay == player.model._overlay, "Hood retains the character's hit overlay")
	player.queue_free()
	await process_frame
	var lanterns: Array[Node3D] = []
	for district in [&"candle_lane",&"treasury",&"goldsmiths_walk"]:
		var officer: Node3D = load("res://scenes/enemies/officer.tscn").instantiate()
		officer.signature = DistrictData.DISTRICTS[district].officer_signature.duplicate(true).merged({"district":district})
		root.add_child(officer)
		officer.set_physics_process(false)
		officer.bt_player.active = false
		await process_frame
		if district != &"goldsmiths_walk":
			lanterns.append(officer)
			var lamp: Node = officer.find_child("OfficerLantern",true,false)
			_expect(lamp != null, str(district) + " has its actual lantern")
			if lamp:
				var glass: MeshInstance3D = lamp.get_child(0)
				var finish: StandardMaterial3D = glass.material_override
				_expect(finish != P.material(Color("d6a956")) and finish.emission_enabled and finish.emission == Color("b87c31") and is_equal_approx(finish.emission_energy_multiplier,0.45), str(district) + " lantern glow stays private and exact")
				_expect(glass.material_overlay == officer.model._overlay, str(district) + " lantern keeps its owner's overlay")
		else:
			var ring_materials := {}
			for mesh in officer.find_children("*","MeshInstance3D",true,false):
				if not (String(mesh.name).begins_with("HalmRingBand") or String(mesh.name).begins_with("HalmSignet") or String(mesh.name).begins_with("HalmThumbSignet")): continue
				var finish: StandardMaterial3D = mesh.material_override
				ring_materials[finish] = true
				_expect(is_equal_approx(finish.metallic,0.25) and is_equal_approx(finish.roughness,0.45) and finish != P.material(finish.albedo_color), "Halm's metallic rings retain private finishes")
			_expect(ring_materials.size() == 14, "Both hands retain all fourteen independent band and seal finishes")
			_expect(P.material(Color("d2b67b")).metallic == 0.0 and is_equal_approx(P.material(Color("d2b67b")).roughness,0.95), "Ring metal cannot affect equal-colour cloth or wood")
			officer.queue_free()
			await process_frame
	_expect(not P.material(Color("d6a956")).emission_enabled, "Neither officer lantern changes the shared base")
	lanterns[0].model._overlay.albedo_color = Color(1.0,0.12,0.05,0.3)
	_expect(lanterns[1].model._overlay.albedo_color.a == 0.0, "Actual officers' hit flashes remain independent")
	for officer in lanterns: officer.queue_free()
	await process_frame
	var runner: Node3D = load("res://scenes/enemies/tallow_lad.tscn").instantiate()
	root.add_child(runner)
	runner.set_physics_process(false)
	runner.bt_player.active = false
	await process_frame
	var apron_materials := {}
	for mesh in runner.find_children("*","MeshInstance3D",true,false):
		var finish := mesh.material_override as StandardMaterial3D
		if finish and finish.albedo_color == Color("655c49") and finish.albedo_texture:
			apron_materials[finish] = true
			_expect(finish.cull_mode == BaseMaterial3D.CULL_DISABLED and finish != P.material(Color("655c49")), "Textured apron remains a private two-sided variant")
	_expect(apron_materials.size() == 2, "Both actual apron panels retain their textured finishes")
	_expect(P.material(Color("655c49")).albedo_texture == null and P.material(Color("655c49")).cull_mode == BaseMaterial3D.CULL_BACK, "Grease texture and culling cannot leak into plain cloth")
	runner.queue_free()
	await process_frame

func _expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)
