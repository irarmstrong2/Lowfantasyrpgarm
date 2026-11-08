extends SceneTree
## Headless checks for the campaign layer: Hold and flips, services, experience, wounds,
## the smith, saving, the hub, Pell's dialogue, and raid loadout/Advantages.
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
	_expect(campaign.tier_open(1) and not campaign.tier_open(2), "only the Waterside starts open")
	_expect(campaign.district_state(&"quays") == "held", "the Quays start held")
	_expect(campaign.district_state(&"shambles") == "locked", "Low Town starts locked")

	# Three wins free the Quays and bring the smith.
	for i in 3:
		raid_state.begin(&"quays", "brenner", 100 + i)
		campaign.finish_raid(true, 30, 2, false)
	var brenner: Dictionary = campaign.crew.brenner
	_expect(campaign.hold[&"quays"] == 0 and campaign.is_free(&"quays"), "the Quays flip after three wins (hold %d)" % campaign.hold[&"quays"])
	_expect(campaign.has_service(&"smith"), "freeing the Quays unlocks the smith")
	_expect(campaign.coin == 90 and campaign.week == 4, "coin and weeks add up (coin %d, week %d)" % [campaign.coin, campaign.week])
	_expect(brenner.level == 3, "360 experience takes Brenner to level 3 (level %d, xp %d)" % [brenner.level, brenner.xp])
	_expect(campaign.notice == 3, "each raid raises Varn Notice")

	_expect(campaign.smith_upgrade("brenner") and brenner.weapon_tier == 1 and campaign.coin == 50, "the smith reforges for 40 coin")
	var bonus: Dictionary = campaign.crew_bonus("brenner")
	_expect(is_equal_approx(bonus.max_health, 108.0) and is_equal_approx(bonus.damage_mult, 1.04 * 1.12), "crew bonus reflects level and weapon (%s)" % [bonus])
	_expect(campaign.dressings_for_raid() == 2, "two dressings per raid without the apothecary")

	# A failed raid wounds; quiet weeks heal.
	raid_state.begin(&"saltmarket", "brenner", 200)
	campaign.finish_raid(false, 50, 0, false)
	_expect(campaign.hold[&"saltmarket"] == 3 and campaign.coin == 50, "a failed raid changes no Hold and loses its loot")
	_expect(brenner.wounded == 2 and campaign.available_crew().is_empty(), "failure leaves Brenner out for two raids")
	campaign.lie_low()
	campaign.lie_low()
	_expect(campaign.available_crew() == ["brenner"], "two quiet weeks heal him")

	campaign.services.append(&"apothecary")
	_expect(campaign.dressings_for_raid() == 3, "the apothecary adds a third dressing")
	campaign.services.erase(&"apothecary")

	# Tier 2 opens once two Waterside districts are free.
	campaign.hold[&"saltmarket"] = 0
	_expect(campaign.tier_open(2), "two free Waterside districts open Low Town")

	# Save round trip.
	campaign.save_game()
	var before := var_to_str([campaign.week, campaign.coin, campaign.notice, campaign.hold, campaign.services, campaign.crew])
	campaign.new_campaign()
	_expect(campaign.load_game(), "the save loads")
	var after := var_to_str([campaign.week, campaign.coin, campaign.notice, campaign.hold, campaign.services, campaign.crew])
	_expect(before == after, "the save round-trips")

	await _dialogue()
	await _hub()
	await _raid_loadout()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty():
		print("CAMPAIGN TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _dialogue() -> void:
	var manager := root.get_node("DialogueManager")
	var line = await manager.get_next_dialogue_line(load("res://dialogue/pell.dialogue"), "start")
	_expect(line != null and line.character == "Pell" and line.text.length() > 10, "Pell's dialogue loads and speaks")


func _hub() -> void:
	var hub: Node3D = load("res://scenes/old_baths.tscn").instantiate()
	root.add_child(hub)
	await _frames(5)
	_expect(hub.stations.has(&"map") and hub.stations.has(&"pell") and hub.stations.has(&"smith"), "the hub has its map, Pell and (now) the smith")
	hub.ui.close()
	hub.ui.show_city_map()
	await _frames(2)
	var buttons: Array = hub.ui.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return "\n" in b.text)
	_expect(buttons.size() == 12, "the city map shows all twelve districts (%d)" % buttons.size())
	hub.ui.close()
	hub.queue_free()
	await _frames(2)


func _raid_loadout() -> void:
	raid_state.begin(&"tanners_row", "brenner", 777)
	var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
	raid.finished.connect(func(_won: bool) -> void: pass)
	root.add_child(raid)
	await _frames(3)
	var player: CharacterBody3D = raid.player
	_expect(raid.district == &"tanners_row" and raid.raid_seed == 777, "the raid takes its district and seed from the run")
	_expect(is_equal_approx(player.max_health, 108.0), "the crew member's health carries into the raid (%.0f)" % player.max_health)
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


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
