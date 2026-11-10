extends SceneTree
## The live equipment-to-appearance link, faction separation, and flashback clothing.
## Run: godot --headless --path . -s res://tests/wardrobe_test.gd

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var items: Node = root.get_node("Items")
	items.reset()
	var player: CharacterBody3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	await process_frame
	var model: Node3D = player.model
	var body := model.find_child("Knight_Body", true, false) as MeshInstance3D
	var sword := model.find_child("1H_Sword", true, false) as MeshInstance3D
	var cape := model.find_child("Knight_Cape", true, false) as MeshInstance3D
	var shoulder := model.find_child("Knight_ArmLeft", true, false) as MeshInstance3D
	var round := model.find_child("Round_Shield", true, false) as MeshInstance3D
	var badge := model.find_child("Badge_Shield", true, false) as MeshInstance3D
	var rig: Node = model._instance
	_expect(model._wardrobe_look == &"brenner" and model._wardrobe_tiers == Vector2i.ZERO,
		"Brenner starts in the prisoner look")
	var colours: Array[Color] = [body.get_active_material(0).get_shader_parameter("cloth")]
	var shoulder_heights: Array[float] = [shoulder.mesh.get_aabb().size.y]
	var shield_heights: Array[float] = [round.mesh.get_aabb().size.y * round.scale.y]
	var previous_mantle_length := 0.0
	_expect(round.visible and not badge.visible and not cape.visible, "Brenner starts with the round shield and no mantle")
	for tier in range(1, 4):
		items.reforge("brenner", "armour")
		var material := body.get_active_material(0) as ShaderMaterial
		colours.append(material.get_shader_parameter("cloth"))
		shoulder_heights.append(shoulder.mesh.get_aabb().size.y)
		var shield := badge if tier >= 2 else round
		shield_heights.append(shield.mesh.get_aabb().size.y * shield.scale.y)
		_expect(model._wardrobe_tiers == Vector2i(tier, 0), "armour upgrade %d appears immediately" % tier)
		_expect(round.visible == (tier < 2) and badge.visible == (tier >= 2), "the shield appearance follows armour tier %d" % tier)
		_expect(cape.visible, "the recovered mantle appears with armour tier %d" % tier)
		if tier > 1:
			_expect(cape.scale.y > previous_mantle_length, "armour tier %d has a longer mantle" % tier)
		previous_mantle_length = cape.scale.y
		_expect(material.get_shader_parameter("sash_enabled") == (tier >= 2), "the rebel strip follows armour tier %d" % tier)
		_expect(model._instance == rig, "upgrading equipment keeps the animated rig")
	for i in range(1, colours.size()):
		_expect(not colours[i].is_equal_approx(colours[i - 1]), "armour tiers %d and %d have distinct colours" % [i - 1, i])
		_expect(shoulder_heights[i] > shoulder_heights[i - 1], "armour tier %d has a heavier shoulder silhouette" % i)
		_expect(shield_heights[i] > shield_heights[i - 1], "armour tier %d has a larger shield silhouette" % i)

	var armour_colour: Color = body.get_active_material(0).get_shader_parameter("cloth")
	var armour_mesh := shoulder.mesh
	var sword_colour: Color = sword.get_active_material(0).get_shader_parameter("steel")
	var blade_scale := sword.scale.y
	for tier in range(1, 4):
		items.reforge("brenner", "weapon")
		_expect(sword.scale.y > blade_scale, "sword tier %d has a heavier blade silhouette" % tier)
		blade_scale = sword.scale.y
	_expect(not sword.get_active_material(0).get_shader_parameter("steel").is_equal_approx(sword_colour), "a sword upgrade changes the sword")
	_expect(body.get_active_material(0).get_shader_parameter("cloth").is_equal_approx(armour_colour) and cape.visible and shoulder.mesh == armour_mesh,
		"a sword upgrade leaves the armour appearance alone")
	var upgraded_sword: Color = sword.get_active_material(0).get_shader_parameter("steel")
	var upgraded_blade_scale := sword.scale
	items.spare.append(ItemData.gear(&"ferrens_bracer"))
	items.wear("brenner", 0)
	# A Named piece keeps the stage he's earned (Items.armour_stage): no fifth tier, no step back.
	_expect(model._wardrobe_tiers == Vector2i(3, 3) and cape.visible and badge.visible and not round.visible,
		"a Named armour sidegrade keeps the Masterwork stage he's earned")
	_expect(is_equal_approx(shoulder.mesh.get_aabb().size.y, shoulder_heights[3]),
		"the swap keeps the earned silhouette without compounding")
	_expect(sword.get_active_material(0).get_shader_parameter("steel").is_equal_approx(upgraded_sword) and sword.scale == upgraded_blade_scale,
		"swapping armour leaves the sword appearance alone")

	player.set_crew("nell")
	_expect(model._wardrobe_look == &"", "Nell keeps her own existing appearance")
	player.set_crew("brenner")
	_expect(model._wardrobe_look == &"brenner" and model._wardrobe_tiers == Vector2i(3, 3),
		"switching back restores Brenner's equipped look")
	player.queue_free()
	await process_frame

	for name: String in ["footman", "crossbowman", "officer", "shock_trooper", "grenadier", "shieldman", "skirmisher", "clerk"]:
		var enemy: CharacterBody3D = load("res://scenes/enemies/%s.tscn" % name).instantiate()
		root.add_child(enemy)
		_expect(enemy.model._wardrobe_look == &"varn", "%s shares the Varn uniform" % name)
		enemy.queue_free()
		await process_frame
	for name: String in ["gang_tough", "butcher"]:
		var enemy: CharacterBody3D = load("res://scenes/enemies/%s.tscn" % name).instantiate()
		root.add_child(enemy)
		_expect(enemy.model._wardrobe_look == &"", "%s keeps its non-Varn appearance" % name)
		enemy.queue_free()
		await process_frame

	var memory: Node3D = load("res://scenes/flashback/keep_stair.tscn").instantiate()
	root.add_child(memory)
	await process_frame
	_expect(memory.player.model._wardrobe_look == &"", "the keep-stair flashback retains Brenner's old guard look")
	memory.queue_free()
	await process_frame
	items.reset()
	if failures.is_empty():
		print("WARDROBE TEST PASSED")
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
	quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
