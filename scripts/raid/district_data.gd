class_name DistrictData
extends RefCounted
## The twelve districts of Corvasse (see docs/story.md), all four tiers raidable.

const DISTRICTS := {
	&"quays": {
		"name": "The Quays", "tier": 1, "service": &"smith",
		"officer": "Captain Ebbe Strand",
		"officer_signature": {"move": "", "line": "Four. Three. Keep counting, lads!", "death": "That's... not the right number.", "brief": "Counts everything aloud, including his own men as they fall."},
		"officer_line": "A tidy man who counts everything, including the dead.",
		"officer_health": 1.2,
		"flavor": "Where the fishing boats come in light and the Varn customs boats go out heavy.",
		"tip": "A footman commits to his thrust late in the wind-up. Roll as the blade comes, not before.",
		"rumour": "The Quays warehouses hold the Varn flour. Burn them and the whole garrison eats thin for a week.",
		"card": "res://assets/ui/districts/quays.jpg",
		"sections": [&"harbour_street", &"harbour_quay", &"harbour_warehouse"],
		# Enemy pool: id -> weight
		"pool": {&"footman": 4, &"crossbowman": 2, &"gang_tough": 1, &"clerk": 1},
	},
	&"saltmarket": {
		"name": "Saltmarket", "tier": 1, "service": &"fence",
		"officer": "Sergeant-Major Ulla Ferren",
		"officer_signature": {"move": "crossbow", "line": "Stand still so I can finish this.", "death": "Should've... kept my distance.", "brief": "Keeps a crossbow for anyone who stands off from her."},
		"officer_line": "Has a crossbow and no patience.",
		"officer_health": 1.25,
		"flavor": "Where the Varn weigh the salt, and the men who carry it.",
		"tip": "Crossbowmen need a long breath to reload. Close in the moment they shoot.",
		"rumour": "The Varn moved half the salt out last week. Whatever's left, they'll guard twice as hard.",
		"card": "res://assets/ui/districts/saltmarket.jpg",
		"sections": [&"market_square", &"harbour_street", &"harbour_warehouse"],
		"pool": {&"footman": 3, &"crossbowman": 3, &"gang_tough": 2, &"shock_trooper": 1, &"shieldman": 1},
	},
	&"tanners_row": {
		"name": "Tanners' Row", "tier": 1, "service": &"apothecary",
		"officer": "Lieutenant Joss Varga",
		"officer_signature": {"move": "panic", "line": "Stay back! Stay BACK!", "death": "I want to go home.", "brief": "Hurt him and he panics: wild and fast, and wide open after every swing."},
		"officer_line": "Nineteen, terrified, and dangerous because of it.",
		"officer_health": 1.25,
		"flavor": "Where the hides soak in lye and the Varn soak in nothing at all.",
		"tip": "A shock trooper can't turn once he charges. Step aside and let the wall do the work.",
		"rumour": "Varga keeps his door barred and his men close. He's more afraid of Dorrow than of you.",
		"card": "res://assets/ui/districts/tanners_row.jpg",
		"sections": [&"lowtown_alley", &"tannery_yard"],
		"pool": {&"gang_tough": 3, &"footman": 3, &"shock_trooper": 1, &"crossbowman": 1, &"butcher": 1},
	},
	# Low Town's officers are a little tougher: "officer_health" scales the officer's health.
	# "officer_signature": every officer's voice ("line" at half health, "death") and habit or trick
	# ("move", officer.gd), and the briefing's warning ("brief").
	&"shambles": {
		"name": "The Shambles", "tier": 2, "service": &"informants",
		"officer": "Captain Aurek Sorn",
		"officer_signature": {"move": "cleaver", "line": "I've jointed bigger than you.", "death": "Hung up... like the rest of them...", "brief": "Every sweep has a cleaver chop behind it."},
		"officer_line": "A butcher's son who learned the trade twice.",
		"flavor": "Where the butchers hang their meat, and the Varn hang the rest.",
		"tip": "A grenadier's ring is where his pot will land. Be somewhere else.",
		"rumour": "Every side of beef that goes up to the garrison crosses Sorn's scales first. He weighs it, and the men who carry it, and he's never once been short.",
		"card": "res://assets/ui/districts/shambles.jpg",
		"sections": [&"shambles_yard", &"slaughter_hall", &"lowtown_alley"],
		"pool": {&"footman": 3, &"crossbowman": 4, &"grenadier": 1, &"shock_trooper": 1, &"butcher": 1},
		"officer_health": 1.3,
	},
	&"weavers_steps": {
		"name": "Weavers' Steps", "tier": 2, "service": &"printer",
		"officer": "Major Hesper Vane",
		"officer_signature": {"move": "rhythm", "line": "Twice, then once more. Like thread.", "death": "Lost... the count...", "brief": "Strikes in a strict rhythm: two sweeps, then the lunge. Learn it."},
		"officer_line": "Counts thread, coin and men the same way: twice, then once more.",
		"flavor": "Four hundred steps of looms and lodgings, and a Varn sentry counting every one.",
		"tip": "Crossbowmen like a landing with a long view. Put a rail or a vat between you, and close in while they reload.",
		"rumour": "Vane's clerks count the looms every morning. Last week they came up one short, and a weaver hanged for it on Thursday.",
		"card": "res://assets/ui/districts/weavers_steps.jpg",
		"sections": [&"weavers_stairs", &"dye_works", &"lowtown_alley"],
		"pool": {&"footman": 2, &"crossbowman": 3, &"grenadier": 1, &"gang_tough": 2, &"shieldman": 1},
		"officer_health": 1.35,
	},
	&"candle_lane": {
		"name": "Candle Lane", "tier": 2, "service": &"recruiter",
		"officer": "Captain Mirela Dask",
		"officer_signature": {"move": "tallow", "line": "Nothing wasted. Not even you.", "death": "Snuffed.", "brief": "Throws burning tallow at anyone who keeps away from her."},
		"officer_line": "Runs the lane like a chandler: everything weighed, nothing wasted, nobody warm.",
		"flavor": "Where the tallow vats never go cold, and the Varn rent the street from Mother Grist.",
		"tip": "Toughs who lose their nerve come back once they've found it. Finish a man before you turn your back on him.",
		"rumour": "Dask buys her tallow from Mother Grist at Varn prices. Mother Grist hasn't complained, which ought to worry somebody.",
		"card": "res://assets/ui/districts/candle_lane.jpg",
		"sections": [&"candle_works", &"chapel_lane", &"lowtown_alley"],
		"pool": {&"gang_tough": 4, &"footman": 2, &"grenadier": 1, &"crossbowman": 1, &"shock_trooper": 1, &"butcher": 1},
		"officer_health": 1.35,
	},
	# The Terraces and the Citadel use their own district cards.
	&"goldsmiths_walk": {
		"name": "Goldsmiths' Walk", "tier": 3, "service": &"moneylender",
		"officer": "Commissary Teodor Halm",
		"officer_line": "Weighs every ring twice and every man once.",
		"flavor": "Where the goldsmiths keep their shutters down and their prices up, Varn or no Varn.",
		"tip": "Shock troopers guard the strongrooms here. Make them charge, then make them miss.",
		"rumour": "Halm melts down what the Commission seizes and sends the bars home. Some of the bars are lighter than they should be.",
		"card": "res://assets/ui/districts/goldsmiths_walk.jpg",
		"sections": [&"market_square", &"harbour_street", &"chapel_lane"],
		"pool": {&"footman": 3, &"crossbowman": 2, &"shock_trooper": 1, &"grenadier": 1, &"skirmisher": 1},
		"officer_health": 1.4,
		"officer_signature": {"move": "reinforce", "death": "Weighed... and wanting.", "men": [&"footman", &"footman"], "line": "Guards! Earn your keep!", "brief": "Hurt him and he calls his guards."},
	},
	&"bourse": {
		"name": "The Bourse", "tier": 3, "service": &"agitators",
		"officer": "Paymaster Ines Corbel",
		"officer_line": "Pays the garrison on time, every time, out of other people's money.",
		"flavor": "Where the Council traded in grain and debt, and the Varn now trade in both.",
		"tip": "Crossbowmen hold the counting-house galleries. Fight under them, not across from them.",
		"rumour": "Every Varn soldier in the city is paid from the Bourse on the first of the month. Miss one payday and see how loyal they are.",
		"card": "res://assets/ui/districts/bourse.jpg",
		"sections": [&"harbour_warehouse", &"market_square", &"dispatches"],
		"pool": {&"footman": 3, &"crossbowman": 4, &"shock_trooper": 1, &"grenadier": 1, &"clerk": 1},
		"officer_health": 1.4,
		"officer_signature": {"move": "reinforce", "death": "Put it... on my account.", "men": [&"crossbowman", &"crossbowman"], "line": "A month's pay to whoever drops him!", "brief": "Hurt her and she pays for crossbows."},
	},
	&"lindenhall": {
		"name": "Lindenhall Gardens", "tier": 3, "service": &"physician",
		"officer": "Colonel Reyk Aster",
		"officer_line": "Billeted in the Alderwoman's summer house, and very polite about it.",
		"flavor": "Where the Council took the air, and the Varn officers now take it for them.",
		"tip": "Grenadiers lob from the terraces above. Keep moving and the pots land behind you.",
		"rumour": "Aster dines with the Council's widows every Sunday. He's the only Varn officer they invite, and he knows exactly why.",
		"card": "res://assets/ui/districts/lindenhall_gardens.jpg",
		"sections": [&"market_square", &"chapel_lane", &"tannery_yard"],
		"pool": {&"footman": 2, &"crossbowman": 2, &"grenadier": 2, &"shock_trooper": 1, &"gang_tough": 1, &"skirmisher": 1},
		"officer_health": 1.45,
		"officer_signature": {"move": "wrath", "death": "Forgive me. I was... a guest here.", "line": "Enough fencing.", "brief": "An old duellist: hurt, he stops fencing and gets quick."},
	},
	&"outer_ward": {
		"name": "The Outer Ward", "tier": 4, "service": &"armoury",
		"officer": "Major Edda Kask",
		"officer_line": "Holds the wall the way she holds a grudge: patiently.",
		"flavor": "The Citadel's first wall, where the Varn learned how the city fell, and made sure it couldn't fall to them the same way.",
		"tip": "The garrison here fights in pairs. Break one off from the other before you commit.",
		"rumour": "Kask has walked the Outer Ward every night since the uprising began. She sleeps in her armour, if she sleeps.",
		"card": "res://assets/ui/districts/outer_ward.jpg",
		"sections": [&"checkpoint", &"harbour_street", &"lowtown_alley"],
		"pool": {&"footman": 4, &"crossbowman": 3, &"shock_trooper": 1, &"grenadier": 1, &"shieldman": 1},
		"officer_health": 1.45,
		"officer_signature": {"move": "charge", "death": "Should have... held the wall.", "line": "Shields! With me!", "brief": "Her lunge is a charge: it comes from twice as far and hits harder."},
	},
	&"treasury": {
		"name": "The Treasury", "tier": 4, "service": &"treasury",
		"officer": "Warden Pelle Vant",
		"officer_line": "Has counted the vaults every night since he found them half empty.",
		"flavor": "Where the duke kept the city's gold, and where somebody's coat was filled on the Night of the Gate.",
		"tip": "The vaults are narrow. Let them come to you through the doors one at a time.",
		"rumour": "Vant still can't account for what went missing on the Night of the Gate. Dorrow has asked him about it every Thursday for a year.",
		"card": "res://assets/ui/districts/treasury.jpg",
		"sections": [&"harbour_warehouse", &"dispatches", &"checkpoint"],
		"pool": {&"footman": 3, &"crossbowman": 3, &"shock_trooper": 1, &"grenadier": 2, &"clerk": 1},
		"officer_health": 1.45,
		"officer_signature": {"move": "reinforce", "death": "Every vault... counted...", "men": [&"shock_trooper"], "line": "Open the cells. Let the big one out.", "brief": "Hurt him and he lets a shock trooper out of the cells."},
	},
	&"keep": {
		"name": "The Keep", "tier": 4, "service": &"keep",
		# The last district: it opens once the Outer Ward and the Treasury are free.
		"needs": [&"outer_ward", &"treasury"],
		"officer": "Marshal Corwen Haldt",
		"officer_line": "Thinks Dorrow is too clever by half, and that the sword is clever enough.",
		"flavor": "The duke's keep, and the stair where the city fell. The Varn took it in a night. You'll have to take it back the same way.",
		"tip": "Haldt's guard fight to the last. Thin them before you face him, or face them all at once.",
		"rumour": "Haldt has sent to the Confederacy for more men. If they come before the Keep falls, they won't need to.",
		"card": "res://assets/ui/districts/keep.jpg",
		"sections": [&"checkpoint", &"harbour_warehouse", &"market_square"],
		"pool": {&"footman": 4, &"crossbowman": 3, &"shock_trooper": 2, &"grenadier": 2, &"skirmisher": 1},
		"officer_health": 1.6,
		"officer_signature": {"move": "wrath", "death": "The sword was clever enough. Until now.", "line": "I'll finish this myself.", "brief": "The Marshal: hurt, he throws off his guard and comes for you."},
	},
}

const TIER_NAMES := {1: "The Waterside", 2: "Low Town", 3: "The Terraces", 4: "The Citadel"}


static func get_district(id: StringName) -> Dictionary:
	return DISTRICTS[id]


static func in_tier(tier: int) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in DISTRICTS:
		if DISTRICTS[id].tier == tier:
			ids.append(id)
	return ids


## What each district's service is called, and what it does once it works in the Old Baths
## (written to follow a colon: "Freeing it brings the informants to the Old Baths: ...").
const SERVICES := {
	&"smith": {"name": "smith", "does": "he reforges worn gear a tier up, for coin."},
	&"fence": {"name": "fence", "does": "valuables fetch their full worth, and there's a piece of gear for sale each week."},
	&"apothecary": {"name": "apothecary", "does": "a third field dressing on every raid, and the wounded are back a raid sooner."},
	&"informants": {"name": "informants", "plural": true, "does": "the next raid's side rooms show on your map."},
	&"printer": {"name": "printer", "does": "his broadsheets take one off Varn notice at the end of every week."},
	&"recruiter": {"name": "recruiter", "does": "he drills whoever's standing still, and raids give a fifth more experience."},
	&"moneylender": {"name": "moneylender", "does": "he advances the uprising 20 coin at the end of every week."},
	&"agitators": {"name": "agitators", "plural": true, "does": "every second week they lift the people's spirits by one, up to 7."},
	&"physician": {"name": "physician", "does": "the wounded mend twice as fast between raids."},
	&"armoury": {"name": "armoury", "does": "a fire pot goes into the stores at the end of every week."},
	&"treasury": {"name": "treasury", "does": "50 coin a week from the city's own vaults."},
	&"keep": {"name": "Keep", "does": "the city holds its trial in the Citadel hall."},
}


## A service's name for the middle of a sentence: "smith", "informants".
static func service_name(service: StringName) -> String:
	return SERVICES.get(service, {}).get("name", String(service))


## "The informants work in the Old Baths: the next raid's side rooms show on your map."
static func service_works(service: StringName) -> String:
	var many: bool = SERVICES.get(service, {}).get("plural", false)
	return "The %s %s in the Old Baths: %s" % [service_name(service), "work" if many else "works", SERVICES.get(service, {}).get("does", "")]


## "Freeing it brings the informants to the Old Baths: the next raid's side rooms show on your map."
static func service_brings(service: StringName) -> String:
	return "Freeing it brings the %s to the Old Baths: %s" % [service_name(service), SERVICES.get(service, {}).get("does", "")]


## "The smith comes to the Old Baths." / "The informants come to the Old Baths."
static func service_comes(service: StringName) -> String:
	var many: bool = SERVICES.get(service, {}).get("plural", false)
	return "The %s %s to the Old Baths." % [service_name(service), "come" if many else "comes"]


## The district whose freeing brings `service` (the fence: Saltmarket).
static func with_service(service: StringName) -> StringName:
	for id: StringName in DISTRICTS:
		if DISTRICTS[id].get("service", &"") == service:
			return id
	return &""


## A district's or tier's name for the middle of a sentence: "the Quays", "Low Town", "the Waterside".
static func in_text(name: String) -> String:
	return "the" + name.substr(3) if name.begins_with("The ") else name


## The part of the city a district stands in, for the middle of a sentence: "the Waterside", "Low Town".
static func area_of(district: StringName) -> String:
	return in_text(TIER_NAMES[DISTRICTS[district].tier])
