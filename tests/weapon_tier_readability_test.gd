extends SceneTree
## Verify real equipment refresh, increasing silhouettes, grip alignment, and safe pose restoration.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var items: Node = root.get_node("Items")
	items.reset()
	var player: CharacterBody3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	for spec in [["brenner",&"axe",&"sword","1H_Sword"],["nell",&"hooks",&"knives","Knife"],["oddo",&"maul",&"polearm","2H_Axe"],["ravel",&"cane",&"sword","1H_Wand"]]:
		var id: String = spec[0]
		items.outfit(id)
		player.set_crew(id)
		await process_frame
		await process_frame
		var wrapper: Node3D = player.model
		var rig: Node3D = wrapper._instance
		var source: MeshInstance3D = rig.find_child(spec[3],true,false)
		var hitbox: Shape3D = player.get_node("Body/Hitbox/Shape").shape
		var hit_size: Vector3 = hitbox.size
		var last_width := 0.0
		var last_volume := 0.0
		var last_luminance := 1.0
		for tier in 4:
			items.wearing(id).weapon = ItemData.gear(spec[1],tier)
			items.changed.emit()
			await process_frame
			var weapon: Node3D = source.get_parent().get_node("CrewWeaponArt")
			var measures := _measure(weapon)
			_expect(measures.bounds.size.x > last_width,"%s tier %d has a wider silhouette" % [id,tier])
			_expect(measures.bounds.get_volume() > last_volume*1.1,"%s tier %d gains visible volume" % [id,tier])
			_expect(measures.luminance < last_luminance,"%s tier %d is darker" % [id,tier])
			last_width = measures.bounds.size.x
			last_volume = measures.bounds.get_volume()
			last_luminance = measures.luminance
			_expect(weapon.transform.origin.is_equal_approx(source.transform.origin),"Grip remains at original hand slot")
			_expect(wrapper._instance == rig and hitbox == player.get_node("Body/Hitbox/Shape").shape and hitbox.size == hit_size,"Weapon art leaves rig and reach unchanged")
			if id == "oddo":
				var idle: AnimationNodeAnimation = wrapper._tree.tree_root.get_node("loco").get_blend_point_node(0)
				_expect(idle.animation == "2H_Melee_Idle","Maul uses two-handed carry after live equip")
				wrapper._tree.advance(0.25)
				await process_frame
				_expect(weapon.to_global(Vector3(0,1.14,0)).y > weapon.global_position.y+0.25,"Maul head is above the grip")
			var clip: String = CrewData.get_crew(id).lines[spec[1]].combo[0].animation
			var duration: float = wrapper._player.get_animation(clip).length
			wrapper.play_action(clip,1.0)
			wrapper._tree.advance(0.28)
			await process_frame
			_expect(source.get_parent() == weapon.get_parent() and weapon.transform.origin.is_equal_approx(source.transform.origin),"Grip stays attached through the attack")
			_expect(wrapper._player.get_animation(clip).length == duration,"Combat clip timing is unchanged")
			wrapper.stop_action()
			wrapper.play_action("Dodge_Forward",1.0)
			wrapper._tree.advance(0.24)
			await process_frame
			_expect(weapon.transform.origin.is_equal_approx(source.transform.origin),"Grip stays attached through the roll")
			wrapper.stop_action()
		items.wearing(id).weapon = ItemData.gear(spec[2],0)
		items.changed.emit()
		await process_frame
		_expect(source.visible and source.get_parent().get_node_or_null("CrewWeaponArt") == null,"Original weapon restores")
		if id == "oddo":
			_expect(wrapper._tree.tree_root.get_node("loco").get_blend_point_node(0).animation == wrapper.idle_animation,"Bill restores its original idle")
	player.queue_free()
	await process_frame
	items.reset()
	for failure in failures: printerr("FAIL: "+failure)
	if failures.is_empty(): print("WEAPON TIER READABILITY TEST PASSED")
	quit(0 if failures.is_empty() else 1)

func _measure(weapon: Node3D) -> Dictionary:
	var box := AABB()
	var first := true
	var luminance := 0.0
	var volume := 0.0
	for part: MeshInstance3D in weapon.find_children("*","MeshInstance3D",true,false):
		var bounds: AABB = part.transform*part.mesh.get_aabb()
		box = bounds if first else box.merge(bounds)
		first = false
		var colour: Color = part.material_override.albedo_color
		var weight := bounds.get_volume()
		luminance += colour.get_luminance()*weight
		volume += weight
	return {"bounds":box,"luminance":luminance/maxf(volume,0.00001)}

func _expect(ok: bool, message: String) -> void:
	if not ok and message not in failures: failures.append(message)
