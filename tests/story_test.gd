extends SceneTree
## Headless checks for the Story system: the quest chain from the prologue to the smith, then
## Low Town's The Lad on the Stair (Pell, the cold cellar, Arlan's account), live raid counts,
## rewards, markers, evidence, tips and saving.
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

	# A script error would cut the checks short without failing one, so they report reaching the end.
	var finished = await _lad_on_stair(report)
	_expect(finished == true, "The Lad on the Stair checks ran to the end")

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


## The Lad on the Stair (Low Town's first main quest). By now the Quays and Saltmarket are free,
## so Low Town is open and the quest has started at Pell; `report` is the raid that opened it.
func _lad_on_stair(report: Dictionary) -> bool:
	_expect(campaign.tier_open(2) and story.is_step(&"lad_on_stair", 0), "Low Town opening starts The Lad on the Stair at Pell")
	_expect(report.quests.any(func(q: Array) -> bool: return q[1] == "The Lad on the Stair" and q[2].begins_with("new")), "the raid that opened Low Town reports the new quest (%s)" % [report.quests])
	_expect(story.business_with("pell") != "", "Pell has business")
	# Pell's news comes first, and hearing it leaves Pell's other business (the flour) waiting.
	_expect(story.is_step(&"pells_flour", 1), "Pell's Flour is waiting on Pell too")
	var said := await _talk_through("pell")
	_expect(not said.is_empty() and "Shambles" in said[0], "Pell starts with the news from the Shambles (%s)" % [said.slice(0, 1)])
	_expect(story.is_step(&"lad_on_stair", 1) and story.is_step(&"pells_flour", 1), "hearing Pell out moves only The Lad on the Stair on")
	_expect(story.job_in(&"shambles") == {"quest": &"lad_on_stair", "objective": "cold_cellar", "prisoners": ["arlan"]}, "the Shambles get the cold cellar job with Arlan in it (%s)" % [story.job_in(&"shambles")])
	_expect(story.job_in(&"weavers_steps").is_empty() and story.job_in(&"saltmarket").is_empty(), "other districts keep their jobs")
	# Freed on the raid (pens_job.gd sets the flag), he waits at the Old Baths.
	story.set_flag("arlan_freed")
	_expect(story.is_step(&"lad_on_stair", 2) and story.job_in(&"shambles").is_empty(), "freeing him ends the cellar job")
	_expect(story.business_with("arlan") == "new", "Arlan has business at the Old Baths")
	var morale_before: int = campaign.morale
	said = await _talk_through("arlan")
	_expect("Arlan: You told me to hold the stair. You said you'd fetch the others." in said, "Arlan knows Brenner and says so (%s)" % [said.slice(0, 4)])
	_expect(story.has_evidence(&"arlan_account") and story.met.has(&"arlan"), "his account goes up on the board")
	_expect(story.is_done(&"lad_on_stair") and campaign.morale == mini(morale_before + 1, 10), "talking to him finishes the quest and lifts morale")
	var pair: Array = StoryData.CONTRADICTIONS.filter(func(p: Array) -> bool: return p[1] == &"arlan_account")
	_expect(pair.size() == 1 and pair[0].slice(0, 3) == [&"brenner_account", &"arlan_account", "He wasn't there"] and story.has_evidence(pair[0][0]),
		"his account stamps Brenner's as a lie: he wasn't there (%s)" % [pair])
	said = await _talk_through("arlan")
	_expect(not said.is_empty() and not story.is_active(&"lad_on_stair"), "Arlan stays and talks after (%s)" % [said])
	# A save from before the quest (Low Town already open) starts it on loading.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(story.to_dict()))
	saved.quests.erase("lad_on_stair")
	story.from_dict(saved)
	_expect(story.is_step(&"lad_on_stair", 0), "an older save with Low Town open starts the quest on loading")
	saved.quests["lad_on_stair"] = {"state": "done", "step": 3, "count": 0, "week": 1}
	story.from_dict(saved)
	return true


## Plays a conversation through to its end, taking the first choice each time. Returns the
## lines as "Speaker: text".
func _talk_through(file: String) -> Array[String]:
	var manager: Node = root.get_node("DialogueManager")
	var resource: Resource = load("res://dialogue/%s.dialogue" % file)
	var said: Array[String] = []
	var line = await manager.get_next_dialogue_line(resource, "start")
	while line != null and said.size() < 80:
		said.append("%s: %s" % [line.character, line.text])
		var next_id: String = line.responses[0].next_id if not line.responses.is_empty() else line.next_id
		line = await manager.get_next_dialogue_line(resource, next_id)
	return said


## The written content hangs together: every board tie, contradiction and memory names real
## evidence, and every quest job names a district.
func _check_data() -> void:
	var data := load("res://scripts/story/story_data.gd")
	for id: StringName in data.EVIDENCE:
		var tie: StringName = data.EVIDENCE[id].get("ties", &"")
		_expect(tie == &"" or data.EVIDENCE.has(tie), "%s ties to a card that exists" % id)
	for pair: Array in data.CONTRADICTIONS:
		_expect(data.EVIDENCE.has(pair[0]) and data.EVIDENCE.has(pair[1]), "contradiction %s names real cards" % [pair])
		_expect(pair.size() < 4 or pair[3] == &"" or data.FLASHBACKS.has(pair[3]), "contradiction %s names a real memory (or none)" % [pair])
	for id: StringName in data.FLASHBACKS:
		var memory: Dictionary = data.FLASHBACKS[id]
		_expect(memory.needs.all(func(need: StringName) -> bool: return data.EVIDENCE.has(need)), "memory %s needs only real cards" % id)
		_expect(ResourceLoader.exists(memory.scene), "memory %s has a scene" % id)
		for told: StringName in memory.get("needs_told", []):
			_expect(told != id and data.FLASHBACKS.has(told), "memory %s follows a real memory (%s)" % [id, told])
	for pair: Array in data.CONTRADICTIONS:
		_expect(pair.size() < 5 or pair[4] is Vector2, "contradiction %s places its stamp with a Vector2" % [pair])
	var districts := load("res://scripts/raid/district_data.gd")
	var jobs: Dictionary = load("res://scripts/raid/pens_job.gd").JOBS
	var templates: Dictionary = load("res://scripts/raid/section_templates.gd").TEMPLATES
	var looks: Dictionary = load("res://scripts/raid/pen.gd").NAMED
	var hub := load("res://scripts/old_baths.gd")
	var markers := load("res://scripts/ui/world_markers.gd")
	for id: StringName in data.QUESTS:
		for step: Dictionary in data.QUESTS[id].steps:
			if step.has("job"):
				_expect(districts.DISTRICTS.has(StringName(step.job.district)), "quest %s's job is in a real district" % id)
				# A job that frees prisoners: its words exist, the cells match who it names, and
				# the step waits on the flag the job sets.
				var objective := StringName(step.job.objective)
				_expect(templates.has(objective), "quest %s's job has a template (%s)" % [id, objective])
				if jobs.has(objective):
					var cages := 0
					for row: String in templates[objective].rows:
						cages += row.count("P")
					var named: Array = step.job.get("prisoners", [])
					_expect(named.is_empty() or named.size() == cages, "quest %s names one prisoner per cell (%d for %d)" % [id, named.size(), cages])
					_expect(named.all(func(who: String) -> bool: return looks.has(StringName(who)) and data.PEOPLE.has(StringName(who))), "quest %s's prisoners have a look and a page (%s)" % [id, named])
					_expect(step.get("when", {}).get("flag", "") == jobs[objective].flag, "quest %s's step waits on its job's flag" % id)
			# Whoever a step sends you to has a page, a conversation and a marker in the Old Baths.
			var person: String = step.get("when", {}).get("talked", "")
			if person != "":
				_expect(data.PEOPLE.has(StringName(person)) and hub.DIALOGUES.has(StringName(person)) and markers.PEOPLE.has(StringName(person)),
					"quest %s sends you to %s, who can be found and talked to" % [id, person])
		var starts: Dictionary = data.QUESTS[id].get("starts", {})
		_expect(starts.is_empty() or (data.QUESTS[id].giver != "" and districts.TIER_NAMES.has(int(starts.get("tier_open", 0)))), "quest %s starts on something real" % id)
	_expect(data.PEOPLE.has(&"arlan") and data.EVIDENCE.has(&"arlan_account") and data.TIPS.has(&"grenadier") and data.TIPS.has(&"cellar"), "Low Town's people, evidence and tips are written")
	for id: StringName in hub.DIALOGUES:
		_expect(ResourceLoader.exists(hub.DIALOGUES[id]), "%s has a dialogue file" % id)


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)
