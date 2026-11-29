class_name DistrictData
extends RefCounted
## The twelve districts of Corvasse (see docs/story.md), all four tiers raidable.

const DISTRICTS := {
	&"quays": {
		"name": "The Quays", "tier": 1, "service": &"smith",
		"officer": "Captain Ebbe Strand",
		# His own weapon and moves (officer.gd): a customs officer's sabre (the Knight's one-handed
		# blade until Codex's sabre model comes) and three counted cuts, wide open after the third.
		"officer_signature": {"move": "", "line": "Four. Three. Keep counting, lads!", "death": "That's... not the right number.",
			"brief": "Cuts in threes and calls the count. After \"Three!\" he's wide open.",
			"weapon": ["1H_Sword"], "idle": "Idle",
			"combo": [&"cut_one", &"cut_two", &"cut_three"],
			"moves": {
				&"cut_one": {"windup": 0.55, "strike": 0.15, "recovery": 0.2, "damage": 9.0, "lunge": 2.5,
					"animation": "1H_Melee_Attack_Slice_Diagonal", "reach": 1.9, "width": 2.4, "bark": ["One!"]},
				&"cut_two": {"windup": 0.4, "strike": 0.15, "recovery": 0.2, "damage": 9.0, "lunge": 2.5,
					"animation": "1H_Melee_Attack_Slice_Horizontal", "reach": 1.9, "width": 2.6, "bark": ["Two!"]},
				&"cut_three": {"windup": 0.55, "strike": 0.18, "recovery": 1.5, "damage": 14.0, "lunge": 3.5,
					"animation": "1H_Melee_Attack_Chop", "reach": 2.0, "width": 1.6, "bark": ["Three!"]},
				&"lunge": {"windup": 0.9, "strike": 0.22, "recovery": 1.1, "damage": 18.0, "lunge": 12.0,
					"animation": "1H_Melee_Attack_Stab", "reach": 1.6, "width": 1.1, "marker": 4.5,
					"bark": ["Hold still!", "Tally that.", "One more for the ledger."]},
			}},
		"officer_line": "A tidy man who counts everything, including the dead.",
		"officer_health": 1.2,
		"flavor": "Where the fishing boats come in light and the Varn customs boats go out heavy.",
		"tip": "A footman commits to his thrust late in the wind-up. Roll as the blade comes, not before.",
		"rumour": "The Quays warehouses hold the Varn flour. Burn them and the whole garrison eats thin for a week.",
		"card": "res://assets/ui/districts/quays.jpg",
		"sections": [&"harbour_street", &"harbour_quay", &"harbour_warehouse"],
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"quays_customs_yard",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · Empty the larders", "card": "res://assets/ui/districts/quays_01_warehouse.png", "objective": &"depot", "encounter": "rearguard",
				"order": "Fire the warehouse and get out before it goes up",
				"brief": "Set the warehouse stores alight and get out ahead before it goes up: the way back burns behind you. Then clear the rearguard at the cellar hatch. Strand stays behind his customs-house walls.",
				"officer": "The warehouse rearguard", "officer_line": "Strand has left his stores to a handful of men.",
				"rumour": "Burn the flour and Strand will have to move his accounts out into the open.",
				"tip": "Light one stack and the fire takes the rest. Get out ahead before it goes up, then clear the rearguard to open the cellar hatch."},
			{"title": "2 / 3 · Take his measure", "card": "res://assets/ui/districts/quays_02_dispatch.png", "objective": &"dispatches", "encounter": "rearguard",
				"sections": [&"harbour_street", &"harbour_quay", &"quays_burned_store"],
				"order": "Seize the dispatch chest and defeat the counterattack",
				"brief": "Take the dispatch chest in the counting house. Hold for fifteen seconds AND defeat the counterattack, then clear the cellar rearguard. The papers reveal Strand's last checkpoint.",
				"officer": "The counting-house rearguard", "officer_line": "Hungry guards protecting the captain's accounts.",
				"rumour": "His flour is ash. Now his clerks carry the patrol orders from warehouse to warehouse.",
				"tip": "Taking the dispatches brings a counterattack. Kill its soldiers as well as waiting out the hold.",
				"chest": "the dispatch chest"},
			{"title": "3 / 3 · Break the count", "card": "res://assets/ui/districts/quays_03_checkpoint.png", "objective": &"checkpoint", "encounter": "strand",
				"sections": [&"checkpoint", &"harbour_quay", &"quays_burned_store"],
				"order": "Break the checkpoint, then defeat Captain Strand",
				"brief": "Clear the customs checkpoint to reach Strand's yard. He orders his surviving guards to strike together. Shove him while he calls an order to break it. Defeat the whole squad, then escape to free the Quays.",
				"officer": "Captain Ebbe Strand", "officer_line": "Counts the beat, calls the thrust. Break his command.",
				"rumour": "You have his patrol orders. There is one checkpoint left between the harbour and Strand.",
				"tip": "Strand's orders can be interrupted with a shield shove. Kill his guards to silence his command for good."},
		],
		"held": {"title": "Hold the harbour", "objective": &"checkpoint", "encounter": "rearguard",
			"order": "Clear the checkpoint and the occupation rearguard",
			"brief": "Strand is dead. Clear the new occupation checkpoint, then the rearguard at the cellar hatch. Escape to restore the Quays if they are contested.",
			"officer": "The occupation rearguard", "officer_line": "Replacement troops. Strand will not return.",
			"rumour": "New boots on the quay. None of them are Strand's.",
			"tip": "Clear the checkpoint, then the cellar rearguard. The captain is already dead."},
		# Enemy pool: id -> weight
		"pool": {&"warden": 3, &"crossbowman": 2, &"clerk": 2, &"gang_tough": 2, &"footman": 2},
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
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"saltmarket_weighyard",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · Spoil the salt", "card": "res://assets/ui/districts/saltmarket_01_weighing_house.png",
				"objective": &"depot",
				"encounter": "rearguard",
				"order": "Fire the salt sacks and get out before the weighing house goes up",
				"brief": "The salt was the city's before it was the Crown's. Now the Varn weigh it out by permit and hang whoever comes up short. Burn what's in the weighing house, so there's nothing left to be short of. Then clear the rearguard at the cellar hatch.",
				"place": "the weighing house",
				"thing": "the salt sacks"},
			# The rebellion's jobs (scripts/raid/rebel_job.gd) have people at stake: the
			# condemned have names, the informer a trade, and what happens goes into the week.
			{"title": "2 / 3 · The salt debt", "card": "res://assets/ui/districts/saltmarket_02_salt_debt.png",
				"objective": &"gallows",
				"encounter": "rearguard",
				"order": "Cut the debtors down before they drop",
				"brief": "Three who couldn't pay the salt tax hang at the weighing house at the bell: Agna Pruett, Tobin Shaw and old Cuddy Marl. Weighmaster Brede wrote their names. Get there and cut their ropes while Ferren's men fight you for them. Every one who drops, Saltmarket will remember. Then clear the rearguard at the cellar hatch.",
				"place": "the salt gallows",
				"thing": "the debtors",
				"condemned": [["Agna Pruett", "a carter's widow, four shillings short on the salt tax"],
					["Tobin Shaw", "fourteen, who carried salt for her and said so"],
					["Cuddy Marl", "a net-mender who owed for the salt in his own fish"]],
				"crime": "for debts to the Crown's salt",
				"rumour": "Brede's list has three names on it for the bell. One of them's a boy who carried for a widow."},
			{"title": "3 / 3 · Ferren's yard", "card": "res://assets/ui/districts/saltmarket_03_salt_gate.png",
				"objective": &"checkpoint",
				"encounter": "",
				"order": "Break the salt gate, then defeat Ferren",
				"brief": "Ferren has pulled her last men behind the salt gate. Break it, and the weighing yard is Saltmarket's again. She waits behind it with her crossbow: close the distance and keep it closed.",
				"place": "the salt gate"},
		],
		"pool": {&"shieldman": 3, &"crossbowman": 3, &"footman": 2, &"warden": 1, &"gang_tough": 1, &"shock_trooper": 1},
	},
	&"tanners_row": {
		"name": "Tanners' Row", "tier": 1, "service": &"apothecary",
		"officer": "Lieutenant Joss Varga",
		"officer_signature": {"move": "panic", "line": "Stay back! Stay BACK!", "death": "I want to go home.", "brief": "Hurt him and he panics: wild and fast, and wide open after every swing."},
		"officer_line": "Nineteen, terrified, and dangerous because of it.",
		"officer_health": 1.25,
		"flavor": "Where the hides soak in lye and the Varn soak in nothing at all.",
		"tip": "A shock trooper can't turn once he charges. Step aside and let the wall do the work.",
		"rumour": "Varga keeps his door barred and his men close. He's more afraid of Jessen than of you.",
		"card": "res://assets/ui/districts/tanners_row.jpg",
		"sections": [&"lowtown_alley", &"tannery_yard"],
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"tanners_drying",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · The levy rolls", "card": "res://assets/ui/districts/tanners_row_01_levy_rolls.png",
				"objective": &"dispatches",
				"encounter": "rearguard",
				"order": "Seize the levy rolls and hold them",
				"brief": "Every name in the Row between fifteen and fifty is on Varga's levy rolls, and the Varn march the names off in chains. Take the rolls from the clerks' room and hold them while the garrison comes to get them back. Then clear the rearguard at the cellar hatch.",
				"place": "the clerks' room",
				"thing": "the levy rolls",
				"chest": "the levy chest"},
			{"title": "2 / 3 · The levy's pikes", "card": "res://assets/ui/districts/tanners_row_02_pike_racks.png",
				"objective": &"armoury",
				"encounter": "rearguard",
				"order": "Break open the pike racks",
				"brief": "The pikes Varga means to put in conscripts' hands are racked in the levy store, waiting for the men he'll march off. Break the racks open and the Row keeps them. The garrison comes for the store the moment the first lock goes, and keeps coming until the last. Then clear the rearguard at the cellar hatch.",
				"place": "the levy store",
				"thing": "the pike racks",
				"one": "the pike rack",
				"won": "The levy's pikes are under the Row's floorboards now. When the Varn come back for the young men, they'll be met at the door.",
				"lost": "The Varn went door to door in the Row for the pikes. Wherever they found one, they hanged a man from the window.",
				"won_rumour": "There are pikes in the tanning vats, under the hides. The levy sergeants have stopped coming down the Row alone.",
				"rumour": "The levy store's stacked with pikes and nobody to carry them. Yet."},
			{"title": "3 / 3 · Varga's sergeant", "card": "res://assets/ui/districts/tanners_row_03_mauer.png",
				"objective": &"target",
				"encounter": "",
				"order": "Kill Sergeant Mauer, then defeat Varga",
				"brief": "Sergeant Mauer runs the Row while the boy signs the orders, and it's Mauer's hand on every chain. Kill him, and Varga is alone in his yard with his fear.",
				"place": "the tannery yard",
				"target": "Sergeant Mauer"},
		],
		"pool": {&"gang_tough": 4, &"butcher": 2, &"footman": 2, &"crossbowman": 1, &"shock_trooper": 1, &"warden": 1},
	},
	# Low Town's officers are a little tougher: "officer_health" scales the officer's health.
	# "officer_signature": every officer's voice ("line" at half health, "death") and habit or trick
	# ("move", officer.gd), and the briefing's warning ("brief").
	&"shambles": {
		"name": "The Shambles", "tier": 2, "service": &"informants",
		"officer": "Captain Aurek Sorn",
		# His cleaver is art-side (officer_art.gd); these are its one-handed moves, and officer.gd
		# adds the chop that follows every sweep.
		"officer_signature": {"move": "cleaver", "line": "I've jointed bigger than you.", "death": "Hung up... like the rest of them...", "brief": "Every sweep has a cleaver chop behind it.",
			"moves": {
				&"sweep": {"windup": 0.55, "strike": 0.15, "recovery": 0.6, "damage": 15.0, "lunge": 2.0,
					"animation": "1H_Melee_Attack_Slice_Horizontal", "reach": 1.7, "width": 2.6},
				&"lunge": {"windup": 0.75, "strike": 0.22, "recovery": 0.9, "damage": 18.0, "lunge": 13.0,
					"animation": "1H_Melee_Attack_Slice_Diagonal", "reach": 1.5, "width": 1.2, "marker": 4.5},
			}},
		"officer_line": "A butcher's son who learned the trade twice.",
		"flavor": "Where the butchers hang their meat, and the Varn hang the rest.",
		"tip": "A grenadier's ring is where his pot will land. Be somewhere else.",
		"rumour": "Every side of beef that goes up to the garrison crosses Sorn's scales first, and Sorn has never once been short. The butchers who cut it have.",
		"card": "res://assets/ui/districts/shambles.jpg",
		"sections": [&"shambles_yard", &"slaughter_hall", &"lowtown_alley"],
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"shambles_killfloor",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · The meat ration", "card": "res://assets/ui/districts/shambles_01_meat_ration.png",
				"objective": &"bread",
				"encounter": "rearguard",
				"order": "Break open the ration stores",
				"brief": "Sorn halved the meat ration and salts the other half for the garrison. In the Shambles, where the city's meat is cut, children are boiling hide. Break open the stores in the salting house and the queue outside will carry it off before the Varn can count it. Every store you open brings Sorn's quartermaster down on you. Then clear the rearguard at the cellar hatch.",
				"place": "the salting house",
				"thing": "the ration stores",
				"one": "the ration store",
				"won": "The salting house was bare by dawn, and every pot in the Shambles had meat in it for the first time since spring.",
				"lost": "The Varn took the meat back off the street. They hanged two who'd been seen eating, from the market hooks.",
				"won_rumour": "There was meat in every pot in the Shambles this week. Sorn's had the whole street flogged and nobody's said a word.",
				"rumour": "Sorn salts the ration he takes off us and sells it to the garrison. The queue's been waiting since Tuesday."},
			{"title": "2 / 3 · The slaughter gate", "card": "res://assets/ui/districts/shambles_02_slaughter_gate.png",
				"objective": &"checkpoint",
				"encounter": "rearguard",
				"order": "Break the slaughter gate",
				"brief": "Sorn has walled the slaughter-yards off from the street, so the Shambles can smell the meat and never reach it. Break his gate. Then clear the rearguard at the cellar hatch.",
				"place": "the slaughter gate"},
			{"title": "3 / 3 · The knacker", "card": "res://assets/ui/districts/shambles_03_knacker.png",
				"objective": &"target",
				"encounter": "",
				"order": "Kill Foreman Grell, then defeat Sorn",
				"brief": "Grell does the slow work Sorn hasn't the time for: the hooks, the cold cellars, the ones who take a day to die. Kill the knacker, then find Sorn on his killing floor.",
				"place": "the knacker's yard",
				"target": "Foreman Grell"},
		],
		"pool": {&"butcher": 4, &"tallow_lad": 1, &"footman": 2, &"crossbowman": 2, &"grenadier": 1, &"shock_trooper": 1},
		"officer_health": 1.3,
	},
	&"weavers_steps": {
		"name": "Weavers' Steps", "tier": 2, "service": &"printer",
		"officer": "Major Hesper Vane",
		# Her rhythm is a counted combo (officer.gd, like Strand's): up close, two sweeps and a
		# lunge, each following the last unless she's staggered. "lunge" is her mid-range attack.
		"officer_signature": {"move": "", "line": "Twice, then once more. Like thread.", "death": "Lost... the count...", "brief": "Up close she strikes in a strict rhythm: two sweeps, then a lunge. Stagger her to break it.",
			"combo": [&"sweep", &"sweep_two", &"lunge_beat"],
			"moves": {
				&"sweep": {"windup": 0.6, "strike": 0.2, "recovery": 0.7, "damage": 20.0, "lunge": 2.0,
					"animation": "2H_Melee_Attack_Slice", "reach": 2.2, "width": 3.4, "bark": ["Once."]},
				&"sweep_two": {"windup": 0.45, "strike": 0.2, "recovery": 0.7, "damage": 20.0, "lunge": 3.0,
					"animation": "2H_Melee_Attack_Slice", "reach": 2.2, "width": 3.4, "bark": ["Twice."]},
				&"lunge_beat": {"windup": 0.6, "strike": 0.2, "recovery": 1.3, "damage": 23.0, "lunge": 10.0,
					"animation": "2H_Melee_Attack_Stab", "reach": 1.8, "width": 1.2, "marker": 4.0, "bark": ["And once more."]},
				&"lunge": {"windup": 0.8, "strike": 0.25, "recovery": 0.9, "damage": 23.0, "lunge": 16.0,
					"animation": "2H_Melee_Attack_Stab", "reach": 1.6, "width": 1.2, "marker": 5.5,
					"bark": ["Hold still!", "There you are.", "For the Confederacy!"]},
			}},
		"officer_line": "Counts thread, coin and men the same way: twice, then once more.",
		"flavor": "Four hundred steps of looms and lodgings, and a Varn sentry counting every one.",
		"tip": "Crossbowmen like a landing with a long view. Put a rail or a vat between you, and close in while they reload.",
		"rumour": "Vane's clerks count the looms every morning. Last week they came up one short, and a weaver hanged for it on Thursday.",
		"card": "res://assets/ui/districts/weavers_steps.jpg",
		"sections": [&"weavers_stairs", &"dye_works", &"lowtown_alley"],
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"weavers_landing",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · Short by one loom", "card": "res://assets/ui/districts/weavers_steps_01_gallows.png",
				"objective": &"gallows",
				"encounter": "rearguard",
				"order": "Cut the weavers down before they drop",
				"brief": "Vane's count came up a loom short again, so three hang at the dye works at noon: Bettany Rook, who registered it, her man Wat Sedge, and their apprentice Mags Tully, who is twelve. Nobody has found the loom. Nobody is looking. Cut them down while Vane's men fight you for the privilege of watching. Then clear the rearguard at the cellar hatch.",
				"place": "the dye-works gallows",
				"thing": "the weavers",
				"condemned": [["Bettany Rook", "who registered the loom that went missing"],
					["Wat Sedge", "her husband, who said he'd sold it for bread"],
					["Mags Tully", "their apprentice, twelve years old"]],
				"crime": "for a loom missing from the count",
				"rumour": "Vane's hanging a whole loom-house for one missing frame. The apprentice is twelve. They say the frame was burned for heat in March."},
			{"title": "2 / 3 · Vane's tallies", "card": "res://assets/ui/districts/weavers_steps_02_tallies.png",
				"objective": &"dispatches",
				"encounter": "rearguard",
				"order": "Seize Vane's thread tallies and hold them",
				"brief": "Vane writes down who weaves for the Varn and who won't, and the second list is the hanging list. Take her tallies before they reach the Commission, and hold them. Then clear the rearguard at the cellar hatch.",
				"place": "the counting loft",
				"thing": "the thread tallies",
				"chest": "Vane's tally chest"},
			{"title": "3 / 3 · The landing", "card": "res://assets/ui/districts/weavers_steps_03_landing.png",
				"objective": &"checkpoint",
				"encounter": "",
				"order": "Break the landing, then defeat Vane",
				"brief": "Vane holds the top of the Steps behind a barricade of loom-frames. Break it and climb to her: four hundred steps, and the whole of the Steps watching from the windows.",
				"place": "the landing barricade"},
		],
		"pool": {&"gang_tough": 3, &"grenadier": 2, &"crossbowman": 2, &"footman": 1, &"shieldman": 1, &"tallow_lad": 1},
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
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"candle_chapel",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · Dask's corporal", "card": "res://assets/ui/districts/candle_lane_01_bollen.png",
				"objective": &"target",
				"encounter": "rearguard",
				"order": "Kill Corporal Bollen",
				"brief": "Corporal Bollen collects the lane's tithe in tallow and teeth, and keeps a list of who paid short. Find him in the chandlery and end his rounds. Then clear the rearguard at the cellar hatch.",
				"place": "the chandlery",
				"target": "Corporal Bollen"},
			{"title": "2 / 3 · The chandler's tongue", "card": "res://assets/ui/districts/candle_lane_02_tarrant.png",
				"objective": &"collaborator",
				"encounter": "rearguard",
				"order": "Find Hobb Tarrant, the informer",
				"brief": "Hobb Tarrant sells candles by day and names by night: whoever buys light after curfew ends up on Dask's list, and three have hanged on his word. His shop is guarded. Get to him, and decide what the lane is owed. Then clear the rearguard at the cellar hatch.",
				"place": "the chandler's shop",
				"thing": "the informer",
				"informer": "Hobb Tarrant",
				"trade": "chandler",
				"sold": "He sold Dask the name of everyone who bought a candle after curfew. Three of them have hanged.",
				"hang_from": "his own sign",
				"rumour": "Hobb Tarrant's candles are cheap and his ears are cheaper. Mother Grist says he isn't one of hers. Mother Grist says a lot of things."},
			{"title": "3 / 3 · The chapel barricade", "card": "res://assets/ui/districts/candle_lane_03_chapel_barricade.png",
				"objective": &"checkpoint",
				"encounter": "",
				"order": "Break the barricade, then defeat Dask",
				"brief": "Dask has barricaded the chapel lane and rents the far side from Mother Grist. Break it, and mind her pots.",
				"place": "the chapel barricade"},
		],
		"pool": {&"tallow_lad": 3, &"gang_tough": 2, &"footman": 2, &"grenadier": 1, &"butcher": 1, &"crossbowman": 1, &"shock_trooper": 1},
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
		"sections": [&"goldsmiths_row", &"market_square", &"chapel_lane"],
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"goldsmiths_assay",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · The goldsmith's tongue", "card": "res://assets/ui/districts/goldsmiths_walk_01_fitch.png",
				"objective": &"collaborator",
				"encounter": "rearguard",
				"order": "Find Aldous Fitch, the informer",
				"brief": "Master Aldous Fitch buys the Walk's rings at a tenth of their worth, and sells Halm the names of the families who won't sell. The Commission calls on them at night. His shop is guarded like a strongroom. Get to him and settle what he's owed. Then clear the rearguard at the cellar hatch.",
				"place": "the goldsmith's shop",
				"thing": "the informer",
				"informer": "Aldous Fitch",
				"trade": "goldsmith",
				"sold": "He told Halm which houses on the Walk still had rings worth hiding. The Commission called on every one.",
				"hang_from": "his own sign",
				"cloth": Color(0.3, 0.27, 0.34),
				"rumour": "Fitch the goldsmith has never had a Commission man through his door. Every shop either side of him has."},
			{"title": "2 / 3 · Halm's ledger", "card": "res://assets/ui/districts/goldsmiths_walk_02_ledger.png",
				"objective": &"dispatches",
				"encounter": "rearguard",
				"order": "Seize the assay ledger and hold it",
				"brief": "Halm's ledger names every family whose rings went into his furnace, and what they were told it was for. Take it and hold it. Then clear the rearguard at the cellar hatch.",
				"place": "the assay office",
				"thing": "the assay ledger",
				"chest": "the ledger strongbox"},
			{"title": "3 / 3 · The melting house", "card": "res://assets/ui/districts/goldsmiths_walk_03_melting_house.png",
				"objective": &"depot",
				"encounter": "",
				"order": "Fire the charcoal stores, get clear, then defeat Halm",
				"brief": "No charcoal, no furnaces, no Varn bullion. Burn the stores, then find Halm among the rings he took.",
				"place": "the melting house",
				"thing": "the charcoal stores"},
		],
		"pool": {&"duellist": 2, &"footman": 2, &"crossbowman": 2, &"gang_tough": 1, &"clerk": 1, &"grenadier": 1, &"skirmisher": 1, &"shock_trooper": 1},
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
		"sections": [&"bourse_floor", &"goldsmiths_row", &"dispatches"],
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"bourse_strongroom",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · Paper money", "card": "res://assets/ui/districts/bourse_01_scrip.png",
				"objective": &"depot",
				"encounter": "rearguard",
				"order": "Fire the scrip stacks and get out before it goes up",
				"brief": "The Varn pay their garrison in scrip printed on the Bourse floor, and the city has to take it at the point of a sword. Burn the stacks, and see how the garrison likes being paid in ash. Then clear the rearguard at the cellar hatch.",
				"place": "the trading floor",
				"thing": "the scrip stacks"},
			{"title": "2 / 3 · The Council's grain", "card": "res://assets/ui/districts/bourse_02_grain.png",
				"objective": &"bread",
				"encounter": "rearguard",
				"order": "Break open the grain stores",
				"brief": "The Council's grain sits in the exchange cellars under Varn seal, and Under-Paymaster Ostrem sells it back to the city a loaf at a time. Break open the stores and the bread line has it for nothing. His men come down the stairs for every sack you open. Then clear the rearguard at the cellar hatch.",
				"place": "the grain exchange",
				"thing": "the grain stores",
				"one": "the grain store",
				"won": "The exchange's grain went out the back to Pell's oven and every oven like it. For a day, bread in Corvasse cost nothing.",
				"lost": "Ostrem sent men down the bread line for the grain. Two bakers hanged on the Bourse steps with flour still on their hands.",
				"won_rumour": "Bread for nothing on every corner this week, and the Council swearing it wasn't theirs to give.",
				"rumour": "There's a year of grain in the exchange cellars and Ostrem sells it back to us by the loaf. The Council's seal is still on the sacks."},
			{"title": "3 / 3 · Corbel's paybooks", "card": "res://assets/ui/districts/bourse_03_paybooks.png",
				"objective": &"dispatches",
				"encounter": "",
				"order": "Seize the paybooks, then defeat Corbel",
				"brief": "Take Corbel's paybooks and hold them, and the garrison goes unpaid. Soldiers who aren't paid start looking for someone to blame. Then find the paymaster.",
				"place": "the strongroom",
				"thing": "the paybooks",
				"chest": "the paybook chest"},
		],
		"pool": {&"duellist": 3, &"clerk": 2, &"crossbowman": 2, &"footman": 2, &"grenadier": 1, &"shock_trooper": 1},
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
		"sections": [&"lindenhall_garden", &"chapel_lane", &"bourse_floor"],
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"lindenhall_summerhouse",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · The adjutant", "card": "res://assets/ui/districts/lindenhall_01_dallow.png",
				"objective": &"target",
				"encounter": "rearguard",
				"order": "Kill Captain Dallow",
				"brief": "Captain Dallow does the colonel's unpleasant work so the colonel can stay polite at dinner: the arrests, the questions, the quiet burials. Find him in the gardens. Then clear the rearguard at the cellar hatch.",
				"place": "the gardens",
				"target": "Captain Dallow"},
			{"title": "2 / 3 · The officers' larder", "card": "res://assets/ui/districts/lindenhall_02_larder.png",
				"objective": &"bread",
				"encounter": "rearguard",
				"order": "Break open the officers' larder",
				"brief": "Aster's officers dine on what the city goes without: hams, white flour, wine from the Alderwoman's own cellars. Break the larder open and carry it down the hill to people who've forgotten the taste. Aster's stewards fight for every shelf. Then clear the rearguard at the cellar hatch.",
				"place": "the summer kitchens",
				"thing": "the officers' larder",
				"one": "the larder store",
				"won": "The officers' larder went down the hill on a gardener's barrow. Low Town ate white bread and ham, and laughed about it.",
				"lost": "Aster had the gardeners questioned about the larder. Politely. Two of them hanged in the orangery.",
				"won_rumour": "Low Town ate ham off the colonel's own table this week. Aster has sent his compliments to whoever did it, and a list to the Commission.",
				"rumour": "Aster's officers sit down to four courses every night. The gardeners who serve them eat the peelings."},
			{"title": "3 / 3 · The garden gate", "card": "res://assets/ui/districts/lindenhall_03_garden_gate.png",
				"objective": &"checkpoint",
				"encounter": "",
				"order": "Break the garden gate, then defeat Aster",
				"brief": "Aster waits in the summer house beyond the garden gate, with the Council widows' silver on his table. Break the gate.",
				"place": "the garden gate"},
		],
		"pool": {&"skirmisher": 3, &"duellist": 2, &"crossbowman": 2, &"footman": 1, &"grenadier": 1, &"gang_tough": 1, &"shock_trooper": 1},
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
		"sections": [&"ward_wallwalk", &"barracks", &"checkpoint"],
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"outer_gatehouse",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · The wall-stair", "card": "res://assets/ui/districts/outer_ward_01_wall_stair.png",
				"objective": &"checkpoint",
				"encounter": "rearguard",
				"order": "Break the wall-stair",
				"brief": "Kask's men hold the stair up to the wall-walk, and the wall is how the Varn keep the Citadel shut against its own city. Break their post. Then clear the rearguard at the cellar hatch.",
				"place": "the wall-stair"},
			{"title": "2 / 3 · Arm the Ward", "card": "res://assets/ui/districts/outer_ward_02_armoury.png",
				"objective": &"armoury",
				"encounter": "rearguard",
				"order": "Break open the weapon racks",
				"brief": "Every crossbow and halberd on the wall comes out of the Ward armoury. Break the racks open, and for once the people below the wall hold Varn steel. Kask's garrison counterattacks until the last rack is open. Then clear the rearguard at the cellar hatch.",
				"place": "the Ward armoury",
				"thing": "the weapon racks",
				"one": "the weapon rack",
				"won": "The Ward armoury's halberds went over the wall in grain sacks, to the Terraces and the Steps. The next time the Varn come down the hill, the city has teeth.",
				"lost": "Kask searched the Ward for her halberds. She found nine, and hanged the nine households she found them in.",
				"won_rumour": "Halberds under the bread in the bakers' carts. Kask has doubled the gate and still can't find them.",
				"rumour": "There's enough steel in the Ward armoury to arm every street below the wall. Kask sleeps on top of it."},
			{"title": "3 / 3 · The wall-sergeant", "card": "res://assets/ui/districts/outer_ward_03_wendel.png",
				"objective": &"target",
				"encounter": "",
				"order": "Kill Wall-Sergeant Wendel, then defeat Kask",
				"brief": "Wendel keeps the wall when Kask sleeps, which is never, and hangs a deserter from it every Sunday to keep the rest awake. Kill him, then find Kask behind her shield.",
				"place": "the gatehouse",
				"target": "Wall-Sergeant Wendel"},
		],
		"pool": {&"shieldman": 3, &"pavisier": 2, &"crossbowman": 1, &"footman": 2, &"shock_trooper": 1, &"grenadier": 1},
		"officer_health": 1.45,
		# Her wall shield (art-side, officer_art.gd): a shield slam up close, and the charge
		# (officer.gd merges the charge onto her "lunge").
		"officer_signature": {"move": "charge", "death": "Should have... held the wall.", "line": "Shields! With me!", "brief": "Her lunge is a charge: it comes from twice as far and hits harder.",
			"moves": {
				&"sweep": {"windup": 0.75, "strike": 0.18, "recovery": 0.8, "damage": 22.0, "lunge": 2.5,
					"animation": "2H_Melee_Attack_Chop", "reach": 1.6, "width": 2.2},
				&"lunge": {"strike": 0.25, "recovery": 0.9, "reach": 1.6, "animation": "2H_Melee_Attack_Stab"},
			}},
	},
	&"treasury": {
		"name": "The Treasury", "tier": 4, "service": &"treasury",
		"officer": "Warden Ivo Vant",
		"officer_line": "Has counted the vaults every night since he found them half empty.",
		"flavor": "Where the duke kept the city's gold, and where somebody's coat was filled on the Night of the Gate.",
		"tip": "The vaults are narrow. Let them come to you through the doors one at a time.",
		"rumour": "Vant still can't account for what went missing on the Night of the Gate. Jessen has asked him about it every Thursday for a year.",
		"card": "res://assets/ui/districts/treasury.jpg",
		"sections": [&"treasury_vault", &"dispatches", &"checkpoint"],
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"treasury_cells",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · The key register", "card": "res://assets/ui/districts/treasury_01_key_register.png",
				"objective": &"dispatches",
				"encounter": "rearguard",
				"order": "Seize the key register and hold it",
				"brief": "Vant's register says which key opens which vault, and which cell, and who is in it. Take it and hold it. Then clear the rearguard at the cellar hatch.",
				"place": "the warden's office",
				"thing": "the key register",
				"chest": "the register chest"},
			{"title": "2 / 3 · The turnkey", "card": "res://assets/ui/districts/treasury_02_turnkey.png",
				"objective": &"collaborator",
				"encounter": "rearguard",
				"order": "Find Abner Slade, the turnkey",
				"brief": "Abner Slade turned the keys for the duke and turns them now for Vant. He listens at the cell doors and sells what he hears, and the ones he names don't come up again. He's guarded. Get to him and decide what he's owed. Then clear the rearguard at the cellar hatch.",
				"place": "the turnkey's lodge",
				"thing": "the turnkey",
				"informer": "Abner Slade",
				"trade": "turnkey",
				"sold": "He listened at the cell doors under the vaults and told Vant who talked in their sleep. None of them came up again.",
				"hang_from": "his own lamp-hook",
				"shop": "cells",
				"cloth": Color(0.3, 0.3, 0.28),
				"rumour": "The duke's old turnkey still has the keys. Vant pays him by the name."},
			{"title": "3 / 3 · The counting room", "card": "res://assets/ui/districts/treasury_03_counting_room.png",
				"objective": &"depot",
				"encounter": "",
				"order": "Fire the ledgers, get clear, then defeat Vant",
				"brief": "Burn what the Varn have written about the city's gold, and the lies about where it went. Then find the warden.",
				"place": "the counting room",
				"thing": "the counting-room ledgers"},
		],
		"pool": {&"pavisier": 2, &"shieldman": 2, &"crossbowman": 2, &"footman": 2, &"clerk": 1, &"shock_trooper": 1, &"grenadier": 1},
		"officer_health": 1.45,
		"officer_signature": {"move": "reinforce", "death": "Every vault... counted...", "men": [&"shock_trooper"], "line": "Open the cells. Let the big one out.", "brief": "Hurt him and he lets a shock trooper out of the cells."},
	},
	&"keep": {
		"name": "The Keep", "tier": 4, "service": &"keep",
		# The last district: it opens once the Outer Ward and the Treasury are free.
		"needs": [&"outer_ward", &"treasury"],
		"officer": "Marshal Corwen Haldt",
		"officer_line": "Thinks Jessen is too clever by half, and that the sword is clever enough.",
		"flavor": "The duke's keep, and the stair where the city fell. The Varn took it in a night. You'll have to take it back the same way.",
		"tip": "Haldt's guard fight to the last. Thin them before you face him, or face them all at once.",
		"rumour": "Haldt has sent to the Confederacy for more men. If they come before the Keep falls, they won't need to.",
		"card": "res://assets/ui/districts/keep.jpg",
		"sections": [&"keep_hall", &"barracks", &"ward_wallwalk"],
		# The officer's own arena: the last fight (and the rearguard's before it).
		"yard": &"keep_throne",
		# Its operation (DistrictOperation): one stage per raid.
		"operation": [
			{"title": "1 / 3 · The duke's household", "card": "res://assets/ui/districts/keep_01_household.png",
				"objective": &"gallows",
				"encounter": "rearguard",
				"order": "Cut the duke's servants down before they drop",
				"brief": "Haldt is hanging the last of the duke's household from the keep wall, one at a time, so the city knows whose house it is now: Evrard Lisle, the old steward; Sela Thorn, who did the laundry; and Piet Crane, the kitchen boy. Get to the gallows and cut them down. Then clear the rearguard at the cellar hatch.",
				"place": "the keep gallows",
				"thing": "the duke's servants",
				"condemned": [["Evrard Lisle", "the duke's steward for thirty years"],
					["Sela Thorn", "a laundress, who washed the blood off the keep stair"],
					["Piet Crane", "the kitchen boy, who carried water to the duke's guard"]],
				"crime": "for service to the late duke",
				"rumour": "Haldt's hanging the duke's servants off the keep wall, one a morning. The steward's been in that house since before the duke was born."},
			{"title": "2 / 3 · The knight-captain", "card": "res://assets/ui/districts/keep_02_oake.png",
				"objective": &"target",
				"encounter": "rearguard",
				"order": "Kill Knight-Captain Oake",
				"brief": "Oake commands the Keep's guard. Without him, Haldt has to come down from his hall and do his own killing. Then clear the rearguard at the cellar hatch.",
				"place": "the guard hall",
				"target": "Knight-Captain Oake"},
			{"title": "3 / 3 · The keep gate", "card": "res://assets/ui/districts/keep_03_gate.png",
				"objective": &"checkpoint",
				"encounter": "haldt",
				"order": "Break the keep gate, then defeat Haldt and his guard",
				"brief": "Break the keep gate. Haldt fights with his guard around him, in the hall where the city fell.",
				"place": "the keep gate"},
		],
		"pool": {&"shock_trooper": 2, &"pavisier": 2, &"shieldman": 2, &"crossbowman": 2, &"footman": 2, &"grenadier": 1, &"skirmisher": 1},
		"officer_health": 1.6,
		"officer_signature": {"move": "wrath", "death": "The sword was clever enough. Until now.", "line": "I'll finish this myself.", "brief": "The Marshal: hurt, he throws off his guard and comes for you."},
	},
}

const TIER_NAMES := {1: "The Waterside", 2: "Low Town", 3: "The Terraces", 4: "The Citadel"}

## Each district's ambience loops in a raid (Music.ambience; assets/audio/ambience/<id>, a missing
## loop is skipped). Rain joins them when it rains.
const AMBIENCE := {
	&"quays": [&"wind", &"harbour", &"gulls"], &"saltmarket": [&"wind", &"harbour", &"crowd"],
	&"tanners_row": [&"drips", &"flies"], &"shambles": [&"flies", &"crowd"],
	&"weavers_steps": [&"drips", &"crowd"], &"candle_lane": [&"fire", &"crowd"],
	&"goldsmiths_walk": [&"wind", &"bells"], &"bourse": [&"crowd", &"bells"],
	&"lindenhall": [&"birds", &"wind"], &"outer_ward": [&"wind", &"forge"],
	&"treasury": [&"drips", &"wind"], &"keep": [&"wind", &"bells"],
}

## Each district's sky in a raid (scripts/raid/district_sky.gd applies it to the NightEnvironment).
## Codex sets the values: any of "fog_color", "fog_density", "ambient_color", "ambient_energy",
## "moon_color", "moon_energy", "moon_pitch" and "moon_yaw" (degrees). A district not listed keeps
## the shared night.
const SKIES := preload("res://scripts/raid/district_sky_profiles.gd").SKIES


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
