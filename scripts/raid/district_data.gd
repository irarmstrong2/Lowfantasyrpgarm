class_name DistrictData
extends RefCounted
## The twelve districts of Corvasse (see docs/story.md). Tiers 1 and 2 have full raid data;
## higher tiers are listed for the city map and get their raid data when they're built.

const DISTRICTS := {
	&"quays": {
		"name": "The Quays", "tier": 1, "service": &"smith",
		"officer": "Captain Ebbe Strand",
		"officer_line": "A tidy man who counts everything, including the dead.",
		"flavor": "Where the fishing boats come in light and the Varn customs boats go out heavy.",
		"tip": "A footman commits to his thrust late in the wind-up. Roll as the blade comes, not before.",
		"rumour": "The Quays warehouses hold the Varn flour. Burn them and the whole garrison eats thin for a week.",
		"card": "res://assets/ui/districts/quays.jpg",
		"sections": [&"harbour_street", &"harbour_quay", &"harbour_warehouse"],
		# Enemy pool: id -> weight
		"pool": {&"footman": 4, &"crossbowman": 2, &"gang_tough": 1},
	},
	&"saltmarket": {
		"name": "Saltmarket", "tier": 1, "service": &"fence",
		"officer": "Sergeant-Major Ulla Ferren",
		"officer_line": "Has a crossbow and no patience.",
		"flavor": "Where the Varn weigh the salt, and the men who carry it.",
		"tip": "Crossbowmen need a long breath to reload. Close in the moment they shoot.",
		"rumour": "The Varn moved half the salt out last week. Whatever's left, they'll guard twice as hard.",
		"card": "res://assets/ui/districts/saltmarket.jpg",
		"sections": [&"market_square", &"harbour_street", &"harbour_warehouse"],
		"pool": {&"footman": 3, &"crossbowman": 3, &"gang_tough": 2, &"shock_trooper": 1},
	},
	&"tanners_row": {
		"name": "Tanners' Row", "tier": 1, "service": &"apothecary",
		"officer": "Lieutenant Joss Varga",
		"officer_line": "Nineteen, terrified, and dangerous because of it.",
		"flavor": "Where the hides soak in lye and the Varn soak in nothing at all.",
		"tip": "A shock trooper can't turn once he charges. Step aside and let the wall do the work.",
		"rumour": "Varga keeps his door barred and his men close. He's more afraid of Dorrow than of you.",
		"card": "res://assets/ui/districts/tanners_row.jpg",
		"sections": [&"lowtown_alley", &"tannery_yard"],
		"pool": {&"gang_tough": 3, &"footman": 3, &"shock_trooper": 1, &"crossbowman": 1},
	},
	# Low Town's officers are a little tougher: "officer_health" scales the officer's health.
	&"shambles": {
		"name": "The Shambles", "tier": 2, "service": &"informants",
		"officer": "Captain Aurek Sorn",
		"officer_line": "A butcher's son who learned the trade twice.",
		"flavor": "Where the butchers hang their meat, and the Varn hang the rest.",
		"tip": "A grenadier's ring is where his pot will land. Be somewhere else.",
		"rumour": "Every side of beef that goes up to the garrison crosses Sorn's scales first. He weighs it, and the men who carry it, and he's never once been short.",
		"card": "res://assets/ui/districts/shambles.jpg",
		"sections": [&"shambles_yard", &"slaughter_hall", &"lowtown_alley"],
		"pool": {&"footman": 3, &"crossbowman": 2, &"grenadier": 2, &"shock_trooper": 1},
		"officer_health": 1.25,
	},
	&"weavers_steps": {
		"name": "Weavers' Steps", "tier": 2, "service": &"printer",
		"officer": "Major Hesper Vane",
		"officer_line": "Counts thread, coin and men the same way: twice, then once more.",
		"flavor": "Four hundred steps of looms and lodgings, and a Varn sentry counting every one.",
		"tip": "Crossbowmen like a landing with a long view. Put a rail or a vat between you, and close in while they reload.",
		"rumour": "Vane's clerks count the looms every morning. Last week they came up one short, and a weaver hanged for it on Thursday.",
		"card": "res://assets/ui/districts/weavers_steps.jpg",
		"sections": [&"weavers_stairs", &"dye_works", &"lowtown_alley"],
		"pool": {&"footman": 2, &"crossbowman": 3, &"grenadier": 2, &"gang_tough": 1},
		"officer_health": 1.25,
	},
	&"candle_lane": {
		"name": "Candle Lane", "tier": 2, "service": &"recruiter",
		"officer": "Captain Mirela Dask",
		"officer_line": "Runs the lane like a chandler: everything weighed, nothing wasted, nobody warm.",
		"flavor": "Where the tallow vats never go cold, and the Varn rent the street from Mother Grist.",
		"tip": "Toughs who lose their nerve come back once they've found it. Finish a man before you turn your back on him.",
		"rumour": "Dask buys her tallow from Mother Grist at Varn prices. Mother Grist hasn't complained, which ought to worry somebody.",
		"card": "res://assets/ui/districts/candle_lane.jpg",
		"sections": [&"candle_works", &"chapel_lane", &"lowtown_alley"],
		"pool": {&"gang_tough": 3, &"footman": 2, &"grenadier": 2, &"crossbowman": 1, &"shock_trooper": 1},
		"officer_health": 1.25,
	},
	&"goldsmiths_walk": {"name": "Goldsmiths' Walk", "tier": 3},
	&"bourse": {"name": "The Bourse", "tier": 3},
	&"lindenhall": {"name": "Lindenhall Gardens", "tier": 3},
	&"outer_ward": {"name": "The Outer Ward", "tier": 4},
	&"treasury": {"name": "The Treasury", "tier": 4},
	&"keep": {"name": "The Keep", "tier": 4},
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
