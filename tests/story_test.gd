extends SceneTree
## Headless checks for the Story system: the quest chain from the prologue to the smith,
## live raid counts, rewards, markers, evidence, tips and saving.
## Run: godot --headless --path . -s res://tests/story_test.gd

var failures: Array[String] = []
var story: Node
var campaign: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	campaign = root.get_node("Campaign")
	campaign.save_path = "user://test_story_save.json"
	story = root.get_node_or_null("Story")
	if story == null:
		story = load("res://scripts/autoload/story.gd").new()
		root.add_child(story)
	campaign.new_campaign()
	story.reset()
	_check_data()

	# The prologue's flags carry Thursday through and hand over A Roof Over Us.
	story.start_quest(&"thursday")
	_expect(story.tracker_entries()[0].step == "Get out of your cell", "Thursday starts at the cell")
	story.set_flag("prologue_cell")
	story.set_flag("prologue_case_file")
	story.set_flag("prologue_done")
	_expect(story.is_done(&"thursday") and story.is_active(&"roof"), "the prologue's flags finish Thursday and start the next quest")
	_expect(story.business_with("pell") == "new", "Pell is marked with new business on arrival")

	# Talking to Pell finishes the arrival and hands over Bread and Stores, already past its first step.
	story.talked_to("pell")
	_expect(story.is_done(&"roof") and story.is_step(&"bread_and_stores", 1), "talking to Pell hands over Bread and Stores at its second step")
	_expect(story.tracked == &"bread_and_stores", "the new main quest is tracked")

	# Stores count live during a Quays raid; other districts don't count.
	story.begin_raid_tracking(&"saltmarket")
	story.store_fired()
	_expect(story.step_progress(&"bread_and_stores") == Vector2i(0, 3), "stores in Saltmarket don't count for the Quays")
	story.raid_finished(&"saltmarket", true)
	story.begin_raid_tracking(&"quays")
	story.store_fired()
	story.store_fired()
	_expect(story.step_progress(&"bread_and_stores") == Vector2i(2, 3), "stores count live during a Quays raid (%s)" % story.step_progress(&"bread_and_stores"))
	var updates: Array = story.raid_finished(&"quays", false)
	_expect(story.step_progress(&"bread_and_stores") == Vector2i(2, 3), "a lost raid still keeps the stores it burned")
	_expect(updates == [["main", "Bread and Stores", "Fire the Varn stores on a raid in the Quays  (2 / 3)"]], "the raid report counts the stores (%s)" % [updates])
	story.begin_raid_tracking(&"quays")
	story.store_fired()
	_expect(story.is_step(&"bread_and_stores", 2), "the third store moves the quest on mid-raid")
	updates = story.raid_finished(&"quays", true)
	_expect(updates == [["main", "Bread and Stores", "Tell Pell it's done"]], "the raid report shows the next step (%s)" % [updates])
	_expect(story.business_with("pell") == "turn_in", "Pell is marked to hand in")

	var coin_before: int = campaign.coin
	story.talked_to("pell")
	_expect(story.is_done(&"bread_and_stores") and campaign.coin == coin_before + 40, "handing in pays 40 coin")
	_expect(story.is_active(&"free_quays") and story.is_active(&"pells_flour"), "the next main quest and Pell's errand start")

	# Freeing the Quays is checked against the campaign; then the smith.
	campaign.hold[&"quays"] = 0
	story.set_flag("anything")
	_expect(story.is_step(&"free_quays", 1), "a free Quays moves Free the Quays on")
	_expect(story.business_with("smith") == "new", "the smith has new business")
	story.talked_to("smith")
	_expect(story.is_done(&"free_quays") and story.is_active(&"smiths_price") and story.is_active(&"pens"), "the smith hands over The Smith's Price and the pens")

	# The smith's price: one shock trooper, then the steel.
	story.begin_raid_tracking(&"tanners_row")
	story.enemy_killed("footman")
	_expect(story.is_step(&"smiths_price", 0), "a footman isn't Varn steel")
	story.enemy_killed("shock_trooper")
	story.raid_finished(&"tanners_row", false)
	_expect(story.is_step(&"smiths_price", 1), "a shock trooper's axe counts")
	var items: Node = root.get_node("Items")
	var tier_before: int = items.wearing("brenner").weapon.tier
	story.talked_to("smith")
	_expect(items.wearing("brenner").weapon.tier == tier_before + 1, "the smith's reward is a free reforge")

	# Pell's flour needs a won raid in Saltmarket.
	story.raid_finished(&"saltmarket", false)
	_expect(story.is_step(&"pells_flour", 0), "a lost raid doesn't count as won")
	story.raid_finished(&"saltmarket", true)
	_expect(story.is_step(&"pells_flour", 1), "a won Saltmarket raid moves Pell's Flour on")

	# A Name in the Pens: Saltmarket's raids get the pens job until the prisoners are out.
	_expect(story.job_in(&"saltmarket") == {"quest": &"pens", "objective": "pens"}, "the pens quest gives Saltmarket the pens job (%s)" % [story.job_in(&"saltmarket")])
	_expect(story.job_in(&"quays").is_empty(), "other districts keep the stores")
	story.begin_raid_tracking(&"saltmarket")
	story.set_live_step(&"pens", "Break the locks on the pens", "1 / 3")
	var pens_line: Array = story.tracker_entries().filter(func(e: Dictionary) -> bool: return e.id == &"pens")
	_expect(pens_line.size() == 1 and pens_line[0].step == "Break the locks on the pens" and pens_line[0].progress == "1 / 3", "the tracker shows the pens job live (%s)" % [pens_line])
	story.set_flag("pens_freed")
	_expect(story.is_step(&"pens", 1) and story.job_in(&"saltmarket").is_empty(), "freeing the prisoners ends the pens job")
	story.raid_finished(&"saltmarket", true)
	_expect(story.tracker_entries().all(func(e: Dictionary) -> bool: return e.step != "Break the locks on the pens"), "the live line goes when the raid ends")
	_expect(story.business_with("nell") == "new", "Nell has business at the Old Baths")
	var morale_before: int = campaign.morale
	story.talked_to("nell")
	_expect(story.is_done(&"pens") and campaign.morale == morale_before + 1, "talking to Nell finishes the pens and lifts morale")

	# Raiding a district that's already free (for a quest's job) doesn't lift morale twice.
	var raid_state: Node = root.get_node("Raid")
	campaign.hold[&"saltmarket"] = 0
	morale_before = campaign.morale
	raid_state.begin(&"saltmarket", "brenner", 77)
	var report: Dictionary = campaign.finish_raid(true, 0, 0, false)
	_expect(campaign.morale == morale_before and report.hold_after == 0, "a free district raided again keeps its morale (%d → %d)" % [morale_before, campaign.morale])

	# The keep stair: ready once the Commission's note, Brenner's account and Strand's roster are up.
	story.add_evidence("keep_stair")
	story.add_evidence("brenner_account")
	_expect(not story.flashback_ready(&"keep_stair"), "the keep stair waits for Strand's roster")
	story.add_evidence("duty_roster")
	_expect(story.flashback_ready(&"keep_stair") and story.flashbacks_ready().size() == 1 and story.flashbacks_ready()[0] == &"keep_stair", "Strand's roster opens the keep stair")
	var brenner: Dictionary = campaign.crew.brenner
	var skills := load("res://scripts/story/skill_data.gd")
	var level_before: int = brenner.level
	var points_before: int = skills.points(brenner.level, brenner.flashbacks, brenner.skills)
	var told: Dictionary = campaign.finish_flashback(&"keep_stair")
	var points_after: int = skills.points(brenner.level, brenner.flashbacks, brenner.skills)
	_expect(told.first and told.xp == 150 and brenner.flashbacks == 1 and story.flashback_done(&"keep_stair"), "the first telling gives 150 experience and a flashback (%s)" % [told])
	_expect(points_after - points_before == 1 + brenner.level - level_before, "the flashback gives a skill point (%d → %d)" % [points_before, points_after])
	told = campaign.finish_flashback(&"keep_stair")
	_expect(not told.first and told.xp == 0 and brenner.flashbacks == 1, "telling it again gives nothing more")

	# Evidence, notes and tips.
	var pinned: int = story.evidence.size()
	story.add_evidence("case_file")
	story.add_evidence("case_file")
	_expect(story.evidence.size() == pinned + 1, "evidence is only added once")
	story.remember("pell", "You told Pell you didn't open the gate.", true)
	_expect(story.notes[&"pell"].size() == 1 and story.notes[&"pell"][0].remembered, "notes keep what Pell will remember")
	_expect(story.show_tip(&"telegraph") and not story.show_tip(&"telegraph"), "tips show once")
	_expect(not story.show_tip(&"no_such_tip"), "unknown tips are ignored")

	# Save round trip.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(story.to_dict()))
	var before := var_to_str([story.quests, story.tracked, story.evidence, story.notes, story.tips_seen])
	story.reset()
	story.from_dict(saved)
	var after := var_to_str([story.quests, story.tracked, story.evidence, story.notes, story.tips_seen])
	_expect(before == after, "story state survives a save and load")

	# Skipping the prologue lands on Pell's arrival with the case file in hand.
	story.start_after_prologue()
	_expect(story.is_done(&"thursday") and story.is_step(&"roof", 0) and story.has_evidence("case_file"), "skipping the prologue starts at the Old Baths")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	if failures.is_empty():
		print("STORY TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


## The written content hangs together: every board tie, contradiction and memory names real
## evidence, and every quest job names a district.
func _check_data() -> void:
	var data := load("res://scripts/story/story_data.gd")
	for id: StringName in data.EVIDENCE:
		var tie: StringName = data.EVIDENCE[id].get("ties", &"")
		_expect(tie == &"" or data.EVIDENCE.has(tie), "%s ties to a card that exists" % id)
	for pair: Array in data.CONTRADICTIONS:
		_expect(data.EVIDENCE.has(pair[0]) and data.EVIDENCE.has(pair[1]), "contradiction %s names real cards" % [pair])
		_expect(pair.size() < 4 or data.FLASHBACKS.has(pair[3]), "contradiction %s names a real memory" % [pair])
	for id: StringName in data.FLASHBACKS:
		var memory: Dictionary = data.FLASHBACKS[id]
		_expect(memory.needs.all(func(need: StringName) -> bool: return data.EVIDENCE.has(need)), "memory %s needs only real cards" % id)
		_expect(ResourceLoader.exists(memory.scene), "memory %s has a scene" % id)
		for told: StringName in memory.get("needs_told", []):
			_expect(told != id and data.FLASHBACKS.has(told), "memory %s follows a real memory (%s)" % [id, told])
	for pair: Array in data.CONTRADICTIONS:
		_expect(pair.size() < 5 or pair[4] is Vector2, "contradiction %s places its stamp with a Vector2" % [pair])
	var districts := load("res://scripts/raid/district_data.gd")
	for id: StringName in data.QUESTS:
		for step: Dictionary in data.QUESTS[id].steps:
			if step.has("job"):
				_expect(districts.DISTRICTS.has(StringName(step.job.district)), "quest %s's job is in a real district" % id)


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)
