class_name DistrictData
extends RefCounted
## The twelve districts of Corvasse (see docs/story.md). Tier 1 has full raid data; higher
## tiers are listed for the city map and get their raid data when they're built.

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
	&"shambles": {"name": "The Shambles", "tier": 2},
	&"weavers_steps": {"name": "Weavers' Steps", "tier": 2},
	&"candle_lane": {"name": "Candle Lane", "tier": 2},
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
