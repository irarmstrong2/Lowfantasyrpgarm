extends Node
## The raid in progress: where, who, which seed, and what's been picked up along the way.
## Advantages and loot live here only until the raid ends; Campaign keeps what lasts.

const ADVANTAGES := {
	&"whetstone": {"name": "Whetstone", "text": "+15% damage."},
	&"boots": {"name": "Good boots", "text": "Dodging costs a quarter less stamina."},
	&"brandy": {"name": "Brandy", "text": "+20 max health, and heals 20."},
	&"buckler": {"name": "Captured buckler", "text": "Take 15% less damage."},
	&"bread": {"name": "Heel of bread", "text": "Heals 40."},
	&"wineskin": {"name": "Wineskin", "text": "Stamina comes back 30% faster."},
}

var active := false
var district: StringName
var crew_id := ""
var raid_seed := 0
var advantages: Array[StringName] = []
var coins := 0
## Where the coin came from, for the report.
var coin_boxes := 0
var coin_bodies := 0
var elites := 0
## Going quiet (the briefing's choice): fewer men, strikes from behind count, less coin, no Notice.
var quiet := false
## The Commission's hunter this raid (Campaign.HUNTER): 0 not met, HUNTER_MET, HUNTER_KILLED.
const HUNTER_MET := 1
const HUNTER_KILLED := 2
var hunter := 0
## A prisoner cut loose this raid (raid_events.gd): the people hear of it if you get out.
var prisoner_freed := false
## A rebellion job's doings this raid (scripts/raid/rebel_job.gd): who was cut down or hanged,
## what was done with the informer, how many stores or racks were opened. Campaign.finish_raid
## turns it into the week (scripts/raid/rebellion.gd).
var job := {}
## This raid's side goal (Campaign.SIDE_GOALS), and whether it's done.
var side := &""
var side_done := false


func begin(new_district: StringName, new_crew_id: String, new_seed: int) -> void:
	active = true
	district = new_district
	crew_id = new_crew_id
	raid_seed = new_seed
	quiet = false
	hunter = 0
	prisoner_freed = false
	job = {}
	side = &""
	side_done = false
	advantages.clear()
	coins = 0
	coin_boxes = 0
	coin_bodies = 0
	elites = 0


func end() -> void:
	active = false


## Three different Advantages not already taken this raid.
func offer(rng: RandomNumberGenerator) -> Array[StringName]:
	var pool: Array[StringName] = []
	for id: StringName in ADVANTAGES:
		if id not in advantages or id == &"bread":
			pool.append(id)
	var picks: Array[StringName] = []
	while picks.size() < 3 and not pool.is_empty():
		picks.append(pool.pop_at(rng.randi() % pool.size()))
	return picks


## Records an Advantage and applies it to the player.
func take(id: StringName, player: Node) -> void:
	advantages.append(id)
	apply(id, player)


static func apply(id: StringName, player: Node) -> void:
	match id:
		&"whetstone":
			player.damage_mult *= 1.15
		&"boots":
			player.dodge_cost *= 0.75
		&"brandy":
			player.max_health += 20.0
			player.heal(20.0)
		&"buckler":
			player.damage_taken_mult *= 0.85
		&"bread":
			player.heal(40.0)
		&"wineskin":
			player.stamina_regen *= 1.3
