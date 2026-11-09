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

	# A script error would cut the checks short without failing one, so they report reaching the end.
	var envoys_done = await _envoys()
	_expect(envoys_done == true, "the envoy checks ran to the end")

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
