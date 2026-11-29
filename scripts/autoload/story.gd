extends Node
## Quest progress, the case board's evidence, who you've met, and which tips you've seen.
## The content lives in scripts/story/story_data.gd; this tracks the player's way through it.
## Saved inside the campaign save (Campaign.save_game asks for to_dict()).

signal changed
signal quest_started(id: StringName)
signal quest_completed(id: StringName)
signal evidence_found(id: StringName)
signal tip_shown(id: StringName)

const CAMPAIGN := preload("res://scripts/autoload/campaign.gd")

## id -> {"state": "active" | "done", "step": int, "count": int}
var quests := {}
var tracked: StringName = &""
var evidence: Array[StringName] = []
var met := {}
## person -> Array of {"text", "week", "remembered"}
var notes := {}
var tips_seen: Array[StringName] = []

## Progress made in the raid under way (stores fired, kills), so the tracker can count live.
var _raid_district: StringName = &""
var _raid_stores := 0
var _raid_kills := {}
## Quests as they stood when the raid began, for the raid report.
var _raid_before := {}
## What the tracker says for a quest while a raid job is under way, in place of its step:
## id -> [text, progress] (the pens: "Break the locks on the pens", "1 / 3").
var _live_steps := {}
## The raid's own line, first in the tracker while a raid is on: what to do next there
## (fire the stores, find the officer, get out). Empty outside a raid.
var _raid_line := {}


func _ready() -> void:
	reset()


## A fresh campaign that starts with the prologue.
func reset() -> void:
	quests.clear()
	tracked = &""
	evidence.clear()
	met = {&"brenner": true}
	notes.clear()
	tips_seen.clear()
	_end_raid_tracking()
	changed.emit()


## A campaign that skips the prologue: the breakout happened, Pell is waiting at the Old Baths.
func start_after_prologue() -> void:
	reset()
	for flag in ["prologue_cell", "prologue_case_file", "prologue_done"]:
		Campaign.flags[flag] = true
	quests[&"thursday"] = {"state": "done", "step": 3, "count": 0, "week": 1}
	evidence.append(&"case_file")
	start_quest(&"roof")


# --- Queries ------------------------------------------------------------------

func is_active(id) -> bool:
	return quests.get(StringName(id), {}).get("state", "") == "active"


func is_done(id) -> bool:
	return quests.get(StringName(id), {}).get("state", "") == "done"


## True while `id` is active and on step `index` (for dialogue conditions).
func is_step(id, index: int) -> bool:
	return is_active(id) and quests[StringName(id)].step == index


func current_step(id: StringName) -> Dictionary:
	if not is_active(id):
		return {}
	var steps: Array = StoryData.QUESTS[id].steps
	return steps[quests[id].step]


## [have, need] for a counted step, live during raids; [0, 0] when the step isn't counted.
func step_progress(id: StringName) -> Vector2i:
	var step := current_step(id)
	# Freeing a district: raids won toward it.
	if step.get("when", {}).has("free"):
		var hold: int = Campaign.hold.get(StringName(step.when.free), 0)
		return Vector2i(Campaign.START_HOLD - hold, Campaign.START_HOLD)
	if not step.has("count"):
		return Vector2i.ZERO
	var have: int = quests[id].count + _live_count(step.when)
	return Vector2i(mini(have, step.count), step.count)


func active_quests(line := "") -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in StoryData.QUESTS:
		if is_active(id) and (line == "" or StoryData.QUESTS[id].line == line):
			ids.append(id)
	return ids


func finished_quests() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in StoryData.QUESTS:
		if is_done(id):
			ids.append(id)
	return ids


## What the on-screen tracker shows: the tracked quest (or the main one) plus one errand.
func tracker_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if not _raid_line.is_empty():
		entries.append(_raid_line)
	var main: StringName = tracked
	if not is_active(main):
		var mains := active_quests("main")
		main = mains[0] if not mains.is_empty() else &""
	if main != &"":
		entries.append(_entry(main))
	for id in active_quests("side"):
		if id != main:
			entries.append(_entry(id))
			break
	return entries


func _entry(id: StringName) -> Dictionary:
	var data: Dictionary = StoryData.QUESTS[id]
	if _live_steps.has(id):
		return {"id": id, "title": data.title, "line": data.line, "step": _live_steps[id][0], "progress": _live_steps[id][1]}
	var progress := step_progress(id)
	var text: String = current_step(id).get("text", "")
	# The Quays fall over three raids: name the next one.
	if current_step(id).get("when", {}).get("free", "") == "quays" and not Campaign.is_free(&"quays"):
		text = "Raid the Quays: " + String(Campaign.quays_operation().title).get_slice(" · ", 1)
	return {"id": id, "title": data.title, "line": data.line, "step": text,
		"progress": "%d / %d" % [progress.x, progress.y] if progress.y > 0 else ""}


## The raid job a current quest step asks for in this district, e.g. {"quest": &"pens",
## "objective": "pens"}, with the "prisoners" it names if any; empty when the district's raids
## keep their usual job (the stores).
func job_in(district: StringName) -> Dictionary:
	for id: StringName in active_quests():
		var job: Dictionary = current_step(id).get("job", {})
		if job.get("district", "") == String(district):
			var found := {"quest": id, "objective": job.objective}
			if job.has("prisoners"):
				found.prisoners = job.prisoners
			# Its own loading card (Codex's art), over the district's.
			if job.has("card"):
				found.card = job.card
			return found
	return {}


## While a raid job is under way: what the tracker shows for its quest. Cleared when the raid ends.
## The raid's line in the tracker, under the district's name, with the side goal under it
## (raid.gd _side_text); no text and no side goal clears it.
func set_raid_line(title: String, text: String, progress := "", side := "") -> void:
	_raid_line = {} if text == "" and side == "" else {"id": &"raid", "title": title, "line": "raid", "step": text, "progress": progress, "side": side}
	changed.emit()


func set_live_step(id: StringName, text: String, progress := "") -> void:
	if text == "":
		_live_steps.erase(id)
	else:
		_live_steps[id] = [text, progress]
	changed.emit()


# --- Flashbacks -----------------------------------------------------------------

## True once every piece of evidence the memory needs is pinned to the case board, and every
## memory it follows ("needs_told": the honest keep stair after Brenner's own telling) is told.
func flashback_ready(id: StringName) -> bool:
	var data: Dictionary = StoryData.FLASHBACKS.get(id, {})
	if data.is_empty():
		return false
	for need: StringName in data.needs:
		if not has_evidence(need):
			return false
	for told: StringName in data.get("needs_told", []):
		if not flashback_done(told):
			return false
	return true


## True once the memory has been played to its end (replays give nothing more).
func flashback_done(id) -> bool:
	return Campaign.flags.has("flashback_" + String(id))


## The case board's "What we know" line: the "know" of the memory told last (Campaign's
## "known" flag), else the case file's once it's found; "" before then.
func what_we_know() -> String:
	var told := StringName(Campaign.flags.get("known", ""))
	if StoryData.FLASHBACKS.has(told) and flashback_done(told):
		return StoryData.FLASHBACKS[told].get("know", "")
	if has_evidence(&"case_file"):
		return StoryData.EVIDENCE[&"case_file"].get("know", "")
	return ""


## Memories that can be played now, for "Sit and remember" by the Old Baths fire.
func flashbacks_ready() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in StoryData.FLASHBACKS:
		if flashback_ready(id):
			ids.append(id)
	return ids


## Quests a person can hand out or take back, for markers over their heads.
func business_with(person: String) -> String:
	for id: StringName in StoryData.QUESTS:
		var step := current_step(id)
		if step.get("when", {}).get("talked", "") == person:
			var data: Dictionary = StoryData.QUESTS[id]
			var last: bool = quests[id].step == data.steps.size() - 1
			return "turn_in" if last and data.giver == person else "new"
	return ""


# --- Progress -----------------------------------------------------------------

func start_quest(id) -> void:
	id = StringName(id)
	if quests.has(id):
		return
	quests[id] = {"state": "active", "step": 0, "count": 0, "week": Campaign.week}
	if StoryData.QUESTS[id].line == "main" and not is_active(tracked):
		tracked = id
	quest_started.emit(id)
	_evaluate()
	changed.emit()


func track(id: StringName) -> void:
	tracked = id
	changed.emit()


## Call from dialogue: advances any current step that asks you to talk to this person. With
## `quest`, only that quest's: a conversation about one thing leaves their other business waiting.
func talked_to(person: String, quest := "") -> void:
	meet(person)
	var advanced := {}
	for id: StringName in quests.keys():
		if quest != "" and id != StringName(quest):
			continue
		if is_active(id) and current_step(id).get("when", {}).get("talked", "") == person:
			advanced[id] = true
			_advance(id)
	# A quest handed over in this same conversation can tick its own "talk to" step once.
	for id: StringName in quests.keys():
		if quest != "" and id != StringName(quest):
			continue
		if not advanced.has(id) and is_active(id) and current_step(id).get("when", {}).get("talked", "") == person \
				and quests[id].step == 0 and StoryData.QUESTS[id].giver == person:
			_advance(id)
	_evaluate()
	changed.emit()


func set_flag(flag: String) -> void:
	Campaign.flags[flag] = true
	_evaluate()
	changed.emit()


## Raid events, for live counts: store fired, enemy killed.
func begin_raid_tracking(district: StringName) -> void:
	_end_raid_tracking()
	_raid_district = district
	_raid_before = quests.duplicate(true)


func store_fired() -> void:
	_raid_stores += 1
	_evaluate_counts()
	changed.emit()


func enemy_killed(kind: String) -> void:
	_raid_kills[kind] = _raid_kills.get(kind, 0) + 1
	_evaluate_counts()
	changed.emit()


## Folds the raid's counts into saved progress and checks "won a raid in X" steps.
## Returns what changed over the raid, for the report: [line, title, text] per quest.
func raid_finished(district: StringName, won: bool) -> Array:
	var before: Dictionary = _raid_before if not _raid_before.is_empty() else quests.duplicate(true)
	for id: StringName in quests.keys():
		if not is_active(id):
			continue
		var when: Dictionary = current_step(id).get("when", {})
		if current_step(id).has("count"):
			quests[id].count += _live_count(when)
		elif won and when.get("raid_won", "") == String(district):
			_advance(id)
	_end_raid_tracking()
	_evaluate()
	changed.emit()
	return quest_updates(before)


## What happened to each quest since `before` (a copy of `quests`): [line, title, text].
func quest_updates(before: Dictionary) -> Array:
	var updates := []
	for id: StringName in StoryData.QUESTS:
		if not quests.has(id):
			continue
		var data: Dictionary = StoryData.QUESTS[id]
		var was: Dictionary = before.get(id, {})
		var text := ""
		if is_done(id):
			if was.get("state", "") != "done":
				text = "done" + (". " + data.reward_text if data.has("reward_text") else "")
		elif was.is_empty():
			text = "new. " + current_step(id).text
		elif int(was.step) != quests[id].step:
			text = current_step(id).text
		elif int(was.get("count", 0)) != quests[id].count:
			var progress := step_progress(id)
			text = "%s  (%d / %d)" % [current_step(id).text, progress.x, progress.y]
		if text != "":
			updates.append([data.line, data.title, text])
	return updates


func add_evidence(id) -> void:
	id = StringName(id)
	if id in evidence:
		return
	evidence.append(id)
	evidence_found.emit(id)
	changed.emit()


func has_evidence(id) -> bool:
	return StringName(id) in evidence


func meet(person) -> void:
	met[StringName(person)] = true


## Something a person will hold on to; `remembered` marks choices they'll bring up again.
func remember(person, text: String, remembered := false) -> void:
	person = StringName(person)
	meet(person)
	var list: Array = notes.get(person, [])
	for note: Dictionary in list:
		if note.text == text:
			return
	list.append({"text": text, "week": Campaign.week, "remembered": remembered})
	notes[person] = list
	changed.emit()


## Shows a tip the first time only. Returns whether it was shown.
func show_tip(id: StringName) -> bool:
	if id in tips_seen or not StoryData.TIPS.has(id):
		return false
	var needs: String = StoryData.TIPS[id].get("needs", "")
	if needs != "" and not InputMap.has_action(needs):
		return false
	tips_seen.append(id)
	tip_shown.emit(id)
	return true


## A tip's words with each "{key:action}" filled in with the key bound to it now (the tip card
## and the journal's Lessons both show it this way, so a rebound key reads right).
func tip_text(id: StringName) -> String:
	var text: String = StoryData.TIPS.get(id, {}).get("text", "")
	var from := text.find("{key:")
	while from >= 0:
		var to := text.find("}", from)
		if to < 0:
			break
		text = text.substr(0, from) + Settings.key_text(text.substr(from + 5, to - from - 5)) + text.substr(to + 1)
		from = text.find("{key:", from)
	return text


# --- Internals ----------------------------------------------------------------

func _advance(id: StringName) -> void:
	var data: Dictionary = StoryData.QUESTS[id]
	quests[id].step += 1
	quests[id].count = 0
	if quests[id].step >= data.steps.size():
		_complete(id)


func _complete(id: StringName) -> void:
	quests[id].state = "done"
	var data: Dictionary = StoryData.QUESTS[id]
	var reward: Dictionary = data.get("reward", {})
	Campaign.coin += reward.get("coin", 0)
	Campaign.morale = mini(Campaign.morale + reward.get("morale", 0), 10)
	if reward.has("weapon_tier"):
		# The smith's reward: a free reforge of the weapon worn by whoever brought the steel (the
		# last raid's crew member; Brenner if there's been none).
		var member_id: String = Raid.crew_id if Campaign.crew.has(Raid.crew_id) else "brenner"
		for i in reward.weapon_tier:
			Items.reforge(member_id, "weapon")
	if reward.has("crew"):
		# Someone joins the crew (the pens: Nell).
		Campaign.add_crew(reward.crew)
	if tracked == id:
		tracked = &""
	quest_completed.emit(id)
	for next: StringName in data.get("next", []):
		start_quest(next)
	if tracked == &"" and not active_quests("main").is_empty():
		tracked = active_quests("main")[0]


## Steps whose conditions are about the world's state: flags, freed districts.
func _evaluate() -> void:
	_start_due()
	var again := true
	while again:
		again = false
		for id: StringName in quests.keys():
			if not is_active(id):
				continue
			var when: Dictionary = current_step(id).get("when", {})
			var met_now := false
			if when.has("flag"):
				met_now = Campaign.flags.has(when.flag)
			elif when.has("free"):
				met_now = Campaign.is_free(StringName(when.free))
			if met_now:
				_advance(id)
				again = true
	_evaluate_counts()


## Quests that start on their own once the city opens up: "starts": {"tier_open": 2} starts
## when Low Town opens (The Lad on the Stair).
func _start_due() -> void:
	for id: StringName in StoryData.QUESTS:
		var starts: Dictionary = StoryData.QUESTS[id].get("starts", {})
		if starts.has("tier_open") and not quests.has(id) and Campaign.tier_open(int(starts.tier_open)):
			start_quest(id)


func _evaluate_counts() -> void:
	for id: StringName in quests.keys():
		if not is_active(id):
			continue
		var step := current_step(id)
		if step.has("count") and quests[id].count + _live_count(step.when) >= step.count:
			# Bank this raid's part now so it isn't counted again when the raid ends.
			_raid_stores = 0 if step.when.has("stores") else _raid_stores
			if step.when.has("kill"):
				_raid_kills.erase(step.when.kill)
			_advance(id)


func _live_count(when: Dictionary) -> int:
	if when.has("stores"):
		return _raid_stores if String(_raid_district) == when.stores else 0
	if when.has("kill"):
		return _raid_kills.get(when.kill, 0)
	return 0


func _end_raid_tracking() -> void:
	_raid_district = &""
	_raid_stores = 0
	_raid_kills = {}
	_raid_before = {}
	_live_steps = {}
	_raid_line = {}


# --- Saving -------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"quests": quests, "tracked": tracked, "evidence": evidence, "met": met.keys(),
		"notes": notes, "tips_seen": tips_seen}


func from_dict(data: Dictionary) -> void:
	reset()
	for id: String in data.get("quests", {}):
		var q: Dictionary = data.quests[id]
		if StoryData.QUESTS.has(StringName(id)):
			quests[StringName(id)] = {"state": q.state, "step": int(q.step), "count": int(q.get("count", 0)), "week": int(q.get("week", 1))}
	tracked = StringName(data.get("tracked", ""))
	for id: String in data.get("evidence", []):
		evidence.append(StringName(id))
	for person: String in data.get("met", []):
		met[StringName(person)] = true
	for person: String in data.get("notes", {}):
		var list: Array = []
		for note: Dictionary in data.notes[person]:
			list.append({"text": note.text, "week": int(note.week), "remembered": bool(note.get("remembered", false))})
		notes[StringName(person)] = list
	for id: String in data.get("tips_seen", []):
		tips_seen.append(StringName(id))
	# Saves from before a quest that starts on its own (Low Town already open): it starts now.
	_start_due()
	changed.emit()
