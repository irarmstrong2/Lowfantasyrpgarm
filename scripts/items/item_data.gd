class_name ItemData
extends RefCounted
## Every item: gear (weapon, armour, trinket), kit for the belt, valuables to sell, and
## keepsakes (story items that pin to the case board). Gear the crew owns is stored as
## {"id": StringName, "tier": int}; everything else by id and count.
## Models: KayKit (assets/dungeon, assets/weapons), Quaternius (assets/items) or built in code
## ("code:<shape>", see scripts/items/item_model.gd). Mockups: docs/mockups/cycle3.html.

const TIERS := ["Rusted", "Issue", "Forged", "Masterwork", "Named"]
const NAMED := 4
## Tier colours (frame 3): rusted brown, issue bone, forged teal, masterwork ochre, named rust.
const TIER_COLORS := [Color("9a7b5c"), Color("cfc3a3"), Color("78a39d"), Color("cf9f4f"), Color("d9774a")]
const SLOTS := ["weapon", "armour", "trinket"]
const SLOT_NAMES := {"weapon": "Weapon", "armour": "Armour", "trinket": "Trinket"}
## Belt kit: the briefing fills these slots from the stores. Dressings come every raid.
const KIT := [&"fire_pot", &"flask", &"smoke_bomb", &"draught"]
const BELT_SLOTS := 3

const ITEMS := {
	# --- Gear: tiered lines -------------------------------------------------------------
	&"sword": {"kind": "gear", "slot": "weapon",
		"names": ["Gaoler's sword", "Dead man's sword", "Blackened blade", "Headsman's falchion"],
		"models": ["res://assets/items/crew_weapons/sword_0.scn", "res://assets/items/crew_weapons/sword_1.scn",
			"res://assets/items/crew_weapons/sword_2.scn", "res://assets/items/crew_weapons/sword_3.scn"], "tint": Color.WHITE,
		"text": "From a gaoler's rusty blade to a headsman's falchion. Nothing about it is knightly any more.",
		"damage_per_tier": 0.2, "worth": [10, 30, 60, 120]},
	&"jack": {"kind": "gear", "slot": "armour",
		"names": ["Condemned's jerkin", "Dead man's jack", "Pitch-black mail", "Defaced plate"],
		"models": ["res://assets/items/crew_armour/jack_0.scn", "res://assets/items/crew_armour/jack_1.scn",
			"res://assets/items/crew_armour/jack_2.scn", "res://assets/items/crew_armour/jack_3.scn"], "tint": Color.WHITE,
		"text": "Prison padding, then kit off the Varn dead, then mail blacked with pitch, then an officer's plate with his crest hacked off. None of it shines.",
		"health_per_tier": 15, "weight": [0, 0, 1, 2], "worth": [10, 30, 60, 120]},
	# The light line: less health than the jack, but a second roll, and never any weight.
	# Brenner's second weapon line: slower, heavier, and it breaks a guard (CrewData "lines").
	&"axe": {"kind": "gear", "slot": "weapon",
		"names": ["Rusted hatchet", "Dead man's axe", "Blackened axe", "Headsman's axe"],
		"models": ["res://assets/items/crew_weapons/axe_0.scn", "res://assets/items/crew_weapons/axe_1.scn",
			"res://assets/items/crew_weapons/axe_2.scn", "res://assets/items/crew_weapons/axe_3.scn"], "tint": Color.WHITE,
		"text": "Slower than a sword and no friend to a fencer. Every blow lands like a door kicked in.",
		"damage_per_tier": 0.2, "worth": [12, 34, 66, 130]},
	&"leathers": {"kind": "gear", "slot": "armour",
		"names": ["Cutpurse's leathers", "Outlaw's leathers", "Smuggler's leathers", "Night leathers"],
		"models": ["res://assets/items/crew_armour/leathers_0.scn", "res://assets/items/crew_armour/leathers_1.scn",
			"res://assets/items/crew_armour/leathers_2.scn", "res://assets/items/crew_armour/leathers_3.scn"], "tint": Color.WHITE,
		"text": "Oiled leather, dark and quiet. It won't stop much, but you won't be there when the blow lands.",
		"health_per_tier": 7, "dodge_charges": 1, "worth": [10, 30, 60, 120]},
	&"charm": {"kind": "gear", "slot": "trinket",
		"names": ["Tin charm", "Pewter charm", "Silver charm", "Saint's charm"],
		"model": "res://assets/items/necklace1.fbx",
		"text": "A saint nobody prays to any more. Wearing one is supposed to help your wind.",
		"stamina_per_tier": 8, "worth": [5, 20, 45, 90]},

	# --- Gear: Named pieces, one per tier-1 officer -------------------------------------
	&"strands_tally": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Strand's tally-stick", "model": "res://assets/items/trade/strands_tally.scn", "model_rot": Vector3(PI / 2, 0, 0.6), "tint": Color.WHITE, "officer": &"quays",
		"text": "Captain Strand notched a stick for every crate he counted, and every man he hanged.",
		"trait": "Strongboxes give a quarter more coin", "strongbox_coin": 0.25, "worth": 80},
	&"ferrens_bracer": {"kind": "gear", "slot": "armour", "named": true,
		"name": "Ferren's bracer", "model": "res://assets/items/glove.fbx", "officer": &"saltmarket",
		"text": "A crossbowman's bracer, worn on the arm that takes the bolts. Ferren stood her ground in it.",
		"trait": "Blocked bolts cost no stamina", "free_bolt_blocks": true, "health": 20, "worth": 90},
	&"vargas_penny": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Varga's lucky penny", "model": "res://assets/dungeon/coin.gltf.glb", "officer": &"tanners_row",
		"text": "Lieutenant Varga kept it in his glove. It didn't help him.",
		"trait": "One more field dressing every raid", "dressings": 1, "worth": 40, "tint": Color(0.72, 0.42, 0.28)},

	# --- Kit -----------------------------------------------------------------------------
	&"dressing": {"kind": "kit", "name": "Field dressings", "model": "res://assets/items/trade/dressing.scn", "model_rot": Vector3(PI / 2, 0, 0.3), "tint": Color.WHITE, "key": "bind",
		"text": "given every raid", "worth": 0},
	&"fire_pot": {"kind": "kit", "name": "Fire pots", "model": "res://assets/weapons/smokebomb.gltf", "key": "throw",
		"text": "burns and staggers", "worth": 15},
	&"flask": {"kind": "kit", "name": "Flasks", "model": "res://assets/dungeon/bottle_A_brown.gltf.glb", "key": "drink",
		"text": "the apothecary's", "worth": 15},
	&"smoke_bomb": {"kind": "kit", "name": "Smoke bombs", "model": "res://assets/dungeon/bottle_C_green.gltf.glb", "key": "smoke",
		"text": "everyone near loses you", "worth": 18},
	&"draught": {"kind": "kit", "name": "Bitter draughts", "model": "res://assets/dungeon/bottle_A_green.gltf.glb", "key": "draught",
		"text": "all your wind back", "worth": 12},

	# --- Valuables -----------------------------------------------------------------------
	&"varn_silver": {"kind": "valuable", "name": "Varn silver", "model": "res://assets/dungeon/coin_stack_small.gltf.glb",
		"text": "Confederacy coin, good anywhere a Varn soldier drinks.", "worth": 30},
	&"commission_seal": {"kind": "valuable", "name": "Commission seals", "model": "res://assets/items/trade/commission_seal.scn", "model_rot": Vector3(PI / 2, 0, 0), "tint": Color.WHITE,
		"text": "Wax seals of the Commission of Inquiry. Forgers pay well for them.", "worth": 45},
	&"salt_permit": {"kind": "valuable", "name": "Salt permit", "model": "res://assets/items/scroll.fbx",
		"text": "A licence to buy salt, which is to say a licence to eat.", "worth": 20},
	&"silver_chalice": {"kind": "valuable", "name": "Silver chalice", "model": "res://assets/items/chalice.fbx",
		"text": "Taken from a chapel by the Varn, and from the Varn by you.", "worth": 35},
	&"paymasters_purse": {"kind": "valuable", "name": "Paymaster's purse", "model": "res://assets/items/pouch.fbx",
		"text": "A week's wages for a section of conscripts.", "worth": 25},

	# --- Keepsakes -----------------------------------------------------------------------
	&"case_file": {"kind": "keepsake", "name": "Your case file", "model": "res://assets/weapons/spellbook_closed.gltf",
		"evidence": &"case_file", "source": "Customs house archive, Thursday",
		"text": "\"Hask Brenner. Opened the Harbour Gate.\" A neat hand, and a year's worth of guessing."},
	&"signet_ring": {"kind": "keepsake", "name": "The duke's signet ring", "model": "res://assets/items/ring3.fbx",
		"evidence": &"case_file", "source": "Kept with your case file",
		"text": "Found in your coat a year after the duke died. The Commission called it proof."},
	&"duty_roster": {"kind": "keepsake", "name": "Captain Strand's duty roster", "model": "res://assets/items/parchment.fbx",
		"evidence": &"duty_roster", "source": "From Captain Ebbe Strand's coat, the Quays",
		"text": "Strand counted everything, the night the city fell included: every Varn company, where it went, and at what bell.",
		"quote": "Fourth bell. Keep stair taken. One of the palace guard on it, alive."},
	&"pens_key": {"kind": "keepsake", "name": "The pens' key", "model": "res://assets/dungeon/key.gltf.glb",
		"source": "From Nell Quarry, out of the salt sheds",
		"text": "Nell lifted it off the turnkey on her way out of the pens. \"In case they ever put you in one.\""},
	&"varn_steel": {"kind": "keepsake", "name": "Varn steel", "model": "res://assets/weapons/axe_1handed.gltf",
		"source": "A shock trooper's axe",
		"text": "Good steel on a bad man. The smith wants it."},
	&"treasury_statement": {"kind": "keepsake", "name": "The treasury clerk's statement", "model": "res://assets/items/scroll.fbx",
		"evidence": &"treasury_statement", "source": "From Lieutenant Joss Varga's satchel, Tanners' Row",
		"text": "A Commission file: the treasury's night clerk, questioned a week after the city fell. He spent the Night of the Gate under a counting table, and kept his eyes open.",
		"quote": "At the second bell a sergeant of the palace guard came in alone and filled his coat with coin. The doors stood open. Nobody stopped him, least of all me."},

	&"poppy_ledger": {"kind": "keepsake", "name": "The infirmary's poppy ledger", "model": "res://assets/items/scroll.fbx",
		"evidence": &"poppy_ledger", "source": "From a strongbox on the Terraces",
		"text": "The palace infirmary's ledger, carried off by a Varn quartermaster for the paper. One entry is in a hand you know.",
		"quote": "Night of the Gate. Poppy: a child's dose, and twice over. Signed for, M. Ravel."},
	&"postern_orders": {"kind": "keepsake", "name": "The scouts' orders", "model": "res://assets/items/scroll.fbx",
		"evidence": &"postern_orders", "source": "From a Varn officer's coat",
		"text": "Orders for the scouts who came over the sea wall on the Night of the Gate, kept by an officer who was one of them.",
		"quote": "Midnight, the sea-wall postern. The girl lifts the bar from inside. Promise her the brother. Leave nobody at the door."},
	&"manifest": {"kind": "keepsake", "name": "A Varn ship's manifest", "model": "res://assets/items/parchment.fbx",
		"evidence": &"manifest", "source": "From a Varn officer's coat",
		"text": "A prison hulk's list of the men taken off the fishing boats, kept for the tally. One name has a line through it, in the same tidy hand: died aboard, a month before the Night of the Gate.",
		"quote": "Tam Quarry, fisherman, taken at sea."},

	# --- Gear: Nell's weapon line ------------------------------------------------------
	&"knives": {"kind": "gear", "slot": "weapon",
		"names": ["Rusted knives", "Issue knives", "Forged knives", "Masterwork knives"],
		"model": "res://assets/weapons/dagger.gltf",
		"text": "A pair of short knives for close work. Every tier, a little less likely to snap off in somebody.",
		"damage_per_tier": 0.2, "worth": [10, 30, 60, 120]},

	# Nell's second line: slower than the knives, but every cut drags a guard down.
	&"hooks": {"kind": "gear", "slot": "weapon",
		"names": ["Rusted cargo hooks", "Docker's hooks", "Forged hooks", "Masterwork hooks"],
		"models": ["res://assets/items/crew_weapons/hooks_0.scn", "res://assets/items/crew_weapons/hooks_1.scn",
			"res://assets/items/crew_weapons/hooks_2.scn", "res://assets/items/crew_weapons/hooks_3.scn"], "tint": Color.WHITE,
		"text": "A pair of bale hooks off the Quays. Slower than knives, but every cut hooks a guard and drags it down.",
		"damage_per_tier": 0.2, "worth": [10, 30, 60, 120]},

	# --- Gear: Oddo's weapon line --------------------------------------------------------
	&"polearm": {"kind": "gear", "slot": "weapon",
		"names": ["Rusted bill", "Issue bill", "Forged bill", "Masterwork bill"],
		"model": "res://assets/items/crew_weapons/polearm_0.scn", "tint": Color.WHITE,
		"text": "A wall-guard's bill: an axe head, a hook and a spike on a long haft. Keeps them at arm's length, and then some.",
		"damage_per_tier": 0.18, "worth": [12, 34, 66, 130]},

	# Oddo's second line: a stake maul from the wall. Slow, blunt, and it puts men on their backs.
	&"maul": {"kind": "gear", "slot": "weapon",
		"names": ["Rusted maul", "Stake maul", "Forged maul", "Masterwork maul"],
		"models": ["res://assets/items/crew_weapons/maul_0.scn", "res://assets/items/crew_weapons/maul_1.scn",
			"res://assets/items/crew_weapons/maul_2.scn", "res://assets/items/crew_weapons/maul_3.scn"], "tint": Color.WHITE,
		"text": "The wall-guard's maul for driving stakes. Nobody parries it: they get out of the way or get knocked down.",
		"damage_per_tier": 0.18, "worth": [12, 34, 66, 130]},

	# Ravel's second line: a sword-cane. Quick, light thrusts that cost him little wind.
	&"cane": {"kind": "gear", "slot": "weapon",
		"names": ["Cracked cane", "Physician's cane", "Sword-cane", "Masterwork sword-cane"],
		"models": ["res://assets/items/crew_weapons/cane_0.scn", "res://assets/items/crew_weapons/cane_1.scn",
			"res://assets/items/crew_weapons/cane_2.scn", "res://assets/items/crew_weapons/cane_3.scn"], "tint": Color.WHITE,
		"text": "A gentleman's walking cane with a thin blade inside. Quick little thrusts, and they hardly tire him.",
		"damage_per_tier": 0.2, "worth": [10, 30, 60, 120]},

	# --- Gear: Named pieces, one per tier-2 officer (Low Town) ----------------------------
	&"sorns_apron": {"kind": "gear", "slot": "armour", "named": true,
		"name": "Sorn's apron", "model": "res://assets/items/trade/sorns_apron.scn", "tint": Color.WHITE, "officer": &"shambles",
		"text": "A slaughterman's leather apron, worn over mail. Captain Sorn never once had to wash his coat.",
		"trait": "Burning ground hurts half as much", "burn_resist": 0.5, "health": 30, "worth": 90},
	&"vanes_thimble": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Vane's thimble", "model": "res://assets/items/trade/vanes_thimble.scn", "tint": Color.WHITE, "officer": &"weavers_steps",
		"text": "Silver, dented, worn smooth by thirty years of counting. Major Vane kept it on a chain and tapped the table with it when the numbers were wrong.",
		"trait": "One more slot on the belt", "belt_slots": 1, "worth": 70},
	&"dasks_tallow_stub": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Dask's tallow stub", "model": "res://assets/dungeon/candle_melted.gltf.glb", "officer": &"candle_lane",
		"text": "The end of a cheap candle, kept in a captain's pocket. Dask never let anything burn down to waste.",
		"trait": "Field dressings heal 10 more", "dressing_heal": 10, "worth": 50},

	# --- Named pieces: the Terraces and the Citadel (Haldt's falls as the trial begins) -----
	&"halms_signet": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Halm's signet", "model": "res://assets/items/ring3.fbx", "officer": &"goldsmiths_walk",
		"text": "A commissary's seal ring, heavy enough to dent a ledger. Halm weighed every ring twice and kept the best for himself.",
		"trait": "Valuables sell for a fifth more", "valuable_price": 0.2, "worth": 110, "tint": Color(0.85, 0.7, 0.35)},
	&"corbels_purse": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Corbel's pay purse", "model": "res://assets/items/pouch.fbx", "officer": &"bourse",
		"text": "The paymaster's own purse, stitched with the Confederacy's mark. It was never empty and never hers.",
		"trait": "Officers carry one more valuable", "officer_valuables": 1, "worth": 100},
	&"asters_gloves": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Aster's duelling gloves", "model": "res://assets/items/glove.fbx", "officer": &"lindenhall",
		"text": "Fine kid gloves, bloodied at the cuff. The colonel apologised to everyone he killed in them.",
		"trait": "The blow after a parry does x2.5", "riposte_mult": 2.5, "worth": 100, "tint": Color(0.82, 0.78, 0.7)},
	&"kasks_wall_coat": {"kind": "gear", "slot": "armour", "named": true,
		"name": "Kask's wall-coat", "model": "res://assets/items/armor_metal.fbx", "officer": &"outer_ward",
		"text": "A heavy scaled coat, scraped grey by a year of leaning on the Outer Ward's stones.",
		"trait": "A shove breaks 15 more guard", "shove_poise": 15.0, "health": 40, "worth": 120},
	# The Commission's hunter's (Campaign.HUNTER): no officer's, so no district drops it.
	&"morrows_warrant": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Morrow's warrant", "model": "res://assets/costumes/morrow/warrant.tscn",
		"text": "Your name, your crimes, and three pages on how you fight, in a careful hand. He was thorough.",
		"trait": "Strikes from behind do x1.75: his notes say where a man never looks", "behind_mult": 1.75, "worth": 90},
	&"vants_keyring": {"kind": "gear", "slot": "trinket", "named": true,
		"name": "Vant's keyring", "model": "res://assets/items/padlock.fbx", "officer": &"treasury",
		"text": "Every key to every vault, and to the cells under them. The warden counted them each night, like the gold.",
		"trait": "Your call-in answers twice a raid", "call_ins": 1, "worth": 90},
}


static func get_item(id) -> Dictionary:
	return ITEMS.get(StringName(id), {})


static func is_gear(id) -> bool:
	return get_item(id).get("kind", "") == "gear"


static func is_named(id) -> bool:
	return get_item(id).get("named", false)


## A piece of gear as the stores keep it.
static func gear(id: StringName, tier := 0) -> Dictionary:
	return {"id": id, "tier": NAMED if is_named(id) else tier}


static func display_name(entry) -> String:
	var id: StringName = entry.id if entry is Dictionary else StringName(entry)
	var data := get_item(id)
	if data.has("names"):
		var tier: int = entry.get("tier", 0) if entry is Dictionary else 0
		return data.names[clampi(tier, 0, data.names.size() - 1)]
	return data.get("name", String(id))


static func tier_of(entry) -> int:
	if entry is Dictionary:
		return NAMED if is_named(entry.id) else int(entry.get("tier", 0))
	return NAMED if is_named(entry) else 0


static func tier_color(entry) -> Color:
	return TIER_COLORS[tier_of(entry)]


static func model_path(entry) -> String:
	var id: StringName = entry.id if entry is Dictionary else StringName(entry)
	var data := get_item(id)
	if data.has("models"):
		return data.models[clampi(tier_of(entry), 0, data.models.size() - 1)]
	return data.get("model", "")


## The model a crew member's own look puts on this item when he wears it (CrewData
## "item_looks": Ravel's sword line is his bone saw), or "" for the item's usual model.
static func crew_look(entry, crew := "") -> String:
	return _look(entry, crew).get("model", "")


## How a crew member's own look names it beside the item ("his saw"), or "".
static func crew_look_words(entry, crew := "") -> String:
	return _look(entry, crew).get("words", "")


static func _look(entry, crew: String) -> Dictionary:
	if crew == "" or entry == null or (entry is Dictionary and entry.is_empty()):
		return {}
	var id: StringName = entry.id if entry is Dictionary else StringName(entry)
	return CrewData.get_crew(crew).get("item_looks", {}).get(id, {})


## A rotation that stands a model upright, where its file has it lying down.
static func model_rotation(entry) -> Vector3:
	var data := get_item(entry.id if entry is Dictionary else entry)
	var rot = data.get("model_rot", Vector3.ZERO)
	if rot is Array:
		return rot[clampi(tier_of(entry), 0, rot.size() - 1)]
	return rot


static func worth(entry) -> int:
	var id: StringName = entry.id if entry is Dictionary else StringName(entry)
	var value = get_item(id).get("worth", 0)
	if value is Array:
		return value[clampi(tier_of(entry), 0, value.size() - 1)]
	return value


## What a worn piece adds: {"damage": 0.18} (a fraction), {"health": 10}, {"stamina": 8},
## plus a Named piece's own keys (strongbox_coin, free_bolt_blocks, dressings, burn_resist,
## belt_slots, dressing_heal).
## The smith's tempering of a Masterwork weapon (Campaign.temper): one, for good.
const TEMPERS := {
	&"keen": {"name": "Keen", "says": "+10% damage", "damage": 0.1},
	&"heavy": {"name": "Heavy", "says": "every blow breaks 15 more guard", "swing_poise": 15.0},
	&"light": {"name": "Light", "says": "swings cost 2 less stamina", "swing_discount": 2.0},
}


static func stats(entry) -> Dictionary:
	if entry == null or not (entry is Dictionary) or entry.is_empty():
		return {}
	var data := get_item(entry.id)
	var tier := tier_of(entry)
	var out := {}
	if data.has("damage_per_tier"):
		out.damage = data.damage_per_tier * tier
	if data.has("health_per_tier"):
		out.health = data.health_per_tier * tier
	if data.has("stamina_per_tier"):
		out.stamina = data.stamina_per_tier * tier
	# Weight (mail and plate): each point, rolls cost 3 more and the run is 3% slower.
	if data.has("weight") and tier < data.weight.size() and int(data.weight[tier]) > 0:
		out.weight = int(data.weight[tier])
	for key in ["health", "strongbox_coin", "free_bolt_blocks", "dressings", "burn_resist", "belt_slots", "dressing_heal",
			"valuable_price", "officer_valuables", "riposte_mult", "shove_poise", "call_ins", "dodge_charges", "behind_mult"]:
		if data.has(key):
			out[key] = data[key]
	# Tempered at the smith: its effect on top.
	var temper: Dictionary = TEMPERS.get(StringName(entry.get("temper", "")), {})
	for key: String in temper:
		if not key in ["name", "says"]:
			out[key] = out.get(key, 0.0) + float(temper[key])
	return out


## The line under a piece's name: "Damage +18%", "Health +10", or a Named piece's trait.
static func summary(entry) -> String:
	if entry == null or not (entry is Dictionary) or entry.is_empty():
		return "Nothing"
	var data := get_item(entry.id)
	if data.has("trait"):
		return data.trait
	var s := stats(entry)
	if TEMPERS.has(StringName(entry.get("temper", ""))):
		var temper: Dictionary = TEMPERS[StringName(entry.temper)]
		var base: Dictionary = entry.duplicate()
		base.erase("temper")
		return "%s · %s: %s" % [summary(base), temper.name, temper.says]
	if s.has("damage"):
		return "Damage +%d%%" % roundi(s.damage * 100.0)
	if s.has("health"):
		if s.has("dodge_charges"):
			return "Health +%d · a second roll" % s.health
		if s.has("weight"):
			return "Health +%d · heavy" % s.health
		return "Health +%d" % s.health
	if s.has("stamina"):
		return "Stamina +%d" % s.stamina
	return ""


## Which officer's Named piece this district's officer drops the first time they fall.
static func named_for(district: StringName) -> StringName:
	for id: StringName in ITEMS:
		if ITEMS[id].get("officer", &"") == district:
			return id
	return &""


## Keepsakes that pin a card to the case board.
static func keepsake_for_evidence(evidence: StringName) -> StringName:
	for id: StringName in ITEMS:
		if ITEMS[id].get("evidence", &"") == evidence:
			return id
	return &""
