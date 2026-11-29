extends "res://tests/items_test.gd"
## Trade-scene checks, followed by the existing items suite exactly once. Its first
## temper check saves before the suite sets a test path, so isolate it up front.
const ORIGINAL_GAMEPLAY := {
	&"strands_tally": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Strand's tally-stick", "officer": &"quays",
		"text": "Captain Strand notched a stick for every crate he counted, and every man he hanged.",
		"trait": "Strongboxes give a quarter more coin", "strongbox_coin": 0.25, "worth": 80},
	&"dressing": {"kind": "kit", "name": "Field dressings", "key": "bind", "text": "given every raid", "worth": 0},
	&"commission_seal": {"kind": "valuable", "name": "Commission seals",
		"text": "Wax seals of the Commission of Inquiry. Forgers pay well for them.", "worth": 45},
	&"sorns_apron": {"kind": "gear", "slot": "armour", "named": true,
		"name": "Sorn's apron", "officer": &"shambles",
		"text": "A slaughterman's leather apron, worn over mail. Captain Sorn never once had to wash his coat.",
		"trait": "Burning ground hurts half as much", "burn_resist": 0.5, "health": 30, "worth": 90},
	&"vanes_thimble": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Vane's thimble", "officer": &"weavers_steps",
		"text": "Silver, dented, worn smooth by thirty years of counting. Major Vane kept it on a chain and tapped the table with it when the numbers were wrong.",
		"trait": "One more slot on the belt", "belt_slots": 1, "worth": 70},
}

func _run() -> void:
	root.get_node("Campaign").save_path = "user://test_trade_items_art.json"
	for id: StringName in ORIGINAL_GAMEPLAY:
		var data: Dictionary = ItemData.get_item(id).duplicate(true)
		_expect(data.get("tint") == Color.WHITE, "%s keeps its authored finish" % id)
		var path := "res://assets/items/trade/%s.scn" % id
		_expect(ItemData.model_path(id) == path, "%s uses its standalone scene" % id)
		data.erase("model")
		data.erase("model_rot")
		data.erase("tint")
		_expect(data == ORIGINAL_GAMEPLAY[id], "%s retains every original gameplay field" % id)
		_expect(ResourceLoader.exists(path), "%s exists" % path)
		if not ResourceLoader.exists(path): continue
		_expect(ResourceLoader.get_dependencies(path).is_empty(), "%s embeds its geometry and materials" % id)
		var raw: Node3D = load(path).instantiate()
		var meshes := ItemModel._meshes(raw)
		_expect(not meshes.is_empty(), "%s contains geometry" % id)
		for node: Node in [raw] + raw.find_children("*", "Node", true, false):
			_expect(node.get_script() == null, "%s has no runtime scripts" % id)
			_expect(node is Node3D and not node is CollisionObject3D and not node is Skeleton3D,
				"%s is a static visual without collision or a rig" % id)
		for mesh: MeshInstance3D in meshes:
			_expect(mesh.mesh != null and mesh.get_aabb().size.is_finite() and mesh.get_aabb().get_longest_axis_size() > 0,
				"%s has finite nonempty parts" % id)
			_expect(mesh.skin == null and mesh.material_overlay == null, "%s has no skin or combat overlay" % id)
			for surface in mesh.mesh.get_surface_count():
				_expect(mesh.get_active_material(surface) is BaseMaterial3D, "%s retains its authored materials" % id)
		var built := ItemModel.build(id)
		var fitted := ItemModel._meshes(built)
		_expect(fitted.size() == meshes.size(), "%s builds the scene instead of a fallback" % id)
		var bounds := AABB()
		for i in fitted.size():
			var part := ItemModel._relative(fitted[i], built) * fitted[i].get_aabb()
			bounds = part if i == 0 else bounds.merge(part)
			if i < meshes.size():
				_expect(fitted[i].mesh == meshes[i].mesh and fitted[i].material_override == meshes[i].material_override,
					"%s preserves its geometry and untinted material" % id)
		_expect(absf(bounds.get_longest_axis_size() - 1.0) < 0.001 and bounds.get_center().length() < 0.001,
			"%s fits the centred unit box for ItemView" % id)
		raw.free()
		built.free()
	if failures.is_empty(): print("TRADE ITEM ART CHECKS PASSED: five standalone scenes, fit, materials and original metadata")
	if "--assets-only" in OS.get_cmdline_user_args():
		for failure in failures: printerr(failure)
		quit(0 if failures.is_empty() else 1)
		return
	await super._run()
