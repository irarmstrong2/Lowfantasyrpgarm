class_name OfficerScenes
extends RefCounted
## The named enemies on screen (docs/mockups/cycle15.html): an entrance and a fall for each of the
## eleven district officers and Marshal Haldt, and Inquirer Morrow's warning and fall. They play in
## the raid's own world (scripts/cutscene/raid_scenes.gd), so the camera marks are named for where
## they sit round the man (RaidScenes.Stage answers them), not placed in a stage of their own.
##
## Each officer is compact data, made into SceneData-style scenes by entrance() and fall():
##   "desc": his name card's line (his name and district come from DistrictData);
##   "entrance", "fall" (at his death) and "street" (as you escape): shots as
##   [seconds, camera, words]. Words in quotes are his own (his surname over them); other words
##   are read (a letter, a list). The camera "card" shows his name card; "black" is a black card.
##   The street ends with the district's name, "<District> · free", by itself.
##   "brenner": the entrance's last line when Brenner is in the crew (Vant knows him).
## Cameras (RaidScenes.Stage): over (high, dropping toward him), close, hands, card, wide (behind
## you, on him), low (by him on the ground), insert (down at his feet), stair (low, handheld, in),
## street (wide over the way you came in).

const ENTRANCE_FADE := 0.5
const FREE_CARD := 2.0
## Each camera's ease along its move.
const EASES := {"over": "in_out", "close": "out", "hands": "linear", "card": "out", "wide": "in_out",
	"low": "out", "insert": "linear", "stair": "in_out", "street": "in_out"}

const OFFICERS := {
	&"quays": {"desc": "A tidy man who counts everything, including the dead.",
		"entrance": [[3, "over"], [4, "hands", "\"...forty-one. Forty-two.\""], [3, "card"],
			[3, "wide", "\"Count them, then count yourselves. One. Two. Three.\""]],
		"fall": [[3, "low", "\"That's... not the right number.\""], [3, "insert"]],
		"street": [[4, "street"]]},
	&"saltmarket": {"desc": "Has a crossbow and no patience.",
		"entrance": [[3, "over"], [4, "close"], [3, "card"],
			[3, "wide", "\"You're the one who cost me my salt. Stand where I can see you.\""]],
		"fall": [[3, "low", "\"Should've... kept my distance.\""],
			[3, "insert", "A letter in her coat: “Mother, the city is quiet now. I think they will let me come home in the spring.”"]],
		"street": [[3, "street"]]},
	&"tanners_row": {"desc": "Nineteen, terrified, and dangerous because of it.",
		"entrance": [[3, "over"], [4, "close"], [3, "card"],
			[3, "wide", "\"S-stay back! Jessen will hang me if you take Tanners' Row!\""]],
		"fall": [[3, "low", "\"I want to go home.\""], [3, "insert"]],
		"street": [[3, "street"]]},
	&"shambles": {"desc": "A butcher's son who learned the trade twice.",
		"entrance": [[3, "over"], [4, "hands"], [3, "card"],
			[4, "wide", "\"Another side of beef walking in on its own. I'll weigh you.\""]],
		"fall": [[3, "low", "\"Hung up... like the rest of them...\""],
			[3, "insert", "A letter in Sorn's coat, never sent: “I have done things here I will not write down.”"]],
		"street": [[4, "street"]]},
	&"weavers_steps": {"desc": "Counts thread, coin and men the same way: twice, then once more.",
		"entrance": [[3, "over"], [4, "hands"], [3, "card"],
			[3, "wide", "\"One more thread loose. I'll snip it.\""]],
		"fall": [[3, "close", "\"Lost... the count...\""], [3, "insert"]],
		"street": [[4, "street"]]},
	&"candle_lane": {"desc": "Runs the lane like a chandler: everything weighed, nothing wasted, nobody warm.",
		"entrance": [[3, "over"], [4, "hands"], [3, "card"],
			[3, "wide", "\"Mind the pots. They cost more than you do.\""]],
		"fall": [[3, "low", "\"Snuffed.\""], [2, "insert"]],
		"street": [[4, "street"]]},
	&"goldsmiths_walk": {"desc": "Weighs every ring twice and every man once.",
		"entrance": [[3, "over"], [4, "hands"], [3, "card"],
			[3, "wide", "\"I weigh every man once. You'll come up light.\""]],
		"fall": [[3, "low", "\"Weighed... and wanting.\""],
			[3, "insert", "A letter in Halm's coat, from the Commission: “Your request for transfer is denied.”"]],
		"street": [[4, "street"]]},
	&"bourse": {"desc": "Pays the garrison on time, every time, out of other people's money.",
		"entrance": [[3, "over"], [4, "hands"], [3, "card"],
			[3, "wide", "\"You've cost me a payday. I collect.\""]],
		"fall": [[3, "low", "\"Put it... on my account.\""], [3, "insert"]],
		"street": [[4, "street"]]},
	&"lindenhall": {"desc": "Billeted in the Alderwoman's summer house, and very polite about it.",
		"entrance": [[3, "over"], [4, "hands"], [3, "card"],
			[4, "close", "\"How very rude. Still, I fence politely. At first.\""]],
		"fall": [[3, "low", "\"Forgive me. I was... a guest here.\""], [3, "insert"]],
		"street": [[4, "street"]]},
	&"outer_ward": {"desc": "Holds the wall the way she holds a grudge: patiently.",
		"entrance": [[3, "over"], [4, "close"], [3, "card"],
			[3, "low", "\"A year I've held this wall. Come on, then.\""]],
		"fall": [[3, "low", "\"Should have... held the wall.\""],
			[3, "insert", "Kask carried a list of names, most crossed through. Yours is at the bottom, not yet crossed."]],
		"street": [[4, "street"]]},
	&"treasury": {"desc": "Has counted the vaults every night since he found them half empty.",
		"entrance": [[3, "over"], [4, "hands"], [3, "card"],
			[3, "wide", "\"Another thief at the vaults. I hang thieves.\""]],
		"brenner": "\"You. I know you. You were here the night the gold went.\"",
		"fall": [[3, "low", "\"Every vault... counted...\""], [3, "insert"]],
		"street": [[4, "street"]]},
	&"keep": {"desc": "Thinks Jessen is too clever by half, and that the sword is clever enough.",
		"entrance": [[4, "stair"], [3, "over"], [3, "card"],
			[4, "wide", "\"Haldt. Marshal of the Confederacy. Kneel, or die standing.\""]],
		"fall": [[3, "low", "\"The sword was clever enough. Until now.\""], [3, "insert"]],
		"street": [[4, "street"]]},
}

## Inquirer Morrow (Campaign.HUNTER): his warning the first time he joins a fight, and his fall.
const MORROW := {"name": "Inquirer Morrow", "speaker": "Morrow",
	"desc": "The Commission's hunter. He's never let a warrant lapse.",
	"warning": [[3, "over"], [3, "hands"], [3, "card"],
		[3, "wide", "\"Your name's on my warrant. I always serve them.\""]],
	"fall": [[3, "low", "\"There'll be... another warrant.\""], [3, "insert"],
		[3, "street", "The Commission is looking for a new man, and finding none."]]}

const MORROW_WARNING := &"morrow_warning"
const MORROW_FALL := &"morrow_fall"


static func has(district: StringName) -> bool:
	return OFFICERS.has(district)


static func entrance_id(district: StringName) -> StringName:
	return StringName("entrance_" + String(district))


static func fall_id(district: StringName) -> StringName:
	return StringName("fall_" + String(district))


## The officer's surname, over his own words ("Ferren" for Sergeant-Major Ulla Ferren).
static func surname(district: StringName) -> String:
	var officer := String(DistrictData.get_district(district).get("officer", ""))
	return officer.get_slice(" ", officer.get_slice_count(" ") - 1)


## His entrance: about 13 seconds, ending on his line. With Brenner in the crew Vant says his own.
static func entrance(district: StringName, crew_id := "") -> Dictionary:
	if not has(district):
		return {}
	var data: Dictionary = OFFICERS[district]
	var info := DistrictData.get_district(district)
	var plan: Array = data.entrance.duplicate(true)
	if crew_id == "brenner" and data.has("brenner"):
		plan[-1] = [plan[-1][0], plan[-1][1], data.brenner]
	var shots := _shots(plan, surname(district), {"name": info.get("officer", ""), "desc": data.desc}, "entrance")
	shots[0].fade_in = ENTRANCE_FADE
	shots[-1].fade_out = ENTRANCE_FADE
	return {"id": entrance_id(district), "title": "%s: the yard" % info.get("officer", ""), "officer": info.get("officer", ""),
		"district": district, "in_world": true, "shots": shots}


## His fall: his death line and what he leaves behind (part "death", at his death), then the street
## coming back out and "<District> · free" (part "street", as you get clear). part() splits them.
static func fall(district: StringName) -> Dictionary:
	if not has(district):
		return {}
	var data: Dictionary = OFFICERS[district]
	var info := DistrictData.get_district(district)
	var shots := _shots(data.fall, surname(district), {}, "death")
	shots[0].fade_in = 0.3
	shots[-1].fade_out = 0.4
	var street := _shots(data.street, surname(district), {}, "street")
	street[0].fade_in = 0.6
	street.append({"t": FREE_CARD, "black": true, "words": "%s · free" % info.get("name", ""), "part": "street"})
	shots.append_array(street)
	return {"id": fall_id(district), "title": "%s: the fall" % info.get("officer", ""), "officer": info.get("officer", ""),
		"district": district, "in_world": true, "shots": shots}


static func morrow_warning() -> Dictionary:
	var shots := _shots(MORROW.warning, MORROW.speaker, {"name": MORROW.name, "desc": MORROW.desc}, "warning")
	shots[0].fade_in = ENTRANCE_FADE
	shots[-1].fade_out = ENTRANCE_FADE
	return {"id": MORROW_WARNING, "title": "Inquirer Morrow: the warrant", "officer": MORROW.name, "in_world": true, "shots": shots}


static func morrow_fall() -> Dictionary:
	var shots := _shots(MORROW.fall, MORROW.speaker, {}, "death")
	shots[0].fade_in = 0.3
	# By path: this compiles before the autoloads exist.
	var notice := int(load("res://scripts/autoload/campaign.gd").HUNTER_KILL_NOTICE)
	shots.append({"t": FREE_CARD, "black": true, "words": "Varn notice falls by %s" % ["one", "two", "three", "four"][clampi(notice, 1, 4) - 1], "part": "death"})
	return {"id": MORROW_FALL, "title": "Inquirer Morrow: the fall", "officer": MORROW.name, "in_world": true, "shots": shots}


## A scene with only one part's shots ("death" or "street"), under the same id.
static func part(scene: Dictionary, which: String) -> Dictionary:
	var out := scene.duplicate()
	out.shots = (scene.get("shots", []) as Array).filter(func(shot: Dictionary) -> bool: return shot.get("part", "") == which)
	return out


## Every scene here by id (SceneData.get_scene asks), for the journal's list.
static func get_scene(id: StringName) -> Dictionary:
	var name := String(id)
	if id == MORROW_WARNING:
		return morrow_warning()
	if id == MORROW_FALL:
		return morrow_fall()
	if name.begins_with("entrance_"):
		return entrance(StringName(name.trim_prefix("entrance_")))
	if name.begins_with("fall_"):
		return fall(StringName(name.trim_prefix("fall_")))
	return {}


## Every id, for tests: twelve entrances, twelve falls, Morrow's two.
static func all_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for district: StringName in OFFICERS:
		out.append(entrance_id(district))
		out.append(fall_id(district))
	out.append_array([MORROW_WARNING, MORROW_FALL])
	return out


static func _shots(plan: Array, speaker: String, card: Dictionary, part_name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for step: Array in plan:
		var camera := String(step[1])
		var shot := {"t": float(step[0]), "part": part_name}
		if camera == "black":
			shot.black = true
		else:
			shot.camera = {"from": camera + "_a", "to": camera + "_b", "ease": EASES.get(camera, "in_out")}
			if camera == "stair":
				shot.camera.shake = 0.05
		if camera == "card":
			shot.card = card
		if step.size() > 2 and String(step[2]) != "":
			var words := String(step[2])
			shot.words = words
			if words.begins_with("\""):
				shot.speaker = speaker
		# An optional fourth element: any other shot keys (Codex's "look", "dof", "actors", "cues"...).
		if step.size() > 3 and step[3] is Dictionary:
			shot.merge(step[3], true)
		out.append(shot)
	return out
