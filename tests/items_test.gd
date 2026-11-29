extends SceneTree
## Headless checks for items and skills: names, tiers and worth; wearing and swapping gear;
## gear bonuses; filling and using the belt; the raid pack kept on a win and lost on a loss;
## selling at half and full worth; the fence's weekly piece; saving and old saves; the skill
## tree's order, points and effects; and Pell's man's stock (the quartermaster) and his screen.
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
	_crew_looks()
	await _quartermaster()
	await _stores_tabs()
	if failures.is_empty():
		print("ITEMS TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _data() -> void:
	_expect(ItemData.display_name({"id": &"sword", "tier": 2}) == "Blackened blade", "tiers name the sword")
	_expect(ItemData.display_name(ItemData.gear(&"strands_tally")) == "Strand's tally-stick", "Named pieces keep their own names")
	_expect(ItemData.tier_of(ItemData.gear(&"vargas_penny")) == ItemData.NAMED, "Named pieces are their own tier")
	_expect(ItemData.display_name({"id": &"axe", "tier": 3}) == "Headsman's axe" and CrewData.weapon_lines("brenner") == [&"sword", &"axe"],
		"Brenner fights with the sword or the axe")
	# Every crew member has a second line: a gear item, and its own chain with a heavy finish.
	for who: String in ["nell", "oddo", "ravel"]:
		var lines := CrewData.weapon_lines(who)
		var second: StringName = lines[-1] if lines.size() == 2 else &""
		var moves: Dictionary = CrewData.get_crew(who).get("lines", {}).get(second, {})
		_expect(second != &"" and ItemData.get_item(second).get("slot", "") == "weapon" and moves.has("attack_cost")
			and moves.get("combo", []).size() >= 3 and moves.combo[-1].get("heavy", false), "%s has a second weapon line (%s)" % [who, lines])
	# Tempering: a Masterwork weapon takes one, for coin and a valuable; it shows, it's saved.
	var campaign_node: Node = root.get_node("Campaign")
	var items_node: Node = root.get_node("Items")
	var worn_before: Dictionary = items_node.wearing("brenner").weapon.duplicate()
	items_node.wearing("brenner").weapon = ItemData.gear(&"sword", 3)
	var coin_before: int = campaign_node.coin
	campaign_node.coin = 200
	items_node.valuables[&"varn_silver"] = 1
	var tempered: bool = campaign_node.temper("brenner", &"keen")
	var piece: Dictionary = items_node.wearing("brenner").weapon
	_expect(tempered and piece.get("temper", &"") == &"keen" and is_equal_approx(ItemData.stats(piece).damage, 0.7)
		and ItemData.summary(piece).contains("Keen") and campaign_node.coin == 200 - campaign_node.TEMPER_COST
		and not items_node.valuables.has(&"varn_silver") and not campaign_node.temper("brenner", &"heavy"),
		"tempering a Masterwork weapon: once, for coin and a valuable, and it shows (%s)" % ItemData.summary(piece))
	_expect(items_node._entry(piece).get("temper", &"") == &"keen", "a tempered piece keeps its temper in the save")
	items_node.wearing("brenner").weapon = worn_before
	campaign_node.coin = coin_before
	# The new kit: each on its own key, and the apothecary sells kit without Wick (never fire pots).
	_expect(ItemData.get_item(&"smoke_bomb").get("key", "") == "smoke" and ItemData.get_item(&"draught").get("key", "") == "draught"
		and InputMap.has_action("smoke") and InputMap.has_action("draught"), "smoke bombs and bitter draughts have their own keys")
	for district: StringName in [&"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury"]:
		var named := ItemData.named_for(district)
		_expect(named != &"" and ItemData.get_item(named).has("trait") and ItemModel.build(named) != null, "%s's officer drops a Named piece with a trait and a model" % district)
	_expect(is_equal_approx(ItemData.stats(ItemData.gear(&"asters_gloves")).riposte_mult, 2.5) and int(ItemData.stats(ItemData.gear(&"vants_keyring")).call_ins) == 1,
		"Aster's gloves and Vant's keyring carry their traits")
	_expect(ItemData.worth({"id": &"sword", "tier": 3}) == 120 and ItemData.worth(&"commission_seal") == 45, "worth by tier and by kind")
	_expect(ItemData.summary({"id": &"sword", "tier": 2}) == "Damage +40%", "a Forged sword adds 40%% (%s)" % ItemData.summary({"id": &"sword", "tier": 2}))
	_expect(ItemData.summary({"id": &"jack", "tier": 1}) == "Health +15", "an Issue jack adds 15 health")
	_expect(ItemData.summary({"id": &"jack", "tier": 3}) == "Health +45 · heavy" and ItemData.summary({"id": &"leathers", "tier": 1}) == "Health +7 · a second roll",
		"the summary says what weighs and what rolls (%s / %s)" % [ItemData.summary({"id": &"jack", "tier": 3}), ItemData.summary({"id": &"leathers", "tier": 1})])
	_expect(ItemData.named_for(&"saltmarket") == &"ferrens_bracer", "Ferren drops her bracer")
	for id: StringName in ItemData.ITEMS:
		var path := ItemData.model_path(id if not ItemData.is_gear(id) else ItemData.gear(id))
		_expect(path.begins_with("code:") or ResourceLoader.exists(path), "%s has a model (%s)" % [id, path])
		var model := ItemModel.build(id if not ItemData.is_gear(id) else ItemData.gear(id))
		_expect(model != null and model.get_child_count() > 0, "%s builds" % id)
		model.free()



## Ravel's sword line is his bone saw in the stores: his worn piece shows the saw, everyone
## else's (and a sword no one wears) the sword, and the icons are cached apart.
func _crew_looks() -> void:
	const SAW := "res://assets/items/crew_weapons/saw_0.scn"
	var sword := ItemData.gear(&"sword", 2)
	_expect(ItemData.crew_look(sword, "ravel") == SAW and ItemData.crew_look(sword, "brenner") == ""
		and ItemData.crew_look(sword) == "" and ItemData.crew_look(ItemData.gear(&"cane"), "ravel") == ""
		and ItemData.crew_look({}, "ravel") == "", "only Ravel's sword takes his saw look")
	var meshes := func(node: Node) -> Array: return node.find_children("*", "MeshInstance3D", true, false).map(func(m: MeshInstance3D) -> Mesh: return m.mesh)
	var saw: Node = load(SAW).instantiate()
	var plain: Node = load(ItemData.model_path(sword)).instantiate()
	var his := ItemModel.build(sword, "ravel")
	var theirs := ItemModel.build(sword, "brenner")
	_expect(meshes.call(his) == meshes.call(saw) and meshes.call(theirs) == meshes.call(plain) and meshes.call(saw) != meshes.call(plain),
		"Ravel's worn sword builds as the saw, Brenner's as the sword")
	_expect(his.get_child(0).rotation == Vector3.ZERO, "the saw stands as exported")
	for node: Node in [saw, plain, his, theirs]:
		node.free()
	var view_script: Script = load("res://scripts/ui/item_view.gd")
	var plain_icon: Texture2D = view_script.icon(sword, 128)
	_expect(view_script.icon(sword, 128, "ravel") != plain_icon and view_script.icon(sword, 128, "brenner") == plain_icon
		and view_script.icon(sword, 128, "ravel") == view_script.icon(sword, 128, "ravel"),
		"the saw's icon is cached apart from the sword's, and Brenner shares the sword's")


## The stores' crew tabs (cycle 6 frame 1): none with Brenner alone; 1-4 and Tab pick whose
## side is shown, and it opens on them next time; each says how they fight and shows their own
## look; a weapon from someone else's line is covered with whose it is and can't be given.
func _stores_tabs() -> void:
	var campaign: Node = root.get_node("Campaign")
	var save_path: String = campaign.save_path
	campaign.save_path = "user://test_items_stores.json"
	campaign.new_campaign()
	items.reset()
	var script: Script = load("res://scripts/ui/stores_screen.gd")
	script.set("last_viewed", "brenner")
	var screen: CanvasLayer = script.new()
	root.add_child(screen)
	screen.open(false)
	await process_frame
	_expect(screen._tabs.get_child_count() == 0 and _label_with(screen, "next of the crew") == null, "the stores have no tabs with Brenner alone")
	_expect(_label_with(screen, "sword and shield") != null, "Brenner fights with sword and shield")
	screen.close()
	await process_frame

	for id in ["nell", "oddo", "ravel"]:
		campaign.add_crew(id)
	items.spare.clear()
	items.spare.append(ItemData.gear(&"axe", 1))
	items.spare.append(ItemData.gear(&"cane", 1))
	items.wearing("ravel").weapon = ItemData.gear(&"sword", 1)
	screen = script.new()
	root.add_child(screen)
	screen.open(false)
	await process_frame
	_expect(screen.crew_id == "brenner" and screen._tabs.get_child_count() == 4 and _label_with(screen, "next of the crew") != null,
		"with four in the crew the stores open on Brenner, with four tabs and the Tab hint")
	_expect(screen.owner_of(items.spare[0]) == "" and screen.owner_of(items.spare[1]) == "ravel" and _covers(screen) == 1,
		"Brenner can take his own axe; the cane is covered as Ravel's")
	_press(screen, KEY_4)
	await process_frame
	_expect(screen.crew_id == "ravel" and script.get("last_viewed") == "ravel", "4 shows Ravel")
	_expect(_label_with(screen, "Level 1  ·  bone saw, no shield") != null, "Ravel fights with a bone saw and no shield")
	_expect(_label_with(screen, "Damage +20%  ·  his saw") != null, "his worn sword reads as his saw")
	_expect(screen.owner_of(items.spare[0]) == "brenner" and screen.owner_of(items.spare[1]) == "" and _covers(screen) == 1,
		"the axe is covered as Brenner's for Ravel, the cane isn't")
	_expect(_label_with(screen, "Brenner's weapon: Ravel doesn't fight with it.") != null and _label_with(screen, "Give it to Ravel") == null,
		"the axe's card says whose it is instead of offering it")
	screen._wear()
	_expect(items.spare.size() == 2 and items.wearing("ravel").weapon.id == &"sword", "Ravel can't be given the axe")
	screen._select(1)
	await process_frame
	screen._wear()
	_expect(items.wearing("ravel").weapon.id == &"cane" and items.spare.any(func(p: Dictionary) -> bool: return p.id == &"sword"), "Ravel takes the cane; his sword goes back")
	_press(screen, KEY_TAB)
	await process_frame
	_expect(screen.crew_id == "brenner", "Tab goes round to Brenner after Ravel")
	_press(screen, KEY_2)
	screen.close()
	await process_frame
	screen = script.new()
	root.add_child(screen)
	screen.open(false)
	_expect(screen.crew_id == "nell", "the stores open on whoever was shown last")
	screen.close()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	campaign.save_path = save_path


func _press(screen: Node, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	screen._unhandled_input(event)


func _label_with(node: Node, text: String) -> Label:
	for label: Label in node.find_children("*", "Label", true, false):
		if text in label.text and not label.is_queued_for_deletion():
			return label
	return null


func _covers(screen: Node) -> int:
	return screen.find_children("NotTheirs", "ColorRect", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()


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
	_expect(is_equal_approx(bonus.damage, 0.4) and is_equal_approx(bonus.get("strongbox_coin", 0.0), 0.25), "gear adds its damage and its trait (%s)" % [bonus])
	_expect(items.can_reforge("brenner", "weapon") and not items.can_reforge("brenner", "trinket"), "the smith reforges plain pieces, not Named ones")
	items.reforge("brenner", "weapon")
	_expect(worn.weapon.tier == 3 and not items.can_reforge("brenner", "weapon"), "Masterwork is as far as reforging goes")

	# Nell's knives: a weapon line like the sword, and her starting gear, all Rusted.
	_expect(ItemData.display_name({"id": &"knives", "tier": 0}) == "Rusted knives" and ItemData.display_name({"id": &"knives", "tier": 3}) == "Masterwork knives", "tiers name the knives")
	_expect(ItemData.get_item(&"knives").slot == "weapon" and ItemData.summary({"id": &"knives", "tier": 2}) == "Damage +40%"
		and ItemData.worth({"id": &"knives", "tier": 1}) == 30, "the knives are a weapon line like the sword")
	_expect(ItemData.model_path(ItemData.gear(&"knives")) == "res://assets/weapons/dagger.gltf", "the knives use the dagger model")
	items.outfit("nell")
	var hers: Dictionary = items.wearing("nell")
	var names: Array = ItemData.SLOTS.map(func(slot: String) -> String: return ItemData.display_name(hers[slot]))
	_expect(names == ["Rusted knives", "Condemned's jerkin", "Tin charm"] and ItemData.SLOTS.all(func(slot: String) -> bool: return hers[slot].tier == 0),
		"Nell starts in Rusted knives, a Rusted jack and the first charm (%s)" % [names])
	_expect(is_equal_approx(items.bonus("nell").damage, 0.0) and items.can_reforge("nell", "weapon"), "her Rusted knives add nothing yet, and can be reforged")
	_expect(items.wearing("brenner").weapon.id == &"sword", "outfitting Nell leaves Brenner's sword alone")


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
	learned.append_array([&"deep_lungs", &"edge"])
	var effects := SkillData.effects("brenner", learned)
	_expect(is_equal_approx(effects.block_cost, 0.65) and is_equal_approx(effects.max_stamina, 15.0) and is_equal_approx(effects.damage, 0.15), "effects merge (%s)" % [effects])
	# The sword branch: Brenner's killing end.
	var sword: Dictionary = SkillData.branches("brenner")[2]
	_expect(sword.id == "sword" and sword.nodes.map(func(n: Dictionary) -> StringName: return n.id) == [&"edge", &"riposte", &"cleave", &"butchers_work", &"momentum", &"executioner"],
		"Brenner's third branch is the sword")
	_expect(SkillData.points(2, 0, learned) == 0 and not SkillData.can_learn("brenner", learned, &"quick_hands", 0), "no points, no learning")
	# The sixth of a branch: the five before it, level 10, and two points.
	var wall: Array = [&"braced", &"quick_hands", &"shoulder_in", &"light_fingers", &"hold_the_line"]
	_expect(not SkillData.can_learn("brenner", wall, &"iron_wall", 2, 9) and not SkillData.can_learn("brenner", wall, &"iron_wall", 1, 10)
		and not SkillData.can_learn("brenner", wall.slice(0, 4), &"iron_wall", 2, 10) and SkillData.can_learn("brenner", wall, &"iron_wall", 2, 10),
		"the sixth needs its branch, level 10 and two points")
	_expect(SkillData.points(12, 0, wall + [&"iron_wall"], 0, "brenner") == 11 - 7, "the sixth costs two points")

	# The look's stage: the best ordinary armour worn, kept under a Named piece.
	items.stage.clear()
	items.spare.append(ItemData.gear(&"jack", 2))
	items.wear("brenner", items.spare.size() - 1)
	items.spare.append(ItemData.gear(&"ferrens_bracer"))
	items.wear("brenner", items.spare.size() - 1)
	_expect(items.armour_stage("brenner") == 2, "Ferren's bracer keeps the Pitch-black mail stage (%d)" % items.armour_stage("brenner"))
	_expect(int(items.to_dict().stage.brenner) == 2, "the stage is saved")

	# Brenner's trophies hang where their entry says, and only those with a prop.
	var rig := Node3D.new()
	var chest := Node3D.new()
	chest.name = "chest"
	rig.add_child(chest)
	var prop := PackedScene.new()
	prop.pack(Node3D.new())
	var trophies: GDScript = load("res://scripts/fx/brenner_trophies.gd")
	_expect(trophies.dress(rig, [&"quays", &"saltmarket", &"nowhere"], {&"quays": prop}) == 1 and chest.get_node_or_null("Trophy_quays") != null,
		"Strand's whistle hangs at his chest; trophies with no prop yet are skipped")
	rig.free()

	# Nell's tree: three branches of five, ids shared with nobody, and her effects.
	var hers: Array = SkillData.branches("nell")
	_expect(hers.size() == 3 and hers.all(func(b: Dictionary) -> bool: return b.nodes.size() == 6), "Nell's tree has three branches of six")
	var ids := {}
	for crew_id in ["brenner", "nell"]:
		for branch: Dictionary in SkillData.branches(crew_id):
			for node: Dictionary in branch.nodes:
				ids[node.id] = ids.get(node.id, 0) + 1
	_expect(ids.size() == 36 and ids.values().all(func(n: int) -> bool: return n == 1), "no skill id is in both trees")
	_expect(SkillData.find("brenner", &"nell_keen_edge").is_empty() and SkillData.find("nell", &"braced").is_empty(), "each crew member learns only from their own tree")
	var nell_learned: Array = [&"nell_keen_edge", &"nell_nimble_fingers", &"nell_blind_side", &"nell_soft_feet", &"nell_third_roll", &"nell_fences_friend", &"nell_deep_pockets"]
	effects = SkillData.effects("nell", nell_learned)
	_expect(is_equal_approx(effects.damage, 0.1) and is_equal_approx(effects.swing_discount, 3.0) and is_equal_approx(effects.behind_mult, 1.75)
		and is_equal_approx(effects.dodge_cost, CrewData.get_crew("nell").dodge_cost - 4.0) and effects.dodge_charges == 1
		and is_equal_approx(effects.valuable_price, 0.15) and effects.belt_slots == 1, "Nell's effects merge (%s)" % [effects])
	_expect(SkillData.can_learn("nell", [], &"nell_keen_edge", 1) and not SkillData.can_learn("nell", [], &"nell_flurry", 1), "her nodes need the one before too")
	var start: int = CrewData.get_crew("nell").start_points
	_expect(SkillData.points(1, 0, [], start) == 3 and SkillData.points(1, 0, [&"nell_keen_edge", &"nell_soft_feet"], start) == 1
		and SkillData.points(1, 0, [], CrewData.get_crew("brenner").start_points) == 0, "Nell joins with three points to spend; Brenner with none")
	_expect(SkillData.find("nell", &"nell_nimble_fingers").name == "Nimble fingers" and SkillData.find("nell", &"nell_soft_feet").name == "Soft feet",
		"her second Knives and first Light feet nodes are Nimble fingers and Soft feet")


## The quartermaster (docs/mockups/cycle5.html frame 1): Pell's man's six pieces a week from the
## crew's lines, armour and charms; tiers that follow the city; buying at two and a half times
## worth; the stock and its sold marks saved; the fence's piece; and the screen opening.
func _quartermaster() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://test_items_quartermaster.json"
	campaign.new_campaign()
	campaign.add_crew("nell")
	var allowed: Array = [&"jack", &"leathers", &"charm"]
	for id: String in campaign.crew:
		allowed.append_array(CrewData.weapon_lines(id))
	var week: int = campaign.week
	var stock: Array = items.quartermaster_stock(week)
	_expect(stock.size() == 6 and stock.all(func(p: Dictionary) -> bool: return not p.is_empty() and p.id in allowed),
		"Pell's man stocks six pieces, all from the crew's lines, armour or charms (%s)" % [stock])
	_expect(items.quartermaster_stock(week) == stock and not items.stock_fence, "the stock stays the same all week; no fence's piece before Saltmarket")
	# Tiers follow the city: one piece is always the best it allows, and nothing better.
	for step: Array in [[[], 1, "before Low Town"], [[&"shambles"], 2, "once a Low Town district is free"], [[&"goldsmiths_walk"], 3, "once a Terraces district is free"]]:
		for district: StringName in step[0]:
			campaign.hold[district] = 0
		var best: int = step[1]
		var seen := {}
		var always_best := true
		for w in range(1000 * best, 1000 * best + 30):
			var top := -1
			for piece: Dictionary in items.quartermaster_stock(w):
				seen[piece.tier] = true
				top = maxi(top, piece.tier)
			always_best = always_best and top == best
		# Never Rusted; with only Issue to offer (before Low Town), all Issue.
		_expect(always_best and seen.keys().all(func(t: int) -> bool: return t <= best and t >= maxi(best - 2, 1)) and (seen.size() >= 2 or best == 1),
			"the stock's best is tier %d %s, with some variety (%s)" % [best, step[2], seen.keys()])
	campaign.hold[&"shambles"] = campaign.START_HOLD
	campaign.hold[&"goldsmiths_walk"] = campaign.START_HOLD
	# Buying: two and a half times its worth, into the stores, and the place marked sold.
	campaign.week += 1
	week = campaign.week
	stock = items.quartermaster_stock(week)
	campaign.coin = 1000
	var price := roundi(ItemData.worth(stock[0]) * 2.5)
	var spare_before: int = items.spare.size()
	_expect(items.stock_price(0) == price and roundi(ItemData.worth(ItemData.gear(&"sword", 2)) * items.STOCK_MARKUP) == 150,
		"he asks two and a half times worth (%d; a Forged sword 150)" % items.stock_price(0))
	_expect(campaign.buy_gear(0) and campaign.coin == 1000 - price and items.spare.size() == spare_before + 1 and items.spare[-1] == stock[0] and items.stock_sold[0],
		"buying spends %d, puts the piece in the stores, and marks it sold" % price)
	_expect(not campaign.buy_gear(0) and campaign.coin == 1000 - price, "a sold piece can't be bought twice")
	campaign.coin = 0
	_expect(not campaign.buy_gear(1) and not items.stock_sold[1] and campaign.coin == 0, "no coin, no sale")
	# Saved: the stock and its sold marks; a save from before the quartermaster draws a fresh one.
	var before := var_to_str([items.stock, items.stock_sold, items.stock_week])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(items.to_dict()))
	items.reset()
	items.from_dict(saved)
	_expect(var_to_str([items.stock, items.stock_sold, items.stock_week]) == before and items.quartermaster_stock(week)[0] == stock[0] and items.stock_sold[0],
		"the stock and its sold marks survive a save")
	for key in ["stock", "stock_sold", "stock_week", "stock_fence"]:
		saved.erase(key)
	items.from_dict(saved)
	_expect(items.stock.is_empty() and items.quartermaster_stock(week).size() == 6 and not items.stock_sold.has(true), "a save from before the quartermaster loads, and draws a fresh stock")
	# The fence's piece joins the stock once Saltmarket is free; bought here, it's off his hands.
	campaign.services.append(&"fence")
	campaign.week += 1
	week = campaign.week
	stock = items.quartermaster_stock(week)
	var fence_piece: Dictionary = items.fence_piece(week)
	_expect(items.stock_fence and stock.size() == 6 and not fence_piece.is_empty() and stock[5] == fence_piece, "the fence's piece joins the stock once Saltmarket is free (%s)" % [stock])
	campaign.coin = 1000
	_expect(campaign.buy_gear(5) and items.fence_piece(week).is_empty(), "buying the fence's piece here takes it off his hands")
	# The screen: six cards, and it fits the 1600 x 900 canvas, at Pell's man's and the fence's.
	campaign.services.append(&"apothecary")
	items.valuables = {&"varn_silver": 3, &"salt_permit": 1}
	for fence in [false, true]:
		var screen: CanvasLayer = load("res://scripts/ui/sell_screen.gd").new()
		root.add_child(screen)
		screen.open(fence)
		for i in 4:
			await process_frame
		var frame: Control = screen._frame
		_expect(screen._cards.size() == 6 and screen.selected >= 0 and frame.size.x <= 1460.5 and frame.size.y <= 780.5,
			"the quartermaster's screen%s shows six stock cards and fits (%s)" % [" (the fence buying)" if fence else "", frame.size])
		screen.close()
		await process_frame
	items.reset()


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)
