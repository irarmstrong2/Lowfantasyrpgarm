class_name DistrictOperation
extends RefCounted
## Every district falls over three raids (Campaign.hold 3 -> 0), one stage of its operation each
## (DistrictData "operation"): its supplies, then something he can't lose, then the officer in his
## yard. Only an extracted victory advances it. Before the last stage a rearguard holds the way
## out and the officer stays behind his walls; a district freed and then contested gets a "held"
## stage of replacement troops, and its officer never comes back.
##
## A stage: "title", "objective" (depot, dispatches, checkpoint or target, or one of the
## rebellion's jobs with people at stake: gallows, collaborator, bread or armoury, each with its
## own words; scripts/raid/rebel_job.gd), "encounter"
## ("rearguard", "" for the officer, or a squad: "strand", "haldt"), "order", "brief", and
## optionally "place" and "thing" (the words for where and what: "the weighing house", "the salt
## sacks"), "target" (the named lieutenant of a target job), "sections", "pool", "officer",
## "officer_line", "rumour", "tip".

## Where and what each objective is about when a stage doesn't say (the Quays' own words).
const PLACES := {&"depot": "the warehouse", &"dispatches": "the counting house", &"checkpoint": "the customs checkpoint", &"target": "the guardhouse",
	&"gallows": "the gallows", &"collaborator": "the informer's shop", &"bread": "the granary", &"armoury": "the armoury"}
## Each stage leans its district's pool toward a kind of soldier (FAVOUR times as likely): the
## regulars who guard his supplies, the specialists who guard what he can't lose, then his own
## heavies in the last raid. A stage with its own "pool" keeps it.
const STAGE_FAVOURS := [
	[&"footman", &"clerk", &"gang_tough"],
	[&"crossbowman", &"grenadier", &"skirmisher", &"duellist", &"warden", &"tallow_lad"],
	[&"shieldman", &"shock_trooper", &"butcher", &"pavisier"],
]
const FAVOUR := 3
## The first stage from the Terraces up: one more man in every ambush (regulars alone were no
## match for a level-7 crew: the bot took 39 damage a raid).
const FIRST_STAGE_EXTRA_FROM_TIER := 3
## The Waterside's last stage (the officer's raid): one more man in every ambush. Without it a
## level-1 crew won 35 of 36 Waterside raids; the first two raids stay as they were.
const LAST_STAGE_EXTRA_BELOW_TIER := 2
const THINGS := {&"depot": "the Varn stores", &"dispatches": "the dispatches", &"checkpoint": "the checkpoint", &"target": "the lieutenant",
	&"gallows": "the condemned", &"collaborator": "the informer", &"bread": "the flour stores", &"armoury": "the weapon racks"}


## The stage for `hold` (3 = the first raid), or the "held" stage once it's been freed. Empty for
## a district without an operation.
static func at_hold(district: StringName, hold: int, liberated := false) -> Dictionary:
	var data := DistrictData.get_district(district)
	var stages: Array = data.get("operation", [])
	if stages.is_empty():
		return {}
	var stage: Dictionary
	if liberated:
		stage = data.get("held", {}).duplicate(true)
		if stage.is_empty():
			stage = {"title": "Hold %s" % data.name, "objective": &"checkpoint", "encounter": "rearguard",
				"place": "the new garrison's checkpoint",
				"order": "Clear the new checkpoint and the rearguard",
				"brief": "%s is dead. The Varn have sent replacement troops: clear their checkpoint, then the rearguard at the cellar hatch." % data.officer,
				"officer": "The occupation rearguard", "officer_line": "Replacement troops. %s will not return." % short_officer(district)}
	else:
		var index := clampi(3 - hold, 0, stages.size() - 1)
		stage = stages[index].duplicate(true)
		if not stage.has("pool"):
			stage.pool = stage_pool(district, index)
		if index == 0 and int(data.get("tier", 1)) >= FIRST_STAGE_EXTRA_FROM_TIER:
			stage.extra = int(stage.get("extra", 0)) + 1
		if index == 2 and int(data.get("tier", 1)) < LAST_STAGE_EXTRA_BELOW_TIER:
			stage.extra = int(stage.get("extra", 0)) + 1
	# Before the last stage the officer keeps to his yard: a rearguard holds the way out.
	if stage.get("encounter", "") == "rearguard" and not stage.has("officer"):
		stage.officer = "%s's rearguard" % short_officer(district)
		stage.officer_line = "%s keeps behind the yard walls. A handful of men hold the cellar hatch." % short_officer(district)
	return stage


## The district's pool leaned toward stage `index`'s soldiers (STAGE_FAVOURS).
static func stage_pool(district: StringName, index: int) -> Dictionary:
	var pool: Dictionary = DistrictData.get_district(district).get("pool", {}).duplicate()
	for id: StringName in pool:
		if id in STAGE_FAVOURS[clampi(index, 0, STAGE_FAVOURS.size() - 1)]:
			pool[id] = int(pool[id]) * FAVOUR
	return pool


## The officer's surname ("Ferren" for Sergeant-Major Ulla Ferren).
static func short_officer(district: StringName) -> String:
	var name: String = DistrictData.get_district(district).get("officer", "the officer")
	return name.get_slice(" ", name.get_slice_count(" ") - 1)


## Where a stage's job is, and what it is about (PLACES and THINGS when it doesn't say).
static func place(stage: Dictionary) -> String:
	return stage.get("place", PLACES.get(StringName(stage.get("objective", &"depot")), "the warehouse"))


static func thing(stage: Dictionary) -> String:
	if StringName(stage.get("objective", "")) == &"target":
		return stage.get("target", "the lieutenant")
	return stage.get("thing", THINGS.get(StringName(stage.get("objective", &"depot")), "the Varn stores"))


## "the salt sacks" -> "Salt sacks": a marker's label.
static func label(words: String) -> String:
	var bare := words.trim_prefix("the ")
	return bare.left(1).to_upper() + bare.substr(1)
