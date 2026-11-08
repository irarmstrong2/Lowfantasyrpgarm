extends Node
## The long game: which districts the Varn still hold, the crew, Coin, Notice and the week.
## Saved to user://save.json after every raid. See docs/design.md for the rules and numbers.

signal changed

const SAVE_VERSION := 1
const HUB_SCENE := "res://scenes/old_baths.tscn"
const RAID_SCENE := "res://scenes/raid/raid.tscn"
const START_HOLD := 3
const WOUND_RAIDS := 2
const SMITH_COSTS := [40, 90, 160]
const WEAPON_TIERS := ["Rusted", "Issue", "Forged", "Masterwork"]
## Weekly news from the customs house, read in order.
const HANGINGS := [
	"The Commission hanged a ferryman on Thursday. The placard said he opened the gate.",
	"Two dockers hanged for 'conspiracy'. Dorrow attended, and sneezed throughout.",
	"A schoolmaster hanged. He had written a pamphlet about bread prices.",
	"The Commission hanged a woman for hiding her son from the levy.",
	"Nobody hanged this week. The gallows were being repaired. People are calling it a mercy.",
	"A Tallow Man hanged. Mother Grist sent flowers to the customs house.",
	"The Commission hanged three conscripts who deserted. They were Varn.",
]

var save_path := "user://save.json"

var week := 1
var coin := 0
var notice := 0
var morale := 3
var hold := {}
var services: Array[StringName] = []
var crew := {}
var flags := {}
## Summary of the last raid (or quiet week), shown when the hub opens. Cleared once shown.
var last_report := {}


func _ready() -> void:
	new_campaign()


func new_campaign() -> void:
	week = 1
	coin = 0
	notice = 0
	morale = 3
	hold.clear()
	for id: StringName in DistrictData.DISTRICTS:
		hold[id] = START_HOLD
	services.clear()
	crew = {
		"brenner": {"name": "Hask Brenner", "level": 1, "xp": 0, "wounded": 0, "weapon_tier": 0},
	}
	flags.clear()
	last_report = {"title": "The Old Baths",
		"lines": ["Thursday came and went without you on the rope.",
			"The Old Baths will do for now. Damp, burned, forgotten.",
			"Study the map on the table, Sergeant. The Waterside is where it starts."]}
	changed.emit()


# --- Queries -------------------------------------------------------------------

func is_free(district: StringName) -> bool:
	return hold[district] <= 0


func tier_open(tier: int) -> bool:
	if tier <= 1:
		return true
	var free := DistrictData.in_tier(tier - 1).filter(is_free).size()
	return free >= 2


## "free", "held" (can be raided) or "locked" (tier not open, or no raid data yet).
func district_state(district: StringName) -> String:
	if is_free(district):
		return "free"
	var data := DistrictData.get_district(district)
	if not tier_open(data.tier) or not data.has("sections"):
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


## Stats a crew member brings into a raid from levels and gear.
func crew_bonus(crew_id: String) -> Dictionary:
	var member: Dictionary = crew[crew_id]
	var level: int = member.level
	return {
		"max_health": 100.0 + 4.0 * (level - 1),
		"damage_mult": (1.0 + 0.02 * (level - 1)) * (1.0 + 0.12 * member.weapon_tier),
	}


## Field dressings a crew member carries into a raid.
func dressings_for_raid() -> int:
	return 3 if has_service(&"apothecary") else 2


## Accepts a String too, for dialogue conditions.
func has_service(service) -> bool:
	return StringName(service) in services


func smith_cost(crew_id: String) -> int:
	var tier: int = crew[crew_id].weapon_tier
	return SMITH_COSTS[tier] if tier < SMITH_COSTS.size() else -1


# --- Actions --------------------------------------------------------------------

func start_raid(district: StringName, crew_id: String, raid_seed := 0) -> void:
	Raid.begin(district, crew_id, raid_seed if raid_seed != 0 else randi_range(1, 2_000_000_000))
	get_tree().change_scene_to_file(RAID_SCENE)


## Applies a raid's result, advances the week, saves, and returns to the hub.
func finish_raid(won: bool, coins: int, elites: int, go_to_hub := true) -> Dictionary:
	var district: StringName = Raid.district
	var member: Dictionary = crew[Raid.crew_id]
	var data := DistrictData.get_district(district)
	var lines: Array[String] = []

	var xp := (100 if won else 40) + 10 * elites
	member.xp += xp
	lines.append("%s gains %d experience." % [member.name, xp])
	while member.level < 20 and member.xp >= xp_needed(member.level):
		member.xp -= xp_needed(member.level)
		member.level += 1
		lines.append("%s reaches level %d." % [member.name, member.level])

	if won:
		coin += coins
		hold[district] = maxi(hold[district] - 1, 0)
		lines.append("Coin taken: %d." % coins)
		if hold[district] == 0:
			morale = mini(morale + 1, 10)
			lines.append("%s is free of the Varn." % data.name)
			if not has_service(data.service):
				services.append(data.service)
				lines.append("New in the Old Baths: the %s." % data.service)
		else:
			lines.append("The Varn hold on %s weakens.  (%d left)" % [data.name, hold[district]])
	else:
		member.wounded = WOUND_RAIDS - (1 if has_service(&"apothecary") else 0) + 1
		lines.append("%s was dragged out half dead. Out for %d raid%s." % [member.name, member.wounded - 1, "" if member.wounded == 2 else "s"])
		lines.append("Everything found on the raid is lost.")

	notice = mini(notice + 1, 10)
	var report := _end_week({"title": ("%s: raid won" if won else "%s: raid failed") % data.name, "won": won, "lines": lines})
	Raid.end()
	if go_to_hub:
		get_tree().change_scene_to_file(HUB_SCENE)
	return report


## Nobody fit to raid, or a pause on purpose: a week passes, wounds heal, Notice cools.
func lie_low(go_to_hub := false) -> Dictionary:
	notice = maxi(notice - 1, 0)
	var report := _end_week({"title": "A quiet week", "lines": ["The crew keeps its head down. The Varn look elsewhere."] as Array[String]})
	if go_to_hub:
		get_tree().change_scene_to_file(HUB_SCENE)
	return report


func smith_upgrade(crew_id: String) -> bool:
	var cost := smith_cost(crew_id)
	if not has_service(&"smith") or cost < 0 or coin < cost:
		return false
	coin -= cost
	crew[crew_id].weapon_tier += 1
	save_game()
	changed.emit()
	return true


func _end_week(report: Dictionary) -> Dictionary:
	for id: String in crew:
		crew[id].wounded = maxi(crew[id].wounded - 1, 0)
	report.lines.append(HANGINGS[(week - 1) % HANGINGS.size()])
	week += 1
	last_report = report
	save_game()
	changed.emit()
	return report


# --- Saving ---------------------------------------------------------------------

func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_game() -> void:
	var data := {
		"version": SAVE_VERSION, "week": week, "coin": coin, "notice": notice, "morale": morale,
		"hold": hold, "services": services, "crew": crew, "flags": flags, "last_report": last_report,
	}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))


func load_game() -> bool:
	if not has_save():
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(data) != TYPE_DICTIONARY or data.get("version", 0) != SAVE_VERSION:
		return false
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
		crew[id] = {"name": member.name, "level": int(member.level), "xp": int(member.xp),
			"wounded": int(member.wounded), "weapon_tier": int(member.get("weapon_tier", 0))}
	flags = data.flags
	last_report = data.last_report
	changed.emit()
	return true
