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
	_check_choice_colons()
	story = root.get_node_or_null("Story")
	if story == null:
		story = load("res://scripts/autoload/story.gd").new()
		root.add_child(story)
	campaign.new_campaign()
	story.reset()
	_check_data()
	await _check_new_tips()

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
	var pens_job: Dictionary = story.job_in(&"saltmarket")
	_expect(pens_job.get("quest") == &"pens" and pens_job.get("objective") == "pens", "the pens quest gives Saltmarket the pens job (%s)" % [pens_job])
	_expect(story.job_in(&"quays").is_empty(), "other districts keep the stores")
	# Its loading card names the quest and the job, and the officer line has no "his" (Ferren).
	var pens_data: Dictionary = root.get_node("Campaign").raid_data(&"saltmarket")
	_expect(pens_data.quest_title == "A Name in the Pens" and pens_data.job_line == "Free the prisoners in the salt sheds" and not " his " in " %s " % pens_data.officer_line,
		"a quest raid's card names the quest and its job (%s / %s / %s)" % [pens_data.quest_title, pens_data.job_line, pens_data.officer_line])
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

	# The keep stair: ready once the case file (the Commission's note is in it), Brenner's account
	# and Strand's roster are found. The roster is a lead, not a card on the board.
	_expect(not StoryData.EVIDENCE.has(&"keep_stair") and "The stair was unguarded." in StoryData.EVIDENCE.case_file.text,
		"the Commission's note is part of the case file: the stair was unguarded")
	_expect(StoryData.EVIDENCE.duty_roster.get("off_board", false), "Strand's roster is a lead, off the board")
	story.add_evidence("case_file")
	story.add_evidence("brenner_account")
	_expect(not story.flashback_ready(&"keep_stair"), "the keep stair waits for Strand's roster")
	_expect(story.what_we_know() == StoryData.EVIDENCE.case_file.know, "what we know starts with the case file (%s)" % story.what_we_know())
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
	_expect(story.what_we_know() == StoryData.FLASHBACKS.keep_stair.know and not campaign.flags.has("arlan_stair_due"),
		"what we know follows the stair as he tells it; Arlan isn't free yet, so nothing waits on him")
	told = campaign.finish_flashback(&"keep_stair")
	_expect(not told.first and told.xp == 0 and brenner.flashbacks == 1, "telling it again gives nothing more")

	# A script error would cut the checks short without failing one, so they report reaching the end.
	var finished = await _lad_on_stair(report)
	_expect(finished == true, "The Lad on the Stair checks ran to the end")

	# Evidence, notes and tips.
	story.evidence.erase(&"case_file")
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

	var path_done = await _quays_path()
	_expect(path_done == true, "the Quays path checks ran to the end")

	# A script error would cut the checks short without failing one, so they report reaching the end.
	var envoys_done = await _envoys()
	_expect(envoys_done == true, "the envoy checks ran to the end")
	var known_done = await _what_we_know_and_tam()
	_expect(known_done == true, "the what-we-know and Tam checks ran to the end")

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
	var cellar_job: Dictionary = story.job_in(&"shambles")
	_expect(cellar_job.get("quest") == &"lad_on_stair" and cellar_job.get("objective") == "cold_cellar" and cellar_job.get("prisoners") == ["arlan"],
		"the Shambles get the cold cellar job with Arlan in it (%s)" % [cellar_job])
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
	# Brenner tells the stair his way with Arlan already here: the lad has his say straight after.
	campaign.flags.erase("flashback_keep_stair")
	campaign.finish_flashback(&"keep_stair")
	_expect(campaign.flags.has("arlan_stair_due"), "the stair as he tells it, with Arlan at the Old Baths, leaves Arlan waiting to speak")
	said = await _talk_through("arlan")
	_expect(said.size() >= 2 and said[0] == "Arlan: You told me to hold the stair. You said you'd fetch the others." and "Nobody came up those stairs after that but Varn" in said[1],
		"straight after the telling, Arlan says how it was on that stair (%s)" % [said.slice(0, 2)])
	campaign.flags.erase("arlan_stair_due")
	# Crew talk: a waiting talk comes before the chat, and answering it clears it.
	for who: String in ["nell", "oddo", "ravel"]:
		campaign.add_crew(who)
		campaign.flags["talk_" + who] = "carried"
		said = await _talk_through(who)
		_expect(said.size() >= 2 and said[0].begins_with(CrewData.short_name(who)) and campaign.talk_for(who) == "",
			"%s's talk plays and is answered (%s)" % [who, said.slice(0, 2)])
	# A save from before the quest (Low Town already open) starts it on loading.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(story.to_dict()))
	saved.quests.erase("lad_on_stair")
	story.from_dict(saved)
	_expect(story.is_step(&"lad_on_stair", 0), "an older save with Low Town open starts the quest on loading")
	saved.quests["lad_on_stair"] = {"state": "done", "step": 3, "count": 0, "week": 1}
	story.from_dict(saved)
	return true


## The case board's "What we know" line follows each memory as it's told; then Tam's fate: the
## ship's manifest turns up after Nell's postern as it was, and she reads it (tam_known).
func _what_we_know_and_tam() -> bool:
	for id: StringName in StoryData.FLASHBACKS:
		_expect(StoryData.FLASHBACKS[id].get("know", "") != "", "memory %s has a what-we-know line" % id)
		campaign.flags.erase("flashback_" + String(id))
		campaign.finish_flashback(id)
		_expect(story.what_we_know() == StoryData.FLASHBACKS[id].know, "telling %s updates what we know (%s)" % [id, story.what_we_know()])
	var hub := load("res://scripts/old_baths.gd")
	var items: Node = root.get_node("Items")
	items.keepsakes.erase(&"manifest")
	story.evidence.erase(&"manifest")
	var low_town := {"district": &"shambles", "won": true}
	campaign.flags.erase("flashback_postern_honest")
	_expect(not hub.manifest_due(low_town), "no manifest before Nell tells the postern as it was")
	campaign.flags["flashback_postern_honest"] = true
	_expect(not hub.manifest_due({"district": &"quays", "won": true}) and not hub.manifest_due({"district": &"shambles", "won": false}),
		"not from the harbour, nor a raid lost")
	_expect(hub.manifest_due(low_town), "after the postern as it was, a Low Town raid won turns up the manifest")
	items.take_keepsake(&"manifest")
	_expect(story.has_evidence(&"manifest") and StoryData.EVIDENCE.manifest.get("off_board", false) and not hub.manifest_due(low_town),
		"the manifest is kept as a lead, once")
	campaign.add_crew("nell")
	campaign.flags.erase("talk_nell")
	campaign.flags.erase("tam_known")
	var said := await _talk_through("nell")
	_expect(campaign.flags.has("tam_known") and said.size() >= 3 and said.size() <= 5 and said[0].begins_with("Brenner:"), "Nell reads the manifest and says almost nothing (%s)" % [said])
	said = await _talk_through("nell")
	_expect(not said.is_empty() and not said.any(func(l: String) -> bool: return "manifest" in l), "she doesn't read it twice (%s)" % [said.slice(0, 1)])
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


## The tips for the newer systems: each written, the keys they name in the settings to rebind,
## and the raid's side goal on the tracker as a second line under its job.
func _check_new_tips() -> void:
	var tips: Dictionary = load("res://scripts/story/story_data.gd").TIPS
	for id: StringName in [&"elite", &"bell", &"patrol", &"prisoner", &"side_goal", &"lieutenant", &"warden", &"tallow_lad",
			&"duellist", &"pavisier", &"smoke", &"draught", &"quartermaster", &"temper", &"capstone"]:
		_expect(tips.has(id) and String(tips[id].get("title", "")) != "" and String(tips[id].get("text", "")) != "", "tip %s is written" % id)
	for id: StringName in tips:
		var needs: String = tips[id].get("needs", "")
		_expect(needs == "" or InputMap.has_action(needs), "tip %s needs a real key (%s)" % [id, needs])
	var actions: Array = root.get_node("Settings").ACTIONS.map(func(pair: Array) -> String: return pair[0])
	for action: String in ["smoke", "draught", "call_in"]:
		_expect(action in actions and InputMap.has_action(action), "%s can be rebound in the settings" % action)
	# With every key listed, the panel still fits below its place on the title screen (y 90).
	var panel: Control = load("res://scripts/ui/settings_panel.gd").new()
	root.add_child(panel)
	await _frames(2)
	_expect(90.0 + panel.get_combined_minimum_size().y <= 900.0, "the settings panel fits the screen (%d tall)" % panel.get_combined_minimum_size().y)
	panel.queue_free()
	# Keys in tips are the ones bound now: every placeholder names a real action, and a rebind shows.
	for id: StringName in tips:
		var words: String = story.tip_text(id)
		_expect(not "{" in words and not "—" in words, "tip %s fills in its keys (%s)" % [id, words])
	var settings: Node = root.get_node("Settings")
	_expect(story.tip_text(&"bind").begins_with(settings.key_text("bind") + " binds") and story.tip_text(&"smoke").begins_with(settings.key_text("smoke") + " throws"),
		"tips name the bound keys (%s)" % story.tip_text(&"bind"))
	var kept: Array[InputEvent] = InputMap.action_get_events("bind")
	InputMap.action_erase_events("bind")
	var other := InputEventKey.new()
	other.physical_keycode = KEY_K
	InputMap.action_add_event("bind", other)
	_expect(story.tip_text(&"bind").begins_with("K binds"), "a rebound key shows in its tip (%s)" % story.tip_text(&"bind"))
	InputMap.action_erase_events("bind")
	for event in kept:
		InputMap.action_add_event("bind", event)
	var crew_call := load("res://scripts/raid/crew_call.gd")
	var home := {"brenner": {"level": 3}, "nell": {"level": 2}}
	_expect(crew_call.brief("brenner", home, 2, "G") == "Call-in (G), twice: Nell turns every man near you round." and crew_call.brief("brenner", home).begins_with("Call-in (C), once: "),
		"the briefing's call-in line has the bound key and the real count (%s)" % crew_call.brief("brenner", home, 2, "G"))
	var tracker: CanvasLayer = load("res://scripts/ui/quest_tracker.gd").new()
	root.add_child(tracker)
	var says := func() -> Array:
		return tracker.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	story.set_raid_line("Saltmarket", "Fire the Varn stores", "0 / 3", "Side goal: Smash every crate (20 coin)")
	await _frames(1)
	var line: Dictionary = story.tracker_entries()[0]
	_expect(line.id == &"raid" and line.side == "Side goal: Smash every crate (20 coin)" and "Side goal: Smash every crate (20 coin)" in says.call()
		and "Fire the Varn stores" in says.call(), "the tracker shows the side goal under the raid's job (%s)" % [says.call()])
	# Every side goal fits the tracker's width.
	for id: StringName in campaign.SIDE_GOALS:
		var goal: Dictionary = campaign.SIDE_GOALS[id]
		var words := "Side goal: %s (%s)" % [goal.says, goal.reward]
		story.set_raid_line("Saltmarket", "Fire the Varn stores", "0 / 3", words)
		await _frames(1)
		var label: Array = tracker.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == words)
		_expect(label.size() == 1 and label[0].get_combined_minimum_size().x <= tracker.WIDTH, "side goal %s fits the tracker" % id)
	story.set_raid_line("Saltmarket", "", "", "Side goal done")
	await _frames(1)
	_expect("Side goal done" in says.call() and story.tracker_entries()[0].step == "", "a raid line with only its side goal left still shows it (%s)" % [says.call()])
	story.set_raid_line("", "")
	await _frames(1)
	_expect(story.tracker_entries().all(func(e: Dictionary) -> bool: return e.id != &"raid") and not "Side goal done" in says.call(), "the raid line and its side goal go together")
	tracker.queue_free()
	await _frames(1)


## The factions' envoys (docs/design.md "Factions"), their conversations run through Dialogue
## Manager: Coss the week after the second district falls free, thinking on it, the stipend at
## the week's end and its rise at +2; Wick once Tanners' Row is free, his three answers, the cut
## and the barrow; influence held to −3..+3; and the dialogue window's effect lines.
func _envoys() -> bool:
	var data := load("res://scripts/story/faction_data.gd")
	var raid_state: Node = root.get_node("Raid")
	var items: Node = root.get_node("Items")
	campaign.new_campaign()
	story.start_after_prologue()
	story.talked_to("pell")
	campaign.hold[&"quays"] = 0
	campaign.lie_low()
	_expect(not campaign.envoys.has(&"coss"), "one free district brings nobody")
	campaign.hold[&"saltmarket"] = 0
	campaign.lie_low()
	_expect(campaign.envoys.get(&"coss", 0) == campaign.week + 1 and not campaign.envoy_here(&"coss") and not story.quests.has(&"council_word"),
		"Coss is due the week after the second district falls free (%s, week %d)" % [campaign.envoys, campaign.week])
	var report: Dictionary = campaign.lie_low()
	_expect(campaign.envoy_here(&"coss") and story.is_active(&"council_word") and story.tracked == &"council_word", "Coss waits at the Old Baths, and the tracker points to him")
	_expect(story.business_with("coss") == "new", "Coss is marked as having business")
	_expect(report.lines.has(data.ENVOYS[&"coss"].arrives), "the week's news says the Council has sent a man (%s)" % [report.lines])
	_expect(not campaign.envoy_here(&"wick"), "Wick waits for Tanners' Row")

	# The offer, its choices and their effect lines.
	var manager := root.get_node("DialogueManager")
	var offer = await manager.get_next_dialogue_line(load("res://dialogue/coss.dialogue"), "offer")
	var tags: Array = offer.responses.map(func(r) -> String: return r.get_tag_value("effect"))
	_expect(offer.character == "Coss" and tags == ["coss_stipend", "coss_later", "coss_warehouses"] and offer.responses[2].has_tag("remembered"),
		"Coss offers three choices with their effects, and remembers the third (%s)" % [tags])
	_expect(data.effect_line("coss_stipend", 40) == "+40 coin a week · The Council: +1 · The people: −1", "the stipend's effect line (%s)" % data.effect_line("coss_stipend", 40))
	_expect(data.effect_line("coss_later") == "Nothing changes yet. He'll be back next week.", "thinking on it changes nothing")
	_expect(data.effect_line("coss_warehouses") == "The Council: −1 · The people: +1", "the warehouses line (%s)" % data.effect_line("coss_warehouses"))
	_expect(data.effect_line("wick_insult") == "The Tallow Men: −2 · They'll hold a grudge", "the insult's line (%s)" % data.effect_line("wick_insult"))

	# "I'll think on it": nothing changes, he goes, and he's back next week.
	var morale_before: int = campaign.morale
	var said: Array = await _talk("coss", [1])
	_expect(said.size() > 5 and said[0].character == "Coss", "Coss's conversation runs (%d lines)" % said.size())
	_expect(campaign.influence_of(&"council") == 0 and campaign.morale == morale_before and not campaign.envoy_here(&"coss")
		and campaign.envoys[&"coss"] == campaign.week + 1, "thinking on it changes nothing, and he goes until next week")
	_expect(story.is_active(&"council_word") and story.met.has(&"coss"), "his errand stays open, and you've met him")
	campaign.lie_low()
	_expect(campaign.envoy_here(&"coss") and story.business_with("coss") == "new", "Coss comes back the next week")

	# The stipend: the Council +1, the people −1, and forty a week from the week's end.
	morale_before = campaign.morale
	said = await _talk("coss", [0])
	_expect(said.any(func(line) -> bool: return "I said I'd call again" in line.text), "his second visit opens differently")
	_expect(campaign.influence_of(&"council") == 1 and campaign.morale == morale_before - 1 and campaign.has_deal(&"stipend"), "the stipend: the Council +1, the people −1")
	_expect(story.is_done(&"council_word") and not campaign.envoy_here(&"coss") and story.tracked != &"council_word", "hearing him out finishes his errand, and he goes")
	var coin_before: int = campaign.coin
	report = campaign.lie_low()
	_expect(campaign.coin == coin_before + 40, "the stipend arrives at the week's end (%d → %d)" % [coin_before, campaign.coin])
	_expect(report.lines.has("40 coin from Master Coss, by the usual boy."), "the week's news counts it")
	for i in 3:
		campaign.lie_low()
	_expect(campaign.influence_of(&"council") == 2 and campaign.stipend() == 60, "four weeks on, the Council warms to +2 and the stipend rises to 60 (%d)" % campaign.influence_of(&"council"))
	coin_before = campaign.coin
	campaign.lie_low()
	_expect(campaign.coin == coin_before + 60, "sixty a week from then on")

	# Influence stays within −3..+3.
	campaign.shift_influence("council", 9)
	_expect(campaign.influence_of(&"council") == 3, "influence stops at +3")
	campaign.shift_influence("council", -20)
	_expect(campaign.influence_of(&"council") == -3, "and at −3")
	campaign.shift_influence("council", 5)

	# Wick, once Tanners' Row is free. First the insult.
	campaign.hold[&"tanners_row"] = 0
	report = campaign.lie_low()
	_expect(campaign.envoy_here(&"wick") and story.is_active(&"tallow_word") and story.business_with("wick") == "new", "Wick turns up once Tanners' Row is free")
	said = await _talk("wick", [2])
	_expect(said[0].character == "Wick", "Wick's conversation runs")
	_expect(campaign.influence_of(&"tallow") == -2 and campaign.flags.has("tallow_grudge") and not campaign.envoy_here(&"wick") and not campaign.has_deal(&"tallow"),
		"the insult: the Tallow Men −2, a grudge, and he goes")
	var notes: Array = story.notes.get(&"wick", [])
	_expect(notes.any(func(note: Dictionary) -> bool: return note.remembered), "Wick will remember it")
	# Then, from the same offer, refusing.
	_wick_again()
	said = await _talk("wick", [1])
	_expect(campaign.influence_of(&"tallow") == -1 and not campaign.flags.has("tallow_grudge") and not campaign.envoy_here(&"wick"), "refusing: the Tallow Men −1")
	# And the deal: a tenth of raid coin, and his barrow.
	_wick_again()
	said = await _talk("wick", [0])
	_expect(campaign.influence_of(&"tallow") == 1 and campaign.has_deal(&"tallow") and story.is_done(&"tallow_word"), "the deal: the Tallow Men +1")
	campaign.notice = 0
	raid_state.begin(&"quays", "brenner", 55)
	coin_before = campaign.coin
	report = campaign.finish_raid(true, 37, 0, false)
	_expect(campaign.coin == coin_before + 33 + campaign.stipend() and report.tallow_cut == 4 and "4 to the Tallow Men" in report.coin_note,
		"Mother Grist takes 4 of 37, rounded her way (%s)" % report.coin_note)
	campaign.coin = 100
	var pots: int = items.kit.get(&"fire_pot", 0)
	_expect(campaign.kit_price() == 20 and campaign.buy_kit(&"fire_pot") and campaign.coin == 80 and items.kit[&"fire_pot"] == pots + 1, "Wick sells a fire pot for 20")
	campaign.coin = 10
	_expect(not campaign.buy_kit(&"flask"), "not without the coin")
	# At +2: cheaper kit, and a fire pot after every raid.
	campaign.shift_influence("tallow", 1)
	_expect(campaign.kit_price() == 15, "a friend's price at +2")
	pots = items.kit.get(&"fire_pot", 0)
	raid_state.begin(&"quays", "brenner", 56)
	report = campaign.finish_raid(false, 0, 0, false)
	_expect(items.kit[&"fire_pot"] == pots + 1 and report.news.any(func(item: Array) -> bool: return item[0] == "The Tallow Men"), "a fire pot after each raid, with Mother Grist's compliments")

	# While a deal stands its envoy calls again: keeping it costs something, and it can end.
	campaign.envoys[&"coss"] = campaign.week
	var notice_before: int = campaign.notice
	said = await _talk("coss", [0])
	_expect(said.any(func(line) -> bool: return "asks after her warehouses" in line.text) and campaign.has_deal(&"stipend")
		and campaign.notice == notice_before + 1 and campaign.envoys[&"coss"] == campaign.week + data.CHECK_IN_WEEKS,
		"Coss calls while the stipend stands; keeping it costs Notice +1, and he'll call again")
	campaign.envoys[&"coss"] = campaign.week
	var council_before: int = campaign.influence_of(&"council")
	morale_before = campaign.morale
	said = await _talk("coss", [1])
	_expect(not campaign.has_deal(&"stipend") and campaign.influence_of(&"council") == council_before - 1 and campaign.morale == morale_before + 1
		and not campaign.envoy_here(&"coss") and campaign.envoys[&"coss"] == -1, "ending the stipend: the Council −1, the people +1, and he goes")
	coin_before = campaign.coin
	report = campaign.lie_low()
	_expect(campaign.coin == coin_before and not report.lines.any(func(line: String) -> bool: return "usual boy" in line), "no more coin after it ends")
	_expect(data.effect_line("coss_end") == "No more coin from the Council · The Council: −1 · The people: +1", "the end's effect line (%s)" % data.effect_line("coss_end"))
	# The Council stops paying on its own once the Varn notice you enough.
	campaign.deals[&"stipend"] = campaign.week
	campaign.notice = data.COUNCIL_DROPS_AT + 1  # lying low takes one off first
	coin_before = campaign.coin
	report = campaign.lie_low()
	_expect(not campaign.has_deal(&"stipend") and campaign.coin == coin_before and report.lines.any(func(line: String) -> bool: return "can't be seen paying" in line),
		"at Notice %d the Council stops paying (%s)" % [data.COUNCIL_DROPS_AT, report.lines])
	campaign.notice = 0
	# Wick calls too; ending the Tallow deal takes his barrow and leaves a grudge.
	campaign.envoys[&"wick"] = campaign.week
	var tallow_before: int = campaign.influence_of(&"tallow")
	said = await _talk("wick", [1])
	_expect(said.any(func(line) -> bool: return "sends her love" in line.text) and not campaign.has_deal(&"tallow") and campaign.flags.has("tallow_grudge")
		and campaign.influence_of(&"tallow") == tallow_before - 2 and not campaign.envoy_here(&"wick"), "ending the Tallow deal: −2, a grudge, and no barrow")

	# The dialogue window grows for effect lines, and leaves Pell's choices as they were.
	var window: CanvasLayer = load("res://scripts/ui/dialogue_window.gd").new()
	root.add_child(window)
	window.start(load("res://dialogue/coss.dialogue"), "offer")
	await _frames(3)
	window.advance()
	await _frames(3)
	var effect_words := ""
	for label in window.find_children("*", "Label", true, false):
		effect_words += label.text + " | "
	_expect(window._frame.position.y < 530.0 and "+%d coin a week" % campaign.stipend() in effect_words and "Coss will remember this" in effect_words and "Master Ilian Coss" in effect_words,
		"Coss's choices carry their effects in a taller window (top %.0f: %s)" % [window._frame.position.y, effect_words])
	window.advance(1)
	await _frames(4)
	_expect(window._choices.is_empty() and is_equal_approx(window._frame.position.y, 530.0) and is_equal_approx(window._frame.size.y, 320.0),
		"after the choice the window comes back to its usual size (top %.0f, height %.0f)" % [window._frame.position.y, window._frame.size.y])
	window.close()
	await _frames(2)
	window = load("res://scripts/ui/dialogue_window.gd").new()
	root.add_child(window)
	window.start(load("res://dialogue/pell.dialogue"), "arrival")
	await _frames(3)
	for i in 8:
		if not window._choices.is_empty():
			break
		window.advance()
		await _frames(2)
	_expect(not window._choices.is_empty() and is_equal_approx(window._frame.position.y, 530.0) and is_equal_approx(window._frame.size.y, 320.0),
		"Pell's choices keep the window as it was (top %.0f, %d choices)" % [window._frame.position.y, window._choices.size()])
	window.close()
	await _frames(2)
	return true


## Puts Wick back at the Old Baths with his offer open, to try another answer.
func _wick_again() -> void:
	campaign.envoys[&"wick"] = campaign.week
	campaign.influence[&"tallow"] = 0
	campaign.flags.erase("tallow_grudge")
	campaign.deals.erase(&"tallow")
	story.quests.erase(&"tallow_word")
	story.start_quest(&"tallow_word")


## Runs a conversation through Dialogue Manager as the window would, taking the given choice at
## each set of choices (the first, once the list runs out). Returns every line said.
## The first twenty minutes: Pell, the Quays' three raids with the tracker naming each and Pell
## saying what's next, then the smith.
func _quays_path() -> bool:
	var raid_state: Node = root.get_node("Raid")
	campaign.new_campaign()
	story.start_after_prologue()
	for i in 2:
		if not story.is_step(&"bread_and_stores", 1):
			await _talk("pell", [0])
	_expect(story.is_step(&"bread_and_stores", 1), "Pell sends you to the Quays' stores")
	raid_state.begin(&"quays", "brenner", 71)
	story.begin_raid_tracking(&"quays")
	for i in 3:
		story.store_fired()
	campaign.finish_raid(true, 20, 0, false)
	await _talk("pell", [0])
	var line := func() -> Dictionary:
		return story._entry(&"free_quays") if story.is_active(&"free_quays") else {"quests": story.quests.keys(), "bread": story.quests.get(&"bread_and_stores", {})}
	_expect(story.is_active(&"free_quays") and line.call().step == "Raid the Quays: Take his measure" and line.call().progress == "1 / 3",
		"after the stores, the tracker names the next raid (%s)" % [line.call()])
	var said: Array = await _talk("pell", [0])
	_expect(said.any(func(l) -> bool: return "counting house" in l.text), "Pell points you at the dispatches")
	raid_state.begin(&"quays", "brenner", 72)
	campaign.finish_raid(true, 20, 0, false)
	_expect(line.call().step == "Raid the Quays: Break the count" and line.call().progress == "2 / 3", "then the last raid (%s)" % [line.call()])
	said = await _talk("pell", [0])
	_expect(said.any(func(l) -> bool: return "Strand himself" in l.text), "Pell points you at Strand")
	raid_state.begin(&"quays", "brenner", 73)
	campaign.finish_raid(true, 20, 0, false)
	_expect(campaign.is_free(&"quays") and story.is_step(&"free_quays", 1), "the third win frees the Quays, and the smith is next")

	# The trial: verdicts the campaign has earned, and the one named ends it.
	var trial: Array = await _talk("trial", [0])
	var verdicts: Array = trial.filter(func(l) -> bool: return not l.responses.is_empty())[0].responses.filter(func(r) -> bool: return r.is_allowed)
	_expect(verdicts.size() == 2, "without Nell, the honest stair or Ravel, the trial offers the Council or yourself (%d)" % verdicts.size())
	_expect(campaign.flags.get("ending", "") == "council" and campaign.flags.has("trial_held"), "naming the Council ends the campaign (%s)" % [campaign.flags.get("ending", "")])
	_expect(StoryData.ENDINGS.has(&"council") and StoryData.ENDINGS.has(&"broken"), "every ending has its card")
	campaign.flags.erase("ending")
	return true


func _talk(file: String, picks: Array) -> Array:
	var manager := root.get_node("DialogueManager")
	var resource := load("res://dialogue/%s.dialogue" % file)
	var said := []
	var line = await manager.get_next_dialogue_line(resource, "start")
	while line != null and said.size() < 60:
		said.append(line)
		var allowed: Array = line.responses.filter(func(r) -> bool: return r.is_allowed)
		if allowed.is_empty():
			line = await manager.get_next_dialogue_line(resource, line.next_id)
		else:
			var pick: int = picks.pop_front() if not picks.is_empty() else 0
			line = await manager.get_next_dialogue_line(resource, allowed[pick].next_id)
	return said


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


## A choice can't hold ": " (Dialogue Manager takes what's before it for a speaker's name and the
## words before it vanish: Pell's improvements lost their names and prices that way).
func _check_choice_colons() -> void:
	var dir := DirAccess.open("res://dialogue")
	for file in dir.get_files():
		if not file.ends_with(".dialogue"):
			continue
		var lines := FileAccess.get_file_as_string("res://dialogue/" + file).split("
")
		for i in lines.size():
			var line := lines[i].strip_edges()
			if not line.begins_with("- "):
				continue
			var words := line.substr(2).split("[")[0].split("=>")[0]
			_expect(not ": " in words, "%s:%d: a choice with a colon loses its words (%s)" % [file, i + 1, words.strip_edges()])
