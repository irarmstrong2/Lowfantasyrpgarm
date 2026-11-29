extends Node
## The long game: which districts the Varn still hold, the crew, Coin, Notice and the week.
## Saved to one of three slots (user://saves/slot_1.json to slot_3.json) after every raid, with
## the Story's progress inside. See docs/design.md for the rules and numbers.

signal changed

## 2 added the story; version 1 saves still load (as if the prologue had been played).
## 4 added reprisals and factions; older saves load with none of either and a fresh seed.
const SAVE_VERSION := 4
const HUB_SCENE := "res://scenes/old_baths.tscn"
const RAID_SCENE := "res://scenes/raid/raid.tscn"
const GAZETTE := "res://scripts/ui/gazette.gd"
## What a rebellion job (the gallows, the informer, bread, the armoury) costs or wins.
const REBELLION := "res://scripts/raid/rebellion.gd"
## What the Gazette says of a raid's other deeds (a prisoner, a district freed, Morrow).
const CITY_NEWS := "res://scripts/story/city_news.gd"
const START_HOLD := 3
## The uprising breaks when the people's spirits reach 0 while Varn notice is this high; it's
## warned of a week ahead, when spirits are low and Notice is near it.
const BREAK_NOTICE := 8
## What each level is worth: health, and a share more damage.
const HEALTH_PER_LEVEL := 6.0
## Each point of armour weight: rolls cost this much more stamina, and the run this much slower.
const WEIGHT_DODGE := 3.0
const WEIGHT_SLOW := 0.03
## The week's condition (week_condition()), named in the Gazette and the briefing and felt in
## every raid that week. A third of weeks are quiet ("").
const CONDITIONS := {
	&"rain": {"name": "Rain", "brief": "Rain all week: crossbow strings go slack and misfire.",
		"rumour": "Rain off the sea all week. The Varn crossbowmen are cursing their strings."},
	&"fog": {"name": "Fog", "brief": "Fog off the harbour: anyone can get behind a man. Strikes from behind do x1.5.",
		"rumour": "Fog off the harbour. You can't see your own hand on the Steps."},
	&"curfew": {"name": "Curfew", "brief": "Curfew: one more patrol in every ambush, and the strongboxes are fuller.",
		"rumour": "The Varn have called a curfew. Twice the patrols, and the coin locked up behind them."},
	&"feast": {"name": "Feast day", "brief": "A feast day: the garrison's drunk. Their blows come slower.",
		"rumour": "It's a saint's day tomorrow. The garrison's been at the wine since noon."},
}
const CONDITION_ODDS := [&"", &"", &"rain", &"fog", &"curfew", &"feast"]
## Feast day: enemy wind-ups this much slower.
const FEAST_WINDUP := 1.2
## Scars: a crew member who falls in a raid keeps one they don't have yet (up to MAX_SCARS).
## Each costs something and gives something; crew_bonus applies them.
const SCARS := {
	&"torn_ear": {"name": "A torn ear", "says": "8 less health, 5% more damage: it makes for an angrier fighter",
		"health": -8.0, "damage": 0.05},
	&"bad_knee": {"name": "A bad knee", "says": "4% slower, but a shove breaks 10 more guard: the feet stay planted",
		"speed": -0.04, "shove_poise": 10.0},
	&"cracked_ribs": {"name": "Cracked ribs", "says": "10 less stamina, 12 more health: they knit thick",
		"stamina": -10.0, "health": 12.0},
	&"burned_hand": {"name": "A burned hand", "says": "4% less damage, and burning ground hurts a quarter less",
		"damage": -0.04, "burn_resist": 0.25},
}
const MAX_SCARS := 3
## Going quiet: strongboxes hold this share of their coin.
const QUIET_COIN := 0.67


## Going quiet takes the Tallow Men's back ways in and out (Wick's "quiet way out"): only while
## their deal stands.
func can_go_quiet() -> bool:
	return has_deal(&"tallow")

## Building out the Old Baths (bought from Pell, dialogue/pell.dialogue): once each, for coin.
const IMPROVEMENTS := {
	&"infirmary": {"name": "An infirmary", "cost": 150,
		"does": "wounded crew are out half as long (never less than a raid), and everyone carries one more field dressing"},
	&"forge": {"name": "A forge", "cost": 200, "does": "the smith works here: reforging costs a quarter less"},
	&"map_room": {"name": "A map room", "cost": 180, "does": "charts and runners: Varn notice falls by one every week"},
}
const DAMAGE_PER_LEVEL := 0.05
## While you take the Council's coin and the people's spirits reach this, the Alderwoman gets
## nervous: once, Coss tells the Varn where you freed last (a reprisal there).
const COUNCIL_SELLS_AT := 8
## From this Notice every ambush has one more Varn in it (raid_options).
const HEAVY_NOTICE := 6
## From this Notice the Commission hangs people you know (StoryData.KNOWN_HANGINGS).
const KNOWN_HANG_NOTICE := 7
const WOUND_RAIDS := 2
const SMITH_COSTS := [60, 150, 300]
## The recruiter's drill (Candle Lane): raids give this much more experience.
const RECRUITER_XP := 1.2
const WEAPON_TIERS := ["Rusted", "Issue", "Forged", "Masterwork"]
## The week's hanging, read in order: the Gazette's front page.
const HANGINGS := [
	"The Commission hanged a ferryman on Thursday. The placard said he opened the gate.",
	"Two dockers hanged for 'conspiracy'. Jessen attended, and sneezed throughout.",
	"A schoolmaster hanged. He had written a pamphlet about bread prices.",
	"The Commission hanged a woman for hiding her son from the levy.",
	"Nobody hanged this week. The gallows were being repaired. People are calling it a mercy.",
	"A Tallow Man hanged. Mother Grist sent flowers to the customs house.",
	"The Commission hanged three conscripts who deserted. They were Varn.",
]
## How hard the Varn hit, how long their attacks wind up, and how many come to each ambush.
## Sergeant is the game as designed. (No choice screen yet: it waits for its mockup.)
const DIFFICULTIES := {
	&"recruit": {"name": "Recruit", "damage_taken": 0.75, "windup": 1.15, "extra_per_ambush": 0},
	&"sergeant": {"name": "Sergeant", "damage_taken": 1.0, "windup": 1.0, "extra_per_ambush": 0},
	&"veteran": {"name": "Veteran", "damage_taken": 1.25, "windup": 1.0, "extra_per_ambush": 1},
}
const DEFAULT_DIFFICULTY := &"sergeant"
## Save slots, each its own file in saves_dir.
const SLOTS := 3
## Scenes whose time isn't play time (as Pause.NOT_IN): the title and the opening cards.
const NO_PLAY_TIME := ["Title", "Intro"]
const PAUSE_SCREEN := "res://scripts/ui/pause_screen.gd"

## The slots' folder. Tests point it at a folder of their own.
var saves_dir := "user://saves"
## The single save from before there were slots. migrate_legacy_save() moves it into a slot.
var legacy_save_path := "user://save.json"
## The slot in play, 1 to SLOTS. 0 until the title loads or starts a campaign: a blank campaign
## on a cold start belongs to no slot, so it can't be saved over one.
var slot := 0:
	set(value):
		slot = clampi(value, 0, SLOTS)
## Where save_game() writes: the slot in play's file, unless it's set to a file of its own (the
## tests do that, so they never touch real saves). Empty while no slot is in play.
var save_path: String:
	get:
		if _save_path_override != "":
			return _save_path_override
		return slot_path(slot) if slot > 0 else ""
	set(value):
		_save_path_override = value
## Seconds played in this campaign: the hub, raids, the prologue and memories, but not the title,
## the opening cards or the pause screen. Saved with it.
var play_seconds := 0
var _save_path_override := ""
## One of DIFFICULTIES; anything else (an unknown name in a save) falls back to Sergeant.
## Setting it also sets every enemy's wind-up length (EnemyBase.windup_mult).
var difficulty: StringName = DEFAULT_DIFFICULTY:
	set(value):
		difficulty = StringName(value) if DIFFICULTIES.has(StringName(value)) else DEFAULT_DIFFICULTY
		EnemyBase.windup_mult = DIFFICULTIES[difficulty].windup

var week := 1
var coin := 0
var notice := 0
var morale := 3
var hold := {}
var services: Array[StringName] = []
var crew := {}
var flags := {}
## The last raid's report (or a quiet week's news), shown when the hub opens. Cleared once
## shown. scripts/ui/raid_report.gd reads it.
var last_report := {}
## Reprisals and factions (docs/design.md; the numbers and words are in FactionData):
## districts the Varn came back for (id -> the week they did), the week each district was last
## freed, influence with the Old Council and the Tallow Men (−3..+3), deals that stand (id ->
## the week they began), envoys (id -> the week they're at the Old Baths, −1 once answered), and
## the seed the weekly reprisal roll mixes with the week.
var contested := {}
var freed_week := {}
var influence := {}
var deals := {}
var envoys := {}
var rng_seed := 1
## Set by the title's Continue and Load (not saved): the first arrival at the Old Baths this
## session opens the journal on the tracked quest.
var resumed := false


func _ready() -> void:
	new_campaign()
	# The play clock: real seconds (hit-stop slows Engine.time_scale), and it keeps counting
	# while dialogue or another screen pauses play.
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.ignore_time_scale = true
	clock.process_mode = Node.PROCESS_MODE_ALWAYS
	clock.timeout.connect(_tick)
	add_child(clock)


func new_campaign(new_difficulty: StringName = DEFAULT_DIFFICULTY) -> void:
	difficulty = new_difficulty
	play_seconds = 0
	week = 1
	coin = 0
	notice = 0
	morale = 3
	hold.clear()
	for id: StringName in DistrictData.DISTRICTS:
		hold[id] = START_HOLD
	services.clear()
	crew = {
		"brenner": {"name": "Hask Brenner", "level": 1, "xp": 0, "wounded": 0, "skills": [], "flashbacks": 0, "scars": []},
	}
	flags.clear()
	last_report = {}
	_reset_standing()
	Story.reset()
	Items.reset()
	changed.emit()


# --- Queries -------------------------------------------------------------------

func is_free(district: StringName) -> bool:
	return hold[district] <= 0


func tier_open(tier: int) -> bool:
	if tier <= 1:
		return true
	# A reprisal doesn't close a tier again: contested districts still count.
	var free := DistrictData.in_tier(tier - 1).filter(func(id: StringName) -> bool: return is_free(id) or is_contested(id)).size()
	return free >= 2


## "free", "held" (can be raided) or "locked" (tier not open, or no raid data yet).
## "contested": freed, then taken back by a reprisal (Hold 1, its service suspended).
func district_state(district: StringName) -> String:
	if is_contested(district):
		return "contested"
	if is_free(district):
		return "free"
	var data := DistrictData.get_district(district)
	if not tier_open(data.tier) or not data.has("sections"):
		return "locked"
	# The Keep waits for the Outer Ward and the Treasury.
	if data.get("needs", []).any(func(other: StringName) -> bool: return not is_free(other)):
		return "locked"
	return "held"


func available_crew() -> Array[String]:
	var ready: Array[String] = []
	for id: String in crew:
		if crew[id].wounded <= 0:
			ready.append(id)
	return ready


static func xp_needed(level: int) -> int:
	return 80 + 40 * level


## Stats a crew member brings into a raid from levels, worn gear and learned skills, and the
## difficulty's damage taken. Skill keys (block_cost, parry_window, ...) pass through as they
## are for player.apply_loadout(); see scripts/story/skill_data.gd.
func crew_bonus(crew_id: String) -> Dictionary:
	var member: Dictionary = crew.get(crew_id, {"level": 1, "skills": []})
	var base := CrewData.get_crew(crew_id)
	var level: int = member.level
	var gear := Items.bonus(crew_id)
	var skills := SkillData.effects(crew_id, member.get("skills", []))
	var scarred := scar_effects(crew_id)
	var bonus := skills.duplicate()
	bonus.merge({
		"max_health": base.get("max_health", 100.0) + HEALTH_PER_LEVEL * (level - 1) + gear.get("health", 0.0) + scarred.get("health", 0.0),
		"damage_mult": (1.0 + DAMAGE_PER_LEVEL * (level - 1)) * (1.0 + gear.get("damage", 0.0)) * (1.0 + skills.get("damage", 0.0)) * (1.0 + scarred.get("damage", 0.0)),
		"damage_taken_mult": DIFFICULTIES[difficulty].damage_taken,
		"max_stamina": base.get("max_stamina", 100.0) + gear.get("stamina", 0.0) + skills.get("max_stamina", 0.0) + scarred.get("stamina", 0.0),
		"strongbox_coin": gear.get("strongbox_coin", 0.0) + skills.get("strongbox_coin", 0.0) + (0.25 if week_condition() == &"curfew" else 0.0),
		"free_bolt_blocks": gear.get("free_bolt_blocks", false),
		# Skills that add to the crew member's own numbers (Third roll, Quick catch).
		"dodge_charges": int(base.get("dodge_charges", 1)) + int(skills.get("dodge_charges", 0)) + int(gear.get("dodge_charges", 0)),
		# Rolls in a row come back after a breath (a lone roll comes back at once).
		"dodge_refill": maxf(base.get("dodge_refill", 0.0), 0.8 if int(gear.get("dodge_charges", 0)) > 0 else 0.0),
		# Weight: mail and plate make rolls dearer and the run slower.
		"dodge_cost": skills.get("dodge_cost", base.get("dodge_cost", 25.0)) + WEIGHT_DODGE * int(gear.get("weight", 0)),
		"speed_mult": 1.0 - WEIGHT_SLOW * int(gear.get("weight", 0)) + scarred.get("speed", 0.0),
		"catch_window": base.get("catch_window", 0.0) + skills.get("catch_window", 0.0),
		# Low Town's Named pieces: Sorn's apron, Vane's thimble, Dask's tallow stub.
		"burn_taken_mult": 1.0 - gear.get("burn_resist", 0.0) - scarred.get("burn_resist", 0.0),
		"belt_slots": int(base.get("belt_slots", 0) + gear.get("belt_slots", 0.0) + skills.get("belt_slots", 0.0)),
		"dressing_heal": gear.get("dressing_heal", 0.0) + skills.get("dressing_heal", 0.0),
		# The upper city's Named pieces add to the same numbers as skills.
		"shove_poise": skills.get("shove_poise", 0.0) + gear.get("shove_poise", 0.0) + scarred.get("shove_poise", 0.0),
		# A tempered weapon: lighter swings, or heavier blows (ItemData.TEMPERS).
		"swing_discount": skills.get("swing_discount", 0.0) + gear.get("swing_discount", 0.0),
		"swing_poise": gear.get("swing_poise", 0.0),
		"officer_valuables": skills.get("officer_valuables", 0.0) + gear.get("officer_valuables", 0.0),
		"riposte_mult": maxf(skills.get("riposte_mult", 2.0), gear.get("riposte_mult", 2.0)),
		"call_ins": 1 + int(gear.get("call_ins", 0)),
		# Moves their skills unlock (SkillData "kind": "move"): Player.apply_loadout's trigger table.
		"moves": skills.get("moves", []),
		# Which weapon line they're carrying: another line's moves replace their own (CrewData "lines").
		"weapon_line": StringName(Items.wearing(crew_id).weapon.get("id", &"")),
		# The hanged man come back: in Defaced plate, the garrison knows who he is.
		"dread": crew_id == "brenner" and Items.armour_stage(crew_id) == 3 and Items.wearing(crew_id).armour.get("id", &"") != &"leathers",
	}, true)
	# Morrow's warrant: strikes from behind, the better of it and their own (Nell's Blind side).
	if gear.has("behind_mult"):
		bonus.behind_mult = maxf(float(bonus.get("behind_mult", base.get("behind_mult", 1.0))), float(gear.behind_mult))
	return bonus


## Options for RaidGenerator.generate() from the difficulty (Veteran's extra enemy per ambush).
## Escalation adds to it: one more in every ambush once Varn notice is high, and one more in
## the Citadel.
func raid_options(district: StringName = &"") -> Dictionary:
	var curfew := 1 if week_condition() == &"curfew" else 0
	return {"extra_per_ambush": DIFFICULTIES[difficulty].extra_per_ambush + garrison_extra(district) + curfew,
		"tallow_toughs": GRUDGE_TOUGHS if tallow_hunting(district) else 0, "hunter": hunter_comes(district),
		# Mother Grist doesn't send her lads against a crew that pays her.
		"tallow_friends": has_deal(&"tallow")}


## The Commission's hunter. From HEAVY_NOTICE, Inquirer Morrow can join one fight in a raid
## (HUNTER_ODDS, from the campaign's seed, the week and the district, so the briefing knows).
## Each raid he lives through, he comes back tougher (per_escape, up to max_marks) and says so
## ("lines", by how often you've got away). Killing him takes HUNTER_KILL_NOTICE off Notice, for
## good, and pays his warrant (ItemData).
const HUNTER := {"name": "Inquirer Morrow", "health": 0.8, "per_escape": 0.15, "max_marks": 3,
	# His one-handed sword (morrow_art.gd shows it) and its moves; officer.gd merges his charge
	# onto the "lunge".
	"signature": {"move": "charge", "line": "You've run far enough.", "death": "There'll be... another warrant.",
		"moves": {
			&"sweep": {"windup": 0.5, "recovery": 0.6, "damage": 17.0, "lunge": 2.5,
				"animation": "1H_Melee_Attack_Slice_Horizontal", "reach": 1.9, "width": 2.6},
			&"lunge": {"windup": 0.8, "strike": 0.25, "recovery": 0.9, "damage": 22.0, "lunge": 16.0,
				"animation": "1H_Melee_Attack_Stab", "reach": 1.7, "width": 1.0, "marker": 5.5},
		}},
	"lines": ["Your name's on my warrant. I always serve them.",
		"You got away from me once. People talk about that.",
		"Twice now. I've stopped sleeping.",
		"I've buried my career chasing you. I'll bury you with it."],
	"rumour": "The Commission has sent its hunter, Inquirer Morrow. They say he's never let a warrant lapse.",
	"dead_rumour": "Inquirer Morrow was carried out under a sheet. The Commission is looking for a new man, and finding none."}
## Jessen's last letter (_week_news), once Nell has told the postern as it was and either Notice
## runs high or Brenner has told the stair as it was too: peace for Nell's name at the trial.
const JESSEN_LETTER := ["Jessen writes",
	"A letter under the Old Baths door, in Commission wax: \"Sergeant. We are both tired, and I have a cold I cannot shift. Somebody opened the postern. Give the hall the dock girl who lifted the bar, and I will sign a peace the Thursday after. Nobody else need hang. With real regret, I. Jessen.\"",
	"Name Nell at the trial, and the Varn sign a peace"]
const HUNTER_ODDS := 0.5
const HUNTER_KILL_NOTICE := 2


func hunter_comes(district: StringName) -> bool:
	if notice < HEAVY_NOTICE or flags.get("hunter_dead", false) or district == &"":
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, week, district, "hunter"])
	return rng.randf() < HUNTER_ODDS


## How many raids he's lived through (0 to HUNTER.max_marks).
func hunter_marks() -> int:
	return int(flags.get("hunter_marks", 0))


## The Tallow Men's grudge (an insult to Wick, or a deal ended): two of Mother Grist's Tallow lads
## join one fight in every raid in Waterside and Low Town, their streets.
const GRUDGE_TOUGHS := 2
const GRUDGE_TIERS := 2


func tallow_hunting(district: StringName) -> bool:
	return bool(flags.get("tallow_grudge", false)) and district != &"" 		and int(DistrictData.get_district(district).get("tier", 1)) <= GRUDGE_TIERS


## This week's condition (CONDITIONS key, or &"" for a quiet week), from the campaign's seed, so
## the same save gets the same weather. Week 1 is always quiet.
func week_condition(for_week := -1) -> StringName:
	var w := week if for_week < 0 else for_week
	if w <= 1:
		return &""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, w, "weather"])
	return CONDITION_ODDS[rng.randi_range(0, CONDITION_ODDS.size() - 1)]


## Extra enemies per ambush from escalation (Notice), and by tier: one more in Low Town and the
## Terraces, two in the Citadel (two on the Terraces was a wall at level 7: the bot won a third).
const TIER_GARRISON := {1: 0, 2: 1, 3: 1, 4: 2}


func garrison_extra(district: StringName = &"") -> int:
	var extra := 1 if notice >= HEAVY_NOTICE else 0
	if district != &"":
		extra += int(TIER_GARRISON.get(int(DistrictData.get_district(district).tier), 0))
	return extra


## Why the garrison is heavier, for the briefing ("" when it isn't).
func garrison_reason(district: StringName) -> String:
	var why: Array[String] = []
	if notice >= HEAVY_NOTICE:
		why.append("the Varn are hunting you")
	if tallow_hunting(district):
		why.append("Mother Grist's lads are out for you, two of them in one fight")
	if hunter_comes(district):
		why.append("%s is out with them, and he's looking for you" % HUNTER.name)
	var tier := int(DistrictData.get_district(district).tier)
	if tier >= 4:
		why.append("the Citadel is their last stand")
	elif tier == 3:
		why.append("the Terraces pay for good guards")
	elif tier == 2:
		why.append("Low Town's garrison has been doubled since the Quays fell")
	return ", and ".join(why) + ("." if not why.is_empty() else "")


## Gives `crew_id` a scar they don't have yet (from the campaign's seed and the week), or &""
## when they've had enough.
func _scar(crew_id: String) -> StringName:
	var member: Dictionary = crew.get(crew_id, {})
	var have: Array = member.get("scars", [])
	if member.is_empty() or have.size() >= MAX_SCARS:
		return &""
	var open: Array = SCARS.keys().filter(func(id: StringName) -> bool: return not id in have)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, week, crew_id, "scar"])
	var scar: StringName = open[rng.randi_range(0, open.size() - 1)]
	have.append(scar)
	member.scars = have
	return scar


## What `crew_id`'s scars add up to: health, damage, stamina, speed, shove_poise, burn_resist.
func scar_effects(crew_id: String) -> Dictionary:
	var out := {}
	for scar in crew.get(crew_id, {}).get("scars", []):
		for key: String in SCARS.get(StringName(scar), {}):
			if not key in ["name", "says"]:
				out[key] = out.get(key, 0.0) + float(SCARS[StringName(scar)][key])
	return out


## Side goals: one optional goal a raid, on top of its job, picked from the campaign's seed, the
## week and the district (so the briefing knows it). Done on a won raid, it pays its reward.
const SIDE_GOALS := {
	&"crates": {"says": "Smash every crate", "reward": "20 coin", "coin": 20},
	&"elite": {"says": "Kill an elite soldier", "reward": "something worth selling", "valuable": true, "from_tier": 2},
	&"unbound": {"says": "Bind no wounds", "reward": "no Varn notice from the raid", "notice": -1},
	&"swift": {"says": "Get out inside four minutes", "reward": "25 coin", "coin": 25, "seconds": 240.0},
}
const SIDE_VALUABLES: Array[StringName] = [&"varn_silver", &"silver_chalice", &"paymasters_purse"]


func side_goal(district: StringName) -> StringName:
	var tier := int(DistrictData.get_district(district).get("tier", 1))
	var open: Array = SIDE_GOALS.keys().filter(func(id: StringName) -> bool: return tier >= int(SIDE_GOALS[id].get("from_tier", 1)))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, week, district, "side goal"])
	return open[rng.randi_range(0, open.size() - 1)]


## Crew talk at the Old Baths: after something that marks the crew, one of them wants a word
## (a marker over them, and their dialogue's "talk" branch). Kinds: "fell" (they fell on a
## raid), "carried" (Brenner did, and they were at home), "freed" (a district freed), "built" (an
## improvement). Each once per speaker. The answer: comfort them (the people +1), or tell it hard
## (the people -1, but they learn from it: TALK_XP experience).
const TALKERS := ["nell", "oddo", "ravel"]
const TALK_XP := 60


## The talk `speaker` is waiting to have ("" when none). A String, for dialogue.
func talk_for(speaker) -> String:
	return String(flags.get("talk_" + String(speaker), ""))


## Someone wants a word about `kind`: whoever raided, if it wasn't Brenner, or else the first at
## home who hasn't talked about it yet.
func _queue_talk(kind: String, raider := "") -> void:
	var speakers: Array = [raider] if raider in TALKERS else TALKERS.filter(func(id: String) -> bool: return id != raider)
	for id: String in speakers:
		if crew.has(id) and not flags.get("had_talk_%s_%s" % [id, kind], false):
			flags["talk_" + id] = kind
			return


## Call from dialogue: the talk is had; `hard` tells it straight.
func talk_done(speaker, hard: bool) -> void:
	var id := String(speaker)
	var kind := talk_for(id)
	if kind == "":
		return
	flags.erase("talk_" + id)
	flags["had_talk_%s_%s" % [id, kind]] = true
	morale = clampi(morale + (-1 if hard else 1), 0, 10)
	if hard and crew.has(id):
		_add_xp(crew[id], TALK_XP)
	changed.emit()


## Whether an Old Baths improvement (IMPROVEMENTS) is built. Accepts a String, for dialogue.
func has_built(id) -> bool:
	return flags.has("built_" + String(id))


func can_build(id) -> bool:
	id = StringName(id)
	return IMPROVEMENTS.has(id) and not has_built(id) and coin >= int(IMPROVEMENTS[id].cost)


## Anything left to build that the coin covers (Pell offers it).
func can_build_any() -> bool:
	return IMPROVEMENTS.keys().any(can_build)


## Pays for an improvement and builds it. False when it's built already or the coin isn't there.
func build(id) -> bool:
	id = StringName(id)
	if not can_build(id):
		return false
	coin -= int(IMPROVEMENTS[id].cost)
	flags["built_" + String(id)] = true
	_queue_talk("built")
	save_game()
	changed.emit()
	return true


## Raids a crew member sits out after falling: the apothecary takes one off; the infirmary halves
## what's left, never below one (so the physician's quicker mending still matters).
func wound_raids() -> int:
	var out_for := WOUND_RAIDS - (1 if has_service(&"apothecary") else 0)
	if has_built(&"infirmary"):
		out_for = ceili(out_for / 2.0)
	return maxi(out_for, 0)


## Field dressings a crew member carries into a raid (Varga's penny adds one, the infirmary one).
func dressings_for_raid(crew_id := "brenner") -> int:
	var base := (3 if has_service(&"apothecary") else 2) + (1 if has_built(&"infirmary") else 0)
	return base + int(Items.bonus(crew_id).get("dressings", 0))


## The weapon line a dropped or offered weapon comes from: the sword, or once Nell is in the crew
## the sword or her knives, an even chance each. `rng` is optional (the fence's weekly roll).
func weapon_drop(rng: RandomNumberGenerator = null) -> StringName:
	var lines: Array[StringName] = []
	for id: String in crew:
		for line: StringName in CrewData.weapon_lines(id):
			if line not in lines:
				lines.append(line)
	if lines.size() <= 1:
		return lines[0] if lines.size() == 1 else &"sword"
	return lines[rng.randi() % lines.size()] if rng else lines.pick_random()


## What the crew's haggling adds to a valuable's price (Fair price, Fence's friend): each crew
## member's skills count.
func valuable_price_bonus() -> float:
	var total := 0.0
	for id: String in crew:
		total += SkillData.effects(id, crew[id].get("skills", [])).get("valuable_price", 0.0)
		total += Items.bonus(id).get("valuable_price", 0.0)
	return total


## Accepts a String too, for dialogue conditions. False while a reprisal suspends it.
func has_service(service) -> bool:
	return StringName(service) in services and not suspended(StringName(service))


## What the smith charges to reforge a worn piece a tier up; -1 when he can't.
func smith_cost(crew_id: String, slot := "weapon") -> int:
	if not Items.can_reforge(crew_id, slot):
		return -1
	var tier: int = Items.wearing(crew_id)[slot].tier
	if tier >= SMITH_COSTS.size():
		return -1
	return roundi(SMITH_COSTS[tier] * (0.75 if has_built(&"forge") else 1.0))


# --- Actions --------------------------------------------------------------------

func start_raid(district: StringName, crew_id: String, raid_seed := 0, quiet := false) -> void:
	Raid.begin(district, crew_id, raid_seed if raid_seed != 0 else randi_range(1, 2_000_000_000))
	Raid.quiet = quiet and can_go_quiet()
	get_tree().change_scene_to_file(RAID_SCENE)


## Someone joins the crew (Nell, once the pens are done): level 1, unhurt, no skills yet, in
## their own starting gear. Nothing happens for someone already in it, or not in CrewData.
func add_crew(crew_id: String) -> void:
	if crew.has(crew_id) or CrewData.get_crew(crew_id).is_empty():
		return
	crew[crew_id] = {"name": CrewData.display_name(crew_id), "level": 1, "xp": 0, "wounded": 0, "skills": [], "flashbacks": 0, "scars": []}
	if not Items.worn.has(crew_id):
		Items.outfit(crew_id)
	changed.emit()


## A district's operation (DistrictOperation): the stage its Hold is at, or the "held" stage once
## it's been freed (the Quays also once Strand is dead).
func operation(district: StringName) -> Dictionary:
	var liberated := freed_week.has(district) or (district == &"quays" and bool(flags.get("strand_defeated", false)))
	return DistrictOperation.at_hold(district, int(hold.get(district, START_HOLD)), liberated)


func quays_operation() -> Dictionary:
	return operation(&"quays")


## Briefings and loading cards share the actual operation's orders (none while a quest job
## takes the raid instead).
func raid_data(district: StringName) -> Dictionary:
	var data := DistrictData.get_district(district).duplicate(true)
	var job := Story.job_in(district)
	if job.is_empty():
		# A stage's own "card" (its loading image) replaces the district's.
		data.merge(operation(district), true)
	else:
		# A quest job's raid ends at the cellar rearguard (raid.gd quest_rearguard).
		if job.has("card"):
			data.card = job.card
		# For the loading card only: the quest's title and the job's line.
		data.quest_title = String(StoryData.QUESTS.get(StringName(job.quest), {}).get("title", ""))
		data.job_line = String(load("res://scripts/raid/pens_job.gd").JOBS.get(StringName(job.objective), {}).get("order", ""))
		data.encounter = "rearguard"
		data.officer_line = "Keeps behind the yard walls. A handful of the garrison hold the cellar hatch."
	return data


## Tempering at the smith (ItemData.TEMPERS): a worn Masterwork weapon, not Named, not tempered
## yet, for TEMPER_COST coin and the cheapest valuable in the stores.
const TEMPER_COST := 200


func can_temper(crew_id: String) -> bool:
	var piece: Dictionary = Items.wearing(crew_id).get("weapon", {})
	return not piece.is_empty() and int(piece.get("tier", 0)) >= 3 and not ItemData.is_named(piece.id) and not piece.has("temper")


## The valuable tempering would take: the cheapest one in the stores, or &"" with none.
func temper_valuable() -> StringName:
	var best := &""
	for id: StringName in Items.valuables:
		if int(Items.valuables[id]) > 0 and (best == &"" or ItemData.worth(id) < ItemData.worth(best)):
			best = id
	return best


func temper(crew_id: String, kind: StringName) -> bool:
	var valuable := temper_valuable()
	if not can_temper(crew_id) or not ItemData.TEMPERS.has(kind) or coin < TEMPER_COST or valuable == &"":
		return false
	coin -= TEMPER_COST
	Items.valuables[valuable] = int(Items.valuables[valuable]) - 1
	if int(Items.valuables[valuable]) <= 0:
		Items.valuables.erase(valuable)
	Items.wearing(crew_id).weapon.temper = kind
	Items.changed.emit()
	save_game()
	changed.emit()
	return true


## Applies the raid result, advances the week, saves and optionally returns to the hub.
func finish_raid(won: bool, coins: int, elites: int, go_to_hub := true) -> Dictionary:
	var district: StringName = Raid.district
	var member: Dictionary = crew[Raid.crew_id]
	var data := DistrictData.get_district(district)
	var report := {"district": district, "won": won, "week_from": week, "week_to": week + 1,
		"hold_before": hold[district], "notice_before": notice, "member": member.name, "wounded": 0}

	# Counted for the ending card (campaign_record).
	flags["raids_won" if won else "raids_lost"] = int(flags.get("raids_won" if won else "raids_lost", 0)) + 1
	var xp := (100 if won else 40) + 10 * elites
	if has_service(&"recruiter"):
		xp = roundi(xp * RECRUITER_XP)
	var levelled := _add_xp(member, xp)
	report.merge({"xp": xp, "level": member.level, "xp_now": member.xp,
		"xp_need": xp_needed(member.level), "levelled": levelled})

	if won:
		coin += coins
		if district == &"quays" and hold[district] == 1:
			flags["strand_defeated"] = true
		hold[district] = maxi(hold[district] - 1, 0)
		report.coin = coins
		report.coin_note = _coin_note(coins)
		_won_in(district, report)
		# The side goal, done: its reward.
		var side: Dictionary = SIDE_GOALS.get(Raid.side, {})
		if Raid.side_done and not side.is_empty():
			coin += int(side.get("coin", 0))
			notice = clampi(notice + int(side.get("notice", 0)), 0, 10)
			if side.get("valuable", false):
				Items.pick_up(SIDE_VALUABLES[randi() % SIDE_VALUABLES.size()], "for the side goal")
			report.side = "%s: %s." % [side.says, side.reward]
		# A prisoner cut loose on the raid got home, and the city hears of it.
		if Raid.prisoner_freed:
			morale = mini(morale + 1, 10)
			report.prisoner = "The prisoner you cut loose got home. The people: +1."
		# Only on the raid that flips it: a free district raided again for a quest's job
		# (the pens) doesn't count twice.
		if hold[district] == 0 and int(report.hold_before) > 0:
			morale = mini(morale + 1, 10)
			_queue_talk("freed", Raid.crew_id)
			if not has_service(data.service):
				services.append(data.service)
	else:
		member.wounded = wound_raids() + 1
		report.wounded = member.wounded - 1
		var scar := _scar(Raid.crew_id)
		if scar != &"":
			report.scar = SCARS[scar].name
		_queue_talk("fell" if Raid.crew_id in TALKERS else "carried", Raid.crew_id)
		report.coin = 0
		report.coin_note = "Lost with the raid."
	report.hold_after = hold[district]

	# A quiet raid leaves the Commission nothing to count.
	if not Raid.quiet:
		notice = mini(notice + 1, 10)
	# The hunter: dead (Notice down, and he never comes again), or he lived to remember you.
	if Raid.hunter == Raid.HUNTER_KILLED:
		flags["hunter_dead"] = true
		notice = maxi(notice - HUNTER_KILL_NOTICE, 0)
		report.hunter = "%s is dead. Varn notice −%d." % [HUNTER.name, HUNTER_KILL_NOTICE]
		report.hunter_killed = true
	elif Raid.hunter == Raid.HUNTER_MET:
		flags["hunter_marks"] = mini(hunter_marks() + 1, int(HUNTER.max_marks))
		report.hunter = "%s lived through it. He'll come back harder." % HUNTER.name
	# A rebellion job's people: the hanged, the fed, the armed, the informer.
	_rebellion(report, won)
	report.notice_after = notice
	report.quests = Story.raid_finished(district, won)
	report.loot = Items.raid_finished(won)
	_end_week(report)
	Raid.end()
	if go_to_hub:
		get_tree().change_scene_to_file(HUB_SCENE)
	return report


## Adds experience and levels up as far as it goes. Returns whether a level was gained.
func _add_xp(member: Dictionary, xp: int) -> bool:
	member.xp += xp
	var levelled := false
	while member.level < 20 and member.xp >= xp_needed(member.level):
		member.xp -= xp_needed(member.level)
		member.level += 1
		levelled = true
	return levelled


## Districts whose officer has fallen (freed at least once), in the order they fell: Brenner's
## trophies (scripts/fx/brenner_trophies.gd).
func trophies() -> Array:
	var fallen := freed_week.keys()
	fallen.sort_custom(func(a, b) -> bool: return int(freed_week[a]) < int(freed_week[b]))
	return fallen


## Your campaign, for the ending card: [label, words] rows.
func campaign_record() -> Array:
	var won := int(flags.get("raids_won", 0))
	var lost := int(flags.get("raids_lost", 0))
	var fallen := trophies().map(func(id) -> String: return String(DistrictData.get_district(id).get("officer", "")))
	var scars := 0
	var levels: Array[String] = []
	for id: String in crew:
		scars += crew[id].get("scars", []).size()
		levels.append("%s %d" % [CrewData.short_name(id), int(crew[id].level)])
	var hunter := "Never sent for"
	if flags.get("hunter_dead", false):
		hunter = "Dead"
	elif flags.get("hunter_told", false):
		hunter = "Still hunting" + (", after %d raid%s that didn't kill him" % [hunter_marks(), "" if hunter_marks() == 1 else "s"] if hunter_marks() > 0 else "")
	return [
		["Weeks", str(week)],
		["Raids", "%d won, %d lost" % [won, lost]],
		["Districts freed", "%d of %d" % [fallen.size(), DistrictData.DISTRICTS.size()]],
		["Officers dead", "None" if fallen.is_empty() else (", ".join(fallen.slice(-3)) + (" and %d more" % (fallen.size() - 3) if fallen.size() > 3 else ""))],
		["Named pieces", str(Items.named_dropped.size())],
		["Scars kept", str(scars)],
		["Inquirer Morrow", hunter],
		["The crew", ", ".join(levels)],
	]


## The campaign ends (StoryData.ENDINGS): a verdict at the trial, or the uprising broken.
## Saved, so the save opens on its ending card.
func end_campaign(ending) -> void:
	flags["ending"] = String(ending)
	if String(ending) != "broken":
		Story.set_flag("trial_held")
	save_game()
	changed.emit()


## Into a memory of the Night of the Gate (StoryData.FLASHBACKS). No week passes.
func start_flashback(id: StringName) -> void:
	var data: Dictionary = StoryData.FLASHBACKS.get(id, {})
	if data.is_empty() or not Story.flashback_ready(id):
		return
	save_game()
	get_tree().change_scene_to_file.call_deferred(data.scene)


## The end of a memory played through. The first time, its crew member gets the experience and
## a skill point (a flashback); replays give nothing. Returns what the closing card shows.
func finish_flashback(id: StringName) -> Dictionary:
	var data: Dictionary = StoryData.FLASHBACKS[id]
	var result := {"first": not Story.flashback_done(id), "xp": 0, "levelled": false}
	if result.first and crew.has(data.crew):
		var member: Dictionary = crew[data.crew]
		result.xp = data.xp
		result.levelled = _add_xp(member, data.xp)
		member.flashbacks = int(member.get("flashbacks", 0)) + 1
		result.level = member.level
	if result.first:
		# The case board's "What we know" line follows the memory told last (Story.what_we_know).
		flags["known"] = String(id)
		# Brenner's own telling, with the lad he left on that stair already at the Old Baths:
		# Arlan has his say the moment you're back (old_baths.gd _arrive).
		if id == &"keep_stair" and flags.has("arlan_freed"):
			flags["arlan_stair_due"] = true
	flags["flashback_" + String(id)] = true
	save_game()
	changed.emit()
	return result


## Where the coin came from, when the raid's own tally adds up to it.
func _coin_note(coins: int) -> String:
	if coins <= 0:
		return "Nothing worth carrying."
	if Raid.coin_boxes + Raid.coin_bodies != coins:
		return "Taken on the raid."
	var parts: Array[String] = []
	if Raid.coin_boxes > 0:
		parts.append("%d from strongboxes" % Raid.coin_boxes)
	if Raid.coin_bodies > 0:
		parts.append("%d off the dead" % Raid.coin_bodies)
	return ", ".join(parts)


## Nobody fit to raid, or a pause on purpose: a week passes, wounds heal, Notice cools.
func lie_low(go_to_hub := false) -> Dictionary:
	notice = maxi(notice - 1, 0)
	var report := _end_week({"title": "A quiet week", "lines": ["The crew keeps its head down. The Varn look elsewhere."]})
	if go_to_hub:
		get_tree().change_scene_to_file(HUB_SCENE)
	return report


func smith_upgrade(crew_id: String, slot := "weapon") -> bool:
	var cost := smith_cost(crew_id, slot)
	if not has_service(&"smith") or cost < 0 or coin < cost:
		return false
	coin -= cost
	Items.reforge(crew_id, slot)
	save_game()
	changed.emit()
	return true


## The Terraces' and the Citadel's services at the week's end (DistrictData.SERVICES).
func _upper_services(report: Dictionary) -> void:
	var said: Array[String] = []
	if has_service(&"moneylender"):
		coin += 20
		said.append("20 coin from the moneylender on Goldsmiths' Walk.")
	if has_service(&"treasury"):
		coin += 30
		said.append("30 coin from the Treasury vaults.")
	if has_service(&"agitators") and week % 2 == 0 and morale < 7:
		morale += 1
		said.append("The Bourse agitators have the people singing. The people +1.")
	if has_service(&"physician"):
		for id: String in crew:
			crew[id].wounded = maxi(crew[id].wounded - 1, 0)
	if has_service(&"armoury"):
		Items.kit[&"fire_pot"] = int(Items.kit.get(&"fire_pot", 0)) + 1
		said.append("A fire pot from the Outer Ward armoury.")
	if report.has("lines"):
		report.lines.append_array(said)


func _end_week(report: Dictionary) -> Dictionary:
	for id: String in crew:
		crew[id].wounded = maxi(crew[id].wounded - 1, 0)
	# The map room: runners and charts keep the crew a step ahead of the Commission.
	if has_built(&"map_room") and notice > 0:
		notice -= 1
		if report.has("notice_after"):
			report.notice_after = notice
		if report.has("lines"):
			report.lines.append("The map room's runners keep the crew a step ahead of the Commission.")
	# The printer's broadsheets (Weavers' Steps): the Commission chases its own tail a little every week.
	if has_service(&"printer") and notice > 0:
		notice -= 1
		report.printer = true
		if report.has("notice_after"):
			report.notice_after = notice
		if report.has("lines"):
			report.lines.append("The printer's broadsheets keep the Commission busy chasing its own tail.")
	_upper_services(report)
	var hanging := (week - 1) % HANGINGS.size()
	week += 1
	var district_name: String = DistrictData.get_district(report.district).name if report.has("district") else ""
	report.gazette = load(GAZETTE).compose(week, hanging, HANGINGS[hanging], notice, district_name,
		Story.active_quests(), Story.met.has(&"pell"), _gazette_area(report))
	_hang_someone_known(report)
	_week_news(report)
	_city_news(report)
	_rebellion_news(report)
	_breaking(report)
	last_report = report
	save_game()
	changed.emit()
	return report


## The week's end: the uprising breaks (no spirit left and the Varn hunting hard), or the
## report warns that it's close.
func _breaking(report: Dictionary) -> void:
	var words := ""
	if morale <= 0 and notice >= BREAK_NOTICE:
		flags["ending"] = "broken"
		words = "Nobody came to the Old Baths this week. The uprising is broken."
	elif morale <= 2 and notice >= BREAK_NOTICE - 1:
		words = "The people are close to breaking. Lift their spirits, or lie low until the Varn look elsewhere."
	if words == "":
		return
	report.breaking = words
	if report.has("lines"):
		report.lines.append(words)


## At high Notice the week's hanging is someone you know: their Gazette story, the people −1,
## and Pell has a word for it that week.
func _hang_someone_known(report: Dictionary) -> void:
	if notice < KNOWN_HANG_NOTICE:
		return
	for id: StringName in StoryData.KNOWN_HANGINGS:
		var victim: Dictionary = StoryData.KNOWN_HANGINGS[id]
		if flags.has("hanged_" + String(id)) or not _known_needs(victim.needs):
			continue
		flags["hanged_" + String(id)] = true
		flags["last_hanged"] = victim.name
		flags["last_hanged_week"] = week
		morale = maxi(morale - 1, 0)
		report.hanged = id
		report.gazette.headline = victim.headline
		report.gazette.story = victim.story
		return


func _known_needs(needs: Dictionary) -> bool:
	if needs.has("met"):
		return Story.met.has(StringName(needs.met))
	if needs.has("done"):
		return Story.is_done(StringName(needs.done))
	return flags.has(needs.get("flag", ""))


## A rebellion job's outcome (scripts/raid/rebellion.gd), from what Raid.job says happened: the
## people's spirits, Notice and its flags now, its rows on the report, and its Gazette lines for
## _rebellion_news.
func _rebellion(report: Dictionary, won: bool) -> void:
	if Raid.job.is_empty():
		return
	var result: Dictionary = load(REBELLION).outcome(Raid.job, won)
	morale = clampi(morale + int(result.morale), 0, 10)
	notice = clampi(notice + int(result.notice), 0, 10)
	flags.merge(result.flags, true)
	report.job = result.rows
	report.job_news = result


## The rebellion job's news in the next Gazette: its hanging leads the paper unless someone you
## know hanged this week, and the street's talk of it goes to the bread line.
func _rebellion_news(report: Dictionary) -> void:
	var news: Dictionary = report.get("job_news", {})
	report.erase("job_news")
	if news.is_empty():
		return
	var rumours: Array = report.gazette.rumours
	if news.headline != "" and not report.has("hanged"):
		report.gazette.headline = news.headline
		report.gazette.story = news.story
	elif news.short != "":
		rumours.push_front(news.short)
	for line: String in news.rumours:
		rumours.push_front(line)
	report.gazette.rumours = rumours.slice(0, 3)
	var briefs: Array = news.get("briefs", []).duplicate()
	briefs.append_array(report.gazette.get("briefs", []))
	report.gazette.briefs = briefs.slice(0, 1)


## The raid's other deeds in the next Gazette (scripts/story/city_news.gd): a prisoner cut
## loose, a district freed and its officer dead, a district won back, Morrow killed.
## _rebellion_news runs after this, so the job's own lines come first.
func _city_news(report: Dictionary) -> void:
	var news: Dictionary = load(CITY_NEWS).lines(report)
	report.erase("hunter_killed")
	var rumours: Array = report.gazette.rumours
	for i in range(news.rumours.size() - 1, -1, -1):
		rumours.push_front(news.rumours[i])
	report.gazette.rumours = rumours.slice(0, 3)
	report.gazette.briefs = news.briefs.slice(0, 1)


## The informers you kept alive (a collaborator job's choice): while there's one, every raid's
## side rooms show on the map, as the informants' do.
func informers() -> Array:
	return flags.keys().filter(func(key) -> bool: return String(key).begins_with("informer_")).map(func(key) -> String: return String(flags[key]))


## The part of the city the Gazette's curfews and patrols fall on: where the raid was, or on a
## quiet week the highest part of the city the uprising has reached.
func _gazette_area(report: Dictionary) -> String:
	if report.has("district"):
		return DistrictData.area_of(report.district)
	var tier := 1
	while tier < DistrictData.TIER_NAMES.size() and tier_open(tier + 1):
		tier += 1
	return DistrictData.in_text(DistrictData.TIER_NAMES[tier])


# --- Saving ---------------------------------------------------------------------

## Whether there's a campaign to continue: in any slot, or in the file a test set save_path to.
func has_save() -> bool:
	if _save_path_override != "":
		return FileAccess.file_exists(_save_path_override)
	return latest_slot() > 0


## Writes the campaign to the slot in play (or a test's own file).
func save_game() -> void:
	var path := save_path
	if path == "":
		push_warning("No save slot is in play yet (the title picks one), so nothing was saved.")
		return
	var data := {
		"version": SAVE_VERSION, "week": week, "coin": coin, "notice": notice, "morale": morale,
		"hold": hold, "services": services, "crew": crew, "flags": flags, "last_report": last_report,
		"story": Story.to_dict(), "difficulty": String(difficulty), "items": Items.to_dict(),
		"play_seconds": play_seconds, "slot": slot,
		"contested": contested, "freed_week": freed_week, "influence": influence, "deals": deals, "envoys": envoys, "rng_seed": rng_seed,
	}
	if not DirAccess.dir_exists_absolute(path.get_base_dir()):
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write the save to %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(data, "\t"))


## Puts slot n in play and loads it. False, with the slot in play unchanged, when it's empty or
## can't be read.
func load_slot(n: int) -> bool:
	if n < 1 or n > SLOTS:
		return false
	var before := slot
	slot = n
	if load_game():
		return true
	slot = before
	return false


func slot_path(n: int) -> String:
	return saves_dir.path_join("slot_%d.json" % n)


## What's in slot n, read from its file without loading it into the campaign in play: used,
## readable (load_slot would take it), week, coin, free (districts), difficulty, play_seconds,
## and saved_at (the file's modified time, in Unix seconds).
func slot_summary(n: int) -> Dictionary:
	var path := slot_path(n)
	var summary := {"slot": n, "used": FileAccess.file_exists(path), "readable": false, "week": 0,
		"coin": 0, "free": 0, "difficulty": DEFAULT_DIFFICULTY, "play_seconds": 0, "saved_at": 0}
	if not summary.used:
		return summary
	summary.saved_at = FileAccess.get_modified_time(path)
	# Parsed quietly: a damaged file just shows as unreadable.
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return summary
	var data: Dictionary = json.data
	var version := int(data.get("version", 0))
	summary.readable = version >= 1 and version <= SAVE_VERSION and data.has("week")
	summary.week = int(data.get("week", 0))
	summary.coin = int(data.get("coin", 0))
	var held = data.get("hold", {})
	if held is Dictionary:
		for id in held:
			if int(held[id]) <= 0:
				summary.free += 1
	var hardness := StringName(str(data.get("difficulty", DEFAULT_DIFFICULTY)))
	summary.difficulty = hardness if DIFFICULTIES.has(hardness) else DEFAULT_DIFFICULTY
	summary.play_seconds = int(data.get("play_seconds", 0))
	return summary


## The most recently saved slot that can be loaded (Continue's), or 0 when there's none.
func latest_slot() -> int:
	var latest := 0
	var newest := -1
	for n in range(1, SLOTS + 1):
		var summary := slot_summary(n)
		if summary.readable and int(summary.saved_at) > newest:
			latest = n
			newest = summary.saved_at
	return latest


## Moves the save from before slots (user://save.json) into slot 1, or the first empty slot,
## and keeps the file itself as save.json.bak (save.json.bak2 and on if that's taken). Run by the
## title on opening. Returns the slot it went to; 0 when there's nothing to move, every slot is
## taken (it stays where it is), or it can't be copied (likewise).
func migrate_legacy_save() -> int:
	if not FileAccess.file_exists(legacy_save_path):
		return 0
	var target := 0
	for n in range(1, SLOTS + 1):
		if not FileAccess.file_exists(slot_path(n)):
			target = n
			break
	if target == 0:
		push_warning("Every save slot is taken, so the old save stays at %s." % legacy_save_path)
		return 0
	var bytes := FileAccess.get_file_as_bytes(legacy_save_path)
	if bytes.is_empty():
		push_warning("The old save at %s is empty or can't be read; left as it is." % legacy_save_path)
		return 0
	if not DirAccess.dir_exists_absolute(saves_dir):
		DirAccess.make_dir_recursive_absolute(saves_dir)
	var copy := FileAccess.open(slot_path(target), FileAccess.WRITE)
	if copy == null:
		push_error("Could not copy the old save to %s (%s)" % [slot_path(target), error_string(FileAccess.get_open_error())])
		return 0
	copy.store_buffer(bytes)
	copy.close()
	if FileAccess.get_file_as_bytes(slot_path(target)) != bytes:
		push_error("The copy of the old save in %s doesn't match; the old save stays." % slot_path(target))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(target)))
		return 0
	var backup := legacy_save_path + ".bak"
	var next := 2
	while FileAccess.file_exists(backup):
		backup = legacy_save_path + ".bak%d" % next
		next += 1
	var moved := DirAccess.rename_absolute(ProjectSettings.globalize_path(legacy_save_path), ProjectSettings.globalize_path(backup))
	if moved != OK:
		push_error("Could not rename the old save to %s (%s); it stays as well." % [backup, error_string(moved)])
	return target


## One second of the play clock.
func _tick() -> void:
	if _playing():
		play_seconds += 1


## Play time runs in the hub, raids, the prologue and memories: anywhere but the title and the
## opening cards, and not while the pause screen is up. Dialogue and the other screens that
## pause play still count.
func _playing() -> bool:
	var scene := get_tree().current_scene
	if scene == null or scene.name in NO_PLAY_TIME:
		return false
	if get_tree().paused:
		for child in scene.get_children():
			var script: Script = child.get_script()
			if script != null and script.resource_path == PAUSE_SCREEN:
				return false
	return true


func load_game() -> bool:
	var path := save_path
	if path == "" or not FileAccess.file_exists(path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var version := int(data.get("version", 0))
	if version < 1 or version > SAVE_VERSION:
		return false
	# Optional: saves from before difficulty settings play on Sergeant.
	difficulty = StringName(str(data.get("difficulty", DEFAULT_DIFFICULTY)))
	# Optional: saves from before slots start the clock at nothing.
	play_seconds = int(data.get("play_seconds", 0))
	week = int(data.week)
	coin = int(data.coin)
	notice = int(data.notice)
	morale = int(data.morale)
	hold.clear()
	for id: String in data.hold:
		hold[StringName(id)] = int(data.hold[id])
	for id: StringName in DistrictData.DISTRICTS:
		if not hold.has(id):
			hold[id] = START_HOLD
	services.clear()
	for service: String in data.services:
		services.append(StringName(service))
	crew = {}
	for id: String in data.crew:
		var member: Dictionary = data.crew[id]
		var skills: Array = []
		for skill in member.get("skills", []):
			# A skill the tree no longer has is dropped, and its point comes back to spend.
			if not SkillData.find(id, skill).is_empty():
				skills.append(StringName(skill))
		crew[id] = {"name": member.name, "level": int(member.level), "xp": int(member.xp),
			"wounded": int(member.wounded), "skills": skills, "flashbacks": int(member.get("flashbacks", 0)),
			"scars": member.get("scars", []).map(func(s) -> StringName: return StringName(s))}
	flags = data.flags
	last_report = _whole_numbers(data.last_report)
	if last_report.has("district"):
		last_report.district = StringName(last_report.district)
	if version >= 2:
		Story.from_dict(data.get("story", {}))
	else:
		# From before the story: the breakout and Pell's welcome have already happened.
		Story.start_after_prologue()
		Story.talked_to("pell")
	if version >= 3:
		Items.from_dict(data.get("items", {}))
	else:
		# From before items: the weapon tier becomes the matching sword, and the breakout's
		# case file and ring are kept.
		Items.from_weapon_tier(int(data.crew.get("brenner", {}).get("weapon_tier", 0)))
		if Story.has_evidence(&"case_file"):
			Items.keepsakes.append_array([&"case_file", &"signet_ring"] as Array[StringName])
	# Saves from before Nell could join: the pens done means she's in the crew.
	if Story.is_done(&"pens"):
		add_crew("nell")
	_load_standing(data, version)
	changed.emit()
	return true


## JSON reads every number back as a float; the report wants its counts as ints.
static func _whole_numbers(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			for key in value:
				value[key] = _whole_numbers(value[key])
		TYPE_ARRAY:
			for i in value.size():
				value[i] = _whole_numbers(value[i])
		TYPE_FLOAT:
			if value == floorf(value):
				return int(value)
	return value


# --- Reprisals and factions ----------------------------------------------------------------
# docs/design.md "Reprisals" and "Factions". The numbers and the words are in FactionData.

func is_contested(district: StringName) -> bool:
	return contested.has(district)


## The week the Varn came back for a contested district (0 when it isn't contested).
func contested_since(district: StringName) -> int:
	return int(contested.get(district, 0))


## True while a reprisal holds the district that brought this service.
func suspended(service: StringName) -> bool:
	for id: StringName in contested:
		if DistrictData.get_district(id).get("service", &"") == service:
			return true
	return false


## A reprisal: the district is back to Hold 1 and contested from this week, its service is
## suspended until a raid drives the Varn out, and the people lose heart.
func reprisal(district: StringName) -> void:
	hold[district] = 1
	contested[district] = week
	morale = maxi(morale - 1, 0)
	flags.erase("armed_" + String(district))
	changed.emit()


## The districts the Varn come back for this week. Each free district past its grace rolls once
## against FactionData.reprisal_chance(), from the campaign's seed mixed with the week, so the
## same save rolls the same way.
func roll_reprisals() -> Array[StringName]:
	var hit: Array[StringName] = []
	var chance := FactionData.reprisal_chance(notice, morale)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, week])
	for id: StringName in DistrictData.DISTRICTS:
		var roll := rng.randf()
		var in_grace := week - int(freed_week.get(id, -1000)) < FactionData.REPRISAL_GRACE_WEEKS
		# Armed by an armoury raid: its next reprisal is less likely.
		var armed: float = load(REBELLION).ARMED_REPRISAL if flags.has("armed_" + String(id)) else 1.0
		if is_free(id) and not in_grace and roll < chance * armed:
			hit.append(id)
	return hit


func influence_of(faction) -> int:
	return int(influence.get(StringName(faction), 0))


## Moves standing with a faction, kept within −3..+3.
func shift_influence(faction, by: int) -> void:
	faction = StringName(faction)
	influence[faction] = clampi(influence_of(faction) + by, FactionData.INFLUENCE_MIN, FactionData.INFLUENCE_MAX)
	changed.emit()


func has_deal(deal) -> bool:
	return deals.has(StringName(deal))


## The Council's coin a week while its stipend stands (more once it thinks well of you).
func stipend() -> int:
	return FactionData.STIPEND_AT_OFFER if influence_of(&"council") >= FactionData.OFFER_AT else FactionData.STIPEND


## What Wick charges for a fire pot or a flask.
func kit_price() -> int:
	return FactionData.KIT_PRICE_AT_OFFER if influence_of(&"tallow") >= FactionData.OFFER_AT else FactionData.KIT_PRICE


## True while an envoy waits at the Old Baths for an answer. Accepts a String, for dialogue.
func envoy_here(envoy) -> bool:
	var due := int(envoys.get(StringName(envoy), 0))
	return due > 0 and week >= due


## For dialogue conditions: whether you've spoken with this person before.
func has_met(person) -> bool:
	return Story.met.has(StringName(person))


## A choice in an envoy's conversation (FactionData.CHOICES), from the dialogue: influence, the
## people's spirits and Notice move, a deal begins or ends, a flag is set, and the envoy goes:
## for good, until next week if you said you'd think on it, or until his next call while a deal
## stands.
func choose(choice) -> void:
	var data: Dictionary = FactionData.CHOICES[StringName(choice)]
	Story.meet(data.envoy)
	for faction: StringName in FactionData.FACTIONS:
		if data.has(String(faction)):
			shift_influence(faction, data[String(faction)])
	morale = clampi(morale + int(data.get("morale", 0)), 0, 10)
	notice = clampi(notice + int(data.get("notice", 0)), 0, 10)
	if data.has("deal"):
		deals[data.deal] = week
	if data.has("end_deal"):
		deals.erase(data.end_deal)
		flags["ended_" + String(data.end_deal)] = true
	if data.has("flag"):
		flags[data.flag] = true
	envoys[data.envoy] = -1
	if data.get("later", false):
		envoys[data.envoy] = week + 1
	elif data.has("deal") or data.get("again", false):
		envoys[data.envoy] = week + FactionData.CHECK_IN_WEEKS
	changed.emit()


## Wick's barrow: a fire pot or a flask into the stores. False when he isn't selling, or the
## coin isn't there.
## The apothecary (freed with Tanners' Row) sells kit without the Tallow deal: everything but fire
## pots, which only Wick's barrow carries, at APOTHECARY_PRICE.
const APOTHECARY_PRICE := 20
## (Field dressings come with every raid, so they aren't sold: a bought one would sit unused.)
const APOTHECARY_SELLS: Array[StringName] = [&"flask", &"smoke_bomb", &"draught"]


func apothecary_sells(id: StringName) -> bool:
	return has_service(&"apothecary") and id in APOTHECARY_SELLS


## Buys a piece of kit at the apothecary (APOTHECARY_PRICE), into the stores.
func buy_kit_apothecary(id: StringName) -> bool:
	if not apothecary_sells(id) or coin < APOTHECARY_PRICE:
		return false
	coin -= APOTHECARY_PRICE
	Items.kit[id] = int(Items.kit.get(id, 0)) + 1
	Items.changed.emit()
	save_game()
	changed.emit()
	return true


func buy_kit(id: StringName) -> bool:
	var price := kit_price()
	if not has_deal(&"tallow") or not id in ItemData.KIT or coin < price:
		return false
	coin -= price
	Items.kit[id] = int(Items.kit.get(id, 0)) + 1
	Items.changed.emit()
	save_game()
	changed.emit()
	return true


## Pell's man's stock (Items.quartermaster_stock): piece `index` into the stores for
## Items.STOCK_MARKUP times its worth. False when it's sold already or the coin isn't there.
func buy_gear(index: int) -> bool:
	Items.quartermaster_stock(week)
	var price := Items.stock_price(index)
	if not Items.stock_open(index) or coin < price:
		return false
	coin -= price
	Items.buy_stock(index)
	save_game()
	changed.emit()
	return true


## After a won raid: the Tallow Men's tenth of the coin, and a district at Hold 0 is free from
## this week (its grace from reprisals starts again); a contested one is won back.
func _won_in(district: StringName, report: Dictionary) -> void:
	if has_deal(&"tallow") and int(report.coin) > 0:
		var cut := ceili(int(report.coin) / float(FactionData.TALLOW_SHARE))
		coin -= cut
		report.tallow_cut = cut
		report.coin_note += "  ·  %d to the Tallow Men" % cut
	if hold[district] == 0 and int(report.hold_before) > 0:
		freed_week[district] = week
		if contested.erase(district):
			report.driven_out = true


## The week's turn, once the Gazette is written: whether the raided district is still
## contested, this week's reprisals, the deals' coin and gifts, and envoys arriving. What
## happened goes on the report (rows on a raid's page, lines on a quiet week's) and the Gazette.
func _week_news(report: Dictionary) -> void:
	if report.has("district") and is_contested(report.district):
		report.contested = true
	var news: Array = []
	if report.has("hanged"):
		news.append(["Thursday", StoryData.KNOWN_HANGINGS[report.hanged].news, "The people: −1"])
	var hit := roll_reprisals()
	for id in hit:
		reprisal(id)
		news.append(["Reprisal", FactionData.reprisal_line(id, DistrictData.get_district(id).get("service", &"")), "The people: −1"])
	if not hit.is_empty():
		report.gazette.reprisal = FactionData.gazette_notice(hit)
	# The bread line talks about every district the Varn hold again.
	var rumours: Array = report.gazette.rumours
	for id: StringName in contested:
		rumours.push_front(FactionData.contested_rumour(id))
	var coming: StringName = week_condition(week + 1)
	if coming != &"":
		rumours.push_front(CONDITIONS[coming].rumour)
	# The hunter: sent for when Notice runs high, and missed when he's gone.
	if notice >= HEAVY_NOTICE and not flags.get("hunter_told", false) and not flags.get("hunter_dead", false):
		flags["hunter_told"] = true
		rumours.push_front(HUNTER.rumour)
	if flags.get("hunter_dead", false) and not flags.get("hunter_mourned", false):
		flags["hunter_mourned"] = true
		rumours.push_front(HUNTER.dead_rumour)
	# The grudge, the first week it's held.
	if flags.get("tallow_grudge", false) and not flags.get("grudge_told", false):
		flags["grudge_told"] = true
		rumours.push_front(FactionData.GRUDGE_RUMOUR)
	report.gazette.rumours = rumours.slice(0, 3)
	# Jessen's last letter, once, before the trial: Nell's name for a peace.
	if not flags.has("jessen_letter") and not is_free(&"keep") and Story.flashback_done(&"postern_honest") \
			and (notice >= HEAVY_NOTICE or Story.flashback_done(&"keep_stair_honest")):
		flags["jessen_letter"] = true
		news.append(JESSEN_LETTER)
		Story.remember("jessen", "Wrote to the Old Baths: Nell's name at the trial, for a peace.")
	news.append_array(_deals_week(report))
	news.append_array(_envoys_week(report))
	if news.is_empty():
		return
	report.news = news
	if not report.has("district"):
		for item: Array in news:
			report.lines.append(item[1] + (" " + item[2] + "." if item.size() > 2 else ""))


## The standing deals' week: the Council's coin, a faction warming after four steady weeks, and
## the Tallow Men's fire pot after each raid once they think well of you.
func _deals_week(report: Dictionary) -> Array:
	var news := []
	if has_deal(&"stipend") and notice >= FactionData.COUNCIL_DROPS_AT:
		deals.erase(&"stipend")
		envoys[&"coss"] = -1
		flags["ended_stipend"] = true
		news.append(["The Council", "No boy this week. Master Coss writes, unsigned, that the Alderwoman can't be seen paying a man the Varn are hunting."])
	if has_deal(&"stipend"):
		var paid := stipend()
		coin += paid
		news.append(["The Council", "%d coin from Master Coss, by the usual boy." % paid])
		if _steady(&"stipend", &"council"):
			var warmer := "The Alderwoman's letters are warmer."
			if influence_of(&"council") >= FactionData.OFFER_AT:
				warmer = "The Alderwoman likes a man who stays bought: %d a week from now on." % stipend()
			news.append(["The Council", "Four weeks bought and paid for. " + warmer])
		news.append_array(_council_sells_out(report))
	if has_deal(&"tallow"):
		if _steady(&"tallow", &"tallow"):
			var warmer := "Mother Grist likes a man who pays."
			if influence_of(&"tallow") >= FactionData.OFFER_AT:
				warmer += " Wick's prices come down to %d, and there's a fire pot in it after every raid." % kit_price()
			news.append(["The Tallow Men", warmer])
		if report.has("district") and influence_of(&"tallow") >= FactionData.OFFER_AT:
			Items.kit[&"fire_pot"] = int(Items.kit.get(&"fire_pot", 0)) + 1
			news.append(["The Tallow Men", "Wick left a fire pot in the stores, with Mother Grist's compliments."])
	return news


## The Council sells you out, once: the people are too stirred up for the Alderwoman's comfort,
## so Coss tells the Varn where you freed last. The coin keeps coming.
func _council_sells_out(report: Dictionary) -> Array:
	if flags.has("council_sold_out") or morale < COUNCIL_SELLS_AT:
		return []
	var target := &""
	for id: StringName in DistrictData.DISTRICTS:
		if is_free(id) and not is_contested(id) and id != &"keep" \
				and (target == &"" or int(freed_week.get(id, -1)) > int(freed_week.get(target, -1))):
			target = id
	if target == &"":
		return []
	flags["council_sold_out"] = true
	reprisal(target)
	var where := FactionData.mid_sentence(DistrictData.get_district(target).name)
	if report.has("gazette"):
		if report.gazette.get("reprisal", {}).is_empty():
			report.gazette.reprisal = FactionData.gazette_notice([target])
		var rumours: Array = report.gazette.rumours
		rumours.push_front("They say the Varn had a list for %s, in a good hand on Council paper." % where)
		report.gazette.rumours = rumours.slice(0, 3)
	return [["The Council", "The Varn walked straight to the right doors in %s. Somebody told them. Master Coss's boy still brought the coin." % where, "The people: −1"]]


## True once, when a deal has stood STEADY_WEEKS: its faction warms by one.
func _steady(deal: StringName, faction: StringName) -> bool:
	var flag := "steady_" + String(deal)
	if flags.has(flag) or week - int(deals[deal]) < FactionData.STEADY_WEEKS:
		return false
	flags[flag] = true
	shift_influence(faction, 1)
	return true


## Envoys find their way to the Old Baths: the Council's man the week after the second district
## falls free, and Mother Grist's runner as soon as Tanners' Row or a Low Town district is free.
## Each arrival starts the quest that points to him; the Council's is tracked.
func _envoys_week(report: Dictionary) -> Array:
	var news := []
	var freed := DistrictData.DISTRICTS.keys().filter(func(id: StringName) -> bool: return is_free(id) or is_contested(id)).size()
	if not envoys.has(&"coss") and freed >= 2:
		envoys[&"coss"] = week + 1
	if not envoys.has(&"wick") and (is_free(&"tanners_row") or DistrictData.in_tier(2).any(is_free)):
		envoys[&"wick"] = week
	for envoy: StringName in FactionData.ENVOYS:
		var quest: StringName = FactionData.ENVOYS[envoy].quest
		if not envoy_here(envoy) or Story.quests.has(quest):
			continue
		Story.start_quest(quest)
		if envoy == &"coss":
			Story.track(quest)
		var data: Dictionary = StoryData.QUESTS[quest]
		if report.has("quests"):
			report.quests.append([data.line, data.title, "new. " + Story.current_step(quest).text])
		else:
			news.append([data.title, FactionData.ENVOYS[envoy].arrives])
	return news


## Fresh standing for a new campaign: nothing contested, no deals and no envoys yet, influence
## 0, and a new seed for the reprisal roll.
func _reset_standing() -> void:
	contested = {}
	freed_week = {}
	influence = {}
	for faction: StringName in FactionData.FACTIONS:
		influence[faction] = 0
	deals = {}
	envoys = {}
	rng_seed = randi_range(1, 2_000_000_000)


## Reprisals and factions from a save (version 4 on). Older saves start them fresh.
func _load_standing(data: Dictionary, version: int) -> void:
	_reset_standing()
	if version < 4:
		return
	contested = _weeks(data.get("contested", {}))
	freed_week = _weeks(data.get("freed_week", {}))
	deals = _weeks(data.get("deals", {}))
	envoys = _weeks(data.get("envoys", {}))
	for faction: String in data.get("influence", {}):
		influence[StringName(faction)] = clampi(int(data.influence[faction]), FactionData.INFLUENCE_MIN, FactionData.INFLUENCE_MAX)
	rng_seed = int(data.get("rng_seed", rng_seed))


## A saved map of names to weeks, keyed by StringName with whole weeks.
static func _weeks(value: Variant) -> Dictionary:
	var out := {}
	if value is Dictionary:
		for key in value:
			out[StringName(key)] = int(value[key])
	return out
