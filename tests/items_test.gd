extends SceneTree
## Headless checks for items and skills: names, tiers and worth; wearing and swapping gear;
## gear bonuses; filling and using the belt; the raid pack kept on a win and lost on a loss;
## selling at half and full worth; the fence's weekly piece; saving and old saves; and the
## skill tree's order, points and effects.
## Run: godot --headless --path . -s res://tests/items_test.gd

var failures: Array[String] = []
var items: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	items = root.get_node("Items")
	_data()
	_gear()
	_belt_and_pack()
	_selling()
	_saving()
	_skills()
	if failures.is_empty():
		print("ITEMS TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _data() -> void:
	_expect(ItemData.display_name({"id": &"sword", "tier": 2}) == "Forged sword", "tiers name the sword")
	_expect(ItemData.display_name(ItemData.gear(&"strands_tally")) == "Strand's tally-stick", "Named pieces keep their own names")
	_expect(ItemData.tier_of(ItemData.gear(&"vargas_penny")) == ItemData.NAMED, "Named pieces are their own tier")
	_expect(ItemData.worth({"id": &"sword", "tier": 3}) == 120 and ItemData.worth(&"commission_seal") == 45, "worth by tier and by kind")
	_expect(ItemData.summary({"id": &"sword", "tier": 2}) == "Damage +18%", "a Forged sword adds 18% (%s)" % ItemData.summary({"id": &"sword", "tier": 2}))
	_expect(ItemData.summary({"id": &"jack", "tier": 1}) == "Health +10", "an Issue jack adds 10 health")
	_expect(ItemData.named_for(&"saltmarket") == &"ferrens_bracer", "Ferren drops her bracer")
	for id: StringName in ItemData.ITEMS:
		var path := ItemData.model_path(id if not ItemData.is_gear(id) else ItemData.gear(id))
		_expect(path.begins_with("code:") or ResourceLoader.exists(path), "%s has a model (%s)" % [id, path])
		var model := ItemModel.build(id if not ItemData.is_gear(id) else ItemData.gear(id))
		_expect(model != null and model.get_child_count() > 0, "%s builds" % id)
		model.free()


func _gear() -> void:
	items.reset()
	var worn: Dictionary = items.wearing("brenner")
	_expect(worn.weapon.id == &"sword" and worn.weapon.tier == 0 and worn.trinket.is_empty(), "Brenner starts with a rusted sword and jack")
	items.spare.append(ItemData.gear(&"sword", 2))
	items.spare.append(ItemData.gear(&"strands_tally"))
	items.wear("brenner", 0)
	_expect(worn.weapon.tier == 2 and items.spare[0].tier == 0, "wearing a spare sword swaps it with the worn one")
	items.wear("brenner", 1)
	_expect(worn.trinket.id == &"strands_tally" and items.spare.size() == 1, "an empty slot just takes the piece")
	var bonus: Dictionary = items.bonus("brenner")
	_expect(is_equal_approx(bonus.damage, 0.18) and is_equal_approx(bonus.get("strongbox_coin", 0.0), 0.25), "gear adds its damage and its trait (%s)" % [bonus])
	_expect(items.can_reforge("brenner", "weapon") and not items.can_reforge("brenner", "trinket"), "the smith reforges plain pieces, not Named ones")
	items.reforge("brenner", "weapon")
	_expect(worn.weapon.tier == 3 and not items.can_reforge("brenner", "weapon"), "Masterwork is as far as reforging goes")


func _belt_and_pack() -> void:
	items.reset()
	items.fill_belt([&"fire_pot", &"fire_pot", &"flask"])
	_expect(items.belt_count(&"fire_pot") == 2 and items.kit[&"fire_pot"] == 0 and items.kit[&"flask"] == 0, "the belt takes kit from the stores")
	_expect(items.use_kit(&"fire_pot") and items.belt_count(&"fire_pot") == 1, "throwing uses one from the belt")
	items.pick_up(&"varn_silver")
	items.pick_up(&"varn_silver")
	items.pick_up(ItemData.gear(&"ferrens_bracer"))
	_expect(items.pack_valuables[&"varn_silver"] == 2 and items.pack_gear.size() == 1, "finds go into the pack")
	_expect(&"saltmarket" in items.named_dropped, "a Named piece drops once")
	var loot: Array = items.raid_finished(true)
	_expect(loot.size() == 2 and items.valuables[&"varn_silver"] == 2 and items.spare.size() == 1, "a win brings the pack home (%s)" % [loot])
	_expect(items.kit[&"fire_pot"] == 1 and items.kit[&"flask"] == 1, "unused kit goes back to the stores")
	items.fill_belt([&"fire_pot"])
	items.pick_up(&"salt_permit")
	loot = items.raid_finished(false)
	_expect(loot.is_empty() and not items.valuables.has(&"salt_permit") and items.kit[&"fire_pot"] == 1, "a loss loses the pack but not the kit left on the belt")
	items.pick_up(&"duty_roster")
	_expect(&"duty_roster" in items.keepsakes, "keepsakes are kept at once")


func _selling() -> void:
	items.reset()
	items.valuables = {&"commission_seal": 2}
	_expect(items.price(&"commission_seal", false) == 23 and items.price(&"commission_seal", true) == 45, "Pell's man pays half, the fence full worth")
	_expect(items.price(&"commission_seal", true, 0.2) == 54, "Fair price adds a fifth")
	_expect(items.sell(&"commission_seal", true) == 45 and items.valuables[&"commission_seal"] == 1, "selling one leaves the rest")
	var piece: Dictionary = items.fence_piece(5)
	_expect(not piece.is_empty() and piece.tier in [1, 2] and items.fence_piece(5) == piece, "the fence has one piece a week")
	items.buy_fence_piece()
	_expect(items.spare.size() == 1 and items.fence_piece(5).is_empty(), "buying it puts it in the stores")


func _saving() -> void:
	items.reset()
	items.spare.append(ItemData.gear(&"jack", 2))
	items.valuables[&"silver_chalice"] = 1
	items.take_keepsake(&"pens_key")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(items.to_dict()))
	var before := var_to_str(items.to_dict())
	items.reset()
	items.from_dict(saved)
	_expect(var_to_str(items.to_dict()) == before, "items round-trip through JSON")
	items.from_weapon_tier(2)
	_expect(items.wearing("brenner").weapon.tier == 2, "an old save's weapon tier becomes the matching sword")


func _skills() -> void:
	var learned: Array = []
	_expect(SkillData.points(4, 1, learned) == 4, "a point per level gained and per flashback")
	_expect(SkillData.can_learn("brenner", learned, &"braced", 1) and not SkillData.can_learn("brenner", learned, &"quick_hands", 1), "each node needs the one before it")
	learned.append(&"braced")
	_expect(SkillData.can_learn("brenner", learned, &"quick_hands", 1), "learning Braced opens Quick hands")
	learned.append_array([&"deep_lungs", &"counting_house"])
	var effects := SkillData.effects("brenner", learned)
	_expect(is_equal_approx(effects.block_cost, 0.65) and is_equal_approx(effects.max_stamina, 15.0) and is_equal_approx(effects.strongbox_coin, 0.2), "effects merge (%s)" % [effects])
	_expect(SkillData.points(2, 0, learned) == 0 and not SkillData.can_learn("brenner", learned, &"quick_hands", 0), "no points, no learning")


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)
