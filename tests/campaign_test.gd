extends SceneTree
## Headless checks for the campaign layer: Hold and flips, services, experience, wounds,
## the smith, reports and the Gazette, saving (and old saves), the hub's map, briefing and
## smith, Pell's dialogue, the district card, raid loadout/Advantages, difficulty, Nell joining
## the crew (her loadout, a raid sending her, the smith's reforge, drops and saves), and Low
## Town (its services and Named pieces).
## Run: godot --headless --path . -s res://tests/campaign_test.gd

var failures: Array[String] = []
var campaign: Node
var raid_state: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	campaign = root.get_node("Campaign")
	raid_state = root.get_node("Raid")
	campaign.save_path = "user://test_save.json"
	campaign.new_campaign()
	_expect(campaign.crew.keys() == ["brenner"], "a new campaign starts with Brenner alone (%s)" % [campaign.crew.keys()])
	# High spirits keep reprisals (and their random seed) out of these opening checks; they have
	# their own section, _reprisals().
	campaign.morale = 10
	_expect(campaign.tier_open(1) and not campaign.tier_open(2), "only the Waterside starts open")
	_expect(campaign.district_state(&"quays") == "held", "the Quays start held")
	_expect(campaign.district_state(&"shambles") == "locked", "Low Town starts locked")

	# Three wins free the Quays and bring the smith.
	var report: Dictionary
	for i in 3:
		raid_state.begin(&"quays", "brenner", 100 + i)
		raid_state.coin_boxes = 20
		raid_state.coin_bodies = 10
		report = campaign.finish_raid(true, 30, 2, false)
	var brenner: Dictionary = campaign.crew.brenner
	_expect(campaign.hold[&"quays"] == 0 and campaign.is_free(&"quays"), "the Quays flip after three wins (hold %d)" % campaign.hold[&"quays"])
	_expect(campaign.has_service(&"smith"), "freeing the Quays unlocks the smith")
	_expect(campaign.coin == 90 and campaign.week == 4, "coin and weeks add up (coin %d, week %d)" % [campaign.coin, campaign.week])
	_expect(brenner.level == 3, "360 experience takes Brenner to level 3 (level %d, xp %d)" % [brenner.level, brenner.xp])
	_expect(campaign.notice == 3, "each raid raises Varn Notice")
	_expect(report.won and report.hold_before == 1 and report.hold_after == 0 and report.week_to == 4, "the report shows the Hold falling and the week (%s)" % [report])
	_expect(report.coin == 30 and report.coin_note == "20 from strongboxes, 10 off the dead", "the report says where the coin came from (%s)" % report.coin_note)
	_expect(report.levelled and report.level == 3 and report.xp == 120, "the report shows experience and the level-up")
	_expect(report.gazette.week == 4 and report.gazette.headline != "" and report.gazette.rumours.size() == 3, "each week prints a Gazette (%s)" % [report.gazette])
	_expect(report.gazette.wanted, "Notice 3 puts Brenner's face on the Gazette")
	var screen: CanvasLayer = load("res://scripts/ui/raid_report.gd").new()
	root.add_child(screen)
	screen.open(report)
	await _frames(2)
	_expect(screen.find_children("*", "Button", true, false).size() == 2, "the report offers the Gazette and the way back")
	screen.close()
	await _frames(2)
	_expect(not paused, "closing the report resumes")

	var items: Node = root.get_node("Items")
	_expect(campaign.smith_upgrade("brenner") and items.wearing("brenner").weapon.tier == 1 and campaign.coin == 30, "the smith reforges for 60 coin")
	var bonus: Dictionary = campaign.crew_bonus("brenner")
	_expect(is_equal_approx(bonus.max_health, 112.0) and is_equal_approx(bonus.damage_mult, 1.1 * 1.2), "crew bonus reflects level and the Issue sword (%s)" % [bonus])
	_expect(campaign.dressings_for_raid() == 2, "two dressings per raid without the apothecary")
	# Scars: each different, three at most, felt in the crew bonus, and saved.
	var scarred: Dictionary = campaign.crew.brenner
	var scars_before: Array = scarred.get("scars", []).duplicate()
	scarred.scars = []
	var health_before: float = campaign.crew_bonus("brenner").max_health
	var got := [campaign._scar("brenner"), campaign._scar("brenner"), campaign._scar("brenner"), campaign._scar("brenner")]
	_expect(got[3] == &"" and scarred.scars.size() == 3 and got.slice(0, 3).all(func(s) -> bool: return s != &"")
		and got[0] != got[1] and got[1] != got[2] and got[0] != got[2], "three different scars, then no more (%s)" % [got])
	scarred.scars = [&"torn_ear"]
	_expect(is_equal_approx(campaign.crew_bonus("brenner").max_health, health_before - 8.0), "a torn ear costs 8 health")
	scarred.scars = scars_before

	# Crew talk: Brenner carried home sets someone at home talking; a hard answer costs the people
	# and teaches them; the same kind never comes twice from the same person.
	campaign.add_crew("nell")
	campaign.flags.erase("talk_nell")
	campaign._queue_talk("carried", "brenner")
	var morale_was: int = campaign.morale
	var xp_was: int = int(campaign.crew.nell.xp) + 1000 * int(campaign.crew.nell.level)
	var waiting: String = campaign.talk_for("nell")
	campaign.talk_done("nell", true)
	var xp_now: int = int(campaign.crew.nell.xp) + 1000 * int(campaign.crew.nell.level)
	campaign._queue_talk("carried", "brenner")
	_expect(waiting == "carried" and campaign.morale == maxi(morale_was - 1, 0) and xp_now > xp_was and campaign.talk_for("nell") == "",
		"crew talk: queued, a hard answer costs the people and teaches, and never twice")
	campaign._queue_talk("fell", "nell")
	campaign.talk_done("nell", false)
	_expect(campaign.morale == mini(maxi(morale_was - 1, 0) + 1, 10), "a comforting answer lifts the people")

	# The Old Baths: an improvement costs its coin once, and does what it says.
	var coin_was: int = campaign.coin
	campaign.coin = 1000
	var dressings_before: int = campaign.dressings_for_raid("brenner")
	_expect(campaign.can_build("infirmary") and campaign.build("infirmary") and campaign.coin == 850 and not campaign.build("infirmary"),
		"the infirmary costs 150, once")
	_expect(campaign.dressings_for_raid("brenner") == dressings_before + 1, "the infirmary adds a field dressing")
	campaign.build("map_room")
	campaign.notice = 3
	campaign._end_week({"lines": []})
	_expect(campaign.notice <= 2, "the map room takes one more off Notice each week (%d)" % campaign.notice)
	for id in ["infirmary", "map_room", "forge"]:
		campaign.flags.erase("built_" + id)
	campaign.coin = coin_was

	# The week's condition: from the seed, the same every time, quiet in week 1, and all four turn up.
	var seen := {}
	for w in range(2, 60):
		seen[campaign.week_condition(w)] = true
		_expect(campaign.week_condition(w) == campaign.week_condition(w), "week %d's condition is the same every time" % w)
	_expect(campaign.week_condition(1) == &"" and seen.has(&"rain") and seen.has(&"fog") and seen.has(&"curfew") and seen.has(&"feast") and seen.has(&""),
		"week 1 is quiet, and every condition turns up (%s)" % [seen.keys()])
	var curfew_week := -1
	for w in range(2, 60):
		if campaign.week_condition(w) == &"curfew":
			curfew_week = w
			break
	var week_before: int = campaign.week
	campaign.week = curfew_week
	_expect(campaign.raid_options(&"quays").extra_per_ambush == 1 + campaign.garrison_extra(&"quays") and campaign.crew_bonus("brenner").strongbox_coin >= 0.25,
		"curfew: one more in every ambush, fuller strongboxes")
	campaign.week = week_before

	# Weight: Defaced plate costs on rolls and the run; leathers give a second roll instead.
	var armour_before: Dictionary = items.wearing("brenner").armour
	items.wearing("brenner").armour = ItemData.gear(&"jack", 3)
	var plate: Dictionary = campaign.crew_bonus("brenner")
	_expect(is_equal_approx(plate.dodge_cost, 25.0 + 6.0) and is_equal_approx(plate.speed_mult, 0.94), "Defaced plate: rolls cost 6 more, the run 6%% slower (%s, %s)" % [plate.dodge_cost, plate.speed_mult])
	items.wearing("brenner").armour = ItemData.gear(&"leathers", 3)
	var light: Dictionary = campaign.crew_bonus("brenner")
	_expect(int(light.dodge_charges) == 2 and light.dodge_refill > 0.0 and is_equal_approx(light.speed_mult, 1.0) and not light.dread,
		"Night leathers: two rolls, no weight, no dread (%s)" % [light])
	items.wearing("brenner").armour = armour_before
	var trinket: Dictionary = items.wearing("brenner").trinket
	items.wearing("brenner").trinket = ItemData.gear(&"vants_keyring")
	_expect(int(campaign.crew_bonus("brenner").call_ins) == 2, "Vant's keyring: the call-in answers twice")
	items.wearing("brenner").trinket = ItemData.gear(&"asters_gloves")
	_expect(is_equal_approx(campaign.crew_bonus("brenner").riposte_mult, 2.5), "Aster's gloves: ripostes x2.5")
	items.wearing("brenner").trinket = ItemData.gear(&"morrows_warrant")
	_expect(is_equal_approx(campaign.crew_bonus("brenner").behind_mult, 1.75) and is_equal_approx(campaign.crew_bonus("brenner").riposte_mult, 2.0),
		"Morrow's warrant: strikes from behind x1.75, ripostes as they were")
	items.wearing("brenner").trinket = trinket
	_expect(int(campaign.crew_bonus("brenner").call_ins) == 1 and is_equal_approx(campaign.crew_bonus("brenner").riposte_mult, 2.0), "and back without them")
	# Defaced plate: the garrison knows him. Trophies follow the order the officers fell.
	var worn_armour: Dictionary = items.wearing("brenner").armour
	items.wearing("brenner").armour = {"id": &"jack", "tier": 3}
	_expect(campaign.crew_bonus("brenner").dread and not campaign.crew_bonus("nell").get("dread", false), "Defaced plate brings dread, for Brenner")
	items.stage["brenner"] = 3
	items.wearing("brenner").armour = ItemData.gear(&"ferrens_bracer")
	_expect(campaign.crew_bonus("brenner").dread and items.armour_stage("brenner") == 3, "a Named piece keeps the stage he's earned, and the dread")
	items.stage.erase("brenner")
	items.wearing("brenner").armour = worn_armour
	_expect(not campaign.crew_bonus("brenner").dread, "lesser armour doesn't")
	var fell_before: Dictionary = campaign.freed_week.duplicate()
	campaign.freed_week = {&"saltmarket": 5, &"quays": 2}
	_expect(campaign.trophies() == [&"quays", &"saltmarket"], "trophies in the order the officers fell")
	campaign.freed_week = fell_before

	# A failed raid wounds; quiet weeks heal.
	raid_state.begin(&"saltmarket", "brenner", 200)
	report = campaign.finish_raid(false, 50, 0, false)
	_expect(campaign.hold[&"saltmarket"] == 3 and campaign.coin == 30, "a failed raid changes no Hold and loses its loot")
	_expect(brenner.wounded == 2 and not campaign.available_crew().has("brenner"), "failure leaves Brenner out for two raids")
	_expect(not report.won and report.wounded == 2 and report.coin == 0, "the report shows the wound and the lost loot")
	report = campaign.lie_low()
	_expect(report.title == "A quiet week" and report.has("gazette"), "a quiet week has its news and a Gazette")
	campaign.lie_low()
	_expect(campaign.available_crew().has("brenner"), "two quiet weeks heal him")
	# The infirmary halves the time out, never below a raid: with the apothecary too, still one.
	campaign.flags["built_infirmary"] = true
	var halved: int = campaign.wound_raids()
	campaign.services.append(&"apothecary")
	var both: int = campaign.wound_raids()
	campaign.services.erase(&"apothecary")
	campaign.flags.erase("built_infirmary")
	_expect(halved == 1 and both == 1 and campaign.wound_raids() == 2,
		"the infirmary halves the wound, and with the apothecary a lost raid still costs one raid out (%d, %d)" % [halved, both])

	campaign.services.append(&"apothecary")
	_expect(campaign.dressings_for_raid() == 3, "the apothecary adds a third dressing")
	# And sells kit without the Tallow deal, never fire pots.
	var coin_then: int = campaign.coin
	campaign.coin = 100
	var flasks: int = int(root.get_node("Items").kit.get(&"flask", 0))
	_expect(campaign.buy_kit_apothecary(&"flask") and campaign.coin == 100 - campaign.APOTHECARY_PRICE
		and int(root.get_node("Items").kit.get(&"flask", 0)) == flasks + 1 and not campaign.buy_kit_apothecary(&"fire_pot"),
		"the apothecary sells a flask without Wick, but no fire pots")
	campaign.coin = coin_then
	campaign.services.erase(&"apothecary")

	# Tier 2 opens once two Waterside districts are free.
	campaign.hold[&"saltmarket"] = 0
	_expect(campaign.tier_open(2), "two free Waterside districts open Low Town")

	# Save round trip, story included.
	var story: Node = root.get_node("Story")
	story.start_after_prologue()
	story.talked_to("pell")
	story.remember("pell", "A test note.", true)
	campaign.save_game()
	var before := var_to_str([campaign.week, campaign.coin, campaign.notice, campaign.hold, campaign.services, campaign.crew, story.to_dict()])
	campaign.new_campaign()
	_expect(story.quests.is_empty(), "a new campaign clears the story")
	_expect(campaign.load_game(), "the save loads")
	var after := var_to_str([campaign.week, campaign.coin, campaign.notice, campaign.hold, campaign.services, campaign.crew, story.to_dict()])
	_expect(before == after, "the save round-trips")

	# The whole file round-trips: every saved field set off its default, saved, loaded, saved
	# again, and the two files must match. Catches a new field that's saved but not loaded.
	var trip_items: Node = root.get_node("Items")
	campaign.morale = 2
	campaign.play_seconds = 4321
	campaign.flags["round_trip"] = true
	campaign.last_report = {"title": "Round trip", "lines": ["One.", "Two."], "district": &"quays", "dead": 3}
	campaign.contested[&"weavers_steps"] = 4
	campaign.freed_week[&"quays"] = 2
	campaign.influence[&"council"] = -2
	campaign.deals[&"stipend"] = 5
	campaign.envoys[&"coss"] = -1
	campaign.rng_seed = 987654
	trip_items.quartermaster_stock(campaign.week)
	trip_items.fence_piece(campaign.week)
	trip_items.take_keepsake(&"signet_ring")
	campaign.save_game()
	var first_file := FileAccess.get_file_as_string(campaign.save_path)
	campaign.new_campaign()
	_expect(campaign.load_game(), "the full save loads")
	campaign.save_game()
	var second_file := FileAccess.get_file_as_string(campaign.save_path)
	_expect(first_file == second_file, "save, load, save gives the same file%s" % _first_difference(first_file, second_file))

	# A save from before the story loads as if the prologue had been played.
	var save_path: String = campaign.save_path
	campaign.save_path = "user://test_save_v1.json"
	var old := FileAccess.open(campaign.save_path, FileAccess.WRITE)
	old.store_string(JSON.stringify({"version": 1, "week": 3, "coin": 25, "notice": 2, "morale": 3,
		"hold": {"quays": 2}, "services": [], "flags": {},
		"crew": {"brenner": {"name": "Hask Brenner", "level": 2, "xp": 40, "wounded": 0, "weapon_tier": 0, "skills": ["counting_house"]}},
		"last_report": {"title": "A quiet week", "lines": ["Old news."]}}))
	old.close()
	_expect(campaign.load_game(), "a version 1 save still loads")
	_expect(campaign.week == 3 and campaign.hold[&"quays"] == 2, "the old save's campaign comes through")
	_expect(story.is_done(&"thursday") and story.is_done(&"roof") and story.is_step(&"bread_and_stores", 1), "an old save picks up the story at Bread and Stores (%s)" % [story.quests])
	_expect(campaign.flags.has("prologue_done"), "an old save counts the prologue as played")
	_expect(campaign.crew.keys() == ["brenner"] and campaign.crew.brenner.xp == 40, "an old save with Brenner alone keeps him alone (%s)" % [campaign.crew.keys()])
	_expect(campaign.crew.brenner.skills.is_empty() and SkillData.points(2, 0, campaign.crew.brenner.skills) == 1,
		"a skill his tree no longer has (Counting house) is dropped and its point comes back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	campaign.save_path = save_path
	_expect(campaign.load_game(), "back to the round-tripped save")

	await _dialogue()
	await _hub()
	await _hub_tips()
	await _raid_loadout()
	var reprisals_done = await _reprisals()
	_expect(reprisals_done == true, "the reprisal checks ran to the end")
	# A script error would cut the checks short without failing one, so they report reaching the end.
	var finished = await _difficulty()
	_expect(finished == true, "the difficulty checks ran to the end")
	finished = await _nell()
	_expect(finished == true, "Nell's checks ran to the end")
	finished = await _low_town()
	_expect(finished == true, "the Low Town checks ran to the end")
	finished = _breaking()
	_expect(finished == true, "the breaking checks ran to the end")
	finished = _known_hangings()
	_expect(finished == true, "the known hangings checks ran to the end")
	finished = _jessen_letter()
	_expect(finished == true, "Jessen's letter checks ran to the end")
	finished = _upper_city()
	_expect(finished == true, "the Terraces and Citadel checks ran to the end")
	finished = await _city_reacts()
	_expect(finished == true, "the city's reaction checks ran to the end")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty():
		print("CAMPAIGN TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _dialogue() -> void:
	var manager := root.get_node("DialogueManager")
	var pell := load("res://dialogue/pell.dialogue")
	var line = await manager.get_next_dialogue_line(pell, "start")
	_expect(line != null and line.character == "Pell" and line.text.length() > 10, "Pell's dialogue loads and speaks")
	for file in ["smith", "prologue"]:
		var resource := load("res://dialogue/%s.dialogue" % file)
		var cue := "start" if file == "smith" else "cell"
		line = await manager.get_next_dialogue_line(resource, cue)
		_expect(line != null and line.text.length() > 10, "the %s dialogue loads and speaks" % file)


func _hub() -> void:
	campaign.last_report = {}
	var hub: Node3D = load("res://scenes/old_baths.tscn").instantiate()
	root.add_child(hub)
	await _frames(5)
	_expect(hub.stations.has(&"map") and hub.stations.has(&"pell") and hub.stations.has(&"smith"), "the hub has its map, Pell and (now) the smith")
	# The Quays were freed here without Strand dropping his roster (as in saves from before he
	# carried it): it turns up on arrival, once.
	var close_up: Array = hub.get_children().filter(func(n: Node) -> bool: return n is UiScreen and n.get("item") == &"duty_roster")
	_expect(close_up.size() == 1 and &"duty_roster" in root.get_node("Items").keepsakes, "Strand's roster turns up once the Quays are free")
	for view in close_up:
		view.close()
	await _frames(3)
	_expect(not paused, "nothing waits on arrival once Pell has been met")

	# The map table: the journal's City page in pick mode, then the briefing.
	var journal: CanvasLayer = hub.open_map()
	await _frames(2)
	_expect(paused and journal.tab == "City" and journal.picking, "the map table opens the journal's city page to pick from")
	journal.district_picked.emit(&"tanners_row")
	journal.close()
	await _frames(2)
	var briefings: Array = hub.get_children().filter(func(n: Node) -> bool: return n.get_script() == load("res://scripts/ui/raid_briefing.gd"))
	_expect(briefings.size() == 1 and briefings[0].district == &"tanners_row", "picking a district opens its briefing")
	_expect(paused, "the briefing keeps the game paused")
	if not briefings.is_empty():
		var send: Array = briefings[0].find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.disabled and "Send" in _words(b))
		_expect(send.size() == 1, "the briefing offers to send Brenner")
		await _frames(2)
		# The decision stays on the 1600 x 900 screen however long the job runs.
		if send.size() == 1:
			var bottom: float = send[0].global_position.y + send[0].size.y
			_expect(bottom <= 860.0 and send[0].global_position.x + send[0].size.x <= 1560.0,
				"the briefing's Send button is on screen (bottom %d)" % bottom)
		briefings[0].close()
	await _frames(2)
	_expect(not paused, "closing the briefing resumes")

	# The smith's forge, when he has no quest business.
	hub._on_station_used(hub.stations[&"smith"], &"smith")
	await _frames(2)
	var forge: Array = hub.get_children().filter(func(n: Node) -> bool: return n is UiScreen)
	_expect(forge.size() == 1, "the smith opens his forge or talks")
	for screen in forge:
		screen.close()
	await _frames(2)
	hub.queue_free()
	await _frames(2)


## The hub's screens bring their tips the first time they show their thing: the quartermaster
## opening, a weapon the smith can temper, a sixth skill that can be learned.
func _hub_tips() -> void:
	var story: Node = root.get_node("Story")
	var items: Node = root.get_node("Items")
	for id: StringName in [&"quartermaster", &"temper", &"capstone"]:
		story.tips_seen.erase(id)
	var seller: CanvasLayer = load("res://scripts/ui/sell_screen.gd").new()
	root.add_child(seller)
	seller.open(false)
	await _frames(2)
	_expect(&"quartermaster" in story.tips_seen, "the quartermaster's screen brings his tip")
	seller.close()
	await _frames(2)
	var weapon: Dictionary = items.wearing("brenner").weapon
	var smith: CanvasLayer = load("res://scripts/ui/smith_screen.gd").new()
	root.add_child(smith)
	smith.open()
	await _frames(2)
	_expect(not &"temper" in story.tips_seen, "no tempering tip without a Masterwork weapon")
	smith.close()
	await _frames(2)
	items.wearing("brenner").weapon = ItemData.gear(&"sword", 3)
	smith = load("res://scripts/ui/smith_screen.gd").new()
	root.add_child(smith)
	smith.open()
	await _frames(2)
	_expect(&"temper" in story.tips_seen, "a Masterwork weapon at the smith brings the tempering tip")
	smith.close()
	await _frames(2)
	items.wearing("brenner").weapon = weapon
	var brenner: Dictionary = campaign.crew.brenner
	var kept := [brenner.level, brenner.get("skills", []).duplicate()]
	var dossier: CanvasLayer = load("res://scripts/ui/crew_dossier.gd").new()
	root.add_child(dossier)
	dossier.open("brenner")
	await _frames(2)
	_expect(not &"capstone" in story.tips_seen, "no sixth-skill tip before one can be learned")
	dossier.close()
	await _frames(2)
	brenner.level = 12
	brenner.skills = SkillData.branches("brenner")[0].nodes.slice(0, 5).map(func(node: Dictionary) -> StringName: return node.id)
	dossier = load("res://scripts/ui/crew_dossier.gd").new()
	root.add_child(dossier)
	dossier.open("brenner")
	await _frames(2)
	_expect(&"capstone" in story.tips_seen, "a sixth skill coming open brings its tip")
	dossier.close()
	await _frames(2)
	# Cycle 9: the crew board shows moves. Brenner with Shield bash and Roll cut learned.
	brenner.level = 9
	brenner.skills = [&"braced", &"quick_hands", &"shield_bash", &"deep_lungs", &"roll_cut"]
	dossier = load("res://scripts/ui/crew_dossier.gd").new()
	root.add_child(dossier)
	dossier.open("brenner")
	dossier._selected = &"shield_bash"
	dossier._rebuild()
	await _frames(3)
	var move_nodes: Array = dossier.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.has_meta("move"))
	var card: Node = dossier.find_child("MoveCard", true, false)
	var card_words := _all_words(card) if card else ""
	var strip: Node = dossier.find_child("MovesStrip", true, false)
	var strip_words := _all_words(strip) if strip else ""
	_expect(move_nodes.size() == 4, "Brenner's tree marks his four moves (%d)" % move_nodes.size())
	_expect(card != null and "F after a parry" in card_words and "Turn a blow with" in card_words and "12 damage" in card_words
		and "15" in card_words and "Shieldmen" in card_words and "Shoulder in" in card_words, "Shield bash's card: how, what it does, stamina, against, in place of (%s)" % card_words)
	_expect(strip != null and "Shield bash" in strip_words and "Roll cut" in strip_words and strip_words.count("not learned") == 2,
		"the Moves line lists his two moves and dashes the other two (%s)" % strip_words)
	_expect(dossier._frame.size.y <= 868.5, "the crew board still fits the screen with a move's card open (%.0f)" % dossier._frame.size.y)
	dossier.close()
	await _frames(2)
	var line: String = load("res://scripts/ui/move_words.gd").briefing_line("brenner", brenner.skills)
	_expect(line == "Moves: Shield bash (F after a parry), Roll cut (attack late in a roll).", "the briefing names his moves (%s)" % line)
	# First use in a raid: one tip card per move per campaign.
	var missing := []
	for crew_id in ["brenner", "nell", "oddo", "ravel"]:
		for node: Dictionary in load("res://scripts/ui/move_words.gd").move_nodes(crew_id):
			if not StoryData.TIPS.has(StringName("move_%s" % node.move)):
				missing.append(node.move)
	_expect(missing.is_empty(), "every move has its first-use tip (missing %s)" % [missing])
	var watcher: Node = load("res://scripts/ui/tip_watcher.gd").new()
	var fake := Node3D.new()
	fake.add_user_signal("move_used", [{"name": "id", "type": TYPE_STRING_NAME}])
	watcher.player = fake
	fake.emit_signal("move_used", &"shield_bash")
	fake.emit_signal("move_used", &"shield_bash")
	_expect(story.tips_seen.count(&"move_shield_bash") == 1, "a move's first use shows its tip once (%s)" % [story.tips_seen])
	watcher.free()
	fake.free()
	brenner.level = kept[0]
	brenner.skills = kept[1]


## A key button's words (they sit in labels inside it).
func _words(button: Button) -> String:
	var words := ""
	for label in button.find_children("*", "Label", true, false):
		words += label.text + " "
	return words


func _raid_loadout() -> void:
	# The district card holds the raid paused while it builds, then lets go.
	raid_state.begin(&"tanners_row", "brenner", 778)
	var carded: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	carded.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(carded)
	await _frames(3)
	_expect(paused, "the district card pauses the raid while it loads")
	for i in 600:
		if not paused:
			break
		await physics_frame
	_expect(not paused and carded.nav_ready, "the card lets go once the raid is ready")
	carded.queue_free()
	await _frames(2)

	campaign.difficulty = &"veteran"
	raid_state.begin(&"tanners_row", "brenner", 777)
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.show_card = false
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	await _frames(3)
	var player: CharacterBody3D = raid.player
	_expect(raid.district == &"tanners_row" and raid.raid_seed == 777, "the raid takes its district and seed from the run")
	_expect(is_equal_approx(player.max_health, 112.0 + campaign.scar_effects("brenner").get("health", 0.0)), "the crew member's health carries into the raid (%.0f)" % player.max_health)
	_expect(is_equal_approx(player.damage_taken_mult, 1.25), "the difficulty's damage taken carries into the raid (x%.2f on Veteran)" % player.damage_taken_mult)
	campaign.difficulty = &"sergeant"
	_expect(player.dressings == campaign.dressings_for_raid(), "the raid hands out the campaign's dressings")
	var damage_before: float = player.damage_mult
	if raid.quiet_corners.is_empty():
		raid_state.take(&"whetstone", player)
	else:
		raid.quiet_corners[0].interact(player)
		await _frames(1)
		_expect(paused, "the quiet-room choice pauses the raid")
		var choice: Array = raid.find_children("*", "Button", true, false)
		(choice.filter(func(b: Button) -> bool: return "Whetstone" in b.text) + choice)[0].emit_signal("pressed")
		await _frames(1)
		_expect(not paused, "choosing resumes the raid")
	_expect(raid_state.advantages.size() == 1, "the Advantage is recorded for the run")
	if raid_state.advantages[0] == &"whetstone":
		_expect(is_equal_approx(player.damage_mult, damage_before * 1.15), "the whetstone sharpens damage")
	raid_state.end()
	raid.queue_free()
	await _frames(2)


## Difficulty: Sergeant unless chosen. Recruit softens blows and lengthens wind-ups; Veteran hits
## harder and adds an enemy to every ambush on the same map. It saves; older saves play on Sergeant.
func _difficulty() -> bool:
	# Week 1 is always quiet: a curfew week would add its own patrol (Campaign.week_condition).
	var week_was: int = campaign.week
	campaign.week = 1
	_expect(campaign.difficulty == &"sergeant", "campaigns play on Sergeant unless chosen (%s)" % campaign.difficulty)
	_expect(is_equal_approx(campaign.crew_bonus("brenner").damage_taken_mult, 1.0) and is_equal_approx(_windup_mult(), 1.0)
		and campaign.raid_options().extra_per_ambush == 0, "Sergeant changes nothing")

	# Recruit, through the loadout and on the enemies' tells.
	campaign.difficulty = &"recruit"
	var recruit: Dictionary = campaign.crew_bonus("brenner")
	_expect(is_equal_approx(recruit.damage_taken_mult, 0.75) and is_equal_approx(_windup_mult(), 1.15), "Recruit takes 75% damage and gets 15% longer wind-ups")
	var player: CharacterBody3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.apply_loadout(recruit)
	player.take_damage(20.0, player.global_position + Vector3(0, 0, 2))
	_expect(is_equal_approx(player.health, player.max_health - 15.0), "on Recruit a 20-damage blow takes 15 health (%.1f left)" % player.health)
	var foes := {}
	for id in ["footman", "crossbowman", "shock_trooper"]:
		var foe: CharacterBody3D = load("res://scenes/enemies/%s.tscn" % id).instantiate()
		foe.position = Vector3(4.0 + 3.0 * foes.size(), 0.0, 0.0)
		root.add_child(foe)
		foes[id] = foe
	foes.footman.start_action(&"thrust", player)
	_expect(is_equal_approx(foes.footman._action.windup, 0.7 * 1.15) and is_equal_approx(foes.crossbowman.aim_time, 1.15)
		and is_equal_approx(foes.shock_trooper.charge_telegraph, 1.15),
		"Recruit's tells run 15%% longer (thrust %.3f s, aim %.3f s, charge %.3f s)" % [foes.footman._action.windup, foes.crossbowman.aim_time, foes.shock_trooper.charge_telegraph])
	for node: Node in foes.values() + [player]:
		node.queue_free()
	await _frames(2)

	# Veteran: harder blows, and one more enemy in every fight on an unchanged map.
	campaign.difficulty = &"veteran"
	_expect(is_equal_approx(campaign.crew_bonus("brenner").damage_taken_mult, 1.25) and is_equal_approx(_windup_mult(), 1.0), "Veteran takes 125% damage, with wind-ups as designed")
	var plain := RaidGenerator.generate(321, &"saltmarket")
	var harder := RaidGenerator.generate(321, &"saltmarket", campaign.raid_options())
	var one_more: bool = plain.cells.size() == harder.cells.size()
	for i in mini(plain.cells.size(), harder.cells.size()):
		var a: Dictionary = plain.cells[i]
		var b: Dictionary = harder.cells[i]
		var extra := 0 if a.enemies.is_empty() else 1
		one_more = one_more and a.pos == b.pos and a.template == b.template and a.links == b.links \
			and b.enemies.size() == a.enemies.size() + extra and b.enemies.slice(0, a.enemies.size()) == a.enemies
	_expect(one_more, "Veteran adds one enemy to every ambush and leaves the map alone")
	campaign.week = week_was
	_expect(var_to_str(plain) == var_to_str(RaidGenerator.generate(321, &"saltmarket", {"extra_per_ambush": 0})), "no extra enemies, no change to the layout")

	campaign.difficulty = &"warlord"
	_expect(campaign.difficulty == &"sergeant", "an unknown difficulty falls back to Sergeant")
	campaign.new_campaign(&"veteran")
	_expect(campaign.difficulty == &"veteran", "a new campaign can start on a chosen difficulty")

	# Saved with the campaign; a save from before difficulties loads as Sergeant.
	campaign.difficulty = &"recruit"
	campaign.save_game()
	campaign.new_campaign()
	_expect(campaign.load_game() and campaign.difficulty == &"recruit" and is_equal_approx(_windup_mult(), 1.15),
		"the difficulty saves and loads (%s)" % campaign.difficulty)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(campaign.save_path))
	data.erase("difficulty")
	var file := FileAccess.open(campaign.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	_expect(campaign.load_game() and campaign.difficulty == &"sergeant" and is_equal_approx(_windup_mult(), 1.0),
		"a save from before difficulties plays on Sergeant (%s)" % campaign.difficulty)
	return true


## Nell: she joins the crew when the pens are done, at level 1 in her own Rusted gear; her
## dressings, raid stats and skills are her own; a raid can send her end to end; the smith's free
## reforge goes to whoever brought the steel; weapon drops may be knives; saves keep her, and an
## old save with the pens done brings her in.
func _nell() -> bool:
	var story: Node = root.get_node("Story")
	var items: Node = root.get_node("Items")
	campaign.new_campaign()
	story.start_quest(&"pens")
	story.set_flag("pens_freed")
	_expect(not campaign.crew.has("nell"), "Nell isn't in the crew before you've talked to her")
	story.talked_to("nell")
	var nell: Dictionary = campaign.crew.get("nell", {})
	_expect(story.is_done(&"pens") and nell == {"name": "Nell Quarry", "level": 1, "xp": 0, "wounded": 0, "skills": [], "flashbacks": 0, "scars": []},
		"finishing the pens brings Nell into the crew at level 1 (%s)" % [nell])
	_expect(campaign.available_crew() == ["brenner", "nell"], "Brenner is still first to go (%s)" % [campaign.available_crew()])
	var worn: Dictionary = items.wearing("nell")
	_expect(worn.weapon == {"id": &"knives", "tier": 0} and worn.armour == {"id": &"jack", "tier": 0} and worn.trinket == {"id": &"charm", "tier": 0},
		"Nell arrives in Rusted knives, a Rusted jack and a charm (%s)" % [worn])

	# The briefing's crew choice (cycle 4 frame 1): Brenner first; the 2 key picks Nell, and the
	# button and the line on how she fights follow; a wounded Brenner is passed by.
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_2
	var briefing: CanvasLayer = load("res://scripts/ui/raid_briefing.gd").new()
	root.add_child(briefing)
	briefing.open(&"tanners_row")
	await _frames(2)
	var first_pick: String = briefing._crew_id
	briefing._unhandled_input(key)
	await _frames(2)
	_expect(first_pick == "brenner" and briefing._crew_id == "nell" and "Send Nell" in _words(briefing._send)
		and briefing._note.text.begins_with("Paired knives"), "the briefing starts on Brenner and the 2 key sends Nell (%s, %s)" % [first_pick, briefing._crew_id])
	briefing.close()
	await _frames(2)
	campaign.crew.brenner.wounded = 1
	briefing = load("res://scripts/ui/raid_briefing.gd").new()
	root.add_child(briefing)
	briefing.open(&"tanners_row")
	await _frames(2)
	key.keycode = KEY_1
	briefing._unhandled_input(key)
	_expect(briefing._crew_id == "nell", "a wounded Brenner can't be picked; Nell goes")
	briefing.close()
	await _frames(2)
	campaign.crew.brenner.wounded = 0
	# Her dossier page (frame 2): she joins with three points; the tabs turn to Brenner's.
	var dossier: CanvasLayer = load("res://scripts/ui/crew_dossier.gd").new()
	root.add_child(dossier)
	dossier.open("nell")
	await _frames(2)
	var her_points: int = dossier._points()
	dossier.show_member("brenner")
	_expect(her_points == 3 and dossier.member_id == "brenner" and dossier._points() == 0, "Nell joins with three skill points; Brenner's page has his own (%d)" % her_points)
	dossier.close()
	await _frames(2)

	# Her own numbers, dressings and skills.
	var base: Dictionary = CrewData.get_crew("nell")
	var bonus: Dictionary = campaign.crew_bonus("nell")
	_expect(is_equal_approx(bonus.max_health, base.max_health) and is_equal_approx(bonus.max_stamina, base.max_stamina) and is_equal_approx(bonus.damage_mult, 1.0)
		and bonus.dodge_charges == 2 and is_equal_approx(bonus.catch_window, base.catch_window), "Nell's crew bonus starts from her own numbers (%s)" % [bonus])
	_expect(base.max_health < 100.0 and not base.has_shield, "Nell has less health than Brenner and no shield")
	_expect(is_equal_approx(campaign.crew_bonus("brenner").max_health, 100.0) and campaign.crew_bonus("brenner").dodge_charges == 1, "Brenner's stay his")
	items.wearing("brenner").trinket = ItemData.gear(&"vargas_penny")
	_expect(campaign.dressings_for_raid("brenner") == 3 and campaign.dressings_for_raid("nell") == 2, "Varga's penny gives its dressing only to whoever wears it")
	nell.skills = [&"nell_thrown_knife", &"nell_soft_feet", &"nell_long_roll", &"nell_third_roll", &"nell_turn_the_blade", &"nell_light_purse"]
	bonus = campaign.crew_bonus("nell")
	_expect(bonus.moves == [&"nell_thrown_knife", &"nell_turn_the_blade"] and is_equal_approx(bonus.dodge_cost, base.dodge_cost - 4.0) and is_equal_approx(bonus.dodge_reach, 1.2)
		and bonus.dodge_charges == 3 and is_equal_approx(bonus.catch_window, base.catch_window) and is_equal_approx(bonus.strongbox_coin, 0.2 + (0.25 if campaign.week_condition() == &"curfew" else 0.0)),
		"Nell's skills fold into her crew bonus (%s)" % [bonus])

	# Sent on a raid: the raid puts her on the player, with her loadout and dressings.
	story.start_quest(&"smiths_price")
	raid_state.begin(&"tanners_row", "nell", 779)
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.show_card = false
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	await _frames(4)
	var player: CharacterBody3D = raid.player
	_expect(player.crew_id == "nell" and not player.has_shield and player.model.model.resource_path == "res://assets/characters/Rogue.glb",
		"a raid sending Nell puts her on the player (%s)" % player.crew_id)
	_expect(is_equal_approx(player.max_health, base.max_health) and player.dodge_charges == 3 and is_equal_approx(player.dodge_cost, base.dodge_cost - 4.0)
		and is_equal_approx(player.damage_mult, 1.0) and player.moves.has("locked_f") and player.dressings == 2, "her loadout carries into the raid (health %.0f, rolls %d, dressings %d)" % [player.max_health, player.dodge_charges, player.dressings])
	var named: Array = raid.hud.frame.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == "Nell Quarry") if raid.hud.frame else []
	_expect(not named.is_empty(), "the raid's HUD names Nell")
	# Her Thief skills on the raid: Master key fills every strongbox, Fingersmith adds a valuable.
	var learned: Array = nell.skills
	nell.skills = [&"nell_master_key", &"nell_fingersmith"]
	var count_pack := func() -> int: return items.pack_valuables.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	var carried: int = count_pack.call()
	if not raid.caches.is_empty():
		raid._on_cache_opened(raid.caches[0])
	_expect(raid.caches.is_empty() or count_pack.call() == carried + 1, "with Master key a strongbox always holds a valuable")
	carried = count_pack.call()
	raid._officer_drops()
	_expect(count_pack.call() == carried + 2, "with Fingersmith the officer gives up two valuables (%d)" % (count_pack.call() - carried))
	nell.skills = learned
	story.enemy_killed("shock_trooper")
	var brenner_xp: int = campaign.crew.brenner.xp
	var report: Dictionary = campaign.finish_raid(true, 20, 1, false)
	_expect(nell.xp == 110 and campaign.crew.brenner.xp == brenner_xp and report.member == "Nell Quarry", "the raid's experience is Nell's (%d)" % nell.xp)
	raid.queue_free()
	await _frames(2)
	story.talked_to("smith")
	_expect(story.is_done(&"smiths_price") and items.wearing("nell").weapon.tier == 1 and items.wearing("brenner").weapon.tier == 0,
		"the smith reforges the knives of the one who brought his steel (knives %d, sword %d)" % [items.wearing("nell").weapon.tier, items.wearing("brenner").weapon.tier])

	# Fence's friend adds to the crew's price for valuables; Lined coat gives her belt a slot.
	nell.skills = [&"nell_fences_friend", &"nell_deep_pockets"]
	_expect(is_equal_approx(campaign.valuable_price_bonus(), 0.15), "Fence's friend adds 15%% to what valuables fetch (%.2f)" % campaign.valuable_price_bonus())
	var belt_check: Node = load("res://scripts/ui/raid_briefing.gd").new()
	belt_check._crew_id = "nell"
	var her_slots: int = belt_check._belt_slots()
	belt_check._crew_id = "brenner"
	var his_slots: int = belt_check._belt_slots()
	belt_check.free()
	_expect(her_slots == ItemData.BELT_SLOTS + 1 and his_slots == ItemData.BELT_SLOTS, "Lined coat gives Nell's belt a slot, not Brenner's (%d, %d)" % [her_slots, his_slots])
	nell.skills = learned

	# Weapon drops: the sword alone with Brenner alone, sometimes knives once Nell is here.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lines := {}
	for i in 40:
		lines[campaign.weapon_drop(rng)] = true
	_expect(lines.has(&"sword") and lines.has(&"knives"), "with Nell in the crew, weapons drop as swords or knives (%s)" % [lines.keys()])

	# Saved and loaded, she's still here; a save with the pens done but no Nell brings her in.
	campaign.save_game()
	# (The crew and what they wear: a dropped piece's "Dropped by" note isn't saved, which is older
	# than Nell and not hers.)
	var before := var_to_str([campaign.crew, items.worn])
	campaign.new_campaign()
	var loaded: bool = campaign.load_game()
	_expect(loaded and var_to_str([campaign.crew, items.worn]) == before, "Nell and her gear survive a save")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(campaign.save_path))
	data.crew.erase("nell")
	data.items.worn.erase("nell")
	var file := FileAccess.open(campaign.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	_expect(campaign.load_game() and campaign.crew.has("nell") and items.wearing("nell").weapon.get("id", &"") == &"knives",
		"a save from before Nell could join brings her in once the pens are done")
	campaign.new_campaign()
	var swords := true
	var axes := 0
	for i in 40:
		var line: StringName = campaign.weapon_drop(rng)
		swords = swords and line in [&"sword", &"axe"]
		axes += 1 if line == &"axe" else 0
	_expect(swords and axes > 0, "with Brenner alone, every weapon that drops is his: a sword or an axe (%d axes in 40)" % axes)
	return true


## Low Town (tier 2): it opens with two Waterside districts free, and each of its districts
## brings a service to the Old Baths: the informants (the raid map knows the side rooms), the
## printer (Notice falls each week) and the recruiter (more experience). Its officers drop
## Named pieces whose traits reach the raid.
func _low_town() -> bool:
	campaign.new_campaign()
	var story: Node = root.get_node("Story")
	var items: Node = root.get_node("Items")
	story.start_after_prologue()
	story.talked_to("pell")
	_expect(campaign.district_state(&"shambles") == "locked", "Low Town is shut while the Waterside is held")
	campaign.hold[&"quays"] = 0
	campaign.hold[&"tanners_row"] = 0
	for id: StringName in [&"shambles", &"weavers_steps", &"candle_lane"]:
		_expect(campaign.district_state(id) == "held", "%s can be raided once Low Town opens" % id)
		var data: Dictionary = DistrictData.get_district(id)
		_expect(load(data.card) is Texture2D, "%s has its district card" % id)
		_expect(DistrictData.SERVICES.has(data.service), "%s's service is described" % id)
	_expect(DistrictData.service_brings(&"informants") == "Freeing it brings the informants to the Old Baths: the next raid's side rooms show on your map."
		and DistrictData.service_works(&"smith").begins_with("The smith works in the Old Baths: "),
		"the city page says what each service brings (%s)" % DistrictData.service_brings(&"informants"))

	# Freeing the Shambles brings the informants.
	for i in 3:
		raid_state.begin(&"shambles", "brenner", 500 + i)
		campaign.finish_raid(true, 0, 0, false)
	_expect(campaign.is_free(&"shambles") and campaign.has_service(&"informants"), "freeing the Shambles brings the informants")

	# The recruiter: a fifth more experience from a raid.
	var brenner: Dictionary = campaign.crew.brenner
	brenner.level = 1
	brenner.xp = 0
	raid_state.begin(&"candle_lane", "brenner", 600)
	var report: Dictionary = campaign.finish_raid(true, 0, 0, false)
	_expect(report.xp == 100, "a won raid gives 100 experience without the recruiter (%d)" % report.xp)
	campaign.services.append(&"recruiter")
	raid_state.begin(&"candle_lane", "brenner", 601)
	report = campaign.finish_raid(true, 0, 1, false)
	_expect(report.xp == 132, "the recruiter adds a fifth: 110 becomes 132 (%d)" % report.xp)

	# The printer: Notice falls by one at each week's end, never below nothing.
	campaign.notice = 4
	raid_state.begin(&"weavers_steps", "brenner", 700)
	report = campaign.finish_raid(true, 0, 0, false)
	_expect(campaign.notice == 5 and report.notice_after == 5 and not report.has("printer"), "without the printer a raid raises Notice (%d)" % campaign.notice)
	campaign.services.append(&"printer")
	raid_state.begin(&"weavers_steps", "brenner", 701)
	report = campaign.finish_raid(true, 0, 0, false)
	_expect(campaign.notice == 5 and report.notice_after == 5 and report.get("printer", false), "the printer takes the raid's Notice back off (%d)" % campaign.notice)
	report = campaign.lie_low()
	_expect(campaign.notice == 3 and report.lines.any(func(l: String) -> bool: return "printer" in l), "a quiet week with the printer drops Notice by two (%d)" % campaign.notice)
	campaign.notice = 0
	campaign.lie_low()
	_expect(campaign.notice == 0, "Notice never drops below nothing")
	# The Gazette's curfews fall on Low Town after a Low Town raid.
	var gazette: Dictionary = load("res://scripts/ui/gazette.gd").compose(9, 0, "A hanging.", 2, "The Shambles", [], true, "Low Town")
	_expect("the Shambles" in gazette.proclamation and "Low Town" in gazette.proclamation and not "Waterside" in gazette.proclamation,
		"the Gazette's curfew names the district and Low Town (%s)" % gazette.proclamation)
	campaign.notice = 8
	raid_state.begin(&"shambles", "brenner", 702)
	report = campaign.finish_raid(true, 0, 0, false)
	_expect("Low Town" in report.gazette.proclamation, "a Low Town raid's Gazette doubles the patrols in Low Town (%s)" % report.gazette.proclamation)

	# The informants: the raid map shows the side rooms from the start. The weeks above roll
	# reprisals from a random seed, and one on the Shambles would suspend the informants.
	campaign.contested.clear()
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.district = &"shambles"
	raid.raid_seed = 808
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	await _frames(3)
	var maps: Array = raid.get_children().filter(func(n: Node) -> bool: return n.get_script() == load("res://scripts/ui/raid_map.gd"))
	var sides: Array = raid.layout.cells.filter(func(c: Dictionary) -> bool: return c.kind in ["quiet", "cache"]).map(func(c: Dictionary) -> Vector2i: return c.pos)
	_expect(maps.size() == 1 and not sides.is_empty() and sides.all(func(at: Vector2i) -> bool: return maps[0].glimpsed_cells().has(at)), "with the informants the map shows the side rooms from the start")
	campaign.services.erase(&"informants")
	_expect(maps.size() == 1 and sides.all(func(at: Vector2i) -> bool: return not maps[0].glimpsed_cells().has(at)), "without them the side rooms stay dark")
	raid.queue_free()
	await _frames(2)

	# Low Town's Named pieces: Sorn's apron, Vane's thimble, Dask's tallow stub.
	for district: StringName in [&"shambles", &"weavers_steps", &"candle_lane"]:
		_expect(ItemData.named_for(district) != &"", "%s's officer drops a Named piece" % district)
	items.reset()
	var health_before: float = campaign.crew_bonus("brenner").max_health
	items.spare.append(ItemData.gear(&"sorns_apron"))
	items.wear("brenner", items.spare.size() - 1)
	var bonus: Dictionary = campaign.crew_bonus("brenner")
	_expect(is_equal_approx(bonus.max_health, health_before + 30.0) and is_equal_approx(bonus.burn_taken_mult, 0.5), "Sorn's apron: 30 health, and burning hurts half as much (%s)" % [bonus.max_health])
	items.spare.append(ItemData.gear(&"dasks_tallow_stub"))
	items.wear("brenner", items.spare.size() - 1)
	raid_state.begin(&"candle_lane", "brenner", 900)
	raid = load("res://scenes/raid/raid.tscn").instantiate()
	raid.show_card = false
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	await _frames(3)
	_expect(is_equal_approx(raid.player.bind_heal, 50.0) and is_equal_approx(raid.player.get_meta(&"burn_taken", 1.0), 0.5),
		"in the raid, dressings heal 10 more and the apron halves the burning (%.0f, %.2f)" % [raid.player.bind_heal, raid.player.get_meta(&"burn_taken", 1.0)])
	raid_state.end()
	raid.queue_free()
	await _frames(2)
	items.spare.append(ItemData.gear(&"vanes_thimble"))
	items.wear("brenner", items.spare.size() - 1)
	var briefing: CanvasLayer = load("res://scripts/ui/raid_briefing.gd").new()
	root.add_child(briefing)
	briefing.open(&"candle_lane")
	await _frames(2)
	_expect(briefing._belt_slots() == ItemData.BELT_SLOTS + 1 and briefing._belt.size() == ItemData.BELT_SLOTS + 1, "Vane's thimble puts a fourth slot on the belt (%d)" % briefing._belt_slots())
	briefing.close()
	await _frames(2)
	return true


## Reprisals (docs/design.md "Reprisals"): the weekly chance and its seeded roll, the Notice and
## two-week rules, a contested district's Hold and suspended service, the Gazette's box and the
## report's lines, driving the Varn out, the City page and briefing, and saves before and after.
## The people break: warned first, then the campaign is lost, and the save keeps its ending.
func _breaking() -> bool:
	campaign.new_campaign()
	campaign.morale = 2
	campaign.notice = 10
	var report: Dictionary = campaign.lie_low()
	_expect(report.has("breaking") and not campaign.flags.has("ending"), "low spirits under heavy notice warn first (%s)" % report.get("breaking", ""))
	campaign.morale = 0
	campaign.notice = 10
	report = campaign.lie_low()
	_expect(campaign.flags.get("ending", "") == "broken" and not campaign.flags.has("trial_held"), "no spirit left under heavy notice breaks the uprising")
	_expect(campaign.load_game() and campaign.flags.get("ending", "") == "broken", "the save keeps its ending")
	var record: Array = campaign.campaign_record()
	_expect(record.size() == 8 and record[1][1] == "%d won, %d lost" % [int(campaign.flags.get("raids_won", 0)), int(campaign.flags.get("raids_lost", 0))],
		"the ending card has the campaign's record (%s)" % [record.slice(0, 3)])
	return true


## At high Notice the Commission hangs someone you know: once each, the people −1.
func _known_hangings() -> bool:
	var story: Node = root.get_node("Story")
	campaign.new_campaign()
	story.start_after_prologue()
	story.meet("smith")
	campaign.morale = 5
	campaign.notice = campaign.KNOWN_HANG_NOTICE - 1
	var report: Dictionary = campaign.lie_low()
	_expect(not report.has("hanged"), "below the threshold, strangers hang")
	campaign.notice = campaign.KNOWN_HANG_NOTICE + 1
	report = campaign.lie_low()
	_expect(report.get("hanged", &"") == &"col" and campaign.morale == 4 and "Col" in report.gazette.story
		and report.lines.any(func(l: String) -> bool: return "Col" in l), "at high Notice the smith's apprentice hangs (%s)" % report.get("hanged", ""))
	campaign.notice = campaign.KNOWN_HANG_NOTICE + 1
	report = campaign.lie_low()
	_expect(not report.has("hanged"), "nobody hangs twice")
	return true


## Jessen's last letter: once Nell has told the postern as it was, and Notice runs high or
## Brenner has told the stair as it was too, peace for Nell's name at the trial. Once only.
func _jessen_letter() -> bool:
	var story: Node = root.get_node("Story")
	campaign.new_campaign()
	story.start_after_prologue()
	campaign.notice = campaign.HEAVY_NOTICE
	var report: Dictionary = campaign.lie_low()
	_expect(not campaign.flags.has("jessen_letter"), "no letter before Nell's postern as it was")
	campaign.flags["flashback_postern_honest"] = true
	campaign.notice = 0
	report = campaign.lie_low()
	_expect(not campaign.flags.has("jessen_letter"), "nor at low Notice with only one memory told as it was")
	campaign.flags["flashback_keep_stair_honest"] = true
	report = campaign.lie_low()
	var letter: Array = report.get("news", []).filter(func(n: Array) -> bool: return n[0] == "Jessen writes")
	_expect(letter.size() == 1 and "dock girl" in letter[0][1] and campaign.flags.has("jessen_letter")
		and report.lines.any(func(l: String) -> bool: return "Jessen" in l and "Name Nell" in l),
		"after the second memory told as it was, Jessen writes: Nell's name for a peace (%s)" % [letter])
	_expect(story.notes.get(&"jessen", []).size() == 1, "the letter is kept under Jessen in the journal")
	report = campaign.lie_low()
	_expect(not report.get("news", []).any(func(n: Array) -> bool: return n[0] == "Jessen writes"), "she writes it once")
	return true


## Tiers 3 and 4: each opens on two free districts below it, the Keep waits for the Outer Ward
## and the Treasury, the main quests follow, and the new services pay at the week's end.
func _upper_city() -> bool:
	var story: Node = root.get_node("Story")
	campaign.new_campaign()
	story.start_after_prologue()
	for id: StringName in DistrictData.in_tier(3) + DistrictData.in_tier(4):
		var data: Dictionary = DistrictData.get_district(id)
		_expect(campaign.district_state(id) == "locked" and data.has("sections") and load(data.card) is Texture2D
			and DistrictData.SERVICES.has(data.service), "%s is built, and shut at the start" % id)
	for id: StringName in [&"quays", &"tanners_row", &"shambles", &"candle_lane"]:
		campaign.hold[id] = 0
	campaign.lie_low()
	_expect(campaign.district_state(&"bourse") == "held" and story.is_active(&"terraces"), "two free Low Town districts open the Terraces and their quest")
	for id: StringName in [&"goldsmiths_walk", &"bourse"]:
		campaign.hold[id] = 0
	campaign.lie_low()
	_expect(story.is_done(&"terraces") and story.is_active(&"citadel"), "freeing the Bourse finishes the Terraces; the Citadel opens")
	_expect(campaign.district_state(&"outer_ward") == "held" and campaign.district_state(&"keep") == "locked", "the Keep waits for the Outer Ward and the Treasury")
	for id: StringName in [&"outer_ward", &"treasury"]:
		campaign.hold[id] = 0
		campaign.services.append(DistrictData.get_district(id).service)
	campaign.services.append(&"moneylender")
	_expect(campaign.district_state(&"keep") == "held", "then the Keep can be raided")
	var coin_before: int = campaign.coin
	var pots: int = root.get_node("Items").kit.get(&"fire_pot", 0)
	campaign.lie_low()
	_expect(campaign.coin >= coin_before + 50 and root.get_node("Items").kit.get(&"fire_pot", 0) == pots + 1,
		"the moneylender, the Treasury and the armoury pay at the week's end (%d → %d)" % [coin_before, campaign.coin])

	# Escalation: one more Varn per ambush at high Notice, and one more in the Citadel.
	campaign.difficulty = &"sergeant"
	campaign.notice = 2
	campaign.week = 1  # a quiet week: no curfew patrol on top
	_expect(campaign.raid_options(&"quays").extra_per_ambush == 0 and campaign.garrison_reason(&"quays") == "", "a quiet Waterside raid has its usual garrison")
	# The Tallow grudge: two of Mother Grist's lads in Waterside and Low Town, nowhere higher.
	campaign.flags["tallow_grudge"] = true
	_expect(campaign.raid_options(&"quays").tallow_toughs == 2 and campaign.raid_options(&"shambles").tallow_toughs == 2
		and campaign.raid_options(&"bourse").tallow_toughs == 0 and campaign.garrison_reason(&"quays").begins_with("Mother Grist"),
		"the Tallow grudge sends two lads into Waterside and Low Town raids, and the briefing says so")
	campaign.flags.erase("tallow_grudge")
	# The hunter: never below heavy Notice; at it, in some raids and the briefing says so; killed,
	# Notice falls by two and he's gone for good.
	var seen := []
	for w in range(2, 12):
		campaign.week = w
		if campaign.hunter_comes(&"shambles"):
			seen.append(w)
	_expect(seen.is_empty(), "no hunter below heavy Notice")
	campaign.notice = campaign.HEAVY_NOTICE
	for w in range(2, 22):
		campaign.week = w
		if campaign.hunter_comes(&"shambles"):
			seen.append(w)
	_expect(seen.size() > 3 and seen.size() < 17, "at heavy Notice the hunter comes to about half the raids (%d of 20)" % seen.size())
	campaign.week = seen[0]
	_expect(campaign.raid_options(&"shambles").hunter and "Inquirer Morrow" in campaign.garrison_reason(&"shambles"), "the briefing warns of the hunter")
	var raid_node: Node = root.get_node("Raid")
	raid_node.begin(&"shambles", "brenner", 5)
	raid_node.hunter = raid_node.HUNTER_MET
	raid_node.prisoner_freed = true  # and a prisoner cut loose on it: the people hear
	raid_node.side = &"crates"  # and its side goal done: 20 coin
	raid_node.side_done = true
	var side_coin_was: int = campaign.coin
	var hunted_report: Dictionary = campaign.finish_raid(true, 0, 0, false)
	_expect(hunted_report.get("prisoner", "") != "", "a prisoner cut loose on a won raid gets home (the people +1)")
	_expect(hunted_report.get("side", "").begins_with("Smash every crate") and campaign.coin >= side_coin_was + 20, "a side goal done pays its reward")
	var goals := {}
	for w in range(2, 30):
		campaign.week = w
		goals[campaign.side_goal(&"quays")] = true
		_expect(campaign.side_goal(&"quays") != &"elite", "no elite goal in the Waterside, where elites are rare")
	_expect(goals.size() == 3, "the side goals vary by week (%s)" % [goals.keys()])
	_expect(campaign.hunter_marks() == 1 and hunted_report.hunter.contains("harder"), "he lives through a raid and remembers it")
	campaign.week = seen[1] if seen.size() > 1 else seen[0]
	var notice_before: int = campaign.notice
	raid_node.begin(&"shambles", "brenner", 6)
	raid_node.hunter = raid_node.HUNTER_KILLED
	campaign.finish_raid(true, 0, 0, false)
	_expect(campaign.notice == notice_before + 1 - campaign.HUNTER_KILL_NOTICE and not campaign.hunter_comes(&"shambles"),
		"killing him takes two off Notice and he never comes again")
	campaign.flags.erase("hunter_dead")
	campaign.flags.erase("hunter_marks")
	campaign.notice = 2
	campaign.week = 1
	_expect(campaign.raid_options(&"keep").extra_per_ambush == 2 and campaign.raid_options(&"bourse").extra_per_ambush == 1
		and campaign.raid_options(&"shambles").extra_per_ambush == 1, "the Citadel adds two per ambush, the Terraces and Low Town one")
	campaign.notice = campaign.HEAVY_NOTICE
	_expect(campaign.raid_options(&"keep").extra_per_ambush == 3 and campaign.garrison_reason(&"keep").begins_with("the Varn are hunting you"),
		"high Notice adds another, and the briefing says why (%s)" % campaign.garrison_reason(&"keep"))
	return true


func _reprisals() -> bool:
	var data := load("res://scripts/story/faction_data.gd")
	var districts := load("res://scripts/raid/district_data.gd")
	# 10% + 3% a point of Notice − 4% a point of the people's spirits, never below 0, and
	# nothing at all below Notice 3.
	for case: Array in [[3, 3, 0.07], [6, 4, 0.12], [10, 0, 0.40], [5, 1, 0.21], [3, 10, 0.0], [2, 0, 0.0], [0, 0, 0.0]]:
		var chance: float = data.reprisal_chance(case[0], case[1])
		_expect(is_equal_approx(chance, case[2]), "the reprisal chance at Notice %d and the people %d is %.2f (%.3f)" % [case[0], case[1], case[2], chance])

	campaign.new_campaign()
	_expect(campaign.rng_seed > 0 and campaign.contested.is_empty() and campaign.influence_of(&"council") == 0, "a new campaign starts with a seed and nothing contested")
	for id: StringName in [&"quays", &"saltmarket", &"tanners_row"]:
		campaign.hold[id] = 0
	campaign.services.append_array([&"smith", &"fence", &"apothecary"] as Array[StringName])
	campaign.notice = 10
	campaign.morale = 0
	campaign.week = 12
	campaign.rng_seed = 4242

	# The roll is the campaign's seed mixed with the week: the same every time, and the same as
	# rolling it by hand.
	var first: Array[StringName] = campaign.roll_reprisals()
	_expect(first == campaign.roll_reprisals(), "the same seed and week roll the same reprisals")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([4242, 12])
	var by_hand: Array[StringName] = []
	for id: StringName in districts.DISTRICTS:
		if rng.randf() < 0.40 and campaign.is_free(id):
			by_hand.append(id)
	_expect(first == by_hand, "the roll is each free district's draw from the seeded week (%s, by hand %s)" % [first, by_hand])
	var hits := 0
	var differs := false
	for w in range(20, 80):
		campaign.week = w
		var rolled: Array[StringName] = campaign.roll_reprisals()
		hits += rolled.size()
		differs = differs or rolled != first
	_expect(differs and hits > 30 and hits < 110, "each week rolls afresh, about 40%% of the time at Notice 10 (%d hits in 180 rolls)" % hits)
	campaign.notice = 2
	var quiet := true
	for w in range(20, 80):
		campaign.week = w
		quiet = quiet and campaign.roll_reprisals().is_empty()
	_expect(quiet, "nothing rolls below Notice 3")

	# Two weeks' grace after a district is freed.
	campaign.notice = 10
	var safe := true
	var hit_after := false
	for w in range(20, 80):
		campaign.week = w
		campaign.freed_week[&"quays"] = w - 1
		safe = safe and not campaign.roll_reprisals().has(&"quays")
		campaign.freed_week[&"quays"] = w - 2
		hit_after = hit_after or campaign.roll_reprisals().has(&"quays")
	_expect(safe, "a district freed last week is safe")
	_expect(hit_after, "two weeks on, it can be hit")
	campaign.freed_week.clear()

	# A reprisal: Hold 1, contested, its service suspended, the people lose heart.
	campaign.week = 9
	campaign.morale = 4
	campaign.reprisal(&"quays")
	_expect(campaign.hold[&"quays"] == 1 and campaign.district_state(&"quays") == "contested" and not campaign.is_free(&"quays"), "a reprisal puts the Quays back to Hold 1, contested")
	_expect(not campaign.has_service(&"smith") and campaign.has_service(&"fence") and campaign.services.has(&"smith"), "it suspends the smith, and only the smith")
	campaign.coin = 500
	_expect(not campaign.smith_upgrade("brenner") and campaign.coin == 500, "the smith can't work while the Quays are contested")
	_expect(campaign.morale == 3, "a reprisal costs the people 1 (%d)" % campaign.morale)
	_expect(campaign.tier_open(2), "a reprisal doesn't close Low Town again")
	_expect(campaign.contested_since(&"quays") == 9, "the City page knows the week the Varn came back")

	# The City page in pick mode: the contested Quays first, Drive them out, the legend.
	var journal: CanvasLayer = load("res://scripts/ui/journal.gd").new()
	root.add_child(journal)
	journal.open("City", true)
	var picked := []
	journal.district_picked.connect(func(id: StringName) -> void: picked.append(id))
	await _frames(2)
	var labels: String = _all_words(journal)
	_expect("The Varn came back for the Quays' warehouses in week 9. The smith's forge is cold until you drive them out." in labels, "the City page says what was lost (%s)" % labels)
	_expect("Contested: the Varn came back" in labels and "the people's spirits run low" in labels, "the City page's legend and warning read right")
	var drive: Array = journal.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return "Drive them out" in _words(b))
	_expect(drive.size() == 1, "a contested district offers to drive them out")
	if drive.size() == 1:
		drive[0].emit_signal("pressed")
	await _frames(2)
	_expect(picked == [&"quays"], "Drive them out opens the usual briefing for the Quays")
	if is_instance_valid(journal):
		journal.close()
	var briefing: CanvasLayer = load("res://scripts/ui/raid_briefing.gd").new()
	root.add_child(briefing)
	briefing.open(&"quays")
	await _frames(2)
	_expect("Win here and the smith's forge is lit again." in _all_words(briefing), "the briefing says what driving them out wins back")
	# Going quiet needs the Tallow deal: without it the button is dead and the briefing says why.
	var deals_were: Dictionary = campaign.deals.duplicate()
	campaign.deals.erase(&"tallow")
	briefing.toggle_quiet()
	_expect(not briefing._quiet and briefing._quiet_button.disabled and "a deal with Mother Grist" in briefing._quiet_line.text,
		"without the Tallow deal there's no going quiet, and the briefing says so (%s)" % briefing._quiet_line.text)
	briefing.close()
	await _frames(2)
	campaign.deals[&"tallow"] = campaign.week
	briefing = load("res://scripts/ui/raid_briefing.gd").new()
	root.add_child(briefing)
	briefing.open(&"quays")
	await _frames(2)
	briefing.toggle_quiet()
	_expect(briefing._quiet and not briefing._quiet_button.disabled, "with the Tallow deal the briefing can go quiet")
	briefing.close()
	await _frames(2)
	campaign.deals = deals_were

	# A real week's end that rolls a reprisal on Saltmarket: the Gazette's box, the bread line,
	# and the quiet week's news.
	campaign.morale = 2
	var seed := _seed_hitting([&"saltmarket"], 10, 6)
	_expect(seed > 0, "a seed turns up that takes back Saltmarket in week 10")
	campaign.rng_seed = seed
	campaign.week = 9
	campaign.notice = 7  # lying low takes it to 6
	var report: Dictionary = campaign.lie_low()
	_expect(campaign.is_contested(&"saltmarket") and campaign.contested_since(&"saltmarket") == 10 and campaign.morale == 1, "the week's end takes back Saltmarket and costs the people 1")
	_expect(report.gazette.get("reprisal", {}).get("title", "") == "Reprisal in Saltmarket"
		and "A Varn company has retaken the Saltmarket salt sheds ‘to restore order’." in report.gazette.reprisal.text, "the Gazette boxes the reprisal (%s)" % [report.gazette.get("reprisal")])
	_expect(report.gazette.rumours.size() == 3 and report.gazette.rumours.has(data.contested_rumour(&"saltmarket")) and report.gazette.rumours.has(data.contested_rumour(&"quays")), "the bread line talks about both contested districts (%s)" % [report.gazette.rumours])
	_expect(report.lines.has("The Varn came back for the salt sheds. The fence won't buy a thing until you drive them out. The people: −1."), "the quiet week's news reports it (%s)" % [report.lines])
	var paper: CanvasLayer = load("res://scripts/ui/gazette.gd").new()
	root.add_child(paper)
	paper.open(report.gazette)
	await _frames(2)
	_expect("Reprisal in Saltmarket" in _all_words(paper), "the Gazette shows the boxed notice")
	paper.close()
	await _frames(2)

	# Driving them out: an ordinary raid, won. Hold 0, the fence back, the people +1, no second
	# unlock, and the grace starts again.
	raid_state.begin(&"saltmarket", "brenner", 301)
	campaign.crew.brenner.wounded = 0
	campaign.notice = 0  # so no new reprisal muddles the week's end
	var morale_before: int = campaign.morale
	report = campaign.finish_raid(true, 20, 0, false)
	_expect(report.get("driven_out", false) and campaign.hold[&"saltmarket"] == 0 and not campaign.is_contested(&"saltmarket") and campaign.has_service(&"fence"), "winning drives the Varn out and brings the fence back")
	_expect(campaign.morale == morale_before + 1, "driving them out lifts the people (%d → %d)" % [morale_before, campaign.morale])
	_expect(campaign.services.count(&"fence") == 1, "there's no second unlock")
	_expect(campaign.freed_week.get(&"saltmarket", 0) == report.week_from, "its grace from reprisals starts again")
	var page: CanvasLayer = load("res://scripts/ui/raid_report.gd").new()
	root.add_child(page)
	page.open(report)
	await _frames(2)
	_expect("The Varn are driven out of Saltmarket. The fence is buying again." in _all_words(page), "the report says they're driven out")
	page.close()
	await _frames(2)

	# A quiet raid leaves the Commission nothing to count.
	raid_state.begin(&"quays", "brenner", 303)
	raid_state.quiet = true
	var notice_was: int = campaign.notice
	campaign.finish_raid(false, 0, 0, false)
	_expect(campaign.notice == notice_was, "a quiet raid adds no Notice")

	# A lost raid on the contested Quays leaves them there.
	raid_state.begin(&"quays", "brenner", 302)
	campaign.notice = 0
	report = campaign.finish_raid(false, 0, 0, false)
	_expect(report.get("contested", false) and campaign.hold[&"quays"] == 1 and campaign.is_contested(&"quays"), "a lost raid leaves the Quays contested")
	page = load("res://scripts/ui/raid_report.gd").new()
	root.add_child(page)
	page.open(report)
	await _frames(2)
	_expect("The Varn still hold the Quays' warehouses." in _all_words(page), "the report says the Varn still hold them")
	page.close()
	await _frames(2)

	# The Council sells you out once, while the people's spirits run high: where you freed last.
	campaign.hold[&"saltmarket"] = 0
	campaign.freed_week[&"saltmarket"] = campaign.week
	campaign.contested.erase(&"saltmarket")
	campaign.flags.erase("council_sold_out")
	campaign.morale = campaign.COUNCIL_SELLS_AT - 1
	var sold: Dictionary = {"gazette": {"rumours": []}}
	_expect(campaign._council_sells_out(sold).is_empty(), "the Council keeps faith while the people are only middling")
	campaign.morale = campaign.COUNCIL_SELLS_AT
	var sold_news: Array = campaign._council_sells_out(sold)
	_expect(sold_news.size() == 1 and campaign.is_contested(&"saltmarket") and campaign.hold[&"saltmarket"] == 1
		and campaign.morale == campaign.COUNCIL_SELLS_AT - 1, "with the people stirred up, Coss sells out Saltmarket, freed last")
	_expect(not sold.gazette.get("reprisal", {}).is_empty() and "Council paper" in str(sold.gazette.rumours), "the Gazette has the notice and the rumour")
	campaign.morale = 10
	_expect(campaign._council_sells_out(sold).is_empty(), "only once")
	campaign.contested.erase(&"saltmarket")
	campaign.hold[&"saltmarket"] = 0

	# Saves keep all of it; a version 3 save loads with none of it and a fresh seed.
	campaign.influence[&"council"] = 2
	campaign.deals[&"stipend"] = 5
	campaign.envoys[&"coss"] = -1
	var standing := var_to_str([campaign.contested, campaign.freed_week, campaign.influence, campaign.deals, campaign.envoys, campaign.rng_seed])
	campaign.save_game()
	campaign.new_campaign()
	_expect(campaign.load_game() and var_to_str([campaign.contested, campaign.freed_week, campaign.influence, campaign.deals, campaign.envoys, campaign.rng_seed]) == standing,
		"reprisals and factions round-trip through the save")
	var save_path: String = campaign.save_path
	campaign.save_path = "user://test_save_v3.json"
	var old := FileAccess.open(campaign.save_path, FileAccess.WRITE)
	old.store_string(JSON.stringify({"version": 3, "week": 7, "coin": 60, "notice": 4, "morale": 3,
		"hold": {"quays": 0, "saltmarket": 0, "tanners_row": 2}, "services": ["smith", "fence"], "flags": {},
		"crew": {"brenner": {"name": "Hask Brenner", "level": 2, "xp": 10, "wounded": 0, "skills": [], "flashbacks": 0}},
		"last_report": {}, "story": {}, "difficulty": "sergeant", "items": {}}))
	old.close()
	_expect(campaign.load_game(), "a version 3 save still loads")
	_expect(campaign.week == 7 and campaign.hold[&"quays"] == 0 and campaign.has_service(&"fence"), "the version 3 campaign comes through")
	_expect(campaign.contested.is_empty() and campaign.influence_of(&"council") == 0 and campaign.influence_of(&"tallow") == 0
		and campaign.deals.is_empty() and campaign.envoys.is_empty() and campaign.rng_seed > 0, "it starts with nothing contested, influence 0 and a seed")
	campaign.save_game()
	var upgraded: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(campaign.save_path))
	_expect(int(upgraded.version) == 4 and upgraded.has("contested") and upgraded.has("influence") and int(upgraded.rng_seed) == campaign.rng_seed, "it saves again as version 4")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	campaign.save_path = save_path
	return true


## The city reacts to the uprising: freed and contested districts' notice boards carry the
## broadsheet, and the Gazette reports the raid's deeds (the gallows, the informer, a prisoner,
## a district freed and its officer, Morrow) in the Commission's voice and the bread line's.
func _city_reacts() -> bool:
	campaign.new_campaign()
	campaign.morale = 10
	var world: GDScript = load("res://scripts/raid/world_things.gd")
	var sheets: Dictionary = world.BROADSHEETS
	var said: String = world.broadsheet(&"quays", 5)
	_expect(said == world.broadsheet(&"quays", 5), "a board's broadsheet comes from the raid's seed")
	campaign.hold[&"quays"] = 0
	said = world.broadsheet(&"quays", 5)
	_expect("in a dozen hands" in said and sheets[1].written.any(func(l: String) -> bool: return l in said),
		"a freed district without the printer has the people's own words (%s)" % said)
	campaign.services.append(&"printer")
	said = world.broadsheet(&"quays", 5)
	_expect("broadsheet" in said and sheets[1].printed.any(func(l: String) -> bool: return l in said),
		"with the printer working, the board has his broadsheet (%s)" % said)
	campaign.contested[&"weavers_steps"] = campaign.week
	said = world.broadsheet(&"weavers_steps", 5)
	_expect("still there" in said and sheets[2].written.any(func(l: String) -> bool: return l in said),
		"a contested Weavers' Steps suspends the printer, and the Varn have scraped at the people's words (%s)" % said)
	campaign.contested.clear()
	campaign.services.clear()

	var finish := func(district: StringName, job: Dictionary, won: bool) -> Dictionary:
		campaign.hold[district] = 2
		campaign.notice = 0
		raid_state.begin(district, "brenner", 6263)
		raid_state.job = job.duplicate(true)
		return campaign.finish_raid(won, 0, 0, false)
	# The gallows lost: the Commission's headline, and the bread line on the bodies left up.
	var gallows := {"kind": "gallows", "district": &"saltmarket", "condemned": ["Agna Pruett", "Tobin Shaw", "Cuddy Marl"],
		"who": ["a widow", "a porter", "a net-mender"], "saved": [], "place": "the salt gallows", "crime": "for salt debts"}
	var report: Dictionary = finish.call(&"saltmarket", gallows, false)
	_expect(report.gazette.headline == "Three hanged at the salt gallows"
		and report.gazette.rumours.any(func(r: String) -> bool: return "for the crows" in r and "Cuddy Marl" in r),
		"a lost gallows: the paper's headline, and the bread line talks of the bodies left up (%s)" % [report.gazette.rumours])
	# The informer: hanged, run off, or kept.
	var informer := {"kind": "collaborator", "district": &"candle_lane", "informer": "Hobb Tarrant", "trade": "chandler", "hang_from": "his own sign"}
	report = finish.call(&"candle_lane", informer.merged({"choice": "hang"}), true)
	_expect(report.gazette.briefs.size() == 1 and "Hobb Tarrant, a chandler and a loyal subject" in report.gazette.briefs[0]
		and report.gazette.rumours.any(func(r: String) -> bool: return "Hobb Tarrant" in r and "his own sign" in r),
		"the informer hanged: the Commission calls it murder, the bread line doesn't look up (%s, %s)" % [report.gazette.briefs, report.gazette.rumours])
	report = finish.call(&"candle_lane", informer.merged({"choice": "run"}), true)
	_expect(report.gazette.briefs.size() == 1 and "thanks Hobb Tarrant, a chandler of Candle Lane" in report.gazette.briefs[0],
		"the informer run off: the Commission thanks him in print (%s)" % [report.gazette.briefs])
	report = finish.call(&"candle_lane", informer.merged({"choice": "keep"}), true)
	_expect(report.gazette.briefs.is_empty() and report.gazette.rumours.any(func(r: String) -> bool: return "generous with his neighbours" in r),
		"the informer kept: the paper says nothing, and the bread line notices (%s)" % [report.gazette.briefs])
	# Bread handed out.
	report = finish.call(&"shambles", {"kind": "bread", "district": &"shambles", "opened": 3}, true)
	_expect(report.gazette.briefs.size() == 1 and "Crown stores in the Shambles" in report.gazette.briefs[0], "bread handed out: the Commission's notice (%s)" % [report.gazette.briefs])
	# The Quays freed with a prisoner cut loose: Strand's death, and the prisoner home.
	raid_state.begin(&"quays", "brenner", 77)
	raid_state.prisoner_freed = true
	campaign.hold[&"quays"] = 1
	campaign.notice = 0
	report = campaign.finish_raid(true, 0, 0, false)
	_expect(report.gazette.briefs.size() == 1 and "Captain Ebbe Strand has been recalled with honours" in report.gazette.briefs[0],
		"a district freed: the Commission says its officer was recalled (%s)" % [report.gazette.briefs])
	_expect(report.gazette.rumours.any(func(r: String) -> bool: return "not the right number" in r)
		and report.gazette.rumours.any(func(r: String) -> bool: return "chained up in the Quays" in r),
		"the bread line has Strand's last words and the prisoner home (%s)" % [report.gazette.rumours])
	# The paper shows its notice, and the bread line gives it the third rumour's room.
	var paper: CanvasLayer = load("res://scripts/ui/gazette.gd").new()
	root.add_child(paper)
	paper.open(report.gazette)
	await _frames(2)
	var words := _all_words(paper)
	_expect("Captain Ebbe Strand has been recalled" in words and words.count("chained up in the Quays") + words.count("not the right number") == 2,
		"the Gazette prints the notice and two rumours")
	paper.close()
	await _frames(2)
	# Morrow killed: the Commission's notice of it leads.
	raid_state.begin(&"saltmarket", "brenner", 78)
	raid_state.hunter = raid_state.HUNTER_KILLED
	campaign.hold[&"saltmarket"] = 2
	report = campaign.finish_raid(true, 0, 0, false)
	_expect(report.gazette.briefs.size() == 1 and "Inquirer Morrow has died" in report.gazette.briefs[0] and not report.has("hunter_killed"),
		"Morrow killed: the Commission prints his death (%s)" % [report.gazette.briefs])
	raid_state.end()
	campaign.new_campaign()
	return true


## A reprisal seed for the tests: one whose roll in `week` takes back exactly `hits`, at Varn
## Notice `notice` and the campaign's morale. 0 if none turns up.
func _seed_hitting(hits: Array, week: int, notice: int) -> int:
	var week_was: int = campaign.week
	var notice_was: int = campaign.notice
	campaign.week = week
	campaign.notice = notice
	var found := 0
	for candidate in range(1, 5000):
		campaign.rng_seed = candidate
		if campaign.roll_reprisals() == Array(hits, TYPE_STRING_NAME, &"", null):
			found = candidate
			break
	campaign.week = week_was
	campaign.notice = notice_was
	return found


## Every label's words under a node, for checking what a screen says.
func _all_words(node: Node) -> String:
	var words := ""
	for label in node.find_children("*", "Label", true, false):
		words += label.text + " | "
	return words


## The enemies' wind-up scale, looked up at run time: naming EnemyBase in this script would
## compile it before the autoloads it uses exist.
func _windup_mult() -> float:
	return load("res://scripts/enemies/enemy_base.gd").windup_mult


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


## " (first difference at line n: a | b)" for two texts, or "" when they match.
func _first_difference(a: String, b: String) -> String:
	var la := a.split("\n")
	var lb := b.split("\n")
	for i in maxi(la.size(), lb.size()):
		var x := la[i] if i < la.size() else "<end>"
		var y := lb[i] if i < lb.size() else "<end>"
		if x != y:
			return " (first difference at line %d: %s | %s)" % [i + 1, x.strip_edges(), y.strip_edges()]
	return ""


func _frames(count: int) -> void:
	for i in count:
		await process_frame
