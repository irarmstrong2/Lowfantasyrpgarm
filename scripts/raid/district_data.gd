class_name DistrictData
extends RefCounted
## The twelve districts of Corvasse (see docs/story.md). Tier 1 has full raid data; higher
## tiers are listed for the city map and get their raid data when they're built.

const DISTRICTS := {
	&"quays": {
		"name": "The Quays", "tier": 1, "service": &"smith",
		"officer": "Captain Ebbe Strand",
		"sections": [&"harbour_street", &"harbour_quay", &"harbour_warehouse"],
		# Enemy pool: id -> weight
		"pool": {&"footman": 4, &"crossbowman": 2, &"gang_tough": 1},
	},
	&"saltmarket": {
		"name": "Saltmarket", "tier": 1, "service": &"fence",
		"officer": "Sergeant-Major Ulla Ferren",
		"sections": [&"market_square", &"harbour_street", &"harbour_warehouse"],
		"pool": {&"footman": 3, &"crossbowman": 3, &"gang_tough": 2, &"shock_trooper": 1},
	},
	&"tanners_row": {
		"name": "Tanners' Row", "tier": 1, "service": &"apothecary",
		"officer": "Lieutenant Joss Varga",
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
