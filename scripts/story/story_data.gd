class_name StoryData
extends RefCounted
## The written story content the Story autoload runs: quests, evidence for the case board,
## people, and first-time tips. See docs/story.md for the plot this follows.
##
## Quest steps advance when their "when" condition holds:
##   {"flag": name}          a Campaign flag is set (prologue beats, dialogue choices)
##   {"talked": person}      you talked to that person while this step was current
##   {"free": district}      the district is free of the Varn
##   {"stores": district}    stores fired on raids in that district (with "count")
##   {"kill": enemy}         enemies of that kind killed on raids (with "count")
##   {"raid_won": district}  a raid in that district was won
##
## A step can also give a district's raids a different job: "job": {"district", "objective"}
## (e.g. the pens instead of the stores), naming who sits in the cages with "prisoners" if it
## frees someone in particular. See Story.job_in() and scripts/raid/pens_job.gd.
## A quest with "starts": {"tier_open": 2} starts on its own once that tier of the city opens.

const QUESTS := {
	&"thursday": {
		"title": "Thursday", "line": "main", "giver": "",
		"text": "The Commission meant to hang you this Thursday. A riot in the square outside the customs house has given you one chance to get out.",
		"steps": [
			{"text": "Get out of your cell", "when": {"flag": "prologue_cell"}},
			{"text": "Take your case file from the archive", "when": {"flag": "prologue_case_file"}},
			{"text": "Get out of the customs house", "when": {"flag": "prologue_done"}},
		],
		"next": [&"roof"],
	},
	&"roof": {
		"title": "A Roof Over Us", "line": "main", "giver": "",
		"text": "Word on the bread line: the Old Baths, where the Waterside meets Low Town. Burned out, forgotten, and nobody watches it. Someone called Pell will be there.",
		"steps": [
			{"text": "Talk to Pell at the Old Baths", "when": {"talked": "pell"}},
		],
		"next": [&"bread_and_stores"],
	},
	&"bread_and_stores": {
		"title": "Bread and Stores", "line": "main", "giver": "pell",
		"text": "Pell says the Varn quartermasters count every sack of flour twice. Burn their stores in the Quays and they'll be shouting at each other instead of at the bread line.",
		"steps": [
			{"text": "Ask Pell where to start", "when": {"talked": "pell"}},
			{"text": "Fire the Varn stores on a raid in the Quays", "when": {"stores": "quays"}, "count": 3},
			{"text": "Tell Pell it's done", "when": {"talked": "pell"}},
		],
		"reward": {"coin": 40, "morale": 1},
		"reward_text": "40 coin · the bread line's goodwill",
		"next": [&"free_quays", &"pells_flour"],
	},
	&"free_quays": {
		"title": "Free the Quays", "line": "main", "giver": "pell",
		"text": "Every raid loosens the Varn grip on the Quays. Break it, and the Quays' people will come up out of their cellars. Pell says a smith from the Quays is waiting for the chance.",
		"steps": [
			{"text": "Free the Quays from the Varn", "when": {"free": "quays"}},
			{"text": "Talk to the smith in the Old Baths", "when": {"talked": "smith"}},
		],
		"reward_text": "The smith joins the Old Baths",
		"next": [&"pens", &"smiths_price"],
	},
	&"pens": {
		"title": "A Name in the Pens", "line": "main", "giver": "smith",
		"text": "When the Quays fell, the Varn marched their prisoners up to the salt sheds in Saltmarket to wait on the Commission's pleasure. The smith says one of them keeps asking after a brother called Tam.",
		"steps": [
			{"text": "Free the prisoners in Saltmarket's salt sheds", "when": {"flag": "pens_freed"},
				"job": {"district": "saltmarket", "objective": "pens", "card": "res://assets/ui/districts/saltmarket_quest_pens.png"}},
			{"text": "Talk to the prisoner who asked after Tam", "when": {"talked": "nell"}},
		],
		"reward": {"morale": 1, "crew": "nell"},
		"reward_text": "Nell Quarry joins the crew · the Waterside's goodwill",
	},
	&"pells_flour": {
		"title": "Pell's Flour", "line": "side", "giver": "pell",
		"text": "The Varn are sitting on the Low Town flour in the Saltmarket warehouses. A raid there would shake a few sacks loose, and Pell knows where to send the handcarts.",
		"steps": [
			{"text": "Win a raid in Saltmarket", "when": {"raid_won": "saltmarket"}},
			{"text": "Tell Pell", "when": {"talked": "pell"}},
		],
		"reward": {"coin": 30, "morale": 1},
		"reward_text": "30 coin · the bread line's goodwill",
	},
	&"smiths_price": {
		"title": "The Smith's Price", "line": "side", "giver": "smith",
		"text": "The smith will reforge your sword for nothing if you bring back Varn steel: a shock trooper's axe. \"Their steel's the only good thing they brought.\"",
		"steps": [
			{"text": "Take Varn steel from a shock trooper", "when": {"kill": "shock_trooper"}, "count": 1},
			{"text": "Bring the steel to the smith", "when": {"talked": "smith"}},
		],
		"reward": {"weapon_tier": 1},
		"reward_text": "A free reforge for whoever brings the steel",
	},
	&"lad_on_stair": {
		"title": "The Lad on the Stair", "line": "main", "giver": "pell",
		"starts": {"tier_open": 2},
		"text": "Word has come down from the Shambles with the offal carts: the Commission keeps a palace guardsman alive in the cold cellars under Sorn's killing floor. Taken on the keep stair, the night the city fell. Nobody keeps a man a year for nothing.",
		"steps": [
			{"text": "Hear what Pell has heard from the Shambles", "when": {"talked": "pell"}},
			{"text": "Free the guardsman from the Shambles' cold cellars", "when": {"flag": "arlan_freed"},
				"job": {"district": "shambles", "objective": "cold_cellar", "prisoners": ["arlan"], "card": "res://assets/ui/districts/shambles_quest_cold_cellar.png"}},
			{"text": "Talk to the guardsman at the Old Baths", "when": {"talked": "arlan"}},
		],
		"reward": {"morale": 1},
		"reward_text": "Pim Arlan stays at the Old Baths · The people +1",
	},
	&"terraces": {
		"title": "The Terraces", "line": "main", "giver": "pell",
		"starts": {"tier_open": 3},
		"text": "Low Town is ours, near enough. Above it are the Terraces: merchant houses, Council money and the Varn officers' billets. Every Varn soldier in the city is paid from the Bourse.",
		"steps": [
			{"text": "Free the Bourse, where the Varn pay their garrison", "when": {"free": "bourse"}},
		],
		"reward": {"morale": 1},
		"reward_text": "The garrison's pay stops · The people +1",
	},
	&"citadel": {
		"title": "The Citadel", "line": "main", "giver": "pell",
		"starts": {"tier_open": 4},
		"text": "Only the Citadel is left: the Outer Ward, the Treasury, and the Keep where the city fell. Marshal Haldt holds the Keep, and he's sent to the Confederacy for more men.",
		"steps": [
			{"text": "Break the Outer Ward", "when": {"free": "outer_ward"}},
			{"text": "Take the Treasury", "when": {"free": "treasury"}},
			{"text": "Take the Keep from Marshal Haldt", "when": {"free": "keep"}},
		],
		"next": [&"trial"],
	},
	&"trial": {
		"title": "The Trial", "line": "main", "giver": "",
		"text": "The Keep is ours. The city will hold its own trial in the Citadel hall, and somebody has to answer for the Night of the Gate.",
		"steps": [
			{"text": "Name who answers for the Night of the Gate", "when": {"flag": "trial_held"}},
		],
	},
	&"physician": {
		"title": "The Physician", "line": "side", "giver": "pell",
		"starts": {"tier_open": 2},
		"text": "The apothecary on Tanners' Row says the palace physician, Master Ravel, never died on the Night of the Gate. The Commission has a file on him somewhere in Low Town, with an address in it.",
		"steps": [
			{"text": "Find Master Ravel's file in a Low Town strongbox", "when": {"flag": "ravel_file"}},
			{"text": "Talk to Master Ravel at the Old Baths", "when": {"talked": "ravel"}},
		],
		"reward": {"crew": "ravel"},
		"reward_text": "Master Ravel joins the crew",
	},
	&"conscripts": {
		"title": "The Conscripts", "line": "side", "giver": "pell",
		"starts": {"tier_open": 2},
		"text": "The Varn keep the city's men in pens under the tannery racks in Tanners' Row, for the levy. One of them stood the sea wall the night it fell, and won't stop telling the guards so.",
		"steps": [
			{"text": "Free the conscripts in Tanners' Row", "when": {"flag": "oddo_freed"},
				"job": {"district": "tanners_row", "objective": "conscripts", "card": "res://assets/ui/districts/tanners_row_quest_conscripts.png"}},
			{"text": "Talk to the conscript who stood the wall", "when": {"talked": "oddo"}},
		],
		"reward": {"morale": 1, "crew": "oddo"},
		"reward_text": "Oddo Lenk joins the crew · The people +1",
	},
	# The factions' envoys (docs/design.md "Factions"): Campaign starts these when each man
	# arrives at the Old Baths, and his conversation finishes them (unless you think on it).
	&"council_word": {
		"title": "A Word from the Terraces", "line": "main", "giver": "",
		"text": "Word on the bread line: the Old Council has sent a man down from the Terraces to the Old Baths. Clean boots, a secretary's satchel, and he asked for you by name.",
		"steps": [
			{"text": "Hear out the Council's man at the Old Baths", "when": {"talked": "coss"}},
		],
	},
	&"tallow_word": {
		"title": "Mother Grist's Regards", "line": "side", "giver": "",
		"text": "A lad who smells of hot fat is asking for you at the Old Baths. He says Mother Grist sends her regards, which in Low Town can mean a kindness or a warning, and usually means both.",
		"steps": [
			{"text": "See what Mother Grist's runner wants", "when": {"talked": "wick"}},
		],
	},
}

## The case board. "found" cards come from play; the rest show as dashed gaps with a hint.
## "at" is a card's top-left on the 1400 x 701 board (cards are 300 wide unless "width" says).
## Arlan's account takes the 300 x 170 spot at (746, 36), between the centre and the signal fire.
## Off-board evidence ("off_board") is a lead you carry, not a card: Strand's roster, the
## poppy ledger, the scouts' orders, the ship's manifest.
## "What we know" (Story.what_we_know): one line under the centre card's question, the "know" of
## the case file and then of the memory told last (FLASHBACKS).
const BOARD_CENTRE := {"title": "The Harbour Gate", "text": "Opened before dawn on the Night of the Gate, hours early. By whom, and why?", "at": Vector2(364, 150)}
const EVIDENCE := {
	&"case_file": {"title": "Brenner's case file", "source": "Customs house archive, Thursday",
		"text": "Charged with opening the Harbour Gate. Evidence: a ducal signet ring found in his coat a year later. Commission note: the duke was cut down on the keep stair while fleeing. The stair was unguarded.",
		"at": Vector2(16, 130), "tilt": -3.0,
		"know": "They say Brenner opened it. He says he was holding the stair."},
	&"brenner_account": {"title": "Brenner's account", "source": "What he tells Pell",
		"text": "\"I held the stair as long as a man could.\"",
		"at": Vector2(378, 482), "tilt": -2.0},
	&"duty_roster": {"title": "Strand's duty roster", "source": "Captain Strand's coat, the Quays",
		"text": "\"Fourth bell. Keep stair taken. One of the palace guard on it, alive.\"",
		# A lead, not a card: it opens the keep stair and points to whoever held it (Pim Arlan).
		"off_board": true,
		"board_note": "It puts one of the palace guard on the keep stair, alive. Somebody held it after all. You can Remember the keep stair on the case board now, or by the Old Baths fire."},
	&"nell_account": {"title": "Nell's account", "source": "What she told you at the Old Baths",
		"text": "\"I was nowhere near the sea wall that night.\" Nobody had said she was.",
		"at": Vector2(1088, 224), "tilt": 2.0, "ties": &"postern"},
	&"signal_fire": {"title": "Oddo's account", "source": "What he told you at the Old Baths",
		"text": "\"A fire on a Council roof. Then the gate opened. I ran.\"",
		"hint": "Something burned on a warehouse roof that night.", "where": "Someone on the Waterside saw it.",
		"at": Vector2(1104, 24), "tilt": 0.0, "width": 280,
		"board_note": "Oddo saw a signal fire on a Council warehouse the night the gate opened. Hear him tell it at the Old Baths."},
	&"postern": {"title": "The harbour watch log", "source": "A strongbox on the harbour, after Nell's account",
		"hint": "A small door in the sea wall.", "where": "Ask on the docks.",
		"text": "\"First bell. Sea-wall postern found unbarred. A dock girl seen running from it.\"",
		"at": Vector2(1088, 452), "tilt": -1.5,
		"board_note": "The watch saw a dock girl at the sea-wall postern. Nell says she was nowhere near it. Hear her tell it on the case board or by the Old Baths fire."},
	&"treasury_statement": {"title": "The treasury clerk's statement", "source": "Lieutenant Varga's satchel, Tanners' Row",
		"text": "\"Second bell. A sergeant of the palace guard, filling his coat with coin.\"",
		"at": Vector2(708, 252), "tilt": -1.5, "width": 360,
		"board_note": "A sergeant of the palace guard in the treasury at the second bell, filling his coat. Brenner says he was on the stair. Once he's told it his way, Remember it as it was on the case board or by the Old Baths fire."},
	&"poppy_ledger": {"title": "The infirmary's poppy ledger", "source": "A strongbox on the Terraces",
		"text": "\"Poppy: a child's dose, and twice over. Signed for, M. Ravel.\"",
		# Not pinned up: you take it to Ravel at the Old Baths (dialogue/ravel.dialogue).
		"off_board": true,
		"board_note": "Ravel signed for a child's dose of poppy on the Night of the Gate. Show him at the Old Baths."},
	&"postern_orders": {"title": "The scouts' orders", "source": "A Varn officer's coat, Low Town or higher",
		"text": "\"Midnight. The girl lifts the postern bar from inside. Promise her the brother. Leave nobody at the door.\"",
		# Not pinned up: you take it to Nell at the Old Baths (dialogue/nell.dialogue).
		"off_board": true,
		"board_note": "The scouts were told a girl would lift the postern bar from inside. Nell says it was off when she got there. Show her at the Old Baths."},
	&"manifest": {"title": "A Varn ship's manifest", "source": "A Varn officer's coat, Low Town or higher",
		"text": "\"Tam Quarry, fisherman, taken at sea.\" Struck through: died aboard, a month before the Night of the Gate.",
		# Not pinned up: you take it to Nell at the Old Baths (dialogue/nell.dialogue).
		"off_board": true,
		"board_note": "Tam died aboard a Varn ship a month before the Night of the Gate. Whatever they promised Nell, there was no brother to give back. Show her at the Old Baths."},
	&"arlan_account": {"title": "Arlan's account", "source": "What he told you at the Old Baths",
		"text": "\"The sergeant told me to hold the stair. He never came back.\"",
		"at": Vector2(746, 36), "tilt": 1.5},
}
## Pairs of evidence that can't both be true: [a, b, stamp, the flashback that settles it (&"" for none)], and
## optionally where the stamp goes from the middle of the two cards' spots (else (-20, 150)).
const CONTRADICTIONS := [[&"case_file", &"brenner_account", "Doesn't add up", &"keep_stair", Vector2(-153, 234)],
	[&"brenner_account", &"treasury_statement", "Can't both be true", &"keep_stair_honest", Vector2(221, 165)],
	[&"brenner_account", &"arlan_account", "He wasn't there", &"", Vector2(-142, 159)],
	[&"nell_account", &"postern", "She was there", &"postern", Vector2(-150, 150)]]

## Hand-built memories of the Night of the Gate. One opens once all of its "needs" are found
## (pinned to the case board, or carried as a lead like Strand's roster) and every memory in
## "needs_told" has been told; remembering it the first time gives the crew member experience
## and a skill point. Replays give nothing.
## "look" is the memory overlay's: "warm" (as they tell it, the default) or "cold" (as it was).
## "know" is the case board's "What we know" line once it's told (Story.what_we_know).
const FLASHBACKS := {
	&"keep_stair": {"title": "The keep stair", "crew": "brenner", "button": "Remember the keep stair",
		"telling": "The Night of the Gate, as Brenner tells it",
		"needs": [&"case_file", &"brenner_account", &"duty_roster"],
		"scene": "res://scenes/flashback/keep_stair.tscn", "xp": 150,
		"know": "He says he held the stair. A boy who was there says he never came back.",
		"closing": "\"The duke got clear. I held them on that stair until they overwhelmed me at the last.\"",
		"verdict": "That's how he tells it."},
	&"keep_stair_honest": {"title": "The keep stair", "crew": "brenner", "button": "Remember it as it was",
		"telling": "The Night of the Gate, as it was",
		"needs": [&"case_file", &"brenner_account", &"duty_roster", &"treasury_statement"], "needs_told": [&"keep_stair"],
		"scene": "res://scenes/flashback/keep_stair_honest.tscn", "xp": 150, "look": "cold",
		"know": "Brenner was in the treasury. Not the gate, then. Worse, in its way.",
		"closing": "\"The treasury was open and nobody was watching it. I filled my coat. The duke didn't get clear.\"",
		"verdict": "That's how it was."},
	&"postern": {"title": "The postern", "crew": "nell", "button": "Hear Nell tell it",
		"telling": "The Night of the Gate, as Nell tells it",
		"needs": [&"nell_account", &"postern"],
		"scene": "res://scenes/flashback/postern.tscn", "xp": 150,
		"know": "A small door in the sea wall was open at midnight. Nell says she never touched it.",
		"closing": "\"The bar was off when I got there. I never touched it. I went through to find Tam.\"",
		"verdict": "That's how she tells it."},
	&"corpse_cart": {"title": "The corpse cart", "crew": "ravel", "button": "Hear Ravel tell it",
		"telling": "The morning after the Gate, as it was",
		"needs": [&"poppy_ledger"],
		"scene": "res://scenes/flashback/corpse_cart.tscn", "xp": 150, "look": "cold",
		"know": "The duke's daughter is alive. Ravel knows where.",
		"closing": "\"I poppied the duke's daughter still and wheeled her out under the dead. She's alive. Where, I'll tell the hall, and no one sooner.\"",
		"verdict": "That's how it was."},
	&"signal_fire": {"title": "The sea wall", "crew": "oddo", "button": "Hear Oddo tell it",
		"telling": "The Night of the Gate, as it was",
		"needs": [&"signal_fire"], "needs_told": [&"postern"],
		"scene": "res://scenes/flashback/signal_fire.tscn", "xp": 150, "look": "cold",
		"know": "A fire on a Council roof before the gate. The Council knew.",
		"closing": "\"I saw the scouts at the postern and the fire on the Council's roof, and I knew what it meant. I put down my pike and ran.\"",
		"verdict": "That's how it was."},
	&"postern_honest": {"title": "The postern", "crew": "nell", "button": "Hear it as it was",
		"telling": "The Night of the Gate, as it was",
		"needs": [&"nell_account", &"postern", &"postern_orders"], "needs_told": [&"postern"],
		"scene": "res://scenes/flashback/postern_honest.tscn", "xp": 150, "look": "cold",
		"know": "Nell lifted the bar, for a brother the Varn never meant to free. They came early, and the Council's deal died with the city.",
		"closing": "\"I lifted the bar. They said Tam would walk off a Varn ship at dawn. I waited on the quay until the sun was up.\"",
		"verdict": "That's how it was."},
}

## How the campaign ends: the verdict named at the trial (dialogue/trial.dialogue), shown on the
## memory card's layout ("title", "closing", "verdict"). Every ending costs something.
const ENDINGS := {
	&"council": {"title": "The trial · The Old Council answers",
		"closing": "\"Orlo and her councillors hanged on the Thursday, in the square, the way the Varn taught us. The ships left with the money. The first winter free was a hungry one.\"",
		"verdict": "Corvasse is free, and hungry."},
	&"nell": {"title": "The trial · Nell answers",
		"closing": "\"She opened the postern. At the end she didn't deny it. The Varn called it closure and signed a peace. The crew didn't last the week.\"",
		"verdict": "Corvasse has peace, of a kind."},
	&"brenner": {"title": "The trial · Brenner answers",
		"closing": "\"I filled my coat while the duke died on the stair. They hanged me on a Thursday. It was the one true thing the Commission ever said about me.\"",
		"verdict": "The uprising goes on without its sergeant."},
	&"varn": {"title": "The trial · The Varn answer",
		"closing": "\"Jessen's own papers named the man who sold the gate. We read them out in the hall. Corvasse is free, and the Confederacy's army comes in the spring.\"",
		"verdict": "Corvasse is free, and at war."},
	&"heir": {"title": "The trial · The heir",
		"closing": "\"Ravel brought her out of hiding and the hall went quiet. Aurelie claimed the city. The old order came back with a new face.\"",
		"verdict": "Corvasse has a duke again."},
	&"broken": {"title": "The uprising breaks",
		"closing": "\"The people stopped coming to the Old Baths. Then the Commission did. They hanged me on a Thursday, the way they always meant to.\"",
		"verdict": "Corvasse stays Varn."},
}

## People you know whom the Commission hangs once Varn notice is high (Campaign._known_hanging):
## each once, the first whose "needs" holds ("met" a person, a quest "done", or a "flag").
## Their Gazette headline and story replace the week's stranger; "news" goes on the report.
const KNOWN_HANGINGS := {
	&"hedda": {"name": "Hedda", "needs": {"done": "pells_flour"},
		"headline": "A bread-line girl hanged for theft",
		"story": "Hedda, who ran the handcarts up the Steps, hanged on Thursday. The placard said 'flour thief'. She was fourteen.",
		"news": "They hanged Hedda from Pell's handcarts on Thursday."},
	&"col": {"name": "Col", "needs": {"met": "smith"},
		"headline": "A smith's boy hanged for arming rebels",
		"story": "Col, apprentice to a Quays smith, hanged for 'supplying arms to the rebellion'. He was taken with a horseshoe in his pocket.",
		"news": "They hanged Col, the smith's apprentice, on Thursday."},
	&"barret": {"name": "old Barret", "needs": {"flag": "pens_freed"},
		"headline": "An escaped prisoner retaken and hanged",
		"story": "A prisoner freed from the salt-shed pens by the rebels was retaken on the Quays and hanged the same afternoon. The Commission thanks the informer.",
		"news": "Old Barret from the pens was taken again and hanged on Thursday."},
	&"jory": {"name": "Jory", "needs": {"met": "coss"},
		"headline": "A Terraces errand boy hanged",
		"story": "Jory, an errand boy from the Terraces, hanged for carrying coin to the rebellion. The Old Council has not commented.",
		"news": "They hanged Jory, the boy who carried the Council's coin, on Thursday."},
}

const PEOPLE := {
	&"brenner": {"name": "Hask Brenner", "role": "you", "portrait": "brenner",
		"about": "Sergeant of the palace guard, disgraced. Due to hang on Thursday for opening the Harbour Gate."},
	&"pell": {"name": "Pell", "role": "baker, the bread line", "portrait": "pell",
		"about": "Baker. Runs the Low Town bread lines and says what everyone thinks."},
	&"smith": {"name": "The smith", "role": "the Old Baths forge", "portrait": "smith",
		"about": "Kept a forge on the Quays for twenty years. The Varn took the anvil and left the hammer."},
	&"nell": {"name": "Nell Quarry", "role": "dock thief, out of the pens", "portrait": "nell",
		"about": "Picked pockets on the Quays before the Varn came, and after. Freed from the salt-shed pens. Still asking after her brother Tam."},
	&"jessen": {"name": "Ilse Jessen", "role": "Commissioner. Known by reputation.", "portrait": "jessen",
		"about": "Head of the Varn Commission of Inquiry. Patient, polite, never without a handkerchief. Hangs someone every Thursday."},
	&"ravel": {"name": "Master Ravel", "role": "palace physician, in hiding", "portrait": "ravel",
		"about": "Physician of the palace infirmary. Said to have tended the wounded on the Night of the Gate. Goes somewhere at night and doesn't say where."},
	&"oddo": {"name": "Oddo Lenk", "role": "conscript of the wall", "portrait": "oddo",
		"about": "Third company, the sea wall. Kept by the Varn for their levy in Tanners' Row. Says he fought on the wall till it fell."},
	&"arlan": {"name": "Pim Arlan", "role": "palace guard, taken alive", "portrait": "arlan",
		"about": "Nineteen, palace guard. Left to hold the keep stair on the Night of the Gate and taken alive at the fourth bell. A year in the Shambles' cold cellars."},
	&"coss": {"name": "Master Ilian Coss", "role": "secretary to Alderwoman Orlo", "portrait": "coss",
		"about": "Secretary to Alderwoman Sabine Orlo of the Old Council. A soft voice, clean boots, and a satchel nobody has ever thought to search."},
	&"wick": {"name": "Wick", "role": "runner for Mother Grist", "portrait": "wick",
		"about": "Runs for Mother Grist and the Tallow Men. Smells of hot fat and smoke, smiles a great deal, and knows where every sewer in Low Town comes up."},
}

## First-time tips. "needs" names an input action that must exist for the tip to show; "{key:action}"
## in the text is filled in with the key bound to it when shown (Story.tip_text).
const TIPS := {
	&"move": {"title": "Moving", "text": "Move with {key:move_up} {key:move_left} {key:move_down} {key:move_right}. The camera looks down from the corner of the room, so up on the keys is up the screen."},
	&"attack": {"title": "Striking", "text": "{key:attack} strikes toward the cursor. Strike again as a blow lands to chain up to three; the third hits hardest."},
	&"telegraph": {"title": "Reading the blow", "text": "A glowing mark on the ground shows where an attack will land. Roll through it with {key:dodge}: you can't be hurt early in a roll."},
	&"lock_on": {"title": "Fixing on one man", "text": "{key:lock_on} locks on to the enemy nearest the cursor. Your blows follow him and you circle him as you move."},
	&"aim_line": {"title": "The crossbow's line", "text": "A crossbowman shows exactly where his bolt will fly. Step off the red line before it locks, then close in while he reloads."},
	&"charge": {"title": "The charge", "text": "A shock trooper shows his charge lane on the ground and can't turn once he charges. Step aside and let the wall stop him."},
	&"bind": {"title": "Binding wounds", "text": "{key:bind} binds a wound with a field dressing: you stand still for a second while it heals, and a blow cuts it short. Clearing an ambush gives a little back too."},
	&"interact": {"title": "Using things", "text": "{key:interact} uses whatever is in front of you: doors, files, stores, people."},
	&"stores": {"title": "The job", "text": "Every raid has a job. Fire the Varn supply stacks with {key:interact}, and the officer's yard unbars."},
	&"pens": {"title": "The pens", "text": "{key:interact} breaks the lock on the cage in front of you. Once the last one is open, hold the sheds until the prisoners are through the far gate."},
	&"memory": {"title": "A memory", "text": "This is the night as Brenner remembers it. If he falls, he tells it again from the last wave. Esc lets you leave the memory and lose nothing."},
	&"sprint": {"title": "Running", "text": "Hold {key:sprint} to run flat out. It eats stamina; strike out of a run for a running thrust.", "needs": "sprint"},
	&"block": {"title": "The shield", "text": "Hold {key:block} to raise the shield: a blow costs stamina instead of blood. Raise it just as the blow lands to turn it aside.", "needs": "block"},
	&"call_in": {"title": "A call-in", "text": "Whoever's at the Old Baths is out on the rooftops tonight. Press {key:call_in} once in a raid and they'll answer: the briefing says who, and what they'll do.", "needs": "call_in"},
	&"opening": {"title": "An opening", "text": "A man who's reeling is wide open: your blows on him do half as much again. A shove, a parry or the heavy third blow sets him reeling."},
	&"riposte": {"title": "The riposte", "text": "You turned that blow aside. Strike in the next moment and it lands twice as hard; \"Riposte\" shows over them while it's ready."},
	&"journal": {"title": "The journal", "text": "{key:journal} opens the journal: your quests, the case board, the people you've met and the city.", "needs": "journal"},
	&"map": {"title": "Finding your way", "text": "{key:raid_map} shows what you've seen of the district: cleared ambushes, the stores and the officer's yard.", "needs": "raid_map"},
	&"grenadier": {"title": "The grenadier's pot", "text": "A ring on the ground shows where the pot will land. Its middle fills as the pot drops. Be somewhere else when it's full."},
	&"cellar": {"title": "The cold cellar", "text": "{key:interact} breaks the lock on the cell. Then hold the cellar until he's through the far gate."},
	&"elite": {"title": "Marked men", "text": "A word over a soldier's head marks an elite. Armoured takes more breaking, Swift comes faster, Burning sets you alight, Hardened hits harder. Each carries twice the coin."},
	&"bell": {"title": "The alarm bell", "text": "The garrison has heard. Cut the bell-rope with {key:interact} before the time runs out, or more men wait for you in the officer's yard. The marker shows the rope."},
	&"patrol": {"title": "A patrol", "text": "Once the job's done, the garrison sends a patrol looking for you. The gates shut until they're down. Get out quickly and they may not find you."},
	&"prisoner": {"title": "A prisoner", "text": "A man is chained up here, waiting on the rope. Cut him loose with {key:interact}. Get out alive and the city hears of it: the people take heart."},
	&"side_goal": {"title": "The side goal", "text": "Every raid has a side goal as well as the job. The tracker shows it under the job: do it and get out alive for what it pays."},
	&"lieutenant": {"title": "A named man", "text": "This job is one man. His name hangs over his head and he has more blood than any trooper. Kill him and the officer's yard unbars."},
	&"warden": {"title": "The warden's hook", "text": "A harbour warden casts his boathook along a thin line on the ground. If it lands it drags you in among his men. Block it, roll through it, or get inside his reach."},
	&"tallow_lad": {"title": "Grease", "text": "A Tallow lad lobs pots of fat; a ring shows where each lands. On the slick you move at half speed and can't roll. Keep off it, and kill him first: he goes down easily."},
	&"duellist": {"title": "The duellist's guard", "text": "A Commission duellist turns the first two blows from the front and answers each one. Then his guard is spent for a few seconds: strike then, get behind him, or shove it open."},
	&"pavisier": {"title": "The pavise", "text": "A pavisier plants his tall shield between you and a crossbowman, and blows from the front land on the pavise. Get round him, or kill the bow first."},
	&"smoke": {"title": "Smoke bombs", "text": "{key:smoke} throws a smoke bomb at your feet: every man within a few paces loses you and reels for two seconds. A way out of a crowd, or an opening.", "needs": "smoke"},
	&"draught": {"title": "Bitter draughts", "text": "{key:draught} drinks a bitter draught: all your stamina back at a swallow. Keep it for when you need to run, roll or block.", "needs": "draught"},
	&"quartermaster": {"title": "The quartermaster", "text": "Pell's stall sells six pieces of gear a week, each set against what its wearer has on. He buys valuables and spare gear at half their worth, or full once the fence is open."},
	&"temper": {"title": "Tempering", "text": "The smith will temper a Masterwork weapon once, for coin and a valuable: Keen, Heavy or Light. It stays on the blade, so choose with care."},
	&"capstone": {"title": "A sixth skill", "text": "A sixth skill is open on the crew board. It needs the five skills before it and level 10, and costs two points."},
	# A move the first time it's used in a campaign (cycle 9): "move_" and the move's id (tip_watcher).
	&"move_shield_bash": {"title": "A new move: Shield bash", "text": "Turn a blow with {key:block}, then press {key:shove} straight after, while he's still off balance: the shield's rim puts him on his heels. It costs 15 stamina."},
	&"move_overhand_chop": {"title": "A new move: Overhand chop", "text": "Hold {key:attack} for half a second, then let go: an overhand chop that takes everyone in front of you. It costs 28 stamina. Good for a pavise or a shock trooper."},
	&"move_roll_cut": {"title": "A new move: Roll cut", "text": "Press {key:attack} near the end of a {key:dodge} roll and you come up cutting, a wide stroke. Catch the last man of a line, or a crossbowman winding his bow."},
	&"move_guarded_thrust": {"title": "A new move: Guarded thrust", "text": "Hold {key:block} to block, then press {key:attack}: you thrust with the shield still up. It costs 18 stamina. Good against a warden's hook or a duellist."},
	&"move_nell_thrown_knife": {"title": "A new move: Thrown knife", "text": "Locked on with {key:lock_on} and more than 4 m off, {key:shove} throws a knife at him. It costs 10 stamina and comes back to hand after three seconds."},
	&"move_nell_kick_in": {"title": "A new move: Kick-in", "text": "Press {key:shove} as a cut recovers: a kick that breaks into the chain, and the next cut follows on as if it never stopped. It costs 8 stamina."},
	&"move_nell_turn_the_blade": {"title": "A new move: Turn the blade", "text": "Catch a blade with {key:block}, then press {key:shove} straight after: his own steel turned back on him, and he reels. It costs 10 stamina."},
	&"move_nell_slip": {"title": "A new move: Slip", "text": "Press {key:attack} late in a {key:dodge} roll past his side: the knife goes in as if from behind. It costs 10 stamina."},
	&"move_oddo_hook_the_shield": {"title": "A new move: Hook the shield", "text": "Locked on with {key:lock_on} to a man with a shield in reach, {key:shove} hooks the rim and drags it aside: his guard stays open for a moment. It costs 16 stamina."},
	&"move_oddo_overhead": {"title": "A new move: Overhead", "text": "Hold {key:attack} for half a second, then let go: the whole haft comes down over the top. It costs 26 stamina. Good for a pavise or a shield wall."},
	&"move_oddo_backstep_jab": {"title": "A new move: Backstep jab", "text": "Roll away from him with {key:dodge}, then press {key:attack}: the point comes out of the roll and keeps him at the haft's length. It costs 14 stamina."},
	&"move_oddo_set_the_haft": {"title": "A new move: Set the haft", "text": "Hold {key:block} past the catch and the haft is set: a man who charges onto the point takes 30. Good against a shock trooper's rush."},
	&"move_ravel_bleeder": {"title": "A new move: Bleeder", "text": "Hold {key:attack} for half a second, then let go: a slow cut along the vein that keeps bleeding after. It costs 22 stamina."},
	&"move_ravel_powder_then_cut": {"title": "A new move: Powder, then cut", "text": "Throw the powder with {key:shove}, then press {key:attack} within a second: the saw goes in while he can't see, as if from behind."},
	&"move_ravel_vitriol": {"title": "A new move: Vitriol", "text": "Locked on with {key:lock_on} 3 to 6 m off, {key:shove} throws a spray of vitriol that wears a guard down fast. It costs 16 stamina."},
	&"move_ravel_lunge": {"title": "A new move: Lunge", "text": "Press {key:attack} late in a {key:dodge} roll and you lunge out of it, a long stab that carries you in. It costs 14 stamina."},
}

## Lines for the weekly Gazette: proclamations by Varn Notice, and rumours on the bread line.
## {place} is the last raided district, {area} the part of the city it's in (gazette.gd).
const PROCLAMATIONS := [
	"The Commission thanks the people of Corvasse for their continued patience.",
	"Following disturbances in {place}, the curfew in {area} now begins at the seventh bell. Persons abroad after it will be questioned.",
	"Householders in {place} are reminded that sheltering fugitives is a hanging matter.",
	"A reward of forty silver is offered for information on the escaped prisoner Brenner.",
	"Patrols in {area} are doubled until further notice. Doors will be opened on request, or otherwise.",
]
const RUMOURS := {
	&"bread_and_stores": "The quartermaster at the Quays sleeps in the warehouse now, with his accounts.",
	&"pells_flour": "There's flour in Saltmarket the Varn don't know how to count. Pell's handcarts are waiting.",
	&"free_quays": "The fishwives on the Quays have stopped bowing to the patrols.",
	&"smiths_price": "A shock trooper's axe fetches more than his pay. The smith knows it.",
	&"pens": "They marched the Quays' prisoners up to the salt sheds. You can hear them from the Saltmarket steps at night.",
	&"_any": "A Tallow Man was seen measuring the Old Council's windows.",
	&"_any2": "Someone is paying good silver for word of Sergeant Brenner.",
	&"_any3": "Mother Grist sent flowers to the customs house again. Nobody knows what for.",
	&"_any4": "A palace guardsman was taken alive the night the gate opened. Nobody's seen him since.",
	&"lad_on_stair": "Somebody in the Shambles carries one tray of bread down to the cold cellars every morning. Meat doesn't eat bread.",
}
